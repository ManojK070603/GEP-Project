from app.api.users import users_bp
from app.api.roles import roles_bp
from app.api.permissions import permissions_bp
from app.api.health import health_bp

__all__ = [
    'users_bp',
    'roles_bp',
    'permissions_bp',
    'health_bp'
]