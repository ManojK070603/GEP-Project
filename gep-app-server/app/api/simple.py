from flask import Blueprint, request
from app.utils.response import success_response, error_response
from app.utils.email import send_email
import time

simple_bp = Blueprint("simple", __name__)

@simple_bp.route("/test-email", methods=["POST"])
def test_email():
    """Test email sending."""
    try:
        data = request.get_json() or {}
        email = data.get("email", "creativeputta@gmail.com")
        
        send_email(
            to=email,
            subject="Test Email - GEP Partner Portal",
            body="<h1>Email Working</h1><p>This is a test email to verify SMTP configuration.</p>"
        )
        
        return success_response({
            "message": "Email sent successfully",
            "recipient": email
        })
    except Exception as e:
        return error_response(str(e), 500)

@simple_bp.route("/ping", methods=["GET"])
def ping():
    """Simple ping endpoint without database."""
    return success_response({
        "message": "pong",
        "timestamp": time.time()
    })

@simple_bp.route("/test/fast", methods=["GET"])
def fast_test():
    """Fast test endpoint."""
    start = time.perf_counter()
    
    # Simple computation
    result = sum(range(1000))
    
    duration = (time.perf_counter() - start) * 1000
    
    return success_response({
        "result": result,
        "duration_ms": duration,
        "status": "fast"
    })