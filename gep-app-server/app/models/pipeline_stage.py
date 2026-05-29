from datetime import datetime
from sqlalchemy import Column, String, Integer, DateTime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db


class PipelineStage(db.Model):
    """Pipeline Stage model for lead stages."""
    
    __tablename__ = 'pipeline_stages'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(100), nullable=False, index=True)
    order_no = Column(Integer, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    leads = relationship('Lead', back_populates='pipeline_stage')
    
    def __repr__(self):
        return f'<PipelineStage {self.name}>'
