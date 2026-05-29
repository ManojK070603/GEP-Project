from marshmallow import Schema, fields, validate, validates, ValidationError
from email_validator import validate_email, EmailNotValidError
import re

from app.utils.constants import MIN_PASSWORD_LENGTH, MAX_PASSWORD_LENGTH


class LoginSchema(Schema):
    """Schema for login request validation."""
    
    login = fields.Str(required=True, validate=validate.Length(min=1, max=120))
    password = fields.Str(required=True, validate=validate.Length(min=1, max=MAX_PASSWORD_LENGTH))
    remember_me = fields.Bool(missing=False)


class RegisterSchema(Schema):
    """Schema for user registration validation."""
    
    username = fields.Str(
        required=True,
        validate=validate.Length(min=3, max=80)
    )
    email = fields.Email(required=True, validate=validate.Length(max=120))
    password = fields.Str(
        required=True,
        validate=validate.Length(min=MIN_PASSWORD_LENGTH, max=MAX_PASSWORD_LENGTH)
    )
    confirm_password = fields.Str(required=True)
    first_name = fields.Str(required=True, validate=validate.Length(min=1, max=50))
    last_name = fields.Str(required=True, validate=validate.Length(min=1, max=50))
    
    @validates('username')
    def validate_username(self, value):
        """Validate username format."""
        if not re.match(r'^[a-zA-Z0-9_-]+$', value):
            raise ValidationError('Username can only contain letters, numbers, underscores, and hyphens')
    
    @validates('password')
    def validate_password(self, value):
        """Validate password strength."""
        if len(value) < MIN_PASSWORD_LENGTH:
            raise ValidationError(f'Password must be at least {MIN_PASSWORD_LENGTH} characters long')
        
        # Check for at least one uppercase letter
        if not re.search(r'[A-Z]', value):
            raise ValidationError('Password must contain at least one uppercase letter')
        
        # Check for at least one lowercase letter
        if not re.search(r'[a-z]', value):
            raise ValidationError('Password must contain at least one lowercase letter')
        
        # Check for at least one digit
        if not re.search(r'\d', value):
            raise ValidationError('Password must contain at least one digit')
        
        # Check for at least one special character
        if not re.search(r'[!@#$%^&*(),.?":{}|<>]', value):
            raise ValidationError('Password must contain at least one special character')
    
    def validate(self, data, **kwargs):
        """Cross-field validation."""
        errors = {}
        
        # Check password confirmation
        if data.get('password') != data.get('confirm_password'):
            errors['confirm_password'] = ['Passwords do not match']
        
        if errors:
            raise ValidationError(errors)
        
        return data


class RefreshTokenSchema(Schema):
    """Schema for token refresh validation."""
    
    refresh_token = fields.Str(required=True)


class ChangePasswordSchema(Schema):
    """Schema for password change validation."""
    
    current_password = fields.Str(required=True)
    new_password = fields.Str(
        required=True,
        validate=validate.Length(min=MIN_PASSWORD_LENGTH, max=MAX_PASSWORD_LENGTH)
    )
    confirm_password = fields.Str(required=True)
    
    @validates('new_password')
    def validate_new_password(self, value):
        """Validate new password strength."""
        if len(value) < MIN_PASSWORD_LENGTH:
            raise ValidationError(f'Password must be at least {MIN_PASSWORD_LENGTH} characters long')
        
        # Check for at least one uppercase letter
        if not re.search(r'[A-Z]', value):
            raise ValidationError('Password must contain at least one uppercase letter')
        
        # Check for at least one lowercase letter
        if not re.search(r'[a-z]', value):
            raise ValidationError('Password must contain at least one lowercase letter')
        
        # Check for at least one digit
        if not re.search(r'\d', value):
            raise ValidationError('Password must contain at least one digit')
        
        # Check for at least one special character
        if not re.search(r'[!@#$%^&*(),.?":{}|<>]', value):
            raise ValidationError('Password must contain at least one special character')
    
    def validate(self, data, **kwargs):
        """Cross-field validation."""
        errors = {}
        
        # Check password confirmation
        if data.get('new_password') != data.get('confirm_password'):
            errors['confirm_password'] = ['Passwords do not match']
        
        # Check that new password is different from current
        if data.get('current_password') == data.get('new_password'):
            errors['new_password'] = ['New password must be different from current password']
        
        if errors:
            raise ValidationError(errors)
        
        return data


class ForgotPasswordSchema(Schema):
    """Schema for forgot password request."""
    
    email = fields.Email(required=True, validate=validate.Length(max=120))


class ResetPasswordSchema(Schema):
    """Schema for password reset."""
    
    token = fields.Str(required=True)
    new_password = fields.Str(
        required=True,
        validate=validate.Length(min=MIN_PASSWORD_LENGTH, max=MAX_PASSWORD_LENGTH)
    )
    confirm_password = fields.Str(required=True)
    
    @validates('new_password')
    def validate_new_password(self, value):
        """Validate new password strength."""
        if len(value) < MIN_PASSWORD_LENGTH:
            raise ValidationError(f'Password must be at least {MIN_PASSWORD_LENGTH} characters long')
        
        # Check for at least one uppercase letter
        if not re.search(r'[A-Z]', value):
            raise ValidationError('Password must contain at least one uppercase letter')
        
        # Check for at least one lowercase letter
        if not re.search(r'[a-z]', value):
            raise ValidationError('Password must contain at least one lowercase letter')
        
        # Check for at least one digit
        if not re.search(r'\d', value):
            raise ValidationError('Password must contain at least one digit')
        
        # Check for at least one special character
        if not re.search(r'[!@#$%^&*(),.?":{}|<>]', value):
            raise ValidationError('Password must contain at least one special character')
    
    def validate(self, data, **kwargs):
        """Cross-field validation."""
        errors = {}
        
        # Check password confirmation
        if data.get('new_password') != data.get('confirm_password'):
            errors['confirm_password'] = ['Passwords do not match']
        
        if errors:
            raise ValidationError(errors)
        
        return data