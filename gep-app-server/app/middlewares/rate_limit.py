from flask import request, current_app, g
from flask_jwt_extended import get_jwt_identity
from typing import Optional
import time

from app.extensions import redis_client, limiter
from app.utils.response import rate_limit_response
from app.middlewares.whitelist import WhitelistMiddleware


class RateLimitMiddleware:
    """Rate limiting middleware with per-IP and per-user limits."""
    
    @staticmethod
    def get_rate_limit_key(identifier: str, endpoint: str = None) -> str:
        """Generate rate limit key."""
        if endpoint:
            return f"rate_limit:{endpoint}:{identifier}"
        return f"rate_limit:global:{identifier}"
    
    @staticmethod
    def check_rate_limit(key: str, limit: int, window: int) -> tuple[bool, dict]:
        """Check if rate limit is exceeded."""
        try:
            current_time = int(time.time())
            window_start = current_time - window
            
            # Use Redis sorted set for sliding window
            pipe = redis_client.pipeline()
            
            # Remove old entries
            pipe.zremrangebyscore(key, 0, window_start)
            
            # Count current requests
            pipe.zcard(key)
            
            # Add current request
            pipe.zadd(key, {str(current_time): current_time})
            
            # Set expiry
            pipe.expire(key, window)
            
            results = pipe.execute()
            current_count = results[1]
            
            remaining = max(0, limit - current_count - 1)
            reset_time = current_time + window
            
            return current_count < limit, {
                'limit': limit,
                'remaining': remaining,
                'reset': reset_time,
                'current': current_count + 1
            }
            
        except Exception as e:
            current_app.logger.error(f"Rate limit check failed: {e}")
            # Fail open - allow request if Redis is down
            return True, {'limit': limit, 'remaining': limit - 1, 'reset': int(time.time()) + window}
    
    @staticmethod
    def get_user_rate_limits() -> dict:
        """Get rate limits based on user role."""
        try:
            user_id = get_jwt_identity()
            if user_id:
                from app.models.user import User
                user = User.query.filter_by(id=user_id).first()
                if user and user.is_superuser:
                    return {'requests': 1000, 'window': 60}  # Higher limits for superusers
                elif user and user.has_role('admin'):
                    return {'requests': 500, 'window': 60}   # Higher limits for admins
                else:
                    return {'requests': 100, 'window': 60}   # Standard user limits
            else:
                return {'requests': 20, 'window': 60}        # Anonymous user limits
        except Exception:
            return {'requests': 20, 'window': 60}            # Default limits
    
    @staticmethod
    def get_endpoint_rate_limits(endpoint: str) -> dict:
        """Get rate limits for specific endpoints."""
        endpoint_limits = {
            'auth.login': {'requests': 5, 'window': 60},      # Strict login limits
            'auth.register': {'requests': 3, 'window': 300},   # Registration limits
            'auth.refresh': {'requests': 10, 'window': 60},    # Token refresh limits
            'users.create': {'requests': 10, 'window': 60},    # User creation limits
            'roles.create': {'requests': 20, 'window': 60},    # Role creation limits
        }
        
        return endpoint_limits.get(endpoint, {'requests': 100, 'window': 60})
    
    @staticmethod
    def process_request():
        """Process request for rate limiting."""
        # Skip rate limiting in development mode
        if current_app.config.get('ENV') == 'development' or current_app.debug:
            return None
            
        client_ip = WhitelistMiddleware.get_client_ip()
        endpoint = request.endpoint
        
        # Skip rate limiting for health checks
        if endpoint in ['health.health_check', 'health.metrics']:
            return None
        
        # Check IP-based rate limiting
        ip_limits = {'requests': current_app.config.get('RATE_LIMIT_PER_MINUTE', 60), 'window': 60}
        ip_key = RateLimitMiddleware.get_rate_limit_key(client_ip, 'ip')
        
        ip_allowed, ip_info = RateLimitMiddleware.check_rate_limit(
            ip_key, ip_limits['requests'], ip_limits['window']
        )
        
        if not ip_allowed:
            current_app.logger.warning(f"IP rate limit exceeded for {client_ip}")
            return rate_limit_response("IP rate limit exceeded")
        
        # Check user-based rate limiting
        try:
            user_id = get_jwt_identity()
            if user_id:
                user_limits = RateLimitMiddleware.get_user_rate_limits()
                user_key = RateLimitMiddleware.get_rate_limit_key(user_id, 'user')
                
                user_allowed, user_info = RateLimitMiddleware.check_rate_limit(
                    user_key, user_limits['requests'], user_limits['window']
                )
                
                if not user_allowed:
                    current_app.logger.warning(f"User rate limit exceeded for {user_id}")
                    return rate_limit_response("User rate limit exceeded")
                
                # Store rate limit info for response headers
                g.rate_limit_info = user_info
            else:
                g.rate_limit_info = ip_info
                
        except Exception:
            # If JWT processing fails, use IP limits
            g.rate_limit_info = ip_info
        
        # Check endpoint-specific rate limiting
        if endpoint:
            endpoint_limits = RateLimitMiddleware.get_endpoint_rate_limits(endpoint)
            endpoint_key = RateLimitMiddleware.get_rate_limit_key(f"{client_ip}:{endpoint}", 'endpoint')
            
            endpoint_allowed, endpoint_info = RateLimitMiddleware.check_rate_limit(
                endpoint_key, endpoint_limits['requests'], endpoint_limits['window']
            )
            
            if not endpoint_allowed:
                current_app.logger.warning(f"Endpoint rate limit exceeded for {endpoint} from {client_ip}")
                return rate_limit_response(f"Rate limit exceeded for {endpoint}")
        
        return None
    
    @staticmethod
    def add_rate_limit_headers(response):
        """Add rate limit headers to response."""
        if hasattr(g, 'rate_limit_info'):
            info = g.rate_limit_info
            response.headers['X-RateLimit-Limit'] = str(info['limit'])
            response.headers['X-RateLimit-Remaining'] = str(info['remaining'])
            response.headers['X-RateLimit-Reset'] = str(info['reset'])
        
        return response