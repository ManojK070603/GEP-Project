import uuid
from datetime import datetime
from sqlalchemy import Column, String, DateTime, Text, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.extensions import db


class LeadStageHistory(db.Model):
    """Model to track lead stage movement history."""
    
    __tablename__ = 'lead_stage_history'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    lead_id = Column(UUID(as_uuid=True), ForeignKey('leads.id', ondelete='CASCADE'), nullable=False)
    lead_name = Column(String(100), nullable=True)
    note = Column(Text, nullable=True)
    from_stage = Column(String(100), nullable=True)
    to_stage = Column(String(100), nullable=False)
    moved_by_user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    moved_by_name = Column(String(100), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    lead = relationship('Lead', backref='stage_history')
    moved_by_user = relationship('User', foreign_keys=[moved_by_user_id])
    
    def __repr__(self):
        return f'<LeadStageHistory {self.lead_id} {self.from_stage}→{self.to_stage}>'
