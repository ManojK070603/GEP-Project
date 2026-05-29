from datetime import datetime
from sqlalchemy import Column, String, DateTime, Text, ForeignKey, Numeric, JSON, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum

from app.extensions import db


class PayoutStatus(enum.Enum):
    """Payout request status enumeration."""
    pending = "pending"
    approved = "approved"
    rejected = "rejected"
    paid = "paid"


class PayoutRequest(db.Model):
    """Payout request model for approval workflow."""
    
    __tablename__ = 'payout_requests'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False, index=True)
    rule_key = Column(String(100), nullable=False, index=True)
    title = Column(String(255), nullable=False)
    amount = Column(Numeric(15, 2), nullable=False)
    month = Column(Numeric(2, 0), nullable=False)
    year = Column(Numeric(4, 0), nullable=False)
    status = Column(
        Enum(PayoutStatus, values_callable=lambda x: [e.value for e in x]), 
        nullable=False, 
        default=PayoutStatus.pending, 
        index=True
    )
    proof_data = Column(JSON, nullable=True)
    admin_notes = Column(Text, nullable=True)
    approved_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    approved_at = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship('User', foreign_keys=[user_id], backref='payout_requests')
    approved_by_user = relationship('User', foreign_keys=[approved_by], backref='approved_payouts')
    
    __table_args__ = (
        db.UniqueConstraint('user_id', 'rule_key', 'month', 'year', name='uq_user_rule_month_year'),
    )
    
    def __repr__(self):
        return f'<PayoutRequest {self.id} - {self.title} - {self.status}>'
    
    def to_dict(self):
        """Convert model to dictionary for JSON response."""
        from app.models.user import User
        
        user_name = None
        if self.user:
            user_name = f"{(self.user.first_name or '').strip()} {(self.user.last_name or '').strip()}".strip()
            user_name = user_name if user_name else "Unknown"
        
        approved_by_name = None
        if self.approved_by_user:
            approved_by_name = f"{(self.approved_by_user.first_name or '').strip()} {(self.approved_by_user.last_name or '').strip()}".strip()
            approved_by_name = approved_by_name if approved_by_name else None
        
        return {
            'id': str(self.id),
            'user_id': str(self.user_id),
            'user_name': user_name,
            'rule_key': self.rule_key,
            'title': self.title,
            'amount': float(self.amount) if self.amount else 0,
            'month': int(self.month) if self.month else None,
            'year': int(self.year) if self.year else None,
            'status': self.status.value if isinstance(self.status, PayoutStatus) else self.status,
            'proof_data': self.proof_data,
            'admin_notes': self.admin_notes,
            'approved_by': str(self.approved_by) if self.approved_by else None,
            'approved_by_name': approved_by_name,
            'approved_at': self.approved_at.isoformat() if self.approved_at else None,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }
