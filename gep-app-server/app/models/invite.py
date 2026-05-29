from sqlalchemy import Column, String, DateTime, ForeignKey, Integer, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum
from datetime import datetime

from app.extensions import db

class UserType(enum.Enum):
    GEP_ADMIN = "gep_admin"
    SUPER_ADMIN = "super_admin"
    GEP_USER = "gep_user"

class TokenStatus(enum.Enum):
    PENDING = "PENDING"
    ACCEPTED = "ACCEPTED"
    EXPIRED = "EXPIRED"
    REVOKED = "REVOKED"

class invite_table(db.Model):
    """
    Table for the Invite Table
    """

    __tablename__ = 'invite_table'

    id = Column(UUID(as_uuid=True), primary_key = True, default=uuid.uuid4)
    email = Column(String(120), nullable=False, index=True)
    lead_id = Column(UUID(as_uuid=True), ForeignKey('leads.id'), nullable=True)  # Reference to lead
    role_id = Column(UUID(as_uuid=True), ForeignKey('roles.id'), nullable=False)  # ← Foreign key instead of enum
    invited_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    token_hash = Column(String(255), nullable=False)
    token_status = Column(Enum(TokenStatus), name="token_status", nullable=False, default=TokenStatus.PENDING)
    expires_at = Column(DateTime, nullable=False)
    accepted_at = Column(DateTime, nullable=True)
    created_at = Column(DateTime, nullable=False, default=datetime.utcnow)
    updated_at = Column( 
        DateTime, 
        nullable = False,
        default=datetime.utcnow,
        onupdate=datetime.utcnow
    )

    # Relationships
    inviter = relationship('User', backref='sent_invites', foreign_keys=[invited_by])   
    role = relationship('Role', backref='invites')  # ← Access the role details
    lead = relationship('Lead', backref='invites')  # ← Access the lead details

    
    def __repr__(self):
        return f'<Invite {self.email} ({self.role.value}) - Status: {self.token_status.value}>'