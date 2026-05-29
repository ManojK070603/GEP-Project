from marshmallow import Schema, fields


class LoginUserResponseSchema(Schema):
    """Minimal user data returned on login."""
    id = fields.Str(required=True)
    name = fields.Str(required=True)
    role = fields.Str(required=True)


class LoginResponseSchema(Schema):
    """Standard OAuth2-style login response."""
    access_token = fields.Str(required=True)
    token_type = fields.Str(required=True, dump_default="Bearer")
    expires_in = fields.Int(required=True)
    user = fields.Nested(LoginUserResponseSchema, required=True)


class TokenRefreshResponseSchema(Schema):
    """Token refresh response - only tokens, no user data."""
    access_token = fields.Str(required=True)
    token_type = fields.Str(required=True, dump_default="Bearer")
    expires_in = fields.Int(required=True)


class UserProfileResponseSchema(Schema):
    """Full user profile for /users/me endpoint."""
    id = fields.Str(required=True)
    username = fields.Str(required=True)
    email = fields.Str(required=True)
    first_name = fields.Str(required=True)
    last_name = fields.Str(required=True)
    full_name = fields.Str(required=True)
    is_active = fields.Bool(required=True)
    is_verified = fields.Bool(required=True)
    is_superuser = fields.Bool(required=True)
    last_login = fields.Str(allow_none=True)
    created_at = fields.Str(allow_none=True)
    updated_at = fields.Str(allow_none=True)
    roles = fields.List(fields.Str(), required=True)
    onboarding_status = fields.Str(required=True)
    kyc_status = fields.Str(required=True)
    otp_verified = fields.Bool(required=True)
    terms_accepted = fields.Bool(required=True)
    has_rejected_documents = fields.Bool(required=True)
    rejected_documents = fields.List(fields.Dict(), required=False)
    lms_part_one = fields.Bool(allow_none=True)
    lms_part_two = fields.Bool(allow_none=True)
    gep_id = fields.Str(allow_none=True)
    gmi_id = fields.Str(allow_none=True)


class AuthResponseSerializer:
    """Serializer for auth responses."""

    @staticmethod
    def serialize_login_response(user, tokens, expires_in):
        """Serialize login response with minimal user data."""
        roles = [role.name for role in user.get_roles()]
        primary_role = roles[0] if roles else "user"

        from app.models.user_kyc_document import UserKycDocument, DocumentStatus
        documents = UserKycDocument.query.filter_by(user_id=user.id).all()
        rejected_docs = [
            {
                "document_type": doc.document_type,
                "rejection_reason": doc.rejection_reason
            } for doc in documents if doc.status.name == "REJECTED"
        ]

        return {
            "access_token": tokens["access_token"],
            "token_type": "Bearer",
            "expires_in": expires_in,
            "user": {
                "id": str(user.id),
                "name": user.username,
                "role": primary_role,
                "user_type": primary_role,
                "is_superuser": user.is_superuser,
                "is_password_set": user.is_password_set,
                "first_time": not user.is_password_set,
                "kyc_status": user.kyc_status.value if hasattr(user.kyc_status, 'value') else str(user.kyc_status),
                "onboarding_status": user.onboarding_status.value if hasattr(user, "onboarding_status") and user.onboarding_status and hasattr(user.onboarding_status, 'value') else str(user.onboarding_status),
                "otp_verified": getattr(user, "otp_verified", False),
                "terms_accepted": getattr(user, "terms_accepted", False),
                "has_entered_dashboard": getattr(user, "has_entered_dashboard", False),
                "has_rejected_documents": len(rejected_docs) > 0,
                "rejected_documents": rejected_docs
            },
        }

    @staticmethod
    def serialize_refresh_response(tokens, expires_in):
        """Serialize token refresh response - tokens only."""
        return {
            "access_token": tokens["access_token"],
            "token_type": "Bearer",
            "expires_in": expires_in,
        }

    @staticmethod
    def serialize_user_profile(user):
        """Serialize full user profile safely."""

        return {
            "id": str(user.id),
            "username": user.username,
            "email": user.email,
            "first_name": user.first_name,
            "last_name": user.last_name,
            "full_name": getattr(user, "full_name", f"{user.first_name} {user.last_name}"),
            "is_active": user.is_active,
            "is_verified": user.is_verified,
            "is_superuser": user.is_superuser,
            "last_login": user.last_login.isoformat() if user.last_login else None,
            "created_at": user.created_at.isoformat() if user.created_at else None,
            "updated_at": user.updated_at.isoformat() if user.updated_at else None,
            "roles": [role.name for role in user.get_roles()],
            "user_type": [role.name for role in user.get_roles()][0] if user.get_roles() else "user",
            "onboarding_status": user.onboarding_status.value if hasattr(user, "onboarding_status") and user.onboarding_status and hasattr(user.onboarding_status, 'value') else str(user.onboarding_status),
            "kyc_status": user.kyc_status.value if hasattr(user.kyc_status, 'value') else str(user.kyc_status),
            "otp_verified": getattr(user, "otp_verified", False),
            "terms_accepted": getattr(user, "terms_accepted", False),
            "has_entered_dashboard": getattr(user, "has_entered_dashboard", False),
            "has_rejected_documents": any(d.status.name == "REJECTED" for d in user.kyc_documents) if hasattr(user, "kyc_documents") else False,
            "rejected_documents": [
                {
                    "document_type": d.document_type,
                    "rejection_reason": d.rejection_reason
                } for d in user.kyc_documents if d.status.name == "REJECTED"
            ] if hasattr(user, "kyc_documents") else [],
            "is_password_set": user.is_password_set,
            "lms_part_one": getattr(user, "lms_part_one", None),
            "lms_part_two": getattr(user, "lms_part_two", None),
            "gep_id": getattr(user, "gep_id", None),
            "gmi_id": getattr(user, "gmi_id", None),
        }