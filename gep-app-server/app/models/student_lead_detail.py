from datetime import datetime
from sqlalchemy import Column, String, Float, Integer, DateTime, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db


class StudentLeadDetail(db.Model):
    """Student Lead Details model."""
    
    __tablename__ = 'student_lead_details'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    lead_id = Column(UUID(as_uuid=True), ForeignKey('leads.id'), unique=True, nullable=False)
    country_interested = Column(String(100), nullable=True)
    level_of_study = Column(String(100), nullable=True)
    current_cgpa = Column(Float, nullable=True)
    college_name = Column(String(200), nullable=True)
    graduation_year = Column(Integer, nullable=True)
    intake = Column(String(100), nullable=True)
    budget = Column(String(100), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    lead = relationship('Lead', back_populates='student_lead_details')
    
    def __repr__(self):
        return f'<StudentLeadDetail for Lead {self.lead_id}>'
