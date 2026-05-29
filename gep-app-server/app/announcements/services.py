from app.extensions import db
from app.announcements.models import Announcement

class AnnouncementService:
    """Service for managing announcements."""
    
    @staticmethod
    def create_announcement(data: dict) -> Announcement:
        """Create a new general announcement."""
        announcement = Announcement(
            title=data.get('title'),
            content=data.get('content'),
            author=data.get('author')
        )
        
        db.session.add(announcement)
        db.session.commit()
        return announcement

    @staticmethod
    def get_latest_announcements() -> list:
        """Fetch latest announcements ordered by creation time."""
        announcements = Announcement.query.order_by(Announcement.created_at.desc()).all()
        return [a.to_dict() for a in announcements]
