from dotenv import load_dotenv
import os

load_dotenv()
import logging
import uuid
from flask import Flask, g, jsonify

from app.config import config
from app.extensions import init_extensions, jwt, redis_client
from app.middlewares.logging import LoggingMiddleware
from app.middlewares.whitelist import WhitelistMiddleware
from flask_cors import CORS


def create_app(config_name: str = None) -> Flask:
    """Create and configure Flask application."""

    if config_name is None:
        config_name = os.environ.get('FLASK_ENV', 'default')

    app = Flask(__name__)
    app.config.from_object(config[config_name])

    # 🔥 FORCE HEADER-ONLY JWT (for Postman testing)
    app.config["JWT_TOKEN_LOCATION"] = ["headers"]

    # Initialize extensions
    init_extensions(app)

    # Configure logging
    configure_logging(app)

    # Register middlewares
    register_middlewares(app)

    # Register JWT callbacks
    register_jwt_callbacks(app)

    # Register blueprints
    register_blueprints(app)

    # Register error handlers
    register_error_handlers(app)

    return app


def configure_logging(app: Flask) -> None:
    logging.basicConfig(
        level=getattr(logging, app.config['LOG_LEVEL']),
        format='%(asctime)s %(levelname)s %(name)s %(message)s',
        handlers=[
            logging.FileHandler(app.config['LOG_FILE']),
            logging.StreamHandler()
        ]
    )


def register_middlewares(app: Flask) -> None:

    @app.before_request
    def before_request():
        g.request_id = str(uuid.uuid4())

        # Only whitelist + logging in dev
        WhitelistMiddleware.process_request()
        LoggingMiddleware.log_request()

    @app.after_request
    def after_request(response):
        LoggingMiddleware.log_response(response)
        return response


def register_jwt_callbacks(app: Flask) -> None:

    @jwt.token_in_blocklist_loader
    def check_if_token_revoked(jwt_header, jwt_payload):
        # 🔥 Skip Redis blacklist if Redis not configured
        if not redis_client:
            return False

        jti = jwt_payload['jti']
        token_in_redis = redis_client.get(f"blacklist:{jti}")
        return token_in_redis is not None

    @jwt.expired_token_loader
    def expired_token_callback(jwt_header, jwt_payload):
        from app.utils.response import error_response
        return error_response('Token has expired', 401)

    @jwt.invalid_token_loader
    def invalid_token_callback(error):
        from app.utils.response import error_response
        return error_response('Invalid token', 401)

    @jwt.unauthorized_loader
    def missing_token_callback(error):
        from app.utils.response import error_response
        return error_response('Authorization token is required', 401)

# 🔥 DIRECT ROUTE BYPASS (Fix 404 reinvite-user)
from flask import request, current_app
from app.models import User
from app.extensions import db
from app.utils.email import send_email
import secrets
from app.models.invite import invite_table, TokenStatus
from datetime import datetime
from app.models.role import Role # Import Role model to get default role if needed

def reinvite_user_direct():
    try:
        data = request.get_json()
        user_id = data.get("user_id")
        
        user = User.query.get(user_id)
        print(f"DEBUG: In reinvite_user_direct, user found: {user is not None} for user_id: {user_id}")
        
        if not user:
            return {"success": False, "message": "User not found"}, 404
        
        # Delete old pending invites for this user
        invite_table.query.filter_by(email=user.email, token_status=TokenStatus.PENDING).delete()
        db.session.commit()

        # Generate token 
        token = secrets.token_hex(16) 
        
        # Determine role for the invite without relying on user.roles
        role = Role.query.filter_by(name="GEP_USER").first()
        if role is None:
            role = Role.query.filter_by(is_system_role=True).first()
        if role is None:
            role = Role.query.first()
        if role is None:
            return {"success": False, "message": "No role available for invite"}, 500
        role_id = role.id

        # Create and save new invite
        expires_at = datetime.utcnow() + current_app.config['JWT_ACCESS_TOKEN_EXPIRES'] # Use JWT expiry for invite expiry
        new_invite = invite_table(
            email=user.email,
            invited_by=user.id, # Assuming the user reinviting is the user themselves for now, or needs to be passed
            token_hash=token,
            token_status=TokenStatus.PENDING,
            expires_at=expires_at,
            role_id=role_id
        )
        db.session.add(new_invite)
        db.session.commit()
        
        # Deep link (IMPORTANT) 
        invite_link = f"gepapp://accept-invite?token={token}&email={user.email}" 
        print(f"DEBUG: Generated reinvite link for {user.email}: {invite_link}")
        
        html_body = f""" 
        <html> 
        <body style="font-family: Arial; background:#f4f4f4; padding:20px;"> 
          <div style="background:#fff; padding:20px; border-radius:10px;"><h2 style="color:#2c3e50;">GEP Lead Portal Access</h2> 
        
        <p>Dear {user.first_name or "User"},</p> 
        
        <p>You have been invited to access the <b>GEP Lead Portal</b>.</p> 
        
        <p><b>Username:</b> {user.email}</p> 
        
        <br/> 
        
        <a href="{invite_link}" 
           style="background:#1e88e5;color:white;padding:12px 20px; 
           text-decoration:none;border-radius:6px;display:inline-block;"> 
           Set Password & Access Portal 
        </a> 
        
        <br/><br/> 
        
        <p>If button doesn't work, use this link:</p> 
        
        <p><a href="{invite_link}">{invite_link}</a></p> 
        
        <br/> 
        
        <p style="color:#777;font-size:12px;"> 
          This link will expire after some time. 
        </p> 
        
        <p>Best regards,<br/>Global Minds India</p> 
        
          </div> 
        </body> 
        </html> 
        """
        
        # Send email 
        send_email( 
            to=user.email, 
            subject="You're Invited to GEP", 
            body=html_body 
        ) 
        
        return { 
            "success": True, 
            "message": "Reinvite email sent successfully",
            "token": token,
            "email": user.email
        }
    except Exception as e:
        current_app.logger.error(f"Error in reinvite_user_direct: {str(e)}")
        return {"success": False, "message": str(e)}, 500


