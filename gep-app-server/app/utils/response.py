from typing import Any, Dict, Optional, Union
from flask import jsonify, g
from datetime import datetime, timezone


def success_response(
    data: Any = None, 
    message: str = "Success", 
    status_code: int = 200,
    meta: Optional[Dict[str, Any]] = None
) -> tuple:
    """Create standardized success response."""
    response_data = {
        'success': True,
        'message': message,
        'data': data,
        'timestamp': datetime.now(timezone.utc).isoformat(),
        'request_id': getattr(g, 'request_id', None)
    }
    
    if meta:
        response_data['meta'] = meta
    
    return jsonify(response_data), status_code


def error_response(
    message: str = "An error occurred",
    status_code: int = 400,
    errors: Optional[Dict[str, Any]] = None,
    error_code: Optional[str] = None
) -> tuple:
    """Create standardized error response."""
    response_data = {
        'success': False,
        'message': message,
        'timestamp': datetime.now(timezone.utc).isoformat(),
        'request_id': getattr(g, 'request_id', None)
    }
    
    if errors:
        response_data['errors'] = errors
    
    if error_code:
        response_data['error_code'] = error_code
    
    return jsonify(response_data), status_code


def validation_error_response(message: Union[str, Dict[str, Any]], status_code: int = 422) -> tuple:
    """Create validation error response."""
    if isinstance(message, dict):
        return error_response(
            message="Validation failed",
            status_code=status_code,
            errors=message,
            error_code="VALIDATION_ERROR"
        )
    return error_response(
        message=message,
        status_code=status_code,
        error_code="VALIDATION_ERROR"
    )


def unauthorized_response(message: str = "Unauthorized") -> tuple:
    """Create unauthorized response."""
    return error_response(
        message=message,
        status_code=401,
        error_code="UNAUTHORIZED"
    )


def forbidden_response(message: str = "Forbidden") -> tuple:
    """Create forbidden response."""
    return error_response(
        message=message,
        status_code=403,
        error_code="FORBIDDEN"
    )


def not_found_response(message: str = "Resource not found") -> tuple:
    """Create not found response."""
    return error_response(
        message=message,
        status_code=404,
        error_code="NOT_FOUND"
    )


def conflict_response(message: str = "Resource already exists") -> tuple:
    """Create conflict response."""
    return error_response(
        message=message,
        status_code=409,
        error_code="CONFLICT"
    )


def rate_limit_response(message: str = "Rate limit exceeded") -> tuple:
    """Create rate limit response."""
    return error_response(
        message=message,
        status_code=429,
        error_code="RATE_LIMIT_EXCEEDED"
    )


def paginated_response(
    data: list,
    page: int,
    per_page: int,
    total: int,
    message: str = "Success"
) -> tuple:
    """Create paginated response."""
    total_pages = (total + per_page - 1) // per_page
    
    meta = {
        'pagination': {
            'page': page,
            'per_page': per_page,
            'total': total,
            'total_pages': total_pages,
            'has_next': page < total_pages,
            'has_prev': page > 1
        }
    }
    
    return success_response(data=data, message=message, meta=meta)