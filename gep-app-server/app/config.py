from dotenv import load_dotenv

load_dotenv()  # 👈 MUST be before Config is imported

import os
import redis
from datetime import timedelta
from typing import Type


class Config:
    """Base configuration class."""

    SECRET_KEY = os.environ.get("SECRET_KEY") or "dev-secret-key"
    SQLALCHEMY_DATABASE_URI = (
        os.environ.get("DATABASE_URL") or "postgresql+psycopg2://postgres:admin@localhost:5432/gep_partner_db"
    )
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    SQLALCHEMY_ENGINE_OPTIONS = {
        "pool_pre_ping": True,
        "pool_recycle": 300,
    }

    # JWT Configuration
    JWT_SECRET_KEY = "super-secret-dev-key"
    JWT_ACCESS_TOKEN_EXPIRES = timedelta(hours=1)
    JWT_REFRESH_TOKEN_EXPIRES = timedelta(
        seconds=int(os.environ.get("JWT_REFRESH_TOKEN_EXPIRES", 2592000))
    )
    JWT_BLACKLIST_ENABLED = False
    JWT_BLACKLIST_TOKEN_CHECKS = []

    # JWT Cookie Configuration
    JWT_TOKEN_LOCATION = ["headers"]
    JWT_COOKIE_SECURE = False  # Set to True in production (HTTPS)
    JWT_COOKIE_SAMESITE = "None"
    JWT_ACCESS_COOKIE_PATH = "/"
    JWT_REFRESH_COOKIE_PATH = "/"
    JWT_COOKIE_CSRF_PROTECT = False
    JWT_COOKIE_HTTPONLY = True

    # Flask Session Cookie Settings (THIS IS THE FIX)
    SESSION_COOKIE_NAME = "gep_session"
    SESSION_COOKIE_SAMESITE = "None"  # Use "Lax" for local dev, "None" for production with HTTPS
    SESSION_COOKIE_SECURE = False  # True only on HTTPS
    SESSION_COOKIE_HTTPONLY = True

    # Redis Configuration (make optional)
    REDIS_URL = os.environ.get("REDIS_URL") or None

    # Session Configuration (make optional)
    SESSION_TYPE = "filesystem" if not os.environ.get("REDIS_URL") else "redis"
    SESSION_PERMANENT = False
    SESSION_USE_SIGNER = True
    SESSION_KEY_PREFIX = "gep_session:"
    if os.environ.get("REDIS_URL"):
        SESSION_REDIS = redis.from_url(os.environ.get("REDIS_URL"))

    # Security Configuration
    BCRYPT_LOG_ROUNDS = int(os.environ.get("BCRYPT_LOG_ROUNDS", 12))
    MAX_LOGIN_ATTEMPTS = int(os.environ.get("MAX_LOGIN_ATTEMPTS", 5))
    LOGIN_ATTEMPT_TIMEOUT = int(os.environ.get("LOGIN_ATTEMPT_TIMEOUT", 900))
    
    # Refresh Token Rotation Configuration
    REFRESH_TOKEN_MAX_USES = int(os.environ.get("REFRESH_TOKEN_MAX_USES", 10))
    REFRESH_TOKEN_REUSE_DETECTION = True

    # CORS Configuration
    CORS_ORIGINS = os.environ.get("CORS_ORIGINS", "http://localhost:3000,http://localhost:5173,leads.globalmindsindia.in").split(",")

    # Rate Limiting (make optional)
    RATELIMIT_STORAGE_URL = os.environ.get("REDIS_URL") or "memory://"
    RATE_LIMIT_PER_MINUTE = int(os.environ.get("RATE_LIMIT_PER_MINUTE", 60))
    RATE_LIMIT_PER_HOUR = int(os.environ.get("RATE_LIMIT_PER_HOUR", 1000))

    # Logging
    LOG_LEVEL = os.environ.get("LOG_LEVEL", "INFO")
    LOG_FILE = os.environ.get("LOG_FILE", "app.log")

    # IP Whitelist
    IP_WHITELIST = os.environ.get("IP_WHITELIST", "127.0.0.1,::1").split(",")

    # Zoho SMTP Configuration
    SMTP_HOST = os.getenv("SMTP_HOST")
    SMTP_PORT = int(os.getenv("SMTP_PORT", 587))
    SMTP_USER = os.getenv("SMTP_USER")
    SMTP_PASSWORD = os.getenv("SMTP_PASSWORD")
    SMTP_USE_TLS = os.getenv("SMTP_USE_TLS") == "True"


class DevelopmentConfig(Config):
    """Development configuration."""

    DEBUG = True
    TESTING = False


class ProductionConfig(Config):
    """Production configuration."""

    DEBUG = False
    TESTING = False
    JWT_COOKIE_SECURE = True
    CORS_ORIGINS = ["https://yourdomain.com"]


class TestingConfig(Config):
    """Testing configuration."""

    DEBUG = True
    TESTING = True
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    WTF_CSRF_ENABLED = False


config: dict[str, Type[Config]] = {
    "development": DevelopmentConfig,
    "production": ProductionConfig,
    "testing": TestingConfig,
    "default": DevelopmentConfig,
}
