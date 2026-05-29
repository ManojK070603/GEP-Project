import uuid
from datetime import datetime
from typing import List, Optional
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, Boolean, DateTime, Text, ForeignKey
from sqlalchemy.orm import relationship

from app.extensions import db
# this table is for defining the roles in the RBAC system ie admin, user, superadmin etc

class Role(db.Model):
    """Role model for RBAC system."""
    
    __tablename__ = 'roles'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(80), unique=True, nullable=False, index=True)
    display_name = Column(String(120), nullable=False)
    description = Column(Text, nullable=True)
    is_active = Column(Boolean, default=True, nullable=False)
    is_system_role = Column(Boolean, default=False, nullable=False)
    parent_id = Column(UUID(as_uuid=True), ForeignKey('roles.id'), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    deleted_at = Column(DateTime, nullable=True)
    
    # Self-referential relationship for hierarchical roles
    parent = relationship('Role', remote_side=[id], backref='children')
    
    # Relationships
    user_roles = relationship('UserRole', back_populates='role', cascade='all, delete-orphan')
    role_permissions = relationship('RolePermission', back_populates='role', cascade='all, delete-orphan')
    
    def __init__(self, name: str, display_name: str, description: str = None, **kwargs):
        """Initialize role."""
        self.name = name
        self.display_name = display_name
        self.description = description
        for key, value in kwargs.items():
            setattr(self, key, value)
    
    def get_permissions(self) -> List['Permission']:
        """Get all permissions assigned to role."""
        from app.models.permission import Permission
        permissions = [rp.permission for rp in self.role_permissions if rp.permission.deleted_at is None]
        
        # Include permissions from parent roles (hierarchical)
        if self.parent:
            permissions.extend(self.parent.get_permissions())
        
        return list(set(permissions))  # Remove duplicates
    
    def has_permission(self, permission_name: str) -> bool:
        """Check if role has specific permission."""
        role_permissions = [p.name for p in self.get_permissions()]
        return permission_name in role_permissions
    
    def add_permission(self, permission: 'Permission') -> None:
        """Add permission to role."""
        from app.models.role_permission import RolePermission
        
        # Check if permission already exists
        existing = db.session.query(RolePermission).filter_by(
            role_id=self.id,
            permission_id=permission.id
        ).first()
        
        if not existing:
            role_permission = RolePermission(role_id=self.id, permission_id=permission.id)
            db.session.add(role_permission)
    
    def remove_permission(self, permission: 'Permission') -> None:
        """Remove permission from role."""
        from app.models.role_permission import RolePermission
        
        role_permission = db.session.query(RolePermission).filter_by(
            role_id=self.id,
            permission_id=permission.id
        ).first()
        
        if role_permission:
            db.session.delete(role_permission)
    
    def get_users(self) -> List['User']:
        """Get all users assigned to role."""
        from app.models.user import User
        return [ur.user for ur in self.user_roles if ur.user.deleted_at is None]
    
    def get_all_child_roles(self) -> List['Role']:
        """Get all child roles recursively."""
        child_roles = []
        for child in self.children:
            if child.deleted_at is None:
                child_roles.append(child)
                child_roles.extend(child.get_all_child_roles())
        return child_roles
    
    def get_hierarchy_path(self) -> List[str]:
        """Get role hierarchy path."""
        path = [self.name]
        current = self.parent
        while current:
            path.insert(0, current.name)
            current = current.parent
        return path
    
    def soft_delete(self) -> None:
        """Soft delete role."""
        self.deleted_at = datetime.utcnow()
        self.is_active = False
    
    def restore(self) -> None:
        """Restore soft deleted role."""
        self.deleted_at = None
        self.is_active = True
    
    @property
    def is_deleted(self) -> bool:
        """Check if role is soft deleted."""
        return self.deleted_at is not None
    
    def to_dict(self) -> dict:
        """Convert role to dictionary."""
        return {
            'id': str(self.id),
            'name': self.name,
            'display_name': self.display_name,
            'description': self.description,
            'is_active': self.is_active,
            'is_system_role': self.is_system_role,
            'parent_id': str(self.parent_id) if self.parent_id else None,
            'parent_name': self.parent.name if self.parent else None,
            'hierarchy_path': self.get_hierarchy_path(),
            'permissions': [p.name for p in self.get_permissions()],
            'created_at': self.created_at.isoformat(),
            'updated_at': self.updated_at.isoformat()
        }
    
    def __repr__(self) -> str:
        return f'<Role {self.name}>'