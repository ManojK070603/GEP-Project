from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from app.partnerships.services import PartnershipService
from app.utils.response import success_response, error_response

partnerships_bp = Blueprint('partnerships', __name__)

@partnerships_bp.route('/partnerships', methods=['GET'])
@jwt_required()
def get_partnerships():
    """
    GET /api/partnerships
    Fetch all partnership data.
    """
    try:
        partners = PartnershipService.get_all_partnerships()
        return success_response(partners, f'Found {len(partners)} partnerships')
        
    except Exception as e:
        return error_response(str(e), 500)

@partnerships_bp.route('/partnerships', methods=['POST'])
@jwt_required()
def create_partnership():
    """
    POST /api/partnerships
    Apply for a new partnership.
    """
    try:
        user_id = get_jwt_identity()
        data = request.get_json() or {}
        
        # Validation for required fields
        required_fields = ['partner_name', 'email', 'contact_person']
        missing_fields = [field for field in required_fields if not data.get(field)]
        
        if missing_fields:
            return error_response(f"Missing required fields: {', '.join(missing_fields)}", 400)
            
        partner = PartnershipService.create_partnership(data, user_id=user_id)
        return success_response(partner.to_dict(), 'Partnership application submitted', 200)
        
    except Exception as e:
        return error_response(str(e), 500)
