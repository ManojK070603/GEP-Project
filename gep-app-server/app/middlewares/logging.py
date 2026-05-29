import json
import time
from flask import request, g, current_app
from flask_jwt_extended import get_jwt_identity
from typing import Optional

from app.middlewares.whitelist import WhitelistMiddleware


class LoggingMiddleware:
    """Structured logging middleware for request/response logging."""
    
    @staticmethod
    def get_user_info() -> dict:
        """Get current user information for logging."""
        try:
            user_id = get_jwt_identity()
            if user_id:
                from app.middlewares.auth import AuthMiddleware
                user = AuthMiddleware.get_current_user()
                if user:
                    return {
                        'user_id': str(user.id),
                        'username': user.username,
                        'is_superuser': user.is_superuser
                    }
                else:
                    return {'user_id': str(user_id), 'username': None}
            return {}
        except Exception:
            return {}
    
    @staticmethod
    def get_request_info() -> dict:
        """Get request information for logging."""
        return {
            'method': request.method,
            'url': request.url,
            'endpoint': request.endpoint,
            'remote_addr': WhitelistMiddleware.get_client_ip(),
            'user_agent': request.headers.get('User-Agent', ''),
            'content_type': request.headers.get('Content-Type', ''),
            'content_length': request.headers.get('Content-Length', 0),
            'request_id': getattr(g, 'request_id', None)
        }
    
    @staticmethod
    def sanitize_request_data(data: dict) -> dict:
        """Sanitize request data to remove sensitive information."""
        sensitive_fields = ['password', 'token', 'secret', 'key', 'authorization']
        sanitized = {}
        
        for key, value in data.items():
            if any(field in key.lower() for field in sensitive_fields):
                sanitized[key] = '[REDACTED]'
            elif isinstance(value, dict):
                sanitized[key] = LoggingMiddleware.sanitize_request_data(value)
            else:
                sanitized[key] = value
        
        return sanitized
    
    @staticmethod
    def log_request():
        """Log incoming request."""
        g.start_time = time.time()
        
        request_info = LoggingMiddleware.get_request_info()
        user_info = LoggingMiddleware.get_user_info()
        
        # Get request data (be careful with large payloads)
        request_data = {}
        try:
            if request.is_json and request.content_length and request.content_length < 10000:
                request_data = LoggingMiddleware.sanitize_request_data(request.get_json() or {})
            elif request.form:
                request_data = LoggingMiddleware.sanitize_request_data(dict(request.form))
        except Exception:
            pass
        
        log_data = {
            'event': 'request_started',
            'request': request_info,
            'user': user_info,
            'data': request_data if request_data else None
        }
        
        current_app.logger.info(json.dumps(log_data))
    
    @staticmethod
    def log_response(response):
        """Log outgoing response."""
        duration = time.time() - getattr(g, 'start_time', time.time())
        
        request_info = LoggingMiddleware.get_request_info()
        user_info = LoggingMiddleware.get_user_info()
        
        # Get response data for non-successful responses (for debugging)
        response_data = None
        if response.status_code >= 400:
            try:
                if response.is_json and response.content_length and response.content_length < 5000:
                    response_data = response.get_json()
            except Exception:
                pass
        
        log_data = {
            'event': 'request_completed',
            'request': request_info,
            'user': user_info,
            'response': {
                'status_code': response.status_code,
                'content_type': response.headers.get('Content-Type', ''),
                'content_length': response.headers.get('Content-Length', 0)
            },
            'duration_ms': round(duration * 1000, 2),
            'data': response_data if response_data else None
        }
        
        # Log level based on status code
        if response.status_code >= 500:
            current_app.logger.error(json.dumps(log_data))
        elif response.status_code >= 400:
            current_app.logger.warning(json.dumps(log_data))
        else:
            current_app.logger.info(json.dumps(log_data))
        
        return response
    
    @staticmethod
    def log_security_event(event_type: str, details: dict, severity: str = 'warning'):
        """Log security-related events."""
        user_info = LoggingMiddleware.get_user_info()
        request_info = LoggingMiddleware.get_request_info()
        
        log_data = {
            'event': 'security_event',
            'event_type': event_type,
            'request': request_info,
            'user': user_info,
            'details': details,
            'severity': severity
        }
        
        if severity == 'critical':
            current_app.logger.critical(json.dumps(log_data))
        elif severity == 'error':
            current_app.logger.error(json.dumps(log_data))
        else:
            current_app.logger.warning(json.dumps(log_data))
    
    @staticmethod
    def log_audit_event(action: str, resource_type: str, resource_id: str = None, 
                       status: str = 'success', details: dict = None):
        """Log audit events."""
        user_info = LoggingMiddleware.get_user_info()
        request_info = LoggingMiddleware.get_request_info()
        
        log_data = {
            'event': 'audit_event',
            'action': action,
            'resource_type': resource_type,
            'resource_id': resource_id,
            'status': status,
            'request': request_info,
            'user': user_info,
            'details': details or {}
        }
        
        current_app.logger.info(json.dumps(log_data))