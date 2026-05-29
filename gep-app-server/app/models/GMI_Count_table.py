from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid

from app.extensions import db

class GMI_Count_table(db.Model):
    """
    Table for the GMI  Count
    """

    __tablename__ = 'gmi_count_table'

    id = Column(UUID(as_uuid=True), primary_key = True, default=uuid.uuid4)
    global_count = Column(Integer, nullable=False, default = 1)
    created_at = Column(DateTime, nullable=False, default=datetime.utcnow)
    updated_at = Column( 
        DateTime, 
        nullable = False,
        default=datetime.utcnow,
        onupdate=datetime.utcnow
    )