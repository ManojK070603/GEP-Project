from datetime import datetime
from typing import Dict, Any, Tuple, Optional
from app.extensions import db
from app.models.user import User, OnboardingStatus
from app.models.invite import invite_table, TokenStatus
from app.models.user_role import UserRole
from app.auth.services import AuthService


class InviteService:
    """Service for handling invite validation and acceptance."""
    
    @staticmethod
    def validate_invite_token(token: str) -> Tuple[bool, Optional[Dict[str, Any]], str]:
        """Validate invite token and return user data."""
        try:
            # Find invite with this token
            invite = invite_table.query.filter_by(token_hash=token).first()
            
            if not invite:
                return False, None, "Invalid or expired invite link"
            
            # Check invite status
            if invite.token_status != TokenStatus.PENDING:
                return False, None, "Invite link is no longer valid"
            
            # Check if expired
            if invite.expires_at < datetime.utcnow():
                return False, None, "Invite link has expired"
            
            # Return user data from invite
            invite_data = {
                'email': invite.email,
                'name': invite.email.split('@')[0].title(),
                'phone': 'N/A',
                'course_interest': 'GEP Program'
            }
            
            return True, invite_data, "Token validated successfully"
            
        except Exception as e:
            return False, None, f"Token validation failed: {str(e)}"
    
    @staticmethod
    def accept_invite(token: str, password: str) -> Tuple[bool, Optional[Dict[str, Any]], str]:
        """Accept invite and create user account."""
        try:
            # Validate token first
            success, invite_data, message = InviteService.validate_invite_token(token)
            if not success:
                return False, None, message
            
            # Get invite
            invite = invite_table.query.filter_by(token_hash=token).first()
            
            # Check if user already exists
            existing_user = User.query.filter_by(email=invite.email, deleted_at=None).first()
            if existing_user:
                # If user exists but hasn't set password, allow password setting
                if existing_user.password_hash is None:
                    existing_user.set_password(password)
                    existing_user.is_active = True
                    
                    # Update invite status
                    invite.token_status = TokenStatus.ACCEPTED
                    invite.accepted_at = datetime.utcnow()
                    
                    db.session.commit()
                    
                    # Generate auth tokens
                    tokens = AuthService.create_user_tokens(existing_user)
                    return True, tokens, "Password set successfully"
                else:
                    return False, None, "User account already exists with password set"
            
            # Create user account
            user = User(
                username=invite.email,
                email=invite.email,
                password=password,
                first_name=invite.email.split('@')[0].title(),
                last_name='',
                is_active=True,
                onboarding_status=OnboardingStatus.NOT_STARTED
            )
            
            db.session.add(user)
            db.session.flush()
            
            # Update invite status
            invite.token_status = TokenStatus.ACCEPTED
            invite.accepted_at = datetime.utcnow()
            
            # Assign role from invite
            user_role = UserRole(
                user_id=user.id,
                role_id=invite.role_id,
                assigned_by=invite.invited_by
            )
            db.session.add(user_role)
            
            db.session.commit()
            
            # Generate auth tokens
            tokens = AuthService.create_user_tokens(user)
            
            return True, tokens, "Account created successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, f"Account creation failed: {str(e)}"