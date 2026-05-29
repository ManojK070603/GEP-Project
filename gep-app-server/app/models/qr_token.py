from datetime import datetime
from uuid import UUID
import uuid
from sqlalchemy import Column, String, DateTime, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import relationship

from app.extensions import db


class QRToken(db.Model):
    """QR Token model for QR-based lead attribution."""

    __tablename__ = 'qr_tokens'

    # Primary key
    id = Column(PG_UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # The actual QR token (opaque, random, immutable)
    token = Column(String(128), unique=True, nullable=False, index=True)

    # Foreign key to user (for proper relationships)
    user_id = Column(PG_UUID(as_uuid=True), ForeignKey('users.id'), nullable=False, index=True)
    
    # GEP ID for convenience (denormalized for quick lookups)
    gep_id = Column(String(50), nullable=True, index=True)

    # Two lead capture links generated from the token
    gep_lead_capture_link = Column(String(500), nullable=False)
    gmi_lead_capture_link = Column(String(500), nullable=False)

    # Token lifecycle status (simplified - only ACTIVE or REVOKED)
    status = Column(
        Enum(
            'ACTIVE',      # Token is active and can be used
            'REVOKED',     # Token has been deactivated
            name='qr_token_status'
        ),
        nullable=False,
        default='ACTIVE'
    )

    # No expiry - tokens are permanent unless revoked
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(
        DateTime,
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
        nullable=False
    )

    # Relationships
    user = relationship('User', backref='qr_tokens')

    def __repr__(self):
        return f'<QRToken {self.token[:8]}... | GEP={self.gep_id} | status={self.status}>'
    
    def is_valid(self) -> bool:
        """Check if token is valid and active"""
        return self.status == 'ACTIVE'
