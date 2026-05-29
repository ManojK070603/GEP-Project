from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum

from app.extensions import db


class LeadType(enum.Enum):
    """Lead type enumeration."""
    STUDENT = "STUDENT"
    GEP = "GEP"


class InviteStatus(enum.Enum):
    """Invite status enumeration."""
    NOT_INVITED = "NOT_INVITED"
    INVITED = "INVITED"
    ACCEPTED = "ACCEPTED"


class Lead(db.Model):
    """Lead (Master) model for CRM."""
    
    __tablename__ = 'leads'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    gep_id = Column(UUID(as_uuid=True), ForeignKey('users.id', ondelete='SET NULL'), nullable=True, index=True)
    lead_type = Column(Enum(LeadType), nullable=False, index=True)
    qr_token = Column(String(128), ForeignKey('qr_tokens.token'), nullable=True, index=True)
    name = Column(String(100), nullable=False, index=True)
    email = Column(String(120), nullable=True, index=True)
    mobile = Column(String(20), nullable=True, index=True)
    pipeline_stage_id = Column(UUID(as_uuid=True), ForeignKey('pipeline_stages.id'), nullable=True)
    created_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    assigned_to = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    invite_status = Column(Enum(InviteStatus), nullable=True, default=InviteStatus.NOT_INVITED)
    invite_sent_at = Column(DateTime, nullable=True)
    invite_token = Column(String(128), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    pipeline_stage = relationship('PipelineStage', back_populates='leads')
    created_by_user = relationship('User', foreign_keys=[created_by], backref='leads_created')
    assigned_to_user = relationship('User', foreign_keys=[assigned_to], backref='leads_assigned')
    student_lead_details = relationship('StudentLeadDetail', back_populates='lead', cascade='all, delete-orphan', uselist=False)
    gep_lead_details = relationship('GepLeadDetail', back_populates='lead', cascade='all, delete-orphan', uselist=False)
    qr_token_rel = relationship('QRToken', foreign_keys=[qr_token])

    def __repr__(self):
        return f'<Lead {self.name} ({self.lead_type.value})>'
