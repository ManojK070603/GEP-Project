from flask import request, current_app
from flask_jwt_extended import get_jwt_identity
from typing import Dict, List, Optional

from app.middlewares.auth import AuthMiddleware
from app.utils.response import forbidden_response
from app.models.audit_log import AuditLog
from app.middlewares.logging import LoggingMiddleware
from app.middlewares.whitelist import WhitelistMiddleware


class RBACMiddleware:
    """RBAC middleware for automatic permission enforcement."""
    
    # Define endpoint permissions mapping
    ENDPOINT_PERMISSIONS = {
        # User endpoints
        'users.list_users': ['user:list'],
        'users.create_user': ['user:create'],
        'users.get_user': ['user:read'],
        'users.update_user': ['user:update'],
        'users.delete_user': ['user:delete'],
        
        # Role endpoints
        'roles.list_roles': ['role:list'],
        'roles.create_role': ['role:create'],
        'roles.get_role': ['role:read'],
        'roles.update_role': ['role:update'],
        'roles.delete_role': ['role:delete'],
        'roles.assign_users': ['role:assign'],
        
        # Permission endpoints
        'permissions.list_permissions': ['permission:list'],
        'permissions.create_permission': ['permission:create'],
        'permissions.get_permission': ['permission:read'],
        'permissions.update_permission': ['permission:update'],
        'permissions.delete_permission': ['permission:delete'],
        'permissions.assign_roles': ['permission:assign'],
        
        # System endpoints
        'health.metrics': ['system:read'],
    }
    
    # Endpoints that bypass RBAC (public endpoints)
    PUBLIC_ENDPOINTS = [
        'auth.login',
        'auth.register',
        'auth.refresh',
        'health.health_check',
    ]
    
    # Endpoints that require authentication but no specific permissions
    AUTH_ONLY_ENDPOINTS = [
        'auth.logout',
        'auth.profile',
    ]
    
    @staticmethod
    def process_request():
        """Process request for RBAC enforcement."""
        endpoint = request.endpoint
        
        # Skip RBAC for public endpoints
        if endpoint in RBACMiddleware.PUBLIC_ENDPOINTS:
            return None
        
        # Skip RBAC for static files and other non-API endpoints
        if not endpoint or endpoint.startswith('static'):
            return None
        
        try:
            user_id = get_jwt_identity()
            
            # Require authentication for protected endpoints
            if not user_id:
                return forbidden_response("Authentication required")
            
            # Get current user
            user = AuthMiddleware.get_current_user()
            if not user:
                return forbidden_response("User not found in database")
            
            # Check if user is active
            if not user.is_active or user.is_account_locked():
                return forbidden_response("Account is inactive or locked")
            
            # Skip permission check for auth-only endpoints
            if endpoint in RBACMiddleware.AUTH_ONLY_ENDPOINTS:
                return None
            
            # Super admin bypass
            if user.is_superuser:
                return None
            
            # Check endpoint permissions
            required_permissions = RBACMiddleware.ENDPOINT_PERMISSIONS.get(endpoint)
            if required_permissions:
                # Check if user has any of the required permissions
                if not any(user.has_permission(perm) for perm in required_permissions):
                    LoggingMiddleware.log_security_event(
                        'rbac_access_denied',
                        {
                            'endpoint': endpoint,
                            'required_permissions': required_permissions,
                            'user_permissions': [p.name for p in user.get_permissions()]
                        }
                    )
                    
                    # Log audit event
                    AuditLog.log_access_denied(
                        user_id=str(user.id),
                        resource_type='ENDPOINT',
                        resource_id=endpoint,
                        required_permission=' OR '.join(required_permissions),
                        ip_address=WhitelistMiddleware.get_client_ip()
                    )
                    
                    return forbidden_response(f"Missing required permissions: {' OR '.join(required_permissions)}")
            
            # For endpoints not in the mapping, apply default deny strategy
            elif not RBACMiddleware._is_endpoint_allowed_by_default(endpoint):
                LoggingMiddleware.log_security_event(
                    'rbac_default_deny',
                    {
                        'endpoint': endpoint,
                        'reason': 'Endpoint not in permission mapping'
                    }
                )
                
                return forbidden_response("Access denied: endpoint not authorized")
            
            return None
            
        except Exception as e:
            current_app.logger.error(f"RBAC middleware error: {e}")
            return forbidden_response("Authorization check failed")
    
    @staticmethod
    def _is_endpoint_allowed_by_default(endpoint: str) -> bool:
        """Check if endpoint is allowed by default (whitelist approach)."""
        # Define patterns for endpoints that are allowed by default
        allowed_patterns = [
            'health.',  # Health check endpoints
            'auth.',    # Authentication endpoints (handled separately)
        ]
        
        return any(endpoint.startswith(pattern) for pattern in allowed_patterns)
    
    @staticmethod
    def add_endpoint_permission(endpoint: str, permissions: List[str]) -> None:
        """Dynamically add endpoint permission mapping."""
        RBACMiddleware.ENDPOINT_PERMISSIONS[endpoint] = permissions
    
    @staticmethod
    def remove_endpoint_permission(endpoint: str) -> None:
        """Remove endpoint permission mapping."""
        RBACMiddleware.ENDPOINT_PERMISSIONS.pop(endpoint, None)
    
    @staticmethod
    def get_endpoint_permissions(endpoint: str) -> Optional[List[str]]:
        """Get required permissions for endpoint."""
        return RBACMiddleware.ENDPOINT_PERMISSIONS.get(endpoint)
    
    @staticmethod
    def check_resource_access(user_id: str, resource_type: str, resource_id: str, 
                            action: str) -> bool:
        """Check if user can access specific resource."""
        from app.models.user import User
        
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user or not user.is_active:
            return False
        
        # Super admin bypass
        if user.is_superuser:
            return True
        
        # Check permission
        permission_name = f"{resource_type.lower()}:{action}"
        if user.has_permission(permission_name):
            return True
        
        # Check if user owns the resource (for user resources)
        if resource_type.lower() == 'user' and str(user.id) == str(resource_id):
            # Users can access their own resources for read operations
            if action in ['read', 'update']:
                return True
        
        return False
    
    @staticmethod
    def get_accessible_resources(user_id: str, resource_type: str, 
                               action: str) -> List[str]:
        """Get list of resource IDs that user can access."""
        from app.models.user import User
        
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        if not user or not user.is_active:
            return []
        
        # Super admin can access all resources
        if user.is_superuser:
            return ['*']  # Special marker for all resources
        
        accessible_resources = []
        
        # Check permission for all resources
        permission_name = f"{resource_type.lower()}:{action}"
        if user.has_permission(permission_name):
            accessible_resources.append('*')
        
        # Add user's own resources for user type
        if resource_type.lower() == 'user' and action in ['read', 'update']:
            accessible_resources.append(str(user.id))
        
        return accessible_resources