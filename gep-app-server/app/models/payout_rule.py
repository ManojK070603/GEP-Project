from datetime import datetime
from sqlalchemy import Column, String, DateTime, Text, Boolean, Numeric
from sqlalchemy.dialects.postgresql import UUID
import uuid

from app.extensions import db


class PayoutRule(db.Model):
    """Payout rule model for configurable reward rules."""
    
    __tablename__ = 'payout_rules'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    rule_key = Column(String(100), nullable=False, unique=True, index=True)
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=True)
    amount = Column(Numeric(15, 2), nullable=False)
    threshold = Column(Numeric(10, 0), nullable=True)
    is_active = Column(Boolean, nullable=False, default=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    def __repr__(self):
        return f'<PayoutRule {self.rule_key} - {self.amount}>'
    
    def to_dict(self):
        """Convert model to dictionary for JSON response."""
        return {
            'id': str(self.id),
            'rule_key': self.rule_key,
            'title': self.title,
            'description': self.description,
            'amount': float(self.amount) if self.amount else 0,
            'threshold': int(self.threshold) if self.threshold else None,
            'is_active': self.is_active,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }
