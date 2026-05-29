from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from app.reports.services import ReportService
from app.utils.response import success_response, error_response

reports_bp = Blueprint('reports', __name__)

@reports_bp.route('/reports', methods=['POST'])
@jwt_required()
def create_report():
    """
    POST /api/reports
    Create a new activity report.
    """
    try:
        user_id = get_jwt_identity()
        data = request.get_json() or {}
        
        # Basic validation
        if not data.get('type'):
            return error_response('Report type is required', 400)
            
        report = ReportService.create_report(data, user_id=user_id)
        
        return success_response(
            report.to_dict(),
            'Report created successfully',
            200
        )
        
    except Exception as e:
        return error_response(str(e), 500)

@reports_bp.route('/reports/<uuid:report_id>', methods=['PUT'])
def update_report(report_id):
    """
    PUT /api/reports/<report_id>
    Update an existing activity report.
    """
    try:
        data = request.get_json() or {}
        report = ReportService.update_report(str(report_id), data)
        if not report:
            return error_response('Report not found', 404)
            
        return success_response(
            report.to_dict(),
            'Report updated successfully'
        )
    except Exception as e:
        return error_response(str(e), 500)

@reports_bp.route('/reports', methods=['GET'])
def get_reports():
    """
    GET /api/reports
    Fetch all activity reports.
    """
    try:
        reports = ReportService.get_reports()
        return success_response(
            reports,
            f'Found {len(reports)} reports'
        )
        
    except Exception as e:
        return error_response(str(e), 500)
