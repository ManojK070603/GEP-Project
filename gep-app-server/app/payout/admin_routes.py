from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from datetime import datetime
from app.extensions import db
from sqlalchemy import case, func
from app.models.payout_request import PayoutRequest, PayoutStatus
from app.models.user import User
from app.models.lead import Lead, LeadType
from app.models.pipeline_stage import PipelineStage
from app.payout.eligibility_engine import EligibilityEngine

payout_admin_bp = Blueprint('payout_admin', __name__)


def is_admin(user):
    """Check if user is admin."""
    if user.is_superuser:
        return True
    user_roles = [role.name for role in user.get_roles()]
    return 'admin' in user_roles or 'gep_admin' in user_roles


@payout_admin_bp.route('/pending', methods=['GET'])
@jwt_required()
def get_pending_payouts():
    """Get all pending payout requests (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        pending_requests = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).order_by(PayoutRequest.created_at.desc()).all()
        
        return jsonify({
            'success': True,
            'data': {
                'requests': [req.to_dict() for req in pending_requests]
            }
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/approved', methods=['GET'])
@jwt_required()
def get_approved_payouts():
    """Get all approved payout requests (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        approved_requests = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved'])
        ).order_by(PayoutRequest.approved_at.desc()).all()
        
        return jsonify({
            'success': True,
            'data': {
                'requests': [req.to_dict() for req in approved_requests]
            }
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/paid', methods=['GET'])
@jwt_required()
def get_paid_payouts():
    """Get all paid payout requests (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        paid_requests = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.paid, 'paid'])
        ).order_by(PayoutRequest.approved_at.desc()).all()
        
        return jsonify({
            'success': True,
            'data': {
                'requests': [req.to_dict() for req in paid_requests]
            }
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/<payout_id>/approve', methods=['POST'])
@jwt_required()
def approve_payout(payout_id):
    """Approve a payout request (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        payout_request = PayoutRequest.query.filter_by(id=payout_id).first()
        if not payout_request:
            return jsonify({'success': False, 'message': 'Payout request not found'}), 404
        
        # Handle both string and enum statuses
        current_status = payout_request.status.value if hasattr(payout_request.status, 'value') else payout_request.status
        if current_status != 'pending':
            return jsonify({'success': False, 'message': 'Only pending payouts can be approved'}), 400
        
        data = request.get_json() or {}
        admin_notes = data.get('admin_notes', None)
        
        payout_request.status = PayoutStatus.approved
        payout_request.approved_by = current_user.id
        payout_request.approved_at = datetime.utcnow()
        payout_request.admin_notes = admin_notes
        
        db.session.commit()
        
        print(f"PAYOUT APPROVED: ID={payout_id}, User={payout_request.user_id}, Amount={payout_request.amount}")
        
        return jsonify({
            'success': True,
            'message': 'Payout approved successfully',
            'data': payout_request.to_dict()
        }), 200
        
    except Exception as e:
        db.session.rollback()
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/<payout_id>/reject', methods=['POST'])
@jwt_required()
def reject_payout(payout_id):
    """Reject a payout request (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        payout_request = PayoutRequest.query.filter_by(id=payout_id).first()
        if not payout_request:
            return jsonify({'success': False, 'message': 'Payout request not found'}), 404
        
        # Handle both string and enum statuses
        current_status = payout_request.status.value if hasattr(payout_request.status, 'value') else payout_request.status
        if current_status != 'pending':
            return jsonify({'success': False, 'message': 'Only pending payouts can be rejected'}), 400
        
        data = request.get_json() or {}
        admin_notes = data.get('admin_notes', None)
        
        payout_request.status = PayoutStatus.rejected
        payout_request.admin_notes = admin_notes
        
        db.session.commit()
        
        print(f"PAYOUT REJECTED: ID={payout_id}, User={payout_request.user_id}, Amount={payout_request.amount}")
        
        return jsonify({
            'success': True,
            'message': 'Payout rejected successfully',
            'data': payout_request.to_dict()
        }), 200
        
    except Exception as e:
        db.session.rollback()
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/<payout_id>/mark-paid', methods=['POST'])
@jwt_required()
def mark_payout_paid(payout_id):
    """Mark a payout request as paid (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        payout_request = PayoutRequest.query.filter_by(id=payout_id).first()
        if not payout_request:
            return jsonify({'success': False, 'message': 'Payout request not found'}), 404
        
        # Handle both string and enum statuses
        current_status = payout_request.status.value if hasattr(payout_request.status, 'value') else payout_request.status
        if current_status != 'approved':
            return jsonify({'success': False, 'message': 'Only approved payouts can be marked as paid'}), 400
        
        data = request.get_json() or {}
        admin_notes = data.get('admin_notes', None)
        
        payout_request.status = PayoutStatus.paid
        if admin_notes:
            payout_request.admin_notes = admin_notes
        
        db.session.commit()
        
        print(f"PAYOUT MARKED PAID: ID={payout_id}, User={payout_request.user_id}, Amount={payout_request.amount}")
        
        return jsonify({
            'success': True,
            'message': 'Payout marked as paid successfully',
            'data': payout_request.to_dict()
        }), 200
        
    except Exception as e:
        db.session.rollback()
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/notifications/count', methods=['GET'])
@jwt_required()
def get_payout_notifications_count():
    """Get count of pending payout requests for notifications (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        pending_count = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).count()
        
        return jsonify({
            'success': True,
            'data': {
                'pending_requests': pending_count
            }
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/detect/<user_id>', methods=['POST'])
@jwt_required()
def detect_payouts_for_user(user_id):
    """Detect and create payouts for a specific user (admin can trigger)."""
    try:
        from app.payout.payout_engine_service import PayoutEngineService
        
        current_user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=current_user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.get_json() or {}
        year = data.get('year', datetime.utcnow().year)
        month = data.get('month', datetime.utcnow().month)
        
        created = PayoutEngineService.detect_and_create_payouts(user_id, year, month)
        
        return jsonify({
            'success': True,
            'message': f'Detected {len(created)} payouts',
            'data': {'created_payouts': created}
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/dashboard-summary', methods=['GET'])
@jwt_required()
def get_dashboard_summary():
    """Get enterprise dashboard summary (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.args
        year = int(data.get('year', datetime.utcnow().year))
        month = int(data.get('month', datetime.utcnow().month))
        
        summary = EligibilityEngine.get_dashboard_summary(year, month)
        
        return jsonify({
            'success': True,
            'data': summary
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/charts', methods=['GET'])
@jwt_required()
def get_charts_data():
    """Get chart data for dashboard (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.args
        year = int(data.get('year', datetime.utcnow().year))
        month = int(data.get('month', datetime.utcnow().month))
        
        charts_data = EligibilityEngine.get_charts_data(year, month)
        
        return jsonify({
            'success': True,
            'data': charts_data
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/top-partners', methods=['GET'])
@jwt_required()
def get_top_partners():
    """Get top earning partners (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        top_partners = []
        
        # Case statements to handle both enum and string statuses
        pending_case = case(
            (PayoutRequest.status.in_([PayoutStatus.pending, 'pending']), PayoutRequest.amount),
            else_=0
        )
        paid_case = case(
            (PayoutRequest.status.in_([PayoutStatus.paid, 'paid']), PayoutRequest.amount),
            else_=0
        )
        
        partner_earnings = db.session.query(
            PayoutRequest.user_id,
            func.sum(PayoutRequest.amount).label('total_earned'),
            func.sum(pending_case).label('pending_amount'),
            func.sum(paid_case).label('paid_amount')
        ).filter(
            PayoutRequest.status.in_([
                PayoutStatus.approved, 'approved', 
                PayoutStatus.paid, 'paid', 
                PayoutStatus.pending, 'pending'
            ])
        ).group_by(PayoutRequest.user_id).order_by(
            func.sum(PayoutRequest.amount).desc()
        ).limit(20).all()
        
        for partner_id, total_earned, pending_amount, paid_amount in partner_earnings:
            user = User.query.filter_by(id=partner_id).first()
            if user and (user.has_role('partner') or user.gep_id is not None):
                # Get conversion count
                converted_stage = PipelineStage.query.filter_by(name='Converted').first()
                conversion_count = 0
                if converted_stage:
                    conversion_count = Lead.query.filter_by(
                        gep_id=partner_id,
                        lead_type=LeadType.STUDENT,
                        pipeline_stage_id=converted_stage.id
                    ).count()
                
                # Get last payout date
                last_payout = PayoutRequest.query.filter(
                    PayoutRequest.user_id == partner_id,
                    PayoutRequest.status.in_([PayoutStatus.paid, 'paid'])
                ).order_by(PayoutRequest.approved_at.desc()).first()
                
                top_partners.append({
                    'partner_id': str(partner_id),
                    'partner_name': user.full_name or user.email,
                    'partner_avatar': None,
                    'total_approved_earnings': float(total_earned),
                    'pending_amount': float(pending_amount),
                    'paid_amount': float(paid_amount),
                    'students_converted': conversion_count,
                    'last_payout_date': last_payout.approved_at.isoformat() if last_payout and last_payout.approved_at else None
                })
        
        return jsonify({
            'success': True,
            'data': {'partners': top_partners}
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/eligibility-queue', methods=['GET'])
@jwt_required()
def get_eligibility_queue():
    """Get auto-detected eligible rewards queue (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.args
        year = int(data.get('year', datetime.utcnow().year))
        month = int(data.get('month', datetime.utcnow().month))
        
        queue = EligibilityEngine.generate_eligibility_queue(year, month)
        
        return jsonify({
            'success': True,
            'data': {'queue': queue}
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/create-reward', methods=['POST'])
@jwt_required()
def create_reward():
    """Create a payout request from eligible reward (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.get_json() or {}
        partner_id = data.get('partner_id')
        rule_key = data.get('rule_key')
        title = data.get('title')
        amount = data.get('amount')
        month = data.get('month', datetime.utcnow().month)
        year = data.get('year', datetime.utcnow().year)
        proof_data = data.get('proof_data')
        
        # Check for duplicate
        if EligibilityEngine.check_existing_payout(partner_id, rule_key, month, year):
            return jsonify({'success': False, 'message': 'Reward already created for this partner and month'}), 400
        
        # Create payout request
        payout_request = PayoutRequest(
            user_id=partner_id,
            rule_key=rule_key,
            title=title,
            amount=amount,
            month=month,
            year=year,
            status=PayoutStatus.pending,
            proof_data=proof_data
        )
        
        db.session.add(payout_request)
        db.session.commit()
        
        print(f"REWARD CREATED: Partner={partner_id}, Rule={rule_key}, Amount={amount}")
        
        return jsonify({
            'success': True,
            'message': 'Reward created successfully',
            'data': payout_request.to_dict()
        }), 200
        
    except Exception as e:
        db.session.rollback()
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/partners', methods=['GET'])
@jwt_required()
def get_all_partners():
    """Get all partners (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        # Get all active users who are NOT superusers and are partners
        all_users = User.query.filter_by(is_active=True, is_superuser=False).all()
        partner_list = []
        
        # Get converted stage for student conversion count
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        
        for user in all_users:
            # Check if user is partner (has partner role OR gep_id exists) AND NOT admin
            if (user.has_role('partner') or user.gep_id is not None) and not user.has_role('admin') and not user.has_role('gep_admin'):
                # Get partner earnings summary
                pending_amount = db.session.query(
                    func.coalesce(func.sum(PayoutRequest.amount), 0)
                ).filter(
                    PayoutRequest.user_id == user.id,
                    PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
                ).scalar() or 0
                
                paid_amount = db.session.query(
                    func.coalesce(func.sum(PayoutRequest.amount), 0)
                ).filter(
                    PayoutRequest.user_id == user.id,
                    PayoutRequest.status.in_([PayoutStatus.paid, 'paid'])
                ).scalar() or 0
                
                approved_amount = db.session.query(
                    func.coalesce(func.sum(PayoutRequest.amount), 0)
                ).filter(
                    PayoutRequest.user_id == user.id,
                    PayoutRequest.status.in_([PayoutStatus.approved, 'approved'])
                ).scalar() or 0
                
                # Get student conversion count
                conversion_count = 0
                if converted_stage:
                    conversion_count = Lead.query.filter_by(
                        gep_id=user.id,
                        lead_type=LeadType.STUDENT,
                        pipeline_stage_id=converted_stage.id
                    ).count()
                
                partner_list.append({
                    'partner_id': str(user.id),
                    'partner_name': user.full_name or user.email,
                    'partner_email': user.email,
                    'gep_id': user.gep_id,
                    'total_earnings': float(pending_amount + approved_amount + paid_amount),
                    'pending_amount': float(pending_amount),
                    'approved_amount': float(approved_amount),
                    'paid_amount': float(paid_amount),
                    'students_converted': conversion_count
                })
        
        return jsonify({
            'success': True,
            'data': {'partners': partner_list}
        }), 200
        
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


@payout_admin_bp.route('/manual-payout', methods=['POST'])
@jwt_required()
def create_manual_payout():
    """Create a manual payout request (admin only)."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.filter_by(id=user_id).first()
        
        if not is_admin(current_user):
            return jsonify({'success': False, 'message': 'Unauthorized access'}), 403
        
        data = request.get_json() or {}
        status_str = data.get('status', 'pending')
        
        # Map status string to enum
        try:
            payout_status = PayoutStatus(status_str)
        except ValueError:
            # Fall back to raw string if invalid enum (for backward compatibility)
            payout_status = status_str
        
        # Create payout request
        payout_request = PayoutRequest(
            user_id=data.get('partner_id'),
            rule_key='manual_payout',
            title='Manual Payout',
            amount=data.get('amount'),
            month=data.get('month', datetime.utcnow().month),
            year=data.get('year', datetime.utcnow().year),
            status=payout_status,
            proof_data=data.get('proof_data'),
            admin_notes=data.get('admin_notes')
        )
        
        db.session.add(payout_request)
        db.session.commit()
        
        print(f"MANUAL PAYOUT CREATED: ID={payout_request.id}, User={payout_request.user_id}, Amount={payout_request.amount}")
        
        return jsonify({
            'success': True,
            'message': 'Payout request created successfully',
            'data': payout_request.to_dict()
        }), 201
        
    except Exception as e:
        db.session.rollback()
        return jsonify({'success': False, 'message': str(e)}), 500