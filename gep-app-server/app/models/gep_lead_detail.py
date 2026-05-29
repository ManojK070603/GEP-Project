from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db


class GepLeadDetail(db.Model):
    """GEP Lead Details model."""
    
    __tablename__ = 'gep_lead_details'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    lead_id = Column(UUID(as_uuid=True), ForeignKey('leads.id'), unique=True, nullable=False)
    current_occupation = Column(String(200), nullable=True)
    city = Column(String(100), nullable=True)
    highest_qualification = Column(String(100), nullable=True)
    daily_time_dedication = Column(String(100), nullable=True)  
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    lead = relationship('Lead', back_populates='gep_lead_details')
    
    def __repr__(self):
        return f'<GepLeadDetail for Lead {self.lead_id}>'
