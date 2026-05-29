from typing import Dict, Any, Tuple, Optional, List
from datetime import datetime, timezone
from app.extensions import db
from app.models.lead import Lead
from app.models.lead_meeting import LeadMeeting
from app.models.user import User
from app.models.pipeline_stage import PipelineStage
from sqlalchemy import func

class MeetingService:
    @staticmethod
    def serialize_meeting(meeting: LeadMeeting) -> Dict[str, Any]:
        meeting_dt = datetime.combine(meeting.meeting_date, meeting.meeting_time)
        meeting_dt_utc = meeting_dt.replace(tzinfo=timezone.utc)
        return {
            "id": str(meeting.id),
            "lead_id": str(meeting.lead_id),
            "lead_name": meeting.lead.name if meeting.lead else None,
            "email": meeting.lead.email if meeting.lead else None,
            "mobile": meeting.lead.mobile if meeting.lead else None,
            "meeting_date": meeting_dt_utc.isoformat(),
            "meeting_time": meeting.meeting_time.strftime('%H:%M:%S'),
            "duration_minutes": meeting.duration_minutes,
            "status": meeting.status
        }

    @staticmethod
    def create_meeting(user_id: str, data: Dict[str, Any]) -> Tuple[bool, Optional[LeadMeeting], str]:
        try:
            lead_id = data.get('lead_id')
            lead = Lead.query.filter_by(id=lead_id).first()
            if not lead:
                return False, None, 'Lead not found'

            current_user = User.query.filter_by(id=user_id).first()
            if not current_user:
                return False, None, 'User not found'
            if not current_user.is_superuser:
                if str(lead.created_by) != str(user_id):
                    return False, None, 'You can only schedule meetings for your own leads'

            meeting = LeadMeeting(
                lead_id=lead_id,
                partner_id=user_id,
                meeting_type=data['meeting_type'],
                meeting_mode=data['meeting_mode'],
                meeting_link=data.get('meeting_link'),
                location=data.get('location'),
                meeting_date=data['meeting_date'],
                meeting_time=data['meeting_time'],
                duration_minutes=data['duration_minutes'],
                timezone=data.get('timezone'),
                notes=data.get('notes'),
                status='scheduled'
            )
            db.session.add(meeting)
            # Ensure counselling stage on meeting creation
            counselling_stage = PipelineStage.query.filter(func.lower(PipelineStage.name) == 'counselling').first()
            if counselling_stage and lead.pipeline_stage_id != counselling_stage.id:
                lead.pipeline_stage_id = counselling_stage.id
            db.session.commit()
            return True, meeting, 'Meeting created'
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)

    @staticmethod
    def get_meetings_by_lead(lead_id: str) -> List[Dict[str, Any]]:
        meetings = LeadMeeting.query.filter_by(lead_id=lead_id).order_by(LeadMeeting.meeting_date.desc(), LeadMeeting.meeting_time.desc()).all()
        return [MeetingService.serialize_meeting(m) for m in meetings]

    @staticmethod
    def update_meeting(meeting_id: str, data: Dict[str, Any]) -> Tuple[bool, Optional[LeadMeeting], str]:
        try:
            meeting = LeadMeeting.query.filter_by(id=meeting_id).first()
            if not meeting:
                return False, None, 'Meeting not found'
            for field in ['meeting_type', 'meeting_mode', 'meeting_link', 'location', 'meeting_date', 'meeting_time', 'duration_minutes', 'timezone', 'notes']:
                if field in data and data[field] is not None:
                    setattr(meeting, field, data[field])
            db.session.commit()
            return True, meeting, 'Meeting updated'
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)

    @staticmethod
    def update_status(meeting_id: str, status: str) -> Tuple[bool, Optional[LeadMeeting], str]:
        try:
            meeting = LeadMeeting.query.filter_by(id=meeting_id).first()
            if not meeting:
                return False, None, 'Meeting not found'
            meeting.status = status
            db.session.commit()
            return True, meeting, 'Status updated'
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)

    @staticmethod
    def delete_meeting(meeting_id: str) -> Tuple[bool, str]:
        try:
            meeting = LeadMeeting.query.filter_by(id=meeting_id).first()
            if not meeting:
                return False, 'Meeting not found'
            db.session.delete(meeting)
            db.session.commit()
            return True, 'Meeting deleted'
        except Exception as e:
            db.session.rollback()
            return False, str(e)
