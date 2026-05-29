from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db


class GepPartnerPipeline(db.Model):
    """GEP Partner Pipeline model."""
    
    __tablename__ = "gep_partner_pipeline"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), unique=True, nullable=False)
    stage = Column(String(50), nullable=False, default="WATCHLIST")
    notes = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship('User', backref='gep_pipeline')

    def __repr__(self):
        return f'<GepPartnerPipeline User:{self.user_id} Stage:{self.stage}>'
