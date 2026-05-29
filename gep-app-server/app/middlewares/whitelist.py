from flask import request, current_app
from typing import List
import ipaddress

from app.extensions import redis_client
from app.utils.response import forbidden_response


class WhitelistMiddleware:
    """IP whitelist and blacklist middleware."""
    
    @staticmethod
    def get_client_ip() -> str:
        """Get client IP address from request."""
        # Check for forwarded headers first
        if request.headers.get('X-Forwarded-For'):
            # Get the first IP in the chain
            return request.headers.get('X-Forwarded-For').split(',')[0].strip()
        elif request.headers.get('X-Real-IP'):
            return request.headers.get('X-Real-IP')
        else:
            return request.remote_addr or '127.0.0.1'
    
    @staticmethod
    def is_ip_whitelisted(ip: str) -> bool:
        """Check if IP is in whitelist."""
        whitelist = current_app.config.get('IP_WHITELIST', [])
        if not whitelist:
            return True  # No whitelist configured, allow all
        
        try:
            client_ip = ipaddress.ip_address(ip)
            for allowed_ip in whitelist:
                try:
                    # Handle both single IPs and CIDR ranges
                    if '/' in allowed_ip:
                        if client_ip in ipaddress.ip_network(allowed_ip, strict=False):
                            return True
                    else:
                        if client_ip == ipaddress.ip_address(allowed_ip):
                            return True
                except ValueError:
                    continue
            return False
        except ValueError:
            return False
    
    @staticmethod
    def is_ip_blacklisted(ip: str) -> bool:
        """Check if IP is blacklisted in Redis."""
        try:
            blacklist_key = f"blacklist_ip:{ip}"
            return redis_client.exists(blacklist_key) > 0
        except Exception:
            return False
    
    @staticmethod
    def blacklist_ip(ip: str, duration: int = 3600, reason: str = "Security violation") -> None:
        """Add IP to blacklist."""
        try:
            blacklist_key = f"blacklist_ip:{ip}"
            blacklist_data = {
                'reason': reason,
                'blacklisted_at': str(int(time.time()))
            }
            redis_client.setex(blacklist_key, duration, str(blacklist_data))
        except Exception:
            pass
    
    @staticmethod
    def remove_ip_from_blacklist(ip: str) -> None:
        """Remove IP from blacklist."""
        try:
            blacklist_key = f"blacklist_ip:{ip}"
            redis_client.delete(blacklist_key)
        except Exception:
            pass
    
    @staticmethod
    def process_request():
        """Process request for IP whitelist/blacklist check."""
        client_ip = WhitelistMiddleware.get_client_ip()
        
        # Check blacklist first
        if WhitelistMiddleware.is_ip_blacklisted(client_ip):
            current_app.logger.warning(f"Blocked request from blacklisted IP: {client_ip}")
            return forbidden_response("Access denied")
        
        env = str(current_app.config.get("ENV", "")).lower()
        if env == "production":
            if not WhitelistMiddleware.is_ip_whitelisted(client_ip):
                current_app.logger.warning(f"Blocked request from non-whitelisted IP: {client_ip}")
                return forbidden_response("Access denied")
        else:
            current_app.logger.debug(f"Skipping whitelist check in {env or 'development'} environment for IP: {client_ip}")
        
        return None


import time