def register_blueprints(app: Flask) -> None:
    print("DEBUG: Attempting to add URL rule for /api/reinvite-user")
    app.add_url_rule("/api/reinvite-user", "reinvite_user_direct", reinvite_user_direct, methods=["POST"])
    print("DEBUG: Successfully added URL rule for /api/reinvite-user")

    from app.auth.routes import auth_bp
    from app.api.users import users_bp
    from app.api.roles import roles_bp
    from app.api.permissions import permissions_bp
    from app.api.health import health_bp
    from app.api.simple import simple_bp
    from app.leads.routes import leads_bp
    from app.user_management.routes import user_bp
    from app.invites.routes import invites_bp
    from app.meetings.routes import meetings_bp
    from app.reports.routes import reports_bp
    from app.performance.routes import performance_bp
    from app.partnerships.routes import partnerships_bp
    from app.announcements.routes import announcements_bp
    from app.payout.routes import payout_bp
    from app.payout.admin_routes import payout_admin_bp

    app.register_blueprint(auth_bp, url_prefix='/api')
    app.register_blueprint(users_bp, url_prefix='/api/users')
    app.register_blueprint(roles_bp, url_prefix='/api/roles')
    app.register_blueprint(permissions_bp, url_prefix='/api/permissions')
    app.register_blueprint(health_bp, url_prefix='/api')
    app.register_blueprint(simple_bp, url_prefix='/api')
    app.register_blueprint(leads_bp, url_prefix='/api')
    app.register_blueprint(user_bp, url_prefix='/api')
    app.register_blueprint(invites_bp, url_prefix='/api')
    app.register_blueprint(meetings_bp, url_prefix='/api')
    app.register_blueprint(reports_bp, url_prefix='/api')
    app.register_blueprint(performance_bp, url_prefix='/api')
    app.register_blueprint(partnerships_bp, url_prefix='/api')
    app.register_blueprint(announcements_bp, url_prefix='/api')
    app.register_blueprint(payout_bp, url_prefix='/api')
    app.register_blueprint(payout_admin_bp, url_prefix='/api/admin/payouts')


    @app.route("/debug/url_map")
    def debug_url_map():
        output = []
        for rule in app.url_map.iter_rules():
            methods = ','.join(rule.methods)
            output.append({
                "endpoint": rule.endpoint,
                "methods": methods,
                "rule": str(rule)
            })
        return jsonify(output)


def register_error_handlers(app: Flask) -> None:
    from app.utils.response import error_response

    @app.errorhandler(400)
    def bad_request(error):
        return error_response('Bad request', 400)

    @app.errorhandler(401)
    def unauthorized(error):
        return error_response('Unauthorized', 401)

    @app.errorhandler(403)
    def forbidden(error):
        return error_response('Forbidden', 403)

    @app.errorhandler(404)
    def not_found(error):
        return error_response('Resource not found', 404)

    @app.errorhandler(429)
    def rate_limit_exceeded(error):
        return error_response('Rate limit exceeded', 429)

    @app.errorhandler(500)
    def internal_error(error):
        app.logger.error(f'Server Error: {error}')
        return error_response('Internal server error', 500)
