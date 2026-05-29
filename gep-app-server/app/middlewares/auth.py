from functools import wraps
from flask import g
from flask_jwt_extended import jwt_required, get_jwt_identity
from typing import Optional

from app.models.user import User
from app.utils.response import unauthorized_response


class AuthMiddleware:
    """Authentication middleware for JWT token validation."""

    @staticmethod
    def get_current_user() -> Optional[User]:
        if hasattr(g, 'current_user'):
            return g.current_user
        return None

    @staticmethod
    def set_current_user(user: User) -> None:
        g.current_user = user

    @staticmethod
    def authenticate_request():
        try:
            user_id = get_jwt_identity()
            print("DEBUG user_id:", user_id)

            if not user_id:
                print("DEBUG: No user_id in token")
                return None

            # 🔥 IMPORTANT: remove deleted_at filter for now
            user = User.query.filter_by(id=user_id).first()

            print("DEBUG user object:", user)

            if user:
                print("DEBUG is_active:", user.is_active)
                print("DEBUG deleted_at:", user.deleted_at)
                print("DEBUG is_locked:", user.is_account_locked())

            # 🔥 TEMPORARY: Force return user for debugging
            AuthMiddleware.set_current_user(user)
            return user

        except Exception as e:
            print("DEBUG ERROR:", str(e))
            return None

    @staticmethod
    def check_onboarding_required(user: User) -> bool:
        from app.models.user import OnboardingStatus
        return user.onboarding_status != OnboardingStatus.APPROVED


def auth_required(f):
    @wraps(f)
    @jwt_required()
    def decorated_function(*args, **kwargs):
        user = AuthMiddleware.authenticate_request()
        if not user:
            return unauthorized_response("Invalid token or user not found")
        return f(*args, **kwargs)
    return decorated_function


def optional_auth(f):
    @wraps(f)
    @jwt_required(optional=True)
    def decorated_function(*args, **kwargs):
        user_id = get_jwt_identity()
        if user_id:
            AuthMiddleware.authenticate_request()
        return f(*args, **kwargs)
    return decorated_function