from flask import Blueprint, request, g
from marshmallow import Schema, fields, validate, ValidationError
from sqlalchemy import and_, or_

from app.models.permission import Permission
from app.models.role import Role
from app.rbac.decorators import require_permission
from app.rbac.services import RBACService
from app.utils.response import (
    success_response, error_response, validation_error_response,
    not_found_response, conflict_response, paginated_response
)
from app.utils.constants import DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE, SYSTEM_PERMISSIONS
from app.extensions import db
from app.models.audit_log import AuditLog
from app.middlewares.whitelist import WhitelistMiddleware

permissions_bp = Blueprint('permissions', __name__)


class CreatePermissionSchema(Schema):
    """Schema for creating permissions."""
    name = fields.Str(required=True, validate=validate.Length(min=3, max=120))
    resource = fields.Str(required=True, validate=validate.Length(min=2, max=80))
    action = fields.Str(required=True, validate=validate.Length(min=2, max=80))
    description = fields.Str(validate=validate.Length(max=500))
    is_active = fields.Bool(missing=True)


class UpdatePermissionSchema(Schema):
    """Schema for updating permissions."""
    name = fields.Str(validate=validate.Length(min=3, max=120))
    resource = fields.Str(validate=validate.Length(min=2, max=80))
    action = fields.Str(validate=validate.Length(min=2, max=80))
    description = fields.Str(validate=validate.Length(max=500))
    is_active = fields.Bool()


class AssignRolesSchema(Schema):
    """Schema for assigning roles to permission."""
    role_ids = fields.List(fields.UUID(), required=True, validate=validate.Length(min=1))


@permissions_bp.route('', methods=['GET'])
@require_permission('permission:list')
def list_permissions():
    """List permissions with pagination and filtering."""
    try:
        # Get query parameters
        page = request.args.get('page', 1, type=int)
        per_page = min(request.args.get('per_page', DEFAULT_PAGE_SIZE, type=int), MAX_PAGE_SIZE)
        search = request.args.get('search', '').strip()
        resource = request.args.get('resource', '').strip()
        action = request.args.get('action', '').strip()
        is_active = request.args.get('is_active', type=bool)
        
        # Build query
        query = Permission.query.filter(Permission.deleted_at.is_(None))
        
        # Apply filters
        if search:
            query = query.filter(
                or_(
                    Permission.name.ilike(f'%{search}%'),
                    Permission.resource.ilike(f'%{search}%'),
                    Permission.action.ilike(f'%{search}%'),
                    Permission.description.ilike(f'%{search}%')
                )
            )
        
        if resource:
            query = query.filter(Permission.resource.ilike(f'%{resource}%'))
        
        if action:
            query = query.filter(Permission.action.ilike(f'%{action}%'))
        
        if is_active is not None:
            query = query.filter(Permission.is_active == is_active)
        
        # Order by resource, then action
        query = query.order_by(Permission.resource, Permission.action)
        
        # Paginate
        pagination = query.paginate(
            page=page,
            per_page=per_page,
            error_out=False
        )
        
        permissions_data = [permission.to_dict() for permission in pagination.items]
        
        return paginated_response(
            data=permissions_data,
            page=page,
            per_page=per_page,
            total=pagination.total,
            message="Permissions retrieved successfully"
        )
        
    except Exception as e:
        return error_response("Failed to retrieve permissions", 500)


@permissions_bp.route('', methods=['POST'])
@require_permission('permission:create')
def create_permission():
    """Create a new permission."""
    try:
        # Validate request data
        schema = CreatePermissionSchema()
        data = schema.load(request.get_json() or {})
        
        # Validate permission name format
        if not Permission.validate_permission_format(data['name']):
            return error_response("Permission name must be in format 'resource:action'", 400)
        
        # Check if permission name already exists
        existing_permission = Permission.query.filter_by(name=data['name'], deleted_at=None).first()
        if existing_permission:
            return conflict_response("Permission name already exists")
        
        # Validate that name matches resource:action format
        expected_name = f"{data['resource']}:{data['action']}"
        if data['name'] != expected_name:
            return error_response(f"Permission name should be '{expected_name}' based on resource and action", 400)
        
        # Create permission
        permission = Permission(
            name=data['name'],
            resource=data['resource'],
            action=data['action'],
            description=data.get('description'),
            is_active=data['is_active']
        )
        
        db.session.add(permission)
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='PERMISSION_CREATED',
            resource_type='PERMISSION',
            resource_id=str(permission.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'permission_name': permission.name}
        )
        db.session.commit()
        
        return success_response(permission.to_dict(), "Permission created successfully", 200)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("Permission creation failed", 500)


@permissions_bp.route('/<permission_id>', methods=['GET'])
@require_permission('permission:read')
def get_permission(permission_id):
    """Get permission by ID."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        return success_response(permission.to_dict(), "Permission retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve permission", 500)


@permissions_bp.route('/<permission_id>', methods=['PUT'])
@require_permission('permission:update')
def update_permission(permission_id):
    """Update permission by ID."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        # Prevent updating system permissions
        if permission.is_system_permission or permission.name in SYSTEM_PERMISSIONS:
            return error_response("Cannot update system permission", 400)
        
        # Validate request data
        schema = UpdatePermissionSchema()
        data = schema.load(request.get_json() or {})
        
        # Check for name conflicts
        if 'name' in data and data['name'] != permission.name:
            if not Permission.validate_permission_format(data['name']):
                return error_response("Permission name must be in format 'resource:action'", 400)
            
            existing = Permission.query.filter_by(name=data['name'], deleted_at=None).first()
            if existing:
                return conflict_response("Permission name already exists")
        
        # Validate resource:action consistency
        resource = data.get('resource', permission.resource)
        action = data.get('action', permission.action)
        name = data.get('name', permission.name)
        
        expected_name = f"{resource}:{action}"
        if name != expected_name:
            return error_response(f"Permission name should be '{expected_name}' based on resource and action", 400)
        
        # Update permission fields
        for field, value in data.items():
            setattr(permission, field, value)
        
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='PERMISSION_UPDATED',
            resource_type='PERMISSION',
            resource_id=str(permission.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'permission_name': permission.name, 'updated_fields': list(data.keys())}
        )
        db.session.commit()
        
        return success_response(permission.to_dict(), "Permission updated successfully")
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response("Permission update failed", 500)


