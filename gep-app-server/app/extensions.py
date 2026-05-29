from flask_sqlalchemy import SQLAlchemy
from flask_migrate import Migrate
from flask_jwt_extended import JWTManager
from flask_cors import CORS
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address
from flask_session import Session
import redis


db = SQLAlchemy()
migrate = Migrate()
jwt = JWTManager()
cors = CORS()
session = Session()

# DO NOT create limiter here
limiter = None

# Global Redis client
redis_client = None


def init_extensions(app):
    global redis_client, limiter

    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)
    cors.init_app(app, origins=app.config["CORS_ORIGINS"], supports_credentials=True)
    session.init_app(app)

    # ---------------- Redis ----------------
    redis_url = app.config.get("REDIS_URL")

    if redis_url:
        try:
            redis_client = redis.from_url(redis_url, decode_responses=True)
            redis_client.ping()
            app.logger.info("Redis connected successfully")
        except Exception as e:
            app.logger.warning(f"Redis connection failed: {e}")
            redis_client = None

    # ---------------- Limiter (CREATE HERE) ----------------
    is_dev = app.config.get("FLASK_ENV") == "development"

    limiter = Limiter(
        key_func=get_remote_address,
        default_limits=["200 per day", "50 per hour"] if not is_dev else [],
        storage_uri=redis_url if redis_url else "memory://",
        enabled=not is_dev,  # disables limiter completely in dev
    )

    limiter.init_app(app)

    # Do not rate limit CORS preflight
    from flask import request
    limiter.request_filter(lambda: request.method == "OPTIONS")