from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from app.announcements.services import AnnouncementService
from app.utils.response import success_response, error_response

announcements_bp = Blueprint('announcements', __name__)

@announcements_bp.route('/announcements', methods=['GET'])
@jwt_required()
def get_announcements():
    """
    GET /api/announcements
    Fetch latest announcements.
    """
    try:
        announcements = AnnouncementService.get_latest_announcements()
        return success_response(announcements, f'Found {len(announcements)} announcements')
    except Exception as e:
        return error_response(str(e), 500)

@announcements_bp.route('/announcements', methods=['POST'])
@jwt_required()
def create_announcement():
    """
    POST /api/announcements
    Create a new announcement.
    """
    try:
        data = request.get_json() or {}
        if not data.get('title') or not data.get('content'):
            return error_response('Title and content are required', 400)
            
        announcement = AnnouncementService.create_announcement(data)
        return success_response(announcement.to_dict(), 'Announcement created successfully', 200)
    except Exception as e:
        return error_response(str(e), 500)
