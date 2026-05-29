import uuid
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, ForeignKey, DateTime, UniqueConstraint
from sqlalchemy.orm import relationship

from app.extensions import db

#junction table to map users to roles in a many-to-many relationship
class UserRole(db.Model):
    """Junction table for User-Role many-to-many relationship."""
    
    __tablename__ = 'user_roles'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False)
    role_id = Column(UUID(as_uuid=True), ForeignKey('roles.id'), nullable=False)
    assigned_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    assigned_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    expires_at = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship('User', foreign_keys=[user_id], back_populates='user_roles')
    role = relationship('Role', back_populates='user_roles')
    assigner = relationship('User', foreign_keys=[assigned_by])
    
    # Unique constraint to prevent duplicate user-role assignments
    __table_args__ = (
        UniqueConstraint('user_id', 'role_id', name='uq_user_role'),
    )
    
    def __init__(self, user_id: str, role_id: str, assigned_by: str = None, expires_at: datetime = None):
        """Initialize user role assignment."""
        self.user_id = user_id
        self.role_id = role_id
        self.assigned_by = assigned_by
        self.expires_at = expires_at
    
    @property
    def is_expired(self) -> bool:
        """Check if role assignment is expired."""
        if self.expires_at is None:
            return False
        return datetime.utcnow() > self.expires_at
    
    @property
    def is_active(self) -> bool:
        """Check if role assignment is active."""
        return not self.is_expired and self.role.is_active and self.user.is_active
    
    def to_dict(self) -> dict:
        """Convert user role to dictionary."""
        return {
            'id': str(self.id),
            'user_id': str(self.user_id),
            'role_id': str(self.role_id),
            'user_username': self.user.username if self.user else None,
            'role_name': self.role.name if self.role else None,
            'assigned_by': str(self.assigned_by) if self.assigned_by else None,
            'assigned_at': self.assigned_at.isoformat(),
            'expires_at': self.expires_at.isoformat() if self.expires_at else None,
            'is_expired': self.is_expired,
            'is_active': self.is_active,
            'created_at': self.created_at.isoformat()
        }
    
    def __repr__(self) -> str:
        return f'<UserRole user_id={self.user_id} role_id={self.role_id}>'