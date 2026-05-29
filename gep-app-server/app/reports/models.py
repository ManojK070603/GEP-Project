import uuid
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, DateTime, Text, Float

from app.extensions import db

class ActivityReport(db.Model):
    """Activity report model for indoor, outdoor, and task activities."""
    
    __tablename__ = 'activity_reports'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    type = Column(String(50), nullable=False)  # indoor, outdoor, task
    activity_type = Column(String(100), nullable=True)
    institution = Column(String(255), nullable=True)
    purpose = Column(Text, nullable=True)
    outcome = Column(Text, nullable=True)
    time_spent = Column(Float, nullable=True)
    image_url = Column(String(500), nullable=True)
    user_id = Column(UUID(as_uuid=True), db.ForeignKey('users.id'), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationship
    user = db.relationship('User', backref=db.backref('activity_reports', lazy=True))
    
    def to_dict(self):
        """Convert model instance to dictionary for JSON response."""
        return {
            'id': str(self.id),
            'user_id': str(self.user_id) if self.user_id else None,
            'type': self.type,
            'activity_type': self.activity_type,
            'institution': self.institution,
            'purpose': self.purpose,
            'outcome': self.outcome,
            'time_spent': self.time_spent,
            'image_url': self.image_url,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }
