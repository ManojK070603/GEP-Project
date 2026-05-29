from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum

from app.extensions import db


class DocumentStatus(enum.Enum):
    PENDING = "PENDING"
    APPROVED = "APPROVED"
    REJECTED = "REJECTED"


class UserKycDocument(db.Model):
    """User KYC Documents model."""
    
    __tablename__ = 'user_kyc_documents'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    document_type = Column(String(100), nullable=False)
    file_path = Column(String(500), nullable=True)
    file_url = Column(String(1000), nullable=True)
    public_id = Column(String(500), nullable=True)
    resource_type = Column(String(100), nullable=True)
    status = Column(
        Enum(
            DocumentStatus,
            name="document_status_enum",
            create_type=False
        ),
        default=DocumentStatus.PENDING,
        nullable=False
    )
    rejection_reason = Column(String(500), nullable=True)
    uploaded_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship('User', backref='kyc_documents')
    
    def __repr__(self):
        return f'<UserKycDocument {self.document_type} for User {self.user_id}>'