@permissions_bp.route('/<permission_id>', methods=['DELETE'])
@require_permission('permission:delete')
def delete_permission(permission_id):
    """Soft delete permission by ID."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        # Prevent deleting system permissions
        if permission.is_system_permission or permission.name in SYSTEM_PERMISSIONS:
            return error_response("Cannot delete system permission", 400)
        
        # Check if permission has roles assigned
        from app.models.role_permission import RolePermission
        role_count = RolePermission.query.filter_by(permission_id=permission.id).count()
        if role_count > 0:
            return error_response(f"Cannot delete permission with {role_count} assigned roles", 400)
        
        # Soft delete permission
        permission.soft_delete()
        db.session.commit()
        
        # Log audit event
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        AuditLog.log_user_action(
            user_id=str(current_user.id) if current_user else None,
            action='PERMISSION_DELETED',
            resource_type='PERMISSION',
            resource_id=str(permission.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            details={'permission_name': permission.name}
        )
        db.session.commit()
        
        return success_response(message="Permission deleted successfully")
        
    except Exception as e:
        db.session.rollback()
        return error_response("Permission deletion failed", 500)


@permissions_bp.route('/<permission_id>/roles', methods=['GET'])
@require_permission('permission:read')
def get_permission_roles(permission_id):
    """Get roles that have this permission."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        roles = permission.get_roles()
        roles_data = [role.to_dict() for role in roles]
        
        return success_response(roles_data, "Permission roles retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve permission roles", 500)


@permissions_bp.route('/<permission_id>/assign-roles', methods=['POST'])
@require_permission('permission:assign')
def assign_roles_to_permission(permission_id):
    """Assign roles to permission."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        # Validate request data
        schema = AssignRolesSchema()
        data = schema.load(request.get_json() or {})
        
        # Get current user for audit logging
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        assigned_by = str(current_user.id) if current_user else None
        
        # Assign permission to roles
        results = {'success': 0, 'failed': 0, 'errors': []}
        
        for role_id in data['role_ids']:
            # Check if role exists
            role = Role.query.filter_by(id=role_id, deleted_at=None).first()
            if not role:
                results['failed'] += 1
                results['errors'].append(f"Role {role_id} not found")
                continue
            
            # Assign permission
            if RBACService.assign_permission_to_role(str(role_id), permission_id, assigned_by):
                results['success'] += 1
            else:
                results['failed'] += 1
                results['errors'].append(f"Failed to assign permission to role {role_id}")
        
        message = f"Assigned permission to {results['success']} roles"
        if results['failed'] > 0:
            message += f", {results['failed']} failed"
        
        return success_response(results, message)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Permission assignment failed", 500)


@permissions_bp.route('/<permission_id>/remove-roles', methods=['POST'])
@require_permission('permission:assign')
def remove_roles_from_permission(permission_id):
    """Remove roles from permission."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        # Validate request data
        schema = AssignRolesSchema()
        data = schema.load(request.get_json() or {})
        
        # Get current user for audit logging
        from app.middlewares.auth import AuthMiddleware
        current_user = AuthMiddleware.get_current_user()
        removed_by = str(current_user.id) if current_user else None
        
        # Remove permission from roles
        results = {'success': 0, 'failed': 0, 'errors': []}
        
        for role_id in data['role_ids']:
            if RBACService.remove_permission_from_role(str(role_id), permission_id, removed_by):
                results['success'] += 1
            else:
                results['failed'] += 1
                results['errors'].append(f"Failed to remove permission from role {role_id}")
        
        message = f"Removed permission from {results['success']} roles"
        if results['failed'] > 0:
            message += f", {results['failed']} failed"
        
        return success_response(results, message)
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Permission removal failed", 500)


@permissions_bp.route('/<permission_id>/users', methods=['GET'])
@require_permission('permission:read')
def get_permission_users(permission_id):
    """Get users that have this permission through roles."""
    try:
        permission = Permission.query.filter_by(id=permission_id, deleted_at=None).first()
        if not permission:
            return not_found_response("Permission not found")
        
        users = permission.get_users()
        users_data = [user.to_dict() for user in users]
        
        return success_response(users_data, "Permission users retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve permission users", 500)


@permissions_bp.route('/resources', methods=['GET'])
@require_permission('permission:list')
def get_resources():
    """Get list of all resources."""
    try:
        resources = db.session.query(Permission.resource).filter(
            Permission.deleted_at.is_(None)
        ).distinct().all()
        
        resource_list = [r[0] for r in resources]
        
        return success_response(resource_list, "Resources retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve resources", 500)


@permissions_bp.route('/actions', methods=['GET'])
def get_actions():
    """Get list of all actions."""
    try:
        actions = db.session.query(Permission.action).filter(
            Permission.deleted_at.is_(None)
        ).distinct().all()
        
        action_list = [a[0] for a in actions]
        
        return success_response(action_list, "Actions retrieved successfully")
        
    except Exception as e:
        return error_response("Failed to retrieve actions", 500)