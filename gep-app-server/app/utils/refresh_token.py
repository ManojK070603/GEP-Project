from typing import Optional, Tuple
from flask import current_app
from flask_jwt_extended import decode_token
import uuid

from app.extensions import redis_client


class RefreshTokenManager:
    """Manages refresh token rotation and reuse detection."""
    
    @staticmethod
    def track_refresh_token_usage(refresh_jti: str, expires_in: int) -> bool:
        """
        Track refresh token usage and detect reuse.
        
        Returns:
            True if token usage is valid, False if reuse detected
        """
        if not redis_client:
            return True  # Skip if Redis unavailable
            
        try:
            key = f"refresh:{refresh_jti}"
            current_uses = redis_client.get(key)
            
            if current_uses is None:
                # First use - initialize counter
                redis_client.setex(key, expires_in, "1")
                return True
            
            uses = int(current_uses)
            max_uses = current_app.config.get('REFRESH_TOKEN_MAX_USES', 10)
            
            if uses >= max_uses:
                # Token reuse detected - potential theft
                current_app.logger.warning(
                    f"Refresh token reuse detected: JTI={refresh_jti}, uses={uses}"
                )
                return False
            
            # Increment usage counter
            redis_client.setex(key, expires_in, str(uses + 1))
            return True
            
        except Exception as e:
            current_app.logger.error(f"Error tracking refresh token usage: {e}")
            return True  # Fail open
    
    @staticmethod
    def blacklist_refresh_token(refresh_jti: str, expires_in: int) -> None:
        """Blacklist a refresh token immediately."""
        if not redis_client:
            return
            
        try:
            # Add to blacklist
            redis_client.setex(f"blacklist:{refresh_jti}", expires_in, "true")
            
            # Remove from usage tracking
            redis_client.delete(f"refresh:{refresh_jti}")
            
        except Exception as e:
            current_app.logger.error(f"Error blacklisting refresh token: {e}")
    
    @staticmethod
    def is_refresh_token_blacklisted(refresh_jti: str) -> bool:
        """Check if refresh token is blacklisted."""
        if not redis_client:
            return False
            
        try:
            return redis_client.get(f"blacklist:{refresh_jti}") is not None
        except Exception as e:
            current_app.logger.error(f"Error checking refresh token blacklist: {e}")
            return False
    
    @staticmethod
    def cleanup_refresh_token(refresh_jti: str) -> None:
        """Clean up all traces of a refresh token."""
        if not redis_client:
            return
            
        try:
            redis_client.delete(f"refresh:{refresh_jti}")
            redis_client.delete(f"blacklist:{refresh_jti}")
        except Exception as e:
            current_app.logger.error(f"Error cleaning up refresh token: {e}")
    
    @staticmethod
    def get_refresh_token_usage_count(refresh_jti: str) -> int:
        """Get current usage count for a refresh token."""
        if not redis_client:
            return 0
            
        try:
            count = redis_client.get(f"refresh:{refresh_jti}")
            return int(count) if count else 0
        except Exception as e:
            current_app.logger.error(f"Error getting refresh token usage count: {e}")
            return 0