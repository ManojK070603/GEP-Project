from flask import Blueprint, request, g
from marshmallow import Schema, fields, validate, ValidationError
from sqlalchemy import and_, or_

from app.models.role import Role
from app.models.user import User
from app.rbac.decorators import require_permission
from app.rbac.services import RBACService
from app.utils.response import (
    success_response, error_response, validation_error_response,
    not_found_response, conflict_response, paginated_response
)
from app.utils.constants import DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE, SYSTEM_ROLES
from app.extensions import db
from app.models.audit_log import AuditLog
from app.middlewares.whitelist import WhitelistMiddleware

roles_bp = Blueprint('roles', __name__)


class CreateRoleSchema(Schema):
    """Schema for creating roles."""
    name = fields.Str(required=True, validate=validate.Length(min=2, max=80))
    display_name = fields.Str(required=True, validate=validate.Length(min=2, max=120))
    description = fields.Str(validate=validate.Length(max=500))
    is_active = fields.Bool(missing=True)
    parent_id = fields.UUID(allow_none=True)


class UpdateRoleSchema(Schema):
    """Schema for updating roles."""
    name = fields.Str(validate=validate.Length(min=2, max=80))
    display_name = fields.Str(validate=validate.Length(min=2, max=120))
    description = fields.Str(validate=validate.Length(max=500))
    is_active = fields.Bool()
    parent_id = fields.UUID(allow_none=True)


class AssignUsersSchema(Schema):
    """Schema for assigning users to role."""
    user_ids = fields.List(fields.UUID(), required=True, validate=validate.Length(min=1))


@roles_bp.route('', methods=['GET'])
@require_permission('role:list')
def list_roles():
    """List roles with pagination and filtering."""
    try:
        # Get query parameters
        page = request.args.get('page', 1, type=int)
        per_page = min(request.args.get('per_page', DEFAULT_PAGE_SIZE, type=int), MAX_PAGE_SIZE)
        search = request.args.get('search', '').strip()
        is_active = request.args.get('is_active', type=bool)
        include_hierarchy = request.args.get('include_hierarchy', False, type=bool)
        
        # Build query
        query = Role.query.filter(Role.deleted_at.is_(None))
        
        # Apply filters
        if search:
            query = query.filter(
                or_(
                    Role.name.ilike(f'%{search}%'),
                    Role.display_name.ilike(f'%{search}%'),
                    Role.description.ilike(f'%{search}%')
                )
            )
        
        if is_active is not None:
            query = query.filter(Role.is_active == is_active)
        
        # Order by creation date
        query = query.order_by(Role.created_at.desc())
        
        if include_hierarchy:
            # Return hierarchical structure
            roles = query.all()
            hierarchy = RBACService.get_role_hierarchy_tree()
            return success_response(hierarchy, "Role hierarchy retrieved successfully")
        else:
            # Paginate
            pagination = query.paginate(
                page=page,
                per_page=per_page,
                error_out=False
            )
            
            roles_data = [role.to_dict() for role in pagination.items]
            
            return paginated_response(
                data=roles_data,
                page=page,
                per_page=per_page,
                total=pagination.total,
                message="Roles retrieved successfully"
            )
        
    except Exception as e:
        return error_response("Failed to retrieve roles", 500)


@roles_bp.route('', methods=['POST'])
@require_permission('role:create')
def create_role():
    """Create a new role."""
    try:
        # Validate request data
        schema = CreateRoleSchema()
        data = schema.load(request.get_json() or {})
        
        # Check if role name already exists
        existing_role = Role.query.filter_by(name=data['name'], deleted_at=None).first()
        if existing_role:
            return conflict_response("Role name already exists")
        
        # Validate parent role if specified
        parent_role = None
        if data.get('parent_id'):
            parent_role = Role.query.filter_by(id=data['parent_id'], deleted_at=None).first()
            if not parent_role:
                return error_response("Parent role not found", 400)
        
        # Create role
        role = Role(
            name=data['name'],
            display_name=data['display_name'],
            description=data.get('description'),
            is_active=data['is_active'],
            parent_id=data.get('parent_id')
        )
        
        db.session.add(role)
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='ROLE_CREATED',
            resource_type='ROLE',
            resource_id=str(role.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'role_name': role.name}
        )
        db.session.commit()
        
        return success_response(role.to_dict(), "Role created successfully", 200)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("Role creation failed", 500)


