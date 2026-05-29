
from datetime import datetime, timedelta
from sqlalchemy import Column, String, DateTime, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
import uuid
import random

from app.extensions import db

class OTP(db.Model):
    """One-Time Password model for KYC verification."""
    
    __tablename__ = 'otps'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    code = Column(String(6), nullable=False)
    purpose = Column(String(50), nullable=False, default='KYC_VERIFICATION')
    expires_at = Column(DateTime, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    verified_at = Column(DateTime, nullable=True)
    
    def __init__(self, user_id, purpose='KYC_VERIFICATION', expiry_minutes=10):
        self.user_id = user_id
        self.purpose = purpose
        self.code = ''.join([str(random.randint(0, 9)) for _ in range(6)])
        self.expires_at = datetime.utcnow() + timedelta(minutes=expiry_minutes)
        
    def is_valid(self):
        return self.verified_at is None and self.expires_at > datetime.utcnow()
    
    def __repr__(self):
        return f'<OTP {self.code} for User {self.user_id}>'
