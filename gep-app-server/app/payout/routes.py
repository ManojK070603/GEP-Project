from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from sqlalchemy import func
from app.payout.services import PayoutService
from app.models.payout_request import PayoutRequest, PayoutStatus
from app.extensions import db
from app.utils.response import success_response, error_response

payout_bp = Blueprint('payout', __name__)

@payout_bp.route('/payout', methods=['GET'])
@jwt_required()
def get_payout():
    """
    GET /api/payout
    Fetch real-time payout analytics for the current user with payout requests.
    """
    try:
        user_id = get_jwt_identity()
        base_data = PayoutService.get_payout(user_id)
        
        # Calculate totals from payout requests - handle both enum and string
        approved_total = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            PayoutRequest.user_id == user_id,
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved', PayoutStatus.paid, 'paid'])
        ).scalar() or 0
        
        pending_total = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            PayoutRequest.user_id == user_id,
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).scalar() or 0
        
        paid_total = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            PayoutRequest.user_id == user_id,
            PayoutRequest.status.in_([PayoutStatus.paid, 'paid'])
        ).scalar() or 0
        
        # Get user's payout requests
        user_requests = PayoutRequest.query.filter_by(
            user_id=user_id
        ).order_by(PayoutRequest.created_at.desc()).all()
        
        # Merge into response
        base_data['summary'] = {
            'approved_total': float(approved_total) if approved_total else 0,
            'pending_total': float(pending_total) if pending_total else 0,
            'paid_total': float(paid_total) if paid_total else 0
        }
        base_data['requests'] = [req.to_dict() for req in user_requests]
        
        # Use approved_total as main earned amount
        base_data['earned_amount'] = float(approved_total) if approved_total else base_data.get('earned_amount', 0)
        base_data['pending_amount'] = float(pending_total) if pending_total else 0
        
        return success_response(base_data, 'Payout data retrieved successfully')
            
    except Exception as e:
        return error_response(str(e), 500)


@payout_bp.route('/payout/requests', methods=['GET'])
@jwt_required()
def get_payout_requests():
    """
    GET /api/payout/requests
    Fetch payout requests for the current user.
    """
    try:
        user_id = get_jwt_identity()
        status_filter = request.args.get('status')
        
        query = PayoutRequest.query.filter_by(user_id=user_id)
        
        if status_filter:
            status_lower = status_filter.lower()
            try:
                status_enum = PayoutStatus(status_lower)
                # Filter by both enum and string for backward compatibility
                query = query.filter(PayoutRequest.status.in_([status_enum, status_lower]))
            except Exception:
                # If invalid enum, just try the string
                query = query.filter_by(status=status_lower)
        
        requests = query.order_by(PayoutRequest.created_at.desc()).all()
        
        return success_response(
            {'requests': [req.to_dict() for req in requests]},
            'Payout requests retrieved successfully'
        )
    except Exception as e:
        return error_response(str(e), 500)