@roles_bp.route('/<role_id>', methods=['GET'])
@require_permission('role:read')
def get_role(role_id):
    """Get role by ID."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        return success_response(role.to_dict(), "Role retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve role", 500)


@roles_bp.route('/<role_id>', methods=['PUT'])
@require_permission('role:update')
def update_role(role_id):
    """Update role by ID."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        # Prevent updating system roles
        if role.is_system_role:
            return error_response("Cannot update system role", 400)
        
        # Validate request data
        schema = UpdateRoleSchema()
        data = schema.load(request.get_json() or {})
        
        # Check for name conflicts
        if 'name' in data and data['name'] != role.name:
            existing = Role.query.filter_by(name=data['name'], deleted_at=None).first()
            if existing:
                return conflict_response("Role name already exists")
        
        # Validate parent role if specified
        if 'parent_id' in data and data['parent_id']:
            parent_role = Role.query.filter_by(id=data['parent_id'], deleted_at=None).first()
            if not parent_role:
                return error_response("Parent role not found", 400)
            
            # Prevent circular hierarchy
            if RBACService._would_create_circular_hierarchy(data['parent_id'], role.id):
                return error_response("Would create circular hierarchy", 400)
        
        # Update role fields
        for field, value in data.items():
            setattr(role, field, value)
        
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='ROLE_UPDATED',
            resource_type='ROLE',
            resource_id=str(role.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'role_name': role.name, 'updated_fields': list(data.keys())}
        )
        db.session.commit()
        
        return success_response(role.to_dict(), "Role updated successfully")
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("Role update failed", 500)


@roles_bp.route('/<role_id>', methods=['DELETE'])
@require_permission('role:delete')
def delete_role(role_id):
    """Soft delete role by ID."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        # Prevent deleting system roles
        if role.is_system_role or role.name in SYSTEM_ROLES:
            return error_response("Cannot delete system role", 400)
        
        # Check if role has users assigned
        from app.models.user_role import UserRole
        user_count = UserRole.query.filter_by(role_id=role.id).count()
        if user_count > 0:
            return error_response(f"Cannot delete role with {user_count} assigned users", 400)
        
        # Soft delete role
        role.soft_delete()
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='ROLE_DELETED',
            resource_type='ROLE',
            resource_id=str(role.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'role_name': role.name}
        )
        db.session.commit()
        
        return success_response(message="Role deleted successfully")
        
    except Exception as e:
        db.session.rollback()
        return error_response("Role deletion failed", 500)


@roles_bp.route('/<role_id>/users', methods=['GET'])
@require_permission('role:read')
def get_role_users(role_id):
    """Get users assigned to role."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        users = role.get_users()
        users_data = [user.to_dict() for user in users]
        
        return success_response(users_data, "Role users retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve role users", 500)


@roles_bp.route('/<role_id>/assign-users', methods=['POST'])
@require_permission('role:assign')
def assign_users_to_role(role_id):
    """Assign users to role."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        # Validate request data
        schema = AssignUsersSchema()
        data = schema.load(request.get_json() or {})
        
        # Get current user for audit logging
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        assigned_by = str(current_user.id) if current_user else None
        
        # Assign users to role
        results = {'success': 0, 'failed': 0, 'errors': []}
        
        for user_id in data['user_ids']:
            # Check if user exists
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                results['failed'] += 1
                results['errors'].append(f"User {user_id} not found")
                continue
            
            # Assign role
            if RBACService.assign_role_to_user(str(user_id), role_id, assigned_by):
                results['success'] += 1
            else:
                results['failed'] += 1
                results['errors'].append(f"Failed to assign role to user {user_id}")
        
        message = f"Assigned role to {results['success']} users"
        if results['failed'] > 0:
            message += f", {results['failed']} failed"
        
        return success_response(results, message)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Role assignment failed", 500)


@roles_bp.route('/<role_id>/remove-users', methods=['POST'])
@require_permission('role:assign')
def remove_users_from_role(role_id):
    """Remove users from role."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        # Validate request data
        schema = AssignUsersSchema()
        data = schema.load(request.get_json() or {})
        
        # Get current user for audit logging
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        removed_by = str(current_user.id) if current_user else None
        
        # Remove users from role
        results = {'success': 0, 'failed': 0, 'errors': []}
        
        for user_id in data['user_ids']:
            if RBACService.remove_role_from_user(str(user_id), role_id, removed_by):
                results['success'] += 1
            else:
                results['failed'] += 1
                results['errors'].append(f"Failed to remove role from user {user_id}")
        
        message = f"Removed role from {results['success']} users"
        if results['failed'] > 0:
            message += f", {results['failed']} failed"
        
        return success_response(results, message)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Role removal failed", 500)


@roles_bp.route('/<role_id>/permissions', methods=['GET'])
@require_permission('role:read')
def get_role_permissions(role_id):
    """Get permissions assigned to role."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        permissions = role.get_permissions()
        permissions_data = [permission.to_dict() for permission in permissions]
        
        return success_response(permissions_data, "Role permissions retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve role permissions", 500)


@roles_bp.route('/<role_id>/hierarchy', methods=['GET'])
@require_permission('role:read')
def get_role_hierarchy(role_id):
    """Get role hierarchy tree starting from specified role."""
    try:
        role = Role.query.filter_by(id=role_id, deleted_at=None).first()
        if not role:
            return not_found_response("Role not found")
        
        hierarchy = RBACService.get_role_hierarchy_tree(role_id)
        
        return success_response(hierarchy, "Role hierarchy retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve role hierarchy", 500)