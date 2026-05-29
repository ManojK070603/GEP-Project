from functools import wraps
from flask import current_app
from flask_jwt_extended import get_jwt_identity
from typing import Union, List, Callable

from app.middlewares.auth import AuthMiddleware, auth_required
from app.utils.response import forbidden_response
from app.models.audit_log import AuditLog
from app.middlewares.logging import LoggingMiddleware
from app.middlewares.whitelist import WhitelistMiddleware


def require_permission(permission: Union[str, List[str]], require_all: bool = False):
    """
    Decorator to require specific permission(s).
    
    Args:
        permission: Single permission string or list of permissions
        require_all: If True, user must have ALL permissions. If False, user needs ANY permission.
    """
    def decorator(f: Callable):
        @wraps(f)
        @auth_required
        def decorated_function(*args, **kwargs):
            user = AuthMiddleware.get_current_user()
            if not user:
                return forbidden_response("Authentication required")
            
            # Super admin bypass
            if user.is_superuser:
                return f(*args, **kwargs)
            
            permissions = [permission] if isinstance(permission, str) else permission
            
            if require_all:
                # User must have ALL permissions
                missing_permissions = [p for p in permissions if not user.has_permission(p)]
                if missing_permissions:
                    LoggingMiddleware.log_security_event(
                        'permission_denied',
                        {
                            'required_permissions': permissions,
                            'missing_permissions': missing_permissions,
                            'user_permissions': [p.name for p in user.get_permissions()]
                        }
                    )
                    
                    # Log audit event
                    AuditLog.log_access_denied(
                        user_id=str(user.id),
                        resource_type='ENDPOINT',
                        resource_id=f.__name__,
                        required_permission=', '.join(permissions),
                        ip_address=WhitelistMiddleware.get_client_ip()
                    )
                    
                    return forbidden_response(f"Missing required permissions: {', '.join(missing_permissions)}")
            else:
                # User needs ANY of the permissions
                if not any(user.has_permission(p) for p in permissions):
                    LoggingMiddleware.log_security_event(
                        'permission_denied',
                        {
                            'required_permissions': permissions,
                            'user_permissions': [p.name for p in user.get_permissions()]
                        }
                    )
                    
                    # Log audit event
                    AuditLog.log_access_denied(
                        user_id=str(user.id),
                        resource_type='ENDPOINT',
                        resource_id=f.__name__,
                        required_permission=' OR '.join(permissions),
                        ip_address=WhitelistMiddleware.get_client_ip()
                    )
                    
                    return forbidden_response(f"Missing required permissions: {' OR '.join(permissions)}")
            
            return f(*args, **kwargs)
        return decorated_function
    return decorator


def require_role(role: Union[str, List[str]], require_all: bool = False):
    """
    Decorator to require specific role(s).
    
    Args:
        role: Single role string or list of roles
        require_all: If True, user must have ALL roles. If False, user needs ANY role.
    """
    def decorator(f: Callable):
        @wraps(f)
        @auth_required
        def decorated_function(*args, **kwargs):
            user = AuthMiddleware.get_current_user()
            if not user:
                return forbidden_response("Authentication required")
            
            # Super admin bypass
            if user.is_superuser:
                return f(*args, **kwargs)
            
            roles = [role] if isinstance(role, str) else role
            
            if require_all:
                # User must have ALL roles
                missing_roles = [r for r in roles if not user.has_role(r)]
                if missing_roles:
                    LoggingMiddleware.log_security_event(
                        'role_denied',
                        {
                            'required_roles': roles,
                            'missing_roles': missing_roles,
                            'user_roles': [r.name for r in user.get_roles()]
                        }
                    )
                    
                    return forbidden_response(f"Missing required roles: {', '.join(missing_roles)}")
            else:
                # User needs ANY of the roles
                if not any(user.has_role(r) for r in roles):
                    LoggingMiddleware.log_security_event(
                        'role_denied',
                        {
                            'required_roles': roles,
                            'user_roles': [r.name for r in user.get_roles()]
                        }
                    )
                    
                    return forbidden_response(f"Missing required roles: {' OR '.join(roles)}")
            
            return f(*args, **kwargs)
        return decorated_function
    return decorator


def require_superuser(f: Callable):
    """Decorator to require superuser access."""
    @wraps(f)
    @auth_required
    def decorated_function(*args, **kwargs):
        user = AuthMiddleware.get_current_user()
        if not user:
            return forbidden_response("Authentication required")
        
        if not user.is_superuser:
            LoggingMiddleware.log_security_event(
                'superuser_required',
                {'user_is_superuser': False}
            )
            return forbidden_response("Superuser access required")
        
        return f(*args, **kwargs)
    return decorated_function


def require_self_or_permission(permission: str, user_id_param: str = 'user_id'):
    """
    Decorator to allow access if user is accessing their own resource OR has permission.
    
    Args:
        permission: Permission required if not accessing own resource
        user_id_param: Parameter name that contains the user ID being accessed
    """
    def decorator(f: Callable):
        @wraps(f)
        @auth_required
        def decorated_function(*args, **kwargs):
            user = AuthMiddleware.get_current_user()
            if not user:
                return forbidden_response("Authentication required")
            
            # Super admin bypass
            if user.is_superuser:
                return f(*args, **kwargs)
            
            # Check if user is accessing their own resource
            target_user_id = kwargs.get(user_id_param) or args[0] if args else None
            if target_user_id and str(user.id) == str(target_user_id):
                return f(*args, **kwargs)
            
            # Check if user has required permission
            if user.has_permission(permission):
                return f(*args, **kwargs)
            
            LoggingMiddleware.log_security_event(
                'self_or_permission_denied',
                {
                    'required_permission': permission,
                    'target_user_id': str(target_user_id),
                    'current_user_id': str(user.id)
                }
            )
            
            return forbidden_response("Access denied: insufficient permissions")
        return decorated_function
    return decorator


def require_active_user(f: Callable):
    """Decorator to require user to be active and verified."""
    @wraps(f)
    @auth_required
    def decorated_function(*args, **kwargs):
        user = AuthMiddleware.get_current_user()
        if not user:
            return forbidden_response("Authentication required")
        
        if not user.is_active:
            return forbidden_response("Account is inactive")
        
        if user.is_account_locked():
            return forbidden_response("Account is locked")
        
        return f(*args, **kwargs)
    return decorated_function