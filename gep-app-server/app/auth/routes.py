from datetime import datetime
from flask import Blueprint, request, g, current_app, jsonify
from flask_jwt_extended import (
    jwt_required,
    get_jwt_identity,
    get_jwt,
    set_access_cookies,
    set_refresh_cookies,
    unset_jwt_cookies,
    get_current_user,
)
from marshmallow import ValidationError

from app.models.user import User
from app.models.invite import invite_table, TokenStatus
from app.extensions import db
from app.auth.schemas import (
    LoginSchema,
    RegisterSchema,
    RefreshTokenSchema,
    ChangePasswordSchema,
    ForgotPasswordSchema,
    ResetPasswordSchema,
)
from app.auth.response_schemas import AuthResponseSerializer
from app.auth.services import AuthService
from app.utils.response import (
    success_response,
    error_response,
    validation_error_response,
    unauthorized_response,
    rate_limit_response,
)
from app.utils.jwt import generate_tokens, get_token_jti, validate_and_rotate_refresh_token
from app.utils.refresh_token import RefreshTokenManager
from app.middlewares.auth import AuthMiddleware
from app.middlewares.whitelist import WhitelistMiddleware
from app.middlewares.rate_limit import RateLimitMiddleware
from app.extensions import limiter
from app.utils.performance import performance_monitor

auth_bp = Blueprint("auth", __name__)


@auth_bp.route("/validate-invite", methods=["GET"])
def validate_invite():
    """
    Validate invite token and email.
    Returns status: VALID, ALREADY_SET, ALREADY_USED, EXPIRED, INVALID
    """
    token = request.args.get('token')
    email = request.args.get('email')

    # Debug logging
    print(f"DEBUG: validate-invite called with token={token}, email={email}")

    if not token or not email:
        status = "INVALID"
        print("Returning response:", status)
        return jsonify({"status": status, "message": "Token and email are required"}), 200

    try:
        # Check invite table
        invite = invite_table.query.filter_by(token_hash=token, email=email).first()

        if not invite:
            status = "INVALID"
            print("Returning response:", status)
            return jsonify({"status": status, "message": "Invite not found"}), 200

        # Check for ALREADY_SET / ALREADY_USED
        if invite.token_status == TokenStatus.ACCEPTED:
            status = "ALREADY_USED"
            print("Returning response:", status)
            return jsonify({"status": status, "message": "Invite already used"}), 200

        # Check if user already exists and has password set
        user = User.query.filter_by(email=email).first()
        if user and user.password_hash:
            status = "ALREADY_SET"
            print("Returning response:", status)
            return jsonify({"status": status, "message": "Account already set up"}), 200

        # Check if expired
        if invite.token_status == TokenStatus.EXPIRED or invite.expires_at < datetime.utcnow():
            status = "EXPIRED"
            print("Returning response:", status)
            return jsonify({"status": status, "message": "Invite has expired"}), 200

        # If everything is fine, return VALID
        if invite.token_status == TokenStatus.PENDING:
            status = "VALID"
            print("Returning response:", status)
            return jsonify({"status": status, "message": "Invite is valid"}), 200

        status = "INVALID"
        print("Returning response:", status)
        return jsonify({"status": status, "message": "Invite is invalid"}), 200

    except Exception as e:
        status = "INVALID"
        print("DEBUG: Error in validate-invite:", str(e))
        print("Returning response:", status)
        return jsonify({"status": status, "message": str(e)}), 200


@auth_bp.route("/auth/login", methods=["POST"])
@limiter.limit("5 per minute")
@performance_monitor("login_endpoint")
def login():
    """User login endpoint."""
    try:
        # Validate request data
        schema = LoginSchema()
        data = schema.load(request.get_json() or {})

        ip_address = WhitelistMiddleware.get_client_ip()
        user_agent = request.headers.get("User-Agent", "")
        request_id = getattr(g, "request_id", None)

        # Check rate limiting
        if not AuthService.check_login_attempts(data["login"], ip_address):
            return rate_limit_response(
                "Too many login attempts. Please try again later."
            )

        # Authenticate user
        success, user, message = AuthService.authenticate_user(
            login=data["login"],
            password=data["password"],
            ip_address=ip_address,
            user_agent=user_agent,
            request_id=request_id,
        )

        # Record login attempt
        AuthService.record_login_attempt(data["login"], ip_address, success)

        if not success:
            return unauthorized_response(message)

        # Generate tokens
        tokens = AuthService.create_user_tokens(user)
        
        # Get token expiration time
        expires_in = current_app.config['JWT_ACCESS_TOKEN_EXPIRES'].total_seconds()
        
        # Use clean response serializer
        response_data = AuthResponseSerializer.serialize_login_response(
            user, tokens, int(expires_in)
        )

        resp, code = success_response(response_data, "Login successful")

        # Set cookies
        set_access_cookies(resp, tokens["access_token"])
        set_refresh_cookies(resp, tokens["refresh_token"])

        return resp, code

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Login failed", 500)


@auth_bp.route("/auth/register", methods=["POST"])
@limiter.limit("3 per 5 minutes")
def register():
    """User registration endpoint."""
    try:
        # Validate request data
        schema = RegisterSchema()
        data = schema.load(request.get_json() or {})

        ip_address = WhitelistMiddleware.get_client_ip()
        request_id = getattr(g, "request_id", None)

        # Register user
        success, user, message = AuthService.register_user(
            username=data["username"],
            email=data["email"],
            password=data["password"],
            first_name=data["first_name"],
            last_name=data["last_name"],
            ip_address=ip_address,
            request_id=request_id,
        )

        if not success:
            return error_response(message, 400)

        # Generate tokens for immediate login
        tokens = AuthService.create_user_tokens(user)
        
        # Get token expiration time
        expires_in = current_app.config['JWT_ACCESS_TOKEN_EXPIRES'].total_seconds()
        
        # Use clean response serializer
        response_data = AuthResponseSerializer.serialize_login_response(
            user, tokens, int(expires_in)
        )

        resp, code = success_response(response_data, "Registration successful", 200)
        set_access_cookies(resp, tokens["access_token"])
        set_refresh_cookies(resp, tokens["refresh_token"])

        return resp, code

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Registration failed", 500)


@auth_bp.route("/auth/logout", methods=["POST"])
def logout():
    """User logout endpoint."""
    resp, code = success_response(message="Logout successful")

    try:
        from flask_jwt_extended import verify_jwt_in_request

        verify_jwt_in_request(optional=True)

        user_id = get_jwt_identity()
        token_jti = get_jwt().get("jti") if get_jwt() else None

        if user_id and token_jti:
            ip_address = WhitelistMiddleware.get_client_ip()
            user_agent = request.headers.get("User-Agent", "")
            request_id = getattr(g, "request_id", None)

            AuthService.logout_user(
                user_id=user_id,
                token_jti=token_jti,
                ip_address=ip_address,
                user_agent=user_agent,
                request_id=request_id,
            )

    except Exception as e:
        # If token validation fails (expired/invalid), we just ignore and clear cookies
        pass

    unset_jwt_cookies(resp)
    return resp, code


@auth_bp.route("/auth/refresh", methods=["POST"])
@performance_monitor("refresh_token_endpoint")
def refresh():
    """Production-grade token refresh with rotation and reuse detection."""
    try:
        # Extract refresh token from cookies
        refresh_token = request.cookies.get('refresh_token_cookie')
        
        if not refresh_token:
            return unauthorized_response("Refresh token not found")
        
        # Validate refresh token and check for reuse
        is_valid, error_message, old_refresh_jti = validate_and_rotate_refresh_token(refresh_token)
        
        if not is_valid:
            # Log security event for token reuse detection
            if "reuse detected" in error_message.lower():
                from app.middlewares.logging import LoggingMiddleware
                LoggingMiddleware.log_security_event(
                    "refresh_token_reuse_detected",
                    {
                        "refresh_jti": old_refresh_jti,
                        "ip_address": WhitelistMiddleware.get_client_ip(),
                        "user_agent": request.headers.get("User-Agent", "")
                    },
                    severity="critical"
                )
            
            return unauthorized_response(error_message)
        
        # Decode token to get user identity
        from flask_jwt_extended import decode_token
        try:
            decoded = decode_token(refresh_token)
            user_id = decoded.get('sub')
        except Exception as e:
            current_app.logger.error(f"Failed to decode refresh token: {e}")
            return unauthorized_response("Invalid refresh token")
        
        if not user_id:
            return unauthorized_response("Invalid refresh token")
        
        # Get user to include in new token
        from app.models.user import User
        user = User.query.filter_by(id=user_id, deleted_at=None).first()
        
        if not user or not user.is_active:
            # Blacklist the old refresh token
            if old_refresh_jti:
                refresh_expires = current_app.config['JWT_REFRESH_TOKEN_EXPIRES'].total_seconds()
                RefreshTokenManager.blacklist_refresh_token(old_refresh_jti, int(refresh_expires))
            return unauthorized_response("Invalid user")
        
        # Generate new tokens (both access and refresh)
        new_tokens = AuthService.create_user_tokens(user)
        
        # Immediately blacklist the old refresh token
        if old_refresh_jti:
            refresh_expires = current_app.config['JWT_REFRESH_TOKEN_EXPIRES'].total_seconds()
            RefreshTokenManager.blacklist_refresh_token(old_refresh_jti, int(refresh_expires))
        
        # Log successful token refresh
        from app.models.audit_log import AuditLog
        AuditLog.log_user_action(
            user_id=str(user.id),
            action="TOKEN_REFRESHED",
            resource_type="AUTH",
            resource_id=str(user.id),
            ip_address=WhitelistMiddleware.get_client_ip(),
            status="SUCCESS",
            details={
                "old_refresh_jti": old_refresh_jti,
                "usage_count": RefreshTokenManager.get_refresh_token_usage_count(old_refresh_jti)
            },
            request_id=getattr(g, "request_id", None),
        )
        from app.extensions import db
        db.session.commit()
        
        # Get token expiration time
        expires_in = current_app.config['JWT_ACCESS_TOKEN_EXPIRES'].total_seconds()
        
        # Use clean response serializer - ONLY tokens, no user data
        response_data = AuthResponseSerializer.serialize_refresh_response(
            new_tokens, int(expires_in)
        )
        
        resp, code = success_response(response_data, "Token refreshed successfully")
        
        # Set new cookies with both tokens
        set_access_cookies(resp, new_tokens["access_token"])
        set_refresh_cookies(resp, new_tokens["refresh_token"])
        
        return resp, code
        
    except Exception as e:
        current_app.logger.error(f"Token refresh failed: {e}")
        return error_response("Token refresh failed", 500)


