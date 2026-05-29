from flask import Blueprint, g
from app.utils.response import success_response, error_response
from app.extensions import db, redis_client
from app.utils.performance import performance_monitor
import time

health_bp = Blueprint("health", __name__)

@health_bp.route("/health", methods=["GET"])
@performance_monitor("health_check")
def health_check():
    """Basic health check endpoint."""
    try:
        # Test database connection
        db_start = time.perf_counter()
        db.session.execute(db.text("SELECT 1"))
        db_time = (time.perf_counter() - db_start) * 1000
        
        # Test Redis connection (optional)
        redis_status = "unavailable"
        redis_time = 0
        try:
            redis_start = time.perf_counter()
            redis_client.ping()
            redis_time = (time.perf_counter() - redis_start) * 1000
            redis_status = f"{redis_time:.2f}ms"
        except Exception:
            redis_status = "unavailable"
        
        return success_response({
            "status": "healthy",
            "database": f"{db_time:.2f}ms",
            "redis": redis_status,
            "timestamp": time.time()
        })
        
    except Exception as e:
        return error_response(f"Health check failed: {str(e)}", 503)

@health_bp.route("/performance", methods=["GET"])
def performance_metrics():
    """Get performance metrics from current request."""
    try:
        metrics = getattr(g, 'performance_metrics', [])
        return success_response({
            "metrics": metrics,
            "total_operations": len(metrics)
        })
    except Exception as e:
        return error_response(f"Performance metrics failed: {str(e)}", 500)

@health_bp.route("/test/echo", methods=["POST"])
@performance_monitor("echo_test")
def echo_test():
    """Echo endpoint for network testing."""
    from flask import request
    try:
        data = request.get_json() or {}
        return success_response({
            "echo": data,
            "size_bytes": len(str(data))
        })
    except Exception as e:
        return error_response(f"Echo test failed: {str(e)}", 500)