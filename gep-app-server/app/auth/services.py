from datetime import datetime, timedelta
from typing import Optional, Dict, Any, Tuple
from flask import current_app
from sqlalchemy import or_

from app.extensions import db, redis_client
from app.models.user import User
from app.models.audit_log import AuditLog
from app.utils.jwt import generate_tokens, blacklist_token, get_token_jti
from app.middlewares.whitelist import WhitelistMiddleware
from app.middlewares.logging import LoggingMiddleware
from app.utils.performance import performance_monitor, db_query_monitor


class AuthService:
    """Authentication service with security features."""

    @staticmethod
    @performance_monitor("user_authentication")
    def authenticate_user(
        login: str,
        password: str,
        ip_address: str,
        user_agent: str,
        request_id: str = None,
    ) -> Tuple[bool, Optional[User], str]:
        """
        Authenticate user with brute force protection.

        Returns:
            (success, user, message)
        """
        # Find user by username or email
        user = AuthService._find_user_by_login(login)

        if not user:
            # Log failed attempt
            AuthService._log_failed_attempt(
                login, ip_address, user_agent, "User not found", request_id
            )
            return False, None, "Invalid credentials"

        # Check if account is locked
        if user.is_account_locked():
            AuthService._log_failed_attempt(
                login, ip_address, user_agent, "Account locked", request_id, user.id
            )
            return False, None, "Account is locked due to too many failed attempts"

        # Check if user is active
        if not user.is_active:
            AuthService._log_failed_attempt(
                login, ip_address, user_agent, "Account inactive", request_id, user.id
            )
            return False, None, "Account is inactive"

        # Verify password
        if not user.check_password(password):
            AuthService._handle_failed_password(
                user, login, ip_address, user_agent, request_id
            )
            return False, None, "Invalid credentials"

        # Successful authentication
        AuthService._handle_successful_login(
            user, login, ip_address, user_agent, request_id
        )

        return True, user, "Authentication successful"

    @staticmethod
    @db_query_monitor("find_user_by_login")
    def _find_user_by_login(login: str) -> Optional[User]:
        """Optimized user lookup."""
        return User.query.filter(
            or_(User.username == login, User.email == login), User.deleted_at.is_(None)
        ).first()

    @staticmethod
    def _log_failed_attempt(
        login: str,
        ip_address: str,
        user_agent: str,
        error_message: str,
        request_id: str = None,
        user_id: str = None,
    ):
        """Log failed login attempt."""
        AuditLog.log_login_attempt(
            username=login,
            ip_address=ip_address,
            user_agent=user_agent,
            status="FAILURE",
            user_id=user_id,
            error_message=error_message,
            request_id=request_id,
        )
        db.session.commit()

    @staticmethod
    def _handle_failed_password(
        user: User, login: str, ip_address: str, user_agent: str, request_id: str = None
    ):
        """Handle failed password attempt."""
        # In development mode, don't lock accounts after failed attempts
        is_development = current_app.config.get("DEBUG", False)

        if not is_development:
            # Only lock accounts in production
            # Increment failed attempts
            user.failed_login_attempts += 1

            # Lock account if too many failed attempts
            max_attempts = current_app.config.get("MAX_LOGIN_ATTEMPTS", 5)
            if user.failed_login_attempts >= max_attempts:
                timeout = current_app.config.get(
                    "LOGIN_ATTEMPT_TIMEOUT", 900
                )  # 15 minutes
                user.locked_until = datetime.utcnow() + timedelta(seconds=timeout)

                LoggingMiddleware.log_security_event(
                    "account_locked",
                    {
                        "user_id": str(user.id),
                        "username": user.username,
                        "failed_attempts": user.failed_login_attempts,
                        "locked_until": user.locked_until.isoformat(),
                    },
                    severity="warning",
                )

        db.session.commit()

        AuditLog.log_login_attempt(
            username=login,
            ip_address=ip_address,
            user_agent=user_agent,
            status="FAILURE",
            user_id=user.id,
            error_message="Invalid password",
            request_id=request_id,
        )
        db.session.commit()

    @staticmethod
    def _handle_successful_login(
        user: User, login: str, ip_address: str, user_agent: str, request_id: str = None
    ):
        """Handle successful login."""
        user.failed_login_attempts = 0
        user.locked_until = None
        user.last_login = datetime.utcnow()
        db.session.commit()

        AuditLog.log_login_attempt(
            username=login,
            ip_address=ip_address,
            user_agent=user_agent,
            status="SUCCESS",
            user_id=user.id,
            request_id=request_id,
        )
        db.session.commit()

    @staticmethod
    @performance_monitor("create_user_tokens")
    def create_user_tokens(user: User) -> Dict[str, str]:
        """Create JWT tokens for user."""
        additional_claims = {
            "username": user.username,
            "is_superuser": user.is_superuser,
            "roles": [role.name for role in user.get_roles()],
            "onboarding_status": user.onboarding_status.value if hasattr(user.onboarding_status, 'value') else str(user.onboarding_status),
            "kyc_status": user.kyc_status.value if hasattr(user.kyc_status, 'value') else str(user.kyc_status),
        }

        return generate_tokens(str(user.id), additional_claims)

    @staticmethod
    def register_user(
        username: str,
        email: str,
        password: str,
        first_name: str,
        last_name: str,
        ip_address: str,
        request_id: str = None,
    ) -> Tuple[bool, Optional[User], str]:
        """
        Register new user with validation.

        Returns:
            (success, user, message)
        """
        try:
            # Check if username already exists
            existing_user = User.query.filter_by(
                username=username, deleted_at=None
            ).first()
            if existing_user:
                return False, None, "Username already exists"

            # Check if email already exists
            existing_email = User.query.filter_by(email=email, deleted_at=None).first()
            if existing_email:
                return False, None, "Email already exists"

            # Create new user
            user = User(
                username=username,
                email=email,
                password=password,
                first_name=first_name,
                last_name=last_name,
                is_active=True,
                is_verified=False,  # Require email verification in production
            )

            db.session.add(user)
            db.session.commit()

            # Assign default user role
            from app.rbac.services import RBACService
            from app.models.role import Role

            default_role = Role.query.filter_by(name="user", deleted_at=None).first()
            if default_role:
                RBACService.assign_role_to_user(str(user.id), str(default_role.id))

            # Log audit event
            AuditLog.log_user_action(
                user_id=str(user.id),
                action="USER_REGISTERED",
                resource_type="USER",
                resource_id=str(user.id),
                ip_address=ip_address,
                status="SUCCESS",
                request_id=request_id,
            )
            db.session.commit()

            return True, user, "User registered successfully"

        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"User registration failed: {e}")
            return False, None, "Registration failed"

    @staticmethod
    def logout_user(
        user_id: str,
        token_jti: str,
        ip_address: str,
        user_agent: str,
        request_id: str = None,
    ) -> bool:
        """Logout user and blacklist token."""
        try:
            # Blacklist current token
            blacklist_token(token_jti)

            # Log logout
            AuditLog.log_logout(
                user_id=user_id,
                ip_address=ip_address,
                user_agent=user_agent,
                request_id=request_id,
            )
            db.session.commit()

            return True

        except Exception as e:
            current_app.logger.error(f"Logout failed: {e}")
            return False

    @staticmethod
    def change_password(
        user_id: str,
        current_password: str,
        new_password: str,
        ip_address: str,
        request_id: str = None,
    ) -> Tuple[bool, str]:
        """Change user password with validation."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"

            # Verify current password
            if not user.check_password(current_password):
                AuditLog.log_user_action(
                    user_id=user_id,
                    action="PASSWORD_CHANGE_FAILED",
                    resource_type="USER",
                    resource_id=user_id,
                    ip_address=ip_address,
                    status="FAILURE",
                    details={"reason": "Invalid current password"},
                    request_id=request_id,
                )
                db.session.commit()
                return False, "Current password is incorrect"

            # Set new password
            user.set_password(new_password)
            db.session.commit()

            # Log successful password change
            AuditLog.log_user_action(
                user_id=user_id,
                action="PASSWORD_CHANGED",
                resource_type="USER",
                resource_id=user_id,
                ip_address=ip_address,
                status="SUCCESS",
                request_id=request_id,
            )
            db.session.commit()

            LoggingMiddleware.log_security_event(
                "password_changed", {"user_id": user_id}, severity="info"
            )

            return True, "Password changed successfully"

        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Password change failed: {e}")
            return False, "Password change failed"

    @staticmethod
    def check_login_attempts(identifier: str, ip_address: str) -> bool:
        """Check if login attempts from IP or user are within limits."""
        try:
            if not redis_client:
                return True  # Skip rate limiting if Redis unavailable

            # Check IP-based rate limiting
            ip_key = f"login_attempts:ip:{ip_address}"
            ip_attempts = redis_client.get(ip_key)

            if ip_attempts and int(ip_attempts) >= 10:  # 10 attempts per IP per hour
                return False

            # Check user-based rate limiting
            user_key = f"login_attempts:user:{identifier}"
            user_attempts = redis_client.get(user_key)

            if (
                user_attempts and int(user_attempts) >= 5
            ):  # 5 attempts per user per hour
                return False

            return True

        except Exception:
            # Fail open if Redis is unavailable
            return True

    @staticmethod
    def record_login_attempt(identifier: str, ip_address: str, success: bool) -> None:
        """Record login attempt for rate limiting."""
        try:
            if not redis_client:
                return  # Skip if Redis unavailable

            if not success:
                # Increment IP attempts
                ip_key = f"login_attempts:ip:{ip_address}"
                redis_client.incr(ip_key)
                redis_client.expire(ip_key, 3600)  # 1 hour

                # Increment user attempts
                user_key = f"login_attempts:user:{identifier}"
                redis_client.incr(user_key)
                redis_client.expire(user_key, 3600)  # 1 hour
            else:
                # Clear attempts on successful login
                ip_key = f"login_attempts:ip:{ip_address}"
                user_key = f"login_attempts:user:{identifier}"
                redis_client.delete(ip_key, user_key)

        except Exception as e:
            current_app.logger.error(f"Failed to record login attempt: {e}")

    @staticmethod
    def unlock_user_account(
        user_id: str, unlocked_by: str, ip_address: str
    ) -> Tuple[bool, str]:
        """Manually unlock user account."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"

            user.failed_login_attempts = 0
            user.locked_until = None
            db.session.commit()

            # Log unlock event
            AuditLog.log_user_action(
                user_id=unlocked_by,
                action="ACCOUNT_UNLOCKED",
                resource_type="USER",
                resource_id=user_id,
                ip_address=ip_address,
                status="SUCCESS",
                details={"target_user": user.username},
            )
            db.session.commit()

            return True, "Account unlocked successfully"

        except Exception as e:
            db.session.rollback()
            current_app.logger.error(f"Account unlock failed: {e}")
            return False, "Account unlock failed"