@auth_bp.route("/auth/profile", methods=["GET"])
@jwt_required()
def profile():
    user_id = get_jwt_identity()

    user = User.query.get(user_id)

    if not user:
        return jsonify({
            "message": "User not found in database",
            "success": False
        }), 401

    return jsonify({
        "id": str(user.id),
        "email": user.email,
        "username": user.username
    })


@auth_bp.route("/auth/change-password", methods=["POST"])
@jwt_required()
def change_password():
    """Change user password."""
    try:
        # Validate request data
        schema = ChangePasswordSchema()
        data = schema.load(request.get_json() or {})

        user_id = get_jwt_identity()
        ip_address = WhitelistMiddleware.get_client_ip()
        request_id = getattr(g, "request_id", None)

        success, message = AuthService.change_password(
            user_id=user_id,
            current_password=data["current_password"],
            new_password=data["new_password"],
            ip_address=ip_address,
            request_id=request_id,
        )

        if success:
            return success_response(message=message)
        else:
            return error_response(message, 400)

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Password change failed", 500)


@auth_bp.route("/auth/verify-token", methods=["POST"])
@jwt_required()
def verify_token():
    """Verify JWT token validity."""
    try:
        user = AuthMiddleware.get_current_user()
        if not user:
            return unauthorized_response("Invalid token")

        claims = get_jwt()

        response_data = {
            "valid": True,
            "user": user.to_dict(),
            "token_info": {
                "jti": claims.get("jti"),
                "exp": claims.get("exp"),
                "iat": claims.get("iat"),
                "type": claims.get("type"),
            },
        }

        return success_response(response_data, "Token is valid")

    except Exception as e:
        return unauthorized_response("Invalid token")


@auth_bp.route("/auth/forgot-password", methods=["POST"])
@limiter.limit("3 per hour")
def forgot_password():
    """Forgot password endpoint (placeholder for email-based reset)."""
    try:
        schema = ForgotPasswordSchema()
        data = schema.load(request.get_json() or {})

        # In production, this would:
        # 1. Generate a secure reset token
        # 2. Store it in database with expiration
        # 3. Send email with reset link
        # 4. Return success regardless of email existence (security)

        return success_response(
            message="If the email exists, a password reset link has been sent"
        )

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Password reset request failed", 500)


@auth_bp.route("/auth/reset-password", methods=["POST"])
def reset_password():
    """Reset password with token (placeholder)."""
    try:
        schema = ResetPasswordSchema()
        data = schema.load(request.get_json() or {})

        # In production, this would:
        # 1. Validate the reset token
        # 2. Check token expiration
        # 3. Update user password
        # 4. Invalidate the token
        # 5. Log the password reset

        return success_response(message="Password reset successful")

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response("Password reset failed", 500)
