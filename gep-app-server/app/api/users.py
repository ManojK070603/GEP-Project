from flask import Blueprint, request, g
from marshmallow import Schema, fields, validate, ValidationError
from sqlalchemy import and_, or_

from app.models.user import User
from app.rbac.decorators import require_permission, require_self_or_permission
from app.utils.response import (
    success_response, error_response, validation_error_response,
    not_found_response, conflict_response, paginated_response
)
from app.utils.constants import DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE
from app.extensions import db
from app.models.audit_log import AuditLog
from app.middlewares.whitelist import WhitelistMiddleware

users_bp = Blueprint('users', __name__)


class CreateUserSchema(Schema):
    """Schema for creating users."""
    username = fields.Str(required=True, validate=validate.Length(min=3, max=80))
    email = fields.Email(required=True, validate=validate.Length(max=120))
    password = fields.Str(required=True, validate=validate.Length(min=8, max=128))
    first_name = fields.Str(required=True, validate=validate.Length(min=1, max=50))
    last_name = fields.Str(required=True, validate=validate.Length(min=1, max=50))
    is_active = fields.Bool(missing=True)
    is_superuser = fields.Bool(missing=False)


class UpdateUserSchema(Schema):
    """Schema for updating users."""
    username = fields.Str(validate=validate.Length(min=3, max=80))
    email = fields.Email(validate=validate.Length(max=120))
    first_name = fields.Str(validate=validate.Length(min=1, max=50))
    last_name = fields.Str(validate=validate.Length(min=1, max=50))
    is_active = fields.Bool()
    is_superuser = fields.Bool()


@users_bp.route('', methods=['GET'])
@require_permission('user:list')
def list_users():
    """List users with pagination and filtering."""
    try:
        # Get query parameters
        page = request.args.get('page', 1, type=int)
        per_page = min(request.args.get('per_page', DEFAULT_PAGE_SIZE, type=int), MAX_PAGE_SIZE)
        search = request.args.get('search', '').strip()
        is_active = request.args.get('is_active', type=bool)
        is_superuser = request.args.get('is_superuser', type=bool)
        
        # Build query
        query = User.query.filter(User.deleted_at.is_(None))
        
        # Apply filters
        if search:
            query = query.filter(
                or_(
                    User.username.ilike(f'%{search}%'),
                    User.email.ilike(f'%{search}%'),
                    User.first_name.ilike(f'%{search}%'),
                    User.last_name.ilike(f'%{search}%')
                )
            )
        
        if is_active is not None:
            query = query.filter(User.is_active == is_active)
        
        if is_superuser is not None:
            query = query.filter(User.is_superuser == is_superuser)
        
        # Order by creation date
        query = query.order_by(User.created_at.desc())
        
        # Paginate
        pagination = query.paginate(
            page=page,
            per_page=per_page,
            error_out=False
        )
        
        users_data = [user.to_dict() for user in pagination.items]
        
        return paginated_response(
            data=users_data,
            page=page,
            per_page=per_page,
            total=pagination.total,
            message="Users retrieved successfully"
        )
        
    except Exception as e:
        return error_response("Failed to retrieve users", 500)


@users_bp.route('', methods=['POST'])
@require_permission('user:create')
def create_user():
    """Create a new user."""
    try:
        # Validate request data
        schema = CreateUserSchema()
        data = schema.load(request.get_json() or {})
        
        # Check if username already exists
        existing_user = User.query.filter_by(username=data['username'], deleted_at=None).first()
        if existing_user:
            return conflict_response("Username already exists")
        
        # Check if email already exists
        existing_email = User.query.filter_by(email=data['email'], deleted_at=None).first()
        if existing_email:
            return conflict_response("Email already exists")
        
        # Create user
        user = User(
            username=data['username'],
            email=data['email'],
            password=data['password'],
            first_name=data['first_name'],
            last_name=data['last_name'],
            is_active=data['is_active'],
            is_superuser=data['is_superuser']
        )
        
        db.session.add(user)
        db.session.commit()
        
        # Assign default user role if not superuser
        if not user.is_superuser:
            from app.rbac.services import RBACService
            from app.models.role import Role
            
            default_role = Role.query.filter_by(name='user', deleted_at=None).first()
            if default_role:
                RBACService.assign_role_to_user(str(user.id), str(default_role.id))
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='USER_CREATED',
            resource_type='USER',
            resource_id=str(user.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'created_user': user.username}
        )
        db.session.commit()
        
        return success_response(user.to_dict(), "User created successfully", 200)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("User creation failed", 500)


@users_bp.route('/<user_id>', methods=['GET'])
@require_self_or_permission('user:read')
def get_user(user_id):
    """Get user by ID."""
    try:
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return not_found_response("User not found")
        
        return success_response(user.to_dict(), "User retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve user", 500)


@users_bp.route('/<user_id>', methods=['PUT'])
@require_self_or_permission('user:update', 'user_id')
def update_user(user_id):
    """Update user by ID."""
    try:
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return not_found_response("User not found")
        
        # Validate request data
        schema = UpdateUserSchema()
        data = schema.load(request.get_json() or {})
        
        # Check for username conflicts
        if 'username' in data and data['username'] != user.username:
            existing = User.query.filter_by(username=data['username'], deleted_at=None).first()
            if existing:
                return conflict_response("Username already exists")
        
        # Check for email conflicts
        if 'email' in data and data['email'] != user.email:
            existing = User.query.filter_by(email=data['email'], deleted_at=None).first()
            if existing:
                return conflict_response("Email already exists")
        
        # Update user fields
        for field, value in data.items():
            setattr(user, field, value)
        
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='USER_UPDATED',
            resource_type='USER',
            resource_id=str(user.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'updated_fields': list(data.keys())}
        )
        db.session.commit()
        
        return success_response(user.to_dict(), "User updated successfully")
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("User update failed", 500)


@users_bp.route('/<user_id>', methods=['DELETE'])
@require_permission('user:delete')
def delete_user(user_id):
    """Soft delete user by ID."""
    try:
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return not_found_response("User not found")
        
        # Prevent self-deletion
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        if current_user and str(current_user.id) == str(user_id):
            return error_response("Cannot delete your own account", 400)
        
        # Soft delete user
        user.soft_delete()
        db.session.commit()
        
        # Log audit event
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='USER_DELETED',
            resource_type='USER',
            resource_id=str(user.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'deleted_user': user.username}
        )
        db.session.commit()
        
        return success_response(message="User deleted successfully")
        
    except Exception as e:
        db.session.rollback()
        return error_response("User deletion failed", 500)


@users_bp.route('/<user_id>/roles', methods=['GET'])
@require_self_or_permission('user:read', 'user_id')
def get_user_roles(user_id):
    """Get user's roles."""
    try:
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return not_found_response("User not found")
        
        roles = user.get_roles()
        roles_data = [role.to_dict() for role in roles]
        
        return success_response(roles_data, "User roles retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve user roles", 500)


@users_bp.route('/<user_id>/permissions', methods=['GET'])
@require_self_or_permission('user:read', 'user_id')
def get_user_permissions(user_id):
    """Get user's effective permissions."""
    try:
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return not_found_response("User not found")
        
        permissions = user.get_permissions()
        permissions_data = [permission.to_dict() for permission in permissions]
        
        return success_response(permissions_data, "User permissions retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve user permissions", 500)


@users_bp.route('/<user_id>/unlock', methods=['POST'])
@require_permission('user:update')
def unlock_user(user_id):
    """Unlock user account."""
    try:
        from app.auth.services import AuthService
        from app.middlewares.auth import AuthMiddleware
        
        current_user = AuthMiddleware.get_current_user()
        success, message = AuthService.unlock_user_account(
            user_id=user_id,
            unlocked_by=str(current_user.id) if current_user else None,
            ip_address=WhitelistMiddleware.get_client_ip()
        )
        
        if success:
            return success_response(message=message)
        else:
            return error_response(message, 400)
            
    except Exception as e:
        return error_response("Account unlock failed", 500)