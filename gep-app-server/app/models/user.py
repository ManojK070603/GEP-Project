import enum
import uuid
from datetime import datetime, date
from typing import List, Optional
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy import Column, String, Boolean, DateTime, Date, Text, text, Enum
from sqlalchemy.orm import relationship
from app.extensions import db
from app.utils.hashing import hash_password, verify_password


class OnboardingStatus(str, enum.Enum):
    NOT_STARTED = "NOT_STARTED"
    DETAILS_COMPLETED = "DETAILS_COMPLETED"
    DOCS_UPLOADED = "DOCS_UPLOADED"
    OTP_PENDING = "OTP_PENDING"
    OTP_VERIFIED = "OTP_VERIFIED"
    TERMS_ACCEPTED = "TERMS_ACCEPTED"
    UNDER_REVIEW = "UNDER_REVIEW"
    APPROVED = "APPROVED"
    REJECTED = "REJECTED"


class KycStatus(enum.Enum):
    NOT_SUBMITTED = "NOT_SUBMITTED"
    UNDER_REVIEW = "UNDER_REVIEW"
    APPROVED = "APPROVED"
    REJECTED = "REJECTED"


class User(db.Model):
    """User model for authentication and authorization."""
    
    __tablename__ = 'users'
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    username = Column(String(80), unique=True, nullable=False, index=True)
    email = Column(String(120), unique=True, nullable=False, index=True)
    gmi_id = Column(String(100), unique=True, nullable=True, index=True)
    gep_id = Column(String(100), unique=True, nullable=True, index=True)
    password_hash = Column(String(255), nullable=True)
    first_name = Column(String(50), nullable=False)
    last_name = Column(String(50), nullable=False)
    is_active = Column(Boolean, default=False, nullable=False)    #default false
    onboarding_status = Column(
        Enum(
            OnboardingStatus,
            name="onboarding_status_enum",
            create_type=False,
            validate_strings=True
        ),
        default=OnboardingStatus.NOT_STARTED,
        server_default=text("'NOT_STARTED'"),
        nullable=False
    )
    kyc_status = Column(
        Enum(
            KycStatus,
            name="kyc_status_enum",
            create_type=False
        ),
        default=KycStatus.NOT_SUBMITTED,
        server_default=text("'NOT_SUBMITTED'"),
        nullable=False
    )

    lms_part_one = Column(Boolean, default=False, nullable=True)
    lms_part_two = Column(Boolean, default=False, nullable=True) 
    otp_verified = Column(Boolean, default=False, nullable=False, server_default=text("false"))
    terms_accepted = Column(Boolean, default=False, nullable=False, server_default=text("false"))
    has_entered_dashboard = Column(Boolean, default=False, nullable=False, server_default=text("false"))
    is_verified = Column(Boolean, default=False, nullable=False)
    is_superuser = Column(Boolean, default=False, nullable=False)
    is_password_set = Column(Boolean, default=False, nullable=False)
    last_login = Column(DateTime, nullable=True)
    failed_login_attempts = Column(db.Integer, default=0, nullable=False)
    locked_until = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    deleted_at = Column(DateTime, nullable=True)
    
    # Relationships
    user_roles = relationship('UserRole', foreign_keys='UserRole.user_id', back_populates='user', cascade='all, delete-orphan')
    audit_logs = relationship('AuditLog', back_populates='user', cascade='all, delete-orphan')
    
    def __init__(self, username: str, email: str, password: str = None, first_name: str = None, last_name: str = None, **kwargs):
        """Initialize user with hashed password."""
        self.username = username
        self.email = email
        self.password_hash = hash_password(password) if password else None
        self.first_name = first_name
        self.last_name = last_name
        for key, value in kwargs.items():
            setattr(self, key, value)
    
    def check_password(self, password: str) -> bool:
        """Check if provided password matches user's password."""
        return verify_password(password, self.password_hash)
    
    def set_password(self, password: str) -> None:
        """Set new password for user."""
        self.password_hash = hash_password(password)
        self.is_password_set = True
        self.is_active = True
    
    def get_roles(self) -> List['Role']:
        """Get all roles assigned to user."""
        from app.models.role import Role
        return [ur.role for ur in self.user_roles if ur.role.deleted_at is None]
    
    def get_permissions(self) -> List['Permission']:
        """Get all permissions for user through roles."""
        permissions = set()
        for role in self.get_roles():
            permissions.update(role.get_permissions())
        return list(permissions)
    
    def has_permission(self, permission_name: str) -> bool:
        """Check if user has specific permission."""
        if self.is_superuser:
            return True
        
        user_permissions = [p.name for p in self.get_permissions()]
        return permission_name in user_permissions
    
    def has_role(self, role_name: str) -> bool:
        """Check if user has specific role."""
        if self.is_superuser:
            return True
        
        user_roles = [r.name for r in self.get_roles()]
        return role_name in user_roles
    
    def is_account_locked(self) -> bool:
        """Check if account is locked due to failed login attempts."""
        if self.locked_until is None:
            return False
        return datetime.utcnow() < self.locked_until
    
    def soft_delete(self) -> None:
        """Soft delete user."""
        self.deleted_at = datetime.utcnow()
        self.is_active = False
    
    def restore(self) -> None:
        """Restore soft deleted user."""
        self.deleted_at = None
        self.is_active = True
    
    @property
    def full_name(self) -> str:
        """Get user's full name."""
        return f"{self.first_name} {self.last_name}"
    
    @property
    def is_deleted(self) -> bool:
        """Check if user is soft deleted."""
        return self.deleted_at is not None
    
    def to_dict(self) -> dict:
        """Convert user to dictionary."""
        return {
            'id': str(self.id),
            'username': self.username,
            'email': self.email,
            'first_name': self.first_name,
            'last_name': self.last_name,
            'full_name': self.full_name,
            'is_active': self.is_active,
            'is_verified': self.is_verified,
            'is_superuser': self.is_superuser,
            'onboarding_status': self.onboarding_status.value if hasattr(self.onboarding_status, 'value') else str(self.onboarding_status),
            'kyc_status': self.kyc_status.value if hasattr(self.kyc_status, 'value') else str(self.kyc_status),
            'last_login': self.last_login.isoformat() if self.last_login else None,
            'created_at': self.created_at.isoformat(),
            'updated_at': self.updated_at.isoformat(),
            'roles': [role.name for role in self.get_roles()]
        }
    
    def __repr__(self) -> str:
        return f'<User {self.username}>'