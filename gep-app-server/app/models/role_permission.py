import uuid
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, ForeignKey, DateTime, UniqueConstraint
from sqlalchemy.orm import relationship

from app.extensions import db


class RolePermission(db.Model):
    """Junction table for Role-Permission many-to-many relationship."""
    
    __tablename__ = 'role_permissions'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    role_id = Column(UUID(as_uuid=True), ForeignKey('roles.id'), nullable=False)
    permission_id = Column(UUID(as_uuid=True), ForeignKey('permissions.id'), nullable=False)
    assigned_by = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    assigned_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    role = relationship('Role', back_populates='role_permissions')
    permission = relationship('Permission', back_populates='role_permissions')
    assigner = relationship('User', foreign_keys=[assigned_by])
    
    # Unique constraint to prevent duplicate role-permission assignments
    __table_args__ = (
        UniqueConstraint('role_id', 'permission_id', name='uq_role_permission'),
    )
    
    def __init__(self, role_id: str, permission_id: str, assigned_by: str = None):
        """Initialize role permission assignment."""
        self.role_id = role_id
        self.permission_id = permission_id
        self.assigned_by = assigned_by
    
    @property
    def is_active(self) -> bool:
        """Check if role permission assignment is active."""
        return self.role.is_active and self.permission.is_active
    
    def to_dict(self) -> dict:
        """Convert role permission to dictionary."""
        return {
            'id': str(self.id),
            'role_id': str(self.role_id),
            'permission_id': str(self.permission_id),
            'role_name': self.role.name if self.role else None,
            'permission_name': self.permission.name if self.permission else None,
            'assigned_by': str(self.assigned_by) if self.assigned_by else None,
            'assigned_at': self.assigned_at.isoformat(),
            'is_active': self.is_active,
            'created_at': self.created_at.isoformat()
        }
    
    def __repr__(self) -> str:
        return f'<RolePermission role_id={self.role_id} permission_id={self.permission_id}>'