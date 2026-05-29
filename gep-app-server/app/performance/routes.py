from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from app.performance.services import PerformanceService
from app.utils.response import success_response, error_response

performance_bp = Blueprint('performance', __name__)

@performance_bp.route('/performance', methods=['GET'])
@jwt_required()
def get_performance():
    """
    GET /api/performance
    Fetch performance dashboard data for the current user.
    """
    try:
        user_id = get_jwt_identity()
        data = PerformanceService.get_dashboard(user_id)
        return success_response(data, 'Performance dashboard data retrieved')
            
    except Exception as e:
        return error_response(str(e), 500)

@performance_bp.route('/performance/all', methods=['GET'])
@jwt_required()
def get_all_performance():
    """
    GET /api/performance/all
    Fetch performance data for all users (Admin only check could be added here).
    """
    try:
        perfs = PerformanceService.get_all_performance()
        return success_response(perfs, f'Found {len(perfs)} performance records')
        
    except Exception as e:
        return error_response(str(e), 500)
