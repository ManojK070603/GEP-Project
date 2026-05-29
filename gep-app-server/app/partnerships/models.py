import uuid
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, DateTime, Text, Enum
import enum

from app.extensions import db

class PartnershipStatus(enum.Enum):
    PENDING = 'pending'
    APPROVED = 'approved'
    REJECTED = 'rejected'

class Partnership(db.Model):
    """Partnership model for managing external collaborations."""
    
    __tablename__ = 'partnerships'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    partner_name = Column(String(255), nullable=False)
    contact_person = Column(String(255), nullable=True)
    email = Column(String(255), nullable=True)
    phone = Column(String(50), nullable=True)
    qualification = Column(String(255), nullable=True)
    status = Column(Enum(PartnershipStatus), default=PartnershipStatus.PENDING)
    notes = Column(Text, nullable=True)
    user_id = Column(UUID(as_uuid=True), db.ForeignKey('users.id'), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationship
    user = db.relationship('User', backref=db.backref('partnerships', lazy=True))
    
    def to_dict(self):
        """Convert model instance to dictionary for JSON response."""
        return {
            'id': str(self.id),
            'user_id': str(self.user_id) if self.user_id else None,
            'partner_name': self.partner_name,
            'name': self.partner_name, # Map to name for frontend consistency
            'contact_person': self.contact_person,
            'email': self.email,
            'phone': self.phone,
            'qualification': self.qualification,
            'status': self.status.value,
            'notes': self.notes,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }
