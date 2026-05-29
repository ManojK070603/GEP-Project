from typing import List, Optional, Dict, Any
from sqlalchemy import and_, or_
from flask import current_app

from app.extensions import db
from app.models.user import User
from app.models.role import Role
from app.models.permission import Permission
from app.models.user_role import UserRole
from app.models.role_permission import RolePermission
from app.models.audit_log import AuditLog
from app.utils.jwt import cache_user_permissions, invalidate_user_permissions_cache
from app.middlewares.whitelist import WhitelistMiddleware


class RBACService:
    """Service class for RBAC operations."""
    
    @staticmethod
    def assign_role_to_user(user_id: str, role_id: str, assigned_by: str = None) -> bool:
        """Assign role to user."""
        try:
            # Check if assignment already exists
            existing = UserRole.query.filter_by(user_id=user_id, role_id=role_id).first()
            if existing:
                return False
            
            # Create new assignment
            user_role = UserRole(user_id=user_id, role_id=role_id, assigned_by=assigned_by)
            db.session.add(user_role)
            db.session.commit()
            
            # Invalidate user permissions cache
            invalidate_user_permissions_cache(user_id)
            
            # Log audit event
            AuditLog.log_role_assignment(
                user_id=user_id,
                role_id=role_id,
                assigned_by=assigned_by,
                action='ASSIGNED',
                ip_address=WhitelistMiddleware.get_client_ip()
            )
            
            return True
        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Failed to assign role: {e}")
            return False
    
    @staticmethod
    def remove_role_from_user(user_id: str, role_id: str, removed_by: str = None) -> bool:
        """Remove role from user."""
        try:
            user_role = UserRole.query.filter_by(user_id=user_id, role_id=role_id).first()
            if not user_role:
                return False
            
            db.session.delete(user_role)
            db.session.commit()
            
            # Invalidate user permissions cache
            invalidate_user_permissions_cache(user_id)
            
            # Log audit event
            AuditLog.log_role_assignment(
                user_id=user_id,
                role_id=role_id,
                assigned_by=removed_by,
                action='REMOVED',
                ip_address=WhitelistMiddleware.get_client_ip()
            )
            
            return True
        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Failed to remove role: {e}")
            return False
    
    @staticmethod
    def assign_permission_to_role(role_id: str, permission_id: str, assigned_by: str = None) -> bool:
        """Assign permission to role."""
        try:
            # Check if assignment already exists
            existing = RolePermission.query.filter_by(role_id=role_id, permission_id=permission_id).first()
            if existing:
                return False
            
            # Create new assignment
            role_permission = RolePermission(role_id=role_id, permission_id=permission_id, assigned_by=assigned_by)
            db.session.add(role_permission)
            db.session.commit()
            
            # Invalidate permissions cache for all users with this role
            RBACService._invalidate_role_users_cache(role_id)
            
            # Log audit event
            AuditLog.log_permission_change(
                role_id=role_id,
                permission_id=permission_id,
                assigned_by=assigned_by,
                action='ASSIGNED',
                ip_address=WhitelistMiddleware.get_client_ip()
            )
            
            return True
        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Failed to assign permission: {e}")
            return False
    
    @staticmethod
    def remove_permission_from_role(role_id: str, permission_id: str, removed_by: str = None) -> bool:
        """Remove permission from role."""
        try:
            role_permission = RolePermission.query.filter_by(role_id=role_id, permission_id=permission_id).first()
            if not role_permission:
                return False
            
            db.session.delete(role_permission)
            db.session.commit()
            
            # Invalidate permissions cache for all users with this role
            RBACService._invalidate_role_users_cache(role_id)
            
            # Log audit event
            AuditLog.log_permission_change(
                role_id=role_id,
                permission_id=permission_id,
                assigned_by=removed_by,
                action='REMOVED',
                ip_address=WhitelistMiddleware.get_client_ip()
            )
            
            return True
        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Failed to remove permission: {e}")
            return False
    
    @staticmethod
    def get_user_effective_permissions(user_id: str) -> List[str]:
        """Get all effective permissions for a user."""
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user:
            return []
        
        if user.is_superuser:
            # Superuser has all permissions
            all_permissions = Permission.query.filter_by(deleted_at=None, is_active=True).all()
            return [p.name for p in all_permissions]
        
        permissions = user.get_permissions()
        return [p.name for p in permissions]
    
    @staticmethod
    def check_user_permission(user_id: str, permission: str) -> bool:
        """Check if user has specific permission."""
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user or not user.is_active:
            return False
        
        return user.has_permission(permission)
    
    @staticmethod
    def check_user_role(user_id: str, role: str) -> bool:
        """Check if user has specific role."""
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user or not user.is_active:
            return False
        
        return user.has_role(role)
    
    @staticmethod
    def get_users_with_permission(permission: str) -> List[User]:
        """Get all users who have a specific permission."""
        permission_obj = Permission.query.filter_by(name=permission, deleted_at=None).first()
        if not permission_obj:
            return []
        
        # Get all roles with this permission
        role_permissions = RolePermission.query.filter_by(permission_id=permission_obj.id).all()
        role_ids = [rp.role_id for rp in role_permissions]
        
        if not role_ids:
            return []
        
        # Get all users with these roles
        user_roles = UserRole.query.filter(UserRole.role_id.in_(role_ids)).all()
        user_ids = list(set([ur.user_id for ur in user_roles]))
        
        # Get users
        users = User.query.filter(
            and_(
                User.id.in_(user_ids),
                User.deleted_at.is_(None),
                User.is_active == True
            )
        ).all()
        
        # Add superusers
        superusers = User.query.filter(
            and_(
                User.is_superuser == True,
                User.deleted_at.is_(None),
                User.is_active == True
            )
        ).all()
        
        # Combine and deduplicate
        all_users = {user.id: user for user in users + superusers}
        return list(all_users.values())
    
    @staticmethod
    def get_users_with_role(role_name: str) -> List[User]:
        """Get all users who have a specific role."""
        role = Role.query.filter_by(name=role_name, deleted_at=None).first()
        if not role:
            return []
        
        user_roles = UserRole.query.filter_by(role_id=role.id).all()
        user_ids = [ur.user_id for ur in user_roles]
        
        if not user_ids:
            return []
        
        return User.query.filter(
            and_(
                User.id.in_(user_ids),
                User.deleted_at.is_(None),
                User.is_active == True
            )
        ).all()
    
    @staticmethod
    def create_role_hierarchy(parent_role_name: str, child_role_name: str) -> bool:
        """Create role hierarchy relationship."""
        try:
            parent_role = Role.query.filter_by(name=parent_role_name, deleted_at=None).first()
            child_role = Role.query.filter_by(name=child_role_name, deleted_at=None).first()
            
            if not parent_role or not child_role:
                return False
            
            # Prevent circular hierarchy
            if RBACService._would_create_circular_hierarchy(parent_role.id, child_role.id):
                return False
            
            child_role.parent_id = parent_role.id
            db.session.commit()
            
            # Invalidate cache for all users with child role
            RBACService._invalidate_role_users_cache(child_role.id)
            
            return True
        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Failed to create role hierarchy: {e}")
            return False
    
    @staticmethod
    def _would_create_circular_hierarchy(parent_id: str, child_id: str) -> bool:
        """Check if adding parent-child relationship would create circular hierarchy."""
        current_role = Role.query.filter_by(id=parent_id).first()
        visited = set()
        
        while current_role and current_role.parent_id:
            if current_role.parent_id == child_id:
                return True
            if current_role.parent_id in visited:
                break  # Circular reference already exists
            visited.add(current_role.parent_id)
            current_role = Role.query.filter_by(id=current_role.parent_id).first()
        
        return False
    
    @staticmethod
    def _invalidate_role_users_cache(role_id: str) -> None:
        """Invalidate permissions cache for all users with specific role."""
        user_roles = UserRole.query.filter_by(role_id=role_id).all()
        for user_role in user_roles:
            invalidate_user_permissions_cache(str(user_role.user_id))
    
    @staticmethod
    def bulk_assign_roles(user_ids: List[str], role_ids: List[str], assigned_by: str = None) -> Dict[str, Any]:
        """Bulk assign roles to multiple users."""
        results = {'success': 0, 'failed': 0, 'errors': []}
        
        try:
            for user_id in user_ids:
                for role_id in role_ids:
                    if RBACService.assign_role_to_user(user_id, role_id, assigned_by):
                        results['success'] += 1
                    else:
                        results['failed'] += 1
                        results['errors'].append(f"Failed to assign role {role_id} to user {user_id}")
            
            return results
        except Exception as e:
            current_app.logger.error(f"Bulk role assignment failed: {e}")
            results['errors'].append(str(e))
            return results
    
    @staticmethod
    def get_role_hierarchy_tree(role_id: str = None) -> Dict[str, Any]:
        """Get role hierarchy as a tree structure."""
        if role_id:
            root_role = Role.query.filter_by(id=role_id, deleted_at=None).first()
            if not root_role:
                return {}
            roles = [root_role]
        else:
            # Get all root roles (no parent)
            roles = Role.query.filter_by(parent_id=None, deleted_at=None).all()
        
        def build_tree(role):
            children = Role.query.filter_by(parent_id=role.id, deleted_at=None).all()
            return {
                'id': str(role.id),
                'name': role.name,
                'display_name': role.display_name,
                'permissions': [p.name for p in role.get_permissions()],
                'children': [build_tree(child) for child in children]
            }
        
        return [build_tree(role) for role in roles]