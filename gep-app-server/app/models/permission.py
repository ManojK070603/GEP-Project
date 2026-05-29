import uuid
from datetime import datetime
from typing import List
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, Boolean, DateTime, Text
from sqlalchemy.orm import relationship

from app.extensions import db


class Permission(db.Model):
    """Permission model for RBAC system."""
    
    __tablename__ = 'permissions'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(120), unique=True, nullable=False, index=True)
    resource = Column(String(80), nullable=False, index=True)
    action = Column(String(80), nullable=False, index=True)
    description = Column(Text, nullable=True)
    is_active = Column(Boolean, default=True, nullable=False)
    is_system_permission = Column(Boolean, default=False, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    deleted_at = Column(DateTime, nullable=True)
    
    # Relationships
    role_permissions = relationship('RolePermission', back_populates='permission', cascade='all, delete-orphan')
    
    def __init__(self, name: str, resource: str, action: str, description: str = None, **kwargs):
        """Initialize permission."""
        self.name = name
        self.resource = resource
        self.action = action
        self.description = description
        for key, value in kwargs.items():
            setattr(self, key, value)
    
    @classmethod
    def create_from_resource_action(cls, resource: str, action: str, description: str = None, **kwargs):
        """Create permission from resource and action."""
        name = f"{resource}:{action}"
        return cls(name=name, resource=resource, action=action, description=description, **kwargs)
    
    def get_roles(self) -> List['Role']:
        """Get all roles that have this permission."""
        from app.models.role import Role
        return [rp.role for rp in self.role_permissions if rp.role.deleted_at is None]
    
    def get_users(self) -> List['User']:
        """Get all users that have this permission through roles."""
        users = set()
        for role in self.get_roles():
            users.update(role.get_users())
        return list(users)
    
    def soft_delete(self) -> None:
        """Soft delete permission."""
        self.deleted_at = datetime.utcnow()
        self.is_active = False
    
    def restore(self) -> None:
        """Restore soft deleted permission."""
        self.deleted_at = None
        self.is_active = True
    
    @property
    def is_deleted(self) -> bool:
        """Check if permission is soft deleted."""
        return self.deleted_at is not None
    
    @staticmethod
    def parse_permission_name(permission_name: str) -> tuple:
        """Parse permission name into resource and action."""
        if ':' not in permission_name:
            raise ValueError("Permission name must be in format 'resource:action'")
        
        parts = permission_name.split(':', 1)
        return parts[0], parts[1]
    
    @staticmethod
    def validate_permission_format(permission_name: str) -> bool:
        """Validate permission name format."""
        try:
            Permission.parse_permission_name(permission_name)
            return True
        except ValueError:
            return False
    
    def to_dict(self) -> dict:
        """Convert permission to dictionary."""
        return {
            'id': str(self.id),
            'name': self.name,
            'resource': self.resource,
            'action': self.action,
            'description': self.description,
            'is_active': self.is_active,
            'is_system_permission': self.is_system_permission,
            'roles': [role.name for role in self.get_roles()],
            'created_at': self.created_at.isoformat(),
            'updated_at': self.updated_at.isoformat()
        }
    
    def __repr__(self) -> str:
        return f'<Permission {self.name}>'