from datetime import datetime, timedelta
from typing import Dict, Any, Optional, Tuple
from flask import current_app
from flask_jwt_extended import create_access_token, create_refresh_token, get_jwt, decode_token
import uuid

from app.extensions import redis_client
from app.utils.refresh_token import RefreshTokenManager


def generate_tokens(user_id: str, additional_claims: Dict[str, Any] = None) -> Dict[str, str]:
    """Generate access and refresh tokens for user."""
    claims = additional_claims or {}
    claims['user_id'] = str(user_id)
    
    access_token = create_access_token(
        identity=str(user_id),
        additional_claims=claims
    )
    
    refresh_token = create_refresh_token(
        identity=str(user_id),
        additional_claims=claims
    )
    
    return {
        'access_token': access_token,
        'refresh_token': refresh_token
    }


def blacklist_token(jti: str, expires_in: Optional[int] = None) -> None:
    """Add token to blacklist."""
    if not redis_client:
        return
        
    if expires_in is None:
        expires_in = current_app.config['JWT_ACCESS_TOKEN_EXPIRES'].total_seconds()
    
    redis_client.setex(f"blacklist:{jti}", int(expires_in), "true")


def is_token_blacklisted(jti: str) -> bool:
    """Check if token is blacklisted."""
    if not redis_client:
        return False
        
    return redis_client.get(f"blacklist:{jti}") is not None


def blacklist_user_tokens(user_id: str) -> None:
    """Blacklist all tokens for a user (used for logout all devices)."""
    # This would require storing active tokens per user
    # For now, we'll use a simpler approach with token versioning
    redis_client.setex(f"user_token_version:{user_id}", 86400, str(uuid.uuid4()))


def get_user_token_version(user_id: str) -> Optional[str]:
    """Get current token version for user."""
    version = redis_client.get(f"user_token_version:{user_id}")
    return version.decode('utf-8') if version else None


def validate_token_version(user_id: str, token_version: str) -> bool:
    """Validate if token version is current."""
    current_version = get_user_token_version(user_id)
    if current_version is None:
        return True  # No version set, token is valid
    return current_version == token_version


def extract_token_claims() -> Dict[str, Any]:
    """Extract claims from current JWT token."""
    return get_jwt()


def get_token_jti() -> str:
    """Get JTI from current token."""
    claims = get_jwt()
    return claims.get('jti', '')


def get_token_user_id() -> str:
    """Get user ID from current token."""
    claims = get_jwt()
    return claims.get('user_id', '')


def cache_user_permissions(user_id: str, permissions: list, ttl: int = 300) -> None:
    """Cache user permissions in Redis."""
    key = f"user_permissions:{user_id}"
    redis_client.setex(key, ttl, ','.join(permissions))


def get_cached_user_permissions(user_id: str) -> Optional[list]:
    """Get cached user permissions from Redis."""
    key = f"user_permissions:{user_id}"
    cached = redis_client.get(key)
    if cached:
        return cached.decode('utf-8').split(',')
    return None


def validate_and_rotate_refresh_token(refresh_token: str) -> Tuple[bool, Optional[str], Optional[str]]:
    """Validate refresh token and check for reuse detection.
    
    Returns:
        (is_valid, error_message, refresh_jti)
    """
    try:
        # Decode token to get JTI and expiration
        decoded_token = decode_token(refresh_token)
        refresh_jti = decoded_token.get('jti')
        exp = decoded_token.get('exp')
        
        if not refresh_jti:
            return False, "Invalid refresh token", None
        
        # Check if token is blacklisted
        if RefreshTokenManager.is_refresh_token_blacklisted(refresh_jti):
            return False, "Refresh token has been revoked", refresh_jti
        
        # Calculate remaining expiry time
        current_time = datetime.utcnow().timestamp()
        expires_in = int(exp - current_time)
        
        if expires_in <= 0:
            return False, "Refresh token has expired", refresh_jti
        
        # Track usage and detect reuse
        if not RefreshTokenManager.track_refresh_token_usage(refresh_jti, expires_in):
            # Token reuse detected - blacklist immediately
            RefreshTokenManager.blacklist_refresh_token(refresh_jti, expires_in)
            return False, "Token reuse detected - potential security threat", refresh_jti
        
        return True, None, refresh_jti
        
    except Exception as e:
        current_app.logger.error(f"Error validating refresh token: {e}")
        return False, "Invalid refresh token", None


def invalidate_user_permissions_cache(user_id: str) -> None:
    """Invalidate cached user permissions."""
    if not redis_client:
        return
        
    key = f"user_permissions:{user_id}"
    redis_client.delete(key)