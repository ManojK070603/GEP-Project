import uuid
from datetime import datetime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, DateTime, Text, ForeignKey, JSON
from sqlalchemy.orm import relationship

from app.extensions import db


class AuditLog(db.Model):
    """Audit log model for tracking security and system events."""
    
    __tablename__ = 'audit_logs'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=True)
    action = Column(String(100), nullable=False, index=True)
    resource_type = Column(String(50), nullable=False, index=True)
    resource_id = Column(String(100), nullable=True, index=True)
    ip_address = Column(String(45), nullable=True, index=True)
    user_agent = Column(Text, nullable=True)
    request_id = Column(String(100), nullable=True, index=True)
    status = Column(String(20), nullable=False, index=True)  # SUCCESS, FAILURE, ERROR
    details = Column(JSON, nullable=True)
    error_message = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False, index=True)
    
    # Relationships
    user = relationship('User', back_populates='audit_logs')
    
    def __init__(self, action: str, resource_type: str, status: str, **kwargs):
        """Initialize audit log entry."""
        self.action = action
        self.resource_type = resource_type
        self.status = status
        for key, value in kwargs.items():
            setattr(self, key, value)
    
    @classmethod
    def log_login_attempt(cls, username: str, ip_address: str, user_agent: str, 
                         status: str, user_id: str = None, error_message: str = None,
                         request_id: str = None):
        """Log login attempt."""
        log_entry = cls(
            action='LOGIN_ATTEMPT',
            resource_type='USER',
            resource_id=username,
            user_id=user_id,
            ip_address=ip_address,
            user_agent=user_agent,
            status=status,
            error_message=error_message,
            request_id=request_id,
            details={'username': username}
        )
        db.session.add(log_entry)
        return log_entry
    
    @classmethod
    def log_logout(cls, user_id: str, ip_address: str, user_agent: str, request_id: str = None):
        """Log logout event."""
        log_entry = cls(
            action='LOGOUT',
            resource_type='USER',
            resource_id=str(user_id),
            user_id=user_id,
            ip_address=ip_address,
            user_agent=user_agent,
            status='SUCCESS',
            request_id=request_id
        )
        db.session.add(log_entry)
        return log_entry
    
    @classmethod
    def log_role_assignment(cls, user_id: str, role_id: str, assigned_by: str, 
                           action: str, ip_address: str, request_id: str = None):
        """Log role assignment/removal."""
        log_entry = cls(
            action=f'ROLE_{action.upper()}',
            resource_type='USER_ROLE',
            resource_id=str(user_id),
            user_id=assigned_by,
            ip_address=ip_address,
            status='SUCCESS',
            request_id=request_id,
            details={
                'target_user_id': str(user_id),
                'role_id': str(role_id),
                'action': action
            }
        )
        db.session.add(log_entry)
        return log_entry
    
    @classmethod
    def log_permission_change(cls, role_id: str, permission_id: str, assigned_by: str,
                             action: str, ip_address: str, request_id: str = None):
        """Log permission assignment/removal."""
        log_entry = cls(
            action=f'PERMISSION_{action.upper()}',
            resource_type='ROLE_PERMISSION',
            resource_id=str(role_id),
            user_id=assigned_by,
            ip_address=ip_address,
            status='SUCCESS',
            request_id=request_id,
            details={
                'role_id': str(role_id),
                'permission_id': str(permission_id),
                'action': action
            }
        )
        db.session.add(log_entry)
        return log_entry
    
    @classmethod
    def log_access_denied(cls, user_id: str, resource_type: str, resource_id: str,
                         required_permission: str, ip_address: str, request_id: str = None):
        """Log access denied event."""
        log_entry = cls(
            action='ACCESS_DENIED',
            resource_type=resource_type,
            resource_id=resource_id,
            user_id=user_id,
            ip_address=ip_address,
            status='FAILURE',
            request_id=request_id,
            details={
                'required_permission': required_permission,
                'resource_type': resource_type,
                'resource_id': resource_id
            }
        )
        db.session.add(log_entry)
        return log_entry
    
    @classmethod
    def log_user_action(cls, user_id: str, action: str, resource_type: str,
                       resource_id: str = None, ip_address: str = None,
                       status: str = 'SUCCESS', details: dict = None,
                       request_id: str = None):
        """Log general user action."""
        log_entry = cls(
            action=action,
            resource_type=resource_type,
            resource_id=resource_id,
            user_id=user_id,
            ip_address=ip_address,
            status=status,
            request_id=request_id,
            details=details or {}
        )
        db.session.add(log_entry)
        return log_entry
    
    def to_dict(self) -> dict:
        """Convert audit log to dictionary."""
        return {
            'id': str(self.id),
            'user_id': str(self.user_id) if self.user_id else None,
            'username': self.user.username if self.user else None,
            'action': self.action,
            'resource_type': self.resource_type,
            'resource_id': self.resource_id,
            'ip_address': self.ip_address,
            'user_agent': self.user_agent,
            'request_id': self.request_id,
            'status': self.status,
            'details': self.details,
            'error_message': self.error_message,
            'created_at': self.created_at.isoformat()
        }
    
    def __repr__(self) -> str:
        return f'<AuditLog {self.action} {self.status}>'