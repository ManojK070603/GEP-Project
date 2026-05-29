from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db


class Payment(db.Model):
    """Payment model for tracking payments to GEP partners."""
    
    __tablename__ = 'payments'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_id = Column(UUID(as_uuid=True), ForeignKey('leads.id'), nullable=False, index=True)
    student_name = Column(String(255), nullable=False)
    gep_lead_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False, index=True)
    gep_lead_name = Column(String(255), nullable=False)
    amount = Column(db.Float, nullable=False)
    notes = Column(Text, nullable=True)
    status = Column(String(20), nullable=False, server_default='pending')
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    created_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    
    # Relationships
    student = relationship('Lead', foreign_keys=[student_id], backref='payments_as_student')
    gep_lead = relationship('User', foreign_keys=[gep_lead_id], backref='payments_as_gep')
    created_by_user = relationship('User', foreign_keys=[created_by], backref='payments_created')
    
    def __repr__(self):
        return f'<Payment {self.id} - {self.amount} to {self.gep_lead_name}>'
