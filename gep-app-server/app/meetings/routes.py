from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from datetime import datetime, date, time
from app.extensions import db
from app.utils.response import success_response, error_response, validation_error_response
from app.services.meeting_service import MeetingService
from app.models.user import User
from app.models.lead_meeting import LeadMeeting

meetings_bp = Blueprint('meetings', __name__)

def _parse_date(value: str):
    return date.fromisoformat(value)

def _parse_time(value: str):
    return time.fromisoformat(value)

@meetings_bp.route('/meetings', methods=['POST'])
@jwt_required()
def create_meeting():
    try:
        user_id = get_jwt_identity()
        body = request.get_json() or {}
        required = ['lead_id', 'meeting_type', 'meeting_mode', 'meeting_date', 'meeting_time', 'duration_minutes']
        for key in required:
            if key not in body:
                return validation_error_response({key: ['Missing data']})
        body['meeting_date'] = _parse_date(body['meeting_date'])
        body['meeting_time'] = _parse_time(body['meeting_time'])
        success, meeting, message = MeetingService.create_meeting(user_id, body)
        if not success:
            return error_response(message, 400)
        data = {
            'id': str(meeting.id)
        }
        return success_response(data, message, 200)
    except Exception as e:
        return error_response(str(e), 500)

@meetings_bp.route('/leads/<lead_id>/meetings', methods=['GET'])
@jwt_required()
def get_meetings_by_lead(lead_id):
    try:
        data = MeetingService.get_meetings_by_lead(lead_id)
        return success_response(data, f'Found {len(data)} meetings')
    except Exception as e:
        return error_response(str(e), 500)

@meetings_bp.route('/meetings/<meeting_id>', methods=['PUT'])
@jwt_required()
def update_meeting(meeting_id):
    try:
        body = request.get_json() or {}
        if 'meeting_date' in body and body['meeting_date']:
            body['meeting_date'] = _parse_date(body['meeting_date'])
        if 'meeting_time' in body and body['meeting_time']:
            body['meeting_time'] = _parse_time(body['meeting_time'])
        success, meeting, message = MeetingService.update_meeting(meeting_id, body)
        if not success:
            return error_response(message, 400)
        return success_response({'id': str(meeting.id)}, message)
    except Exception as e:
        return error_response(str(e), 500)

@meetings_bp.route('/meetings/<meeting_id>/status', methods=['POST'])
@jwt_required()
def update_meeting_status(meeting_id):
    try:
        body = request.get_json() or {}
        status = body.get('status')
        if not status:
            return validation_error_response({'status': ['Missing data']})
        success, meeting, message = MeetingService.update_status(meeting_id, status)
        if not success:
            return error_response(message, 400)
        return success_response({'id': str(meeting.id), 'status': meeting.status}, message)
    except Exception as e:
        return error_response(str(e), 500)

@meetings_bp.route('/meetings/<meeting_id>', methods=['DELETE'])
@jwt_required()
def delete_meeting(meeting_id):
    try:
        success, message = MeetingService.delete_meeting(meeting_id)
        if not success:
            return error_response(message, 404)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)

@meetings_bp.route('/meetings', methods=['GET'])
@jwt_required()
def list_meetings():
    try:
        user_id = get_jwt_identity()
        user = User.query.filter_by(id=user_id).first()
        
        query = LeadMeeting.query
        if not user or not user.is_superuser:
            query = query.filter(LeadMeeting.partner_id == user_id)
        
        meetings = query.order_by(LeadMeeting.meeting_date.desc(), LeadMeeting.meeting_time.desc()).all()
        
        data = [MeetingService.serialize_meeting(m) for m in meetings]
        
        return success_response(data, f'Found {len(data)} meetings')
    except Exception as e:
        return error_response(str(e), 500)
