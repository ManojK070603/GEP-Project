from sqlalchemy import Column, String, Date, Time, Text, Integer, ForeignKey, DateTime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
from datetime import datetime
from app.extensions import db

class LeadMeeting(db.Model):
    __tablename__ = 'lead_meetings'
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    lead_id = Column(UUID(as_uuid=True), ForeignKey('leads.id'), nullable=False, index=True)
    partner_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False, index=True)
    meeting_type = Column(String(100), nullable=False)
    meeting_mode = Column(String(50), nullable=False)
    meeting_link = Column(String(255), nullable=True)
    location = Column(String(255), nullable=True)
    meeting_date = Column(Date, nullable=False)
    meeting_time = Column(Time, nullable=False)
    duration_minutes = Column(Integer, nullable=False)
    timezone = Column(String(64), nullable=True)
    notes = Column(Text, nullable=True)
    status = Column(String(50), nullable=False, default='scheduled')
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    lead = relationship('Lead')
    partner = relationship('User')
