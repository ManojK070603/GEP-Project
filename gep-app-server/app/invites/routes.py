from flask import Blueprint, request
from app.invites.services import InviteService
from app.utils.response import success_response, error_response

invites_bp = Blueprint('invites', __name__)

@invites_bp.route('/gep/validate-invite', methods=['GET'])
def validate_invite():
    """Validate invite token for GEP user."""
    try:
        token = request.args.get('token')
        if not token:
            return error_response('Token required', 400)
        
        success, invite_data, message = InviteService.validate_invite_token(token)
        
        if not success:
            return error_response(message, 400)
        
        return success_response(invite_data, 'Token validated successfully')
        
    except Exception as e:
        return error_response(str(e), 500)

@invites_bp.route('/gep/accept-invite', methods=['POST'])
def accept_invite():
    """Accept invite and create user account."""
    try:
        data = request.get_json() or {}
        token = data.get('token')
        password = data.get('password')
        
        if not token or not password:
            return error_response('Token and password required', 400)
        
        success, tokens, message = InviteService.accept_invite(token, password)
        
        if not success:
            return error_response(message, 400)
        
        resp, code = success_response(tokens, message)
        
        # Set JWT cookies
        from flask_jwt_extended import set_access_cookies, set_refresh_cookies
        set_access_cookies(resp, tokens['access_token'])
        set_refresh_cookies(resp, tokens['refresh_token'])
        
        return resp, code
        
    except Exception as e:
        return error_response(str(e), 500)