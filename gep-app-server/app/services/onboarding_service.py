
import os
import uuid
import cloudinary
import cloudinary.uploader
import io
from PIL import Image
from datetime import datetime, date
from typing import Dict, Any, Tuple, Optional, List
from werkzeug.datastructures import FileStorage
from werkzeug.utils import secure_filename
from flask import current_app

from app.extensions import db
from app.models.user import User, OnboardingStatus, KycStatus
from app.models.user_kyc_document import UserKycDocument, DocumentStatus
from app.models.user_details import UserDetails
from app.models.otp import OTP
from app.utils.email import send_email

# Configure Cloudinary
cloudinary.config(
    cloud_name=os.environ.get("CLOUDINARY_CLOUD_NAME", "dqy0z4rib"),
    secure=True
)

class OnboardingService:
    """Service for handling user onboarding data and file uploads."""
    
    ALLOWED_EXTENSIONS = {'pdf', 'jpg', 'jpeg', 'png'}
    MAX_FILE_SIZE = 10 * 1024 * 1024  # 10MB limit for Cloudinary upload
    COMPRESS_THRESHOLD = 8 * 1024 * 1024 # Compress if > 8MB
    UPLOAD_FOLDER = 'uploads/kyc_documents'
    CLOUDINARY_UPLOAD_PRESET = os.environ.get("CLOUDINARY_UPLOAD_PRESET", "gep_upload")
    
    @staticmethod
    def _allowed_file(filename: str) -> bool:
        """Check if file extension is allowed."""
        return '.' in filename and \
               filename.rsplit('.', 1)[1].lower() in OnboardingService.ALLOWED_EXTENSIONS
    
    @staticmethod
    def _compress_image(file: FileStorage) -> io.BytesIO:
        """Compress image to stay under size limits."""
        img = Image.open(file)
        # Convert to RGB if necessary (e.g. RGBA)
        if img.mode in ("RGBA", "P"):
            img = img.convert("RGB")
        
        output = io.BytesIO()
        # Start with quality 85
        quality = 85
        img.save(output, format='JPEG', quality=quality, optimize=True)
        
        # If still too large, reduce quality further
        while output.tell() > OnboardingService.COMPRESS_THRESHOLD and quality > 30:
            output.seek(0)
            output.truncate(0)
            quality -= 10
            img.save(output, format='JPEG', quality=quality, optimize=True)
        
        output.seek(0)
        return output

    @staticmethod
    def _upload_to_cloudinary(file: FileStorage, user_id: str, document_type: str) -> Dict[str, Any]:
        """Upload file to Cloudinary and return result."""
        try:
            file_content = file
            filename = secure_filename(file.filename)
            extension = filename.rsplit('.', 1)[1].lower() if '.' in filename else ''
            
            # Check size and compress if image
            file.seek(0, os.SEEK_END)
            file_size = file.tell()
            file.seek(0)
            
            if extension in {'jpg', 'jpeg', 'png'} and file_size > OnboardingService.COMPRESS_THRESHOLD:
                print(f"Compressing image {filename} (size: {file_size})")
                file_content = OnboardingService._compress_image(file)
                # Cloudinary uploader needs a file-like object with a name if it's BytesIO
                file_content.name = filename

            # Use unsigned upload with preset
            upload_result = cloudinary.uploader.unsigned_upload(
                file_content,
                OnboardingService.CLOUDINARY_UPLOAD_PRESET,
                folder=f"kyc/{user_id}",
                public_id=f"{document_type}_{uuid.uuid4().hex}"
            )
            return upload_result
        except Exception as e:
            print(f"Cloudinary upload error: {e}")
            raise e

    @staticmethod
    def _save_file(file: FileStorage, user_id: str, document_type: str) -> str:
        # Keeping this for legacy if needed, but we'll use Cloudinary
        pass
    
    @staticmethod
    def update_personal_info(
        user_id: str,
        personal_data: Dict[str, Any]
    ) -> Tuple[bool, str]:
        """Update user's personal information (Step 1)."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"
                
            # Get or create user details
            user_details = UserDetails.query.filter_by(user_id=user_id).first()
            if not user_details:
                user_details = UserDetails(user_id=user_id)
                db.session.add(user_details)
                
            # Map fields into UserDetails
            if 'first_name' in personal_data:
                user.first_name = personal_data['first_name']
            if 'last_name' in personal_data:
                user.last_name = personal_data['last_name']
                
            dob_val = personal_data.get('date_of_birth')
            if dob_val:
                if isinstance(dob_val, str):
                    try:
                        user_details.date_of_birth = datetime.strptime(dob_val, '%Y-%m-%d')
                    except ValueError:
                        # Try ISO format
                        user_details.date_of_birth = datetime.fromisoformat(dob_val.replace('Z', '+00:00'))
                else:
                    user_details.date_of_birth = dob_val
            
            if 'gender' in personal_data:
                user_details.gender = personal_data.get('gender')
            if 'address' in personal_data:
                user_details.address = personal_data.get('address')
            if 'state' in personal_data:
                user_details.state = personal_data.get('state')
            if 'country' in personal_data:
                user_details.country = personal_data.get('country')
            if 'city' in personal_data:
                user_details.city_code = personal_data.get('city')
            if 'postal_code' in personal_data:
                user_details.pincode = personal_data.get('postal_code')
            if 'phone_number' in personal_data:
                user_details.phone_number = personal_data.get('phone_number')
            
            # Update status
            user.onboarding_status = OnboardingStatus.DETAILS_COMPLETED
            
            db.session.commit()
            return True, "Personal information updated successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, f"Failed to update personal information: {str(e)}"

    @staticmethod
    def upload_kyc_documents(
        user_id: str,
        files: Dict[str, FileStorage]
    ) -> Tuple[bool, str]:
        """Upload KYC documents (Step 2)."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"
            
            if not files:
                return False, "No files provided"
                
            # Required documents check (optional, depending on if we allow partial upload)
            # For simplicity, we save what we get
            
            for doc_type, file in files.items():
                if not file or not file.filename:
                    continue
                    
                # Upload to Cloudinary
                upload_result = OnboardingService._upload_to_cloudinary(file, user_id, doc_type)
                
                file_url = upload_result.get("secure_url")
                public_id = upload_result.get("public_id")
                resource_type = upload_result.get("resource_type")
                
                # Check if document already exists
                existing_doc = UserKycDocument.query.filter_by(
                    user_id=user_id, 
                    document_type=doc_type
                ).first()
                
                if existing_doc:
                    existing_doc.file_url = file_url
                    existing_doc.public_id = public_id
                    existing_doc.resource_type = resource_type
                    existing_doc.status = DocumentStatus.PENDING
                    existing_doc.rejection_reason = None
                    existing_doc.uploaded_at = datetime.utcnow()
                else:
                    new_doc = UserKycDocument(
                        user_id=user_id,
                        document_type=doc_type,
                        file_url=file_url,
                        public_id=public_id,
                        resource_type=resource_type,
                        status=DocumentStatus.PENDING
                    )
                    db.session.add(new_doc)
            
            # Update status to DOCS_UPLOADED only if not already verified
            if not user.otp_verified:
                user.onboarding_status = OnboardingStatus.DOCS_UPLOADED
                # Generate and send OTP
                otp = OTP(user_id=user_id)
                db.session.add(otp)
                db.session.commit()
                # Send email
                OnboardingService._send_otp_email(user.email, otp.code)
                return True, "Documents uploaded and OTP sent successfully"
            
            # If OTP already verified, check terms
            if not user.terms_accepted:
                user.onboarding_status = OnboardingStatus.OTP_VERIFIED
            else:
                user.onboarding_status = OnboardingStatus.UNDER_REVIEW
                user.kyc_status = KycStatus.UNDER_REVIEW

            db.session.commit()
            return True, "Documents re-uploaded successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, f"Failed to upload documents: {str(e)}"

    @staticmethod
    def _send_otp_email(email: str, code: str):
        """Send OTP email to user."""
        subject = "GEP KYC Verification OTP"
        body = f"Your OTP for KYC verification is: {code}\n\nThis OTP is valid for 10 minutes."
        # Use existing send_email utility
        send_email(email, subject, body)

    @staticmethod
    def resend_otp(user_id: str) -> Tuple[bool, str]:
        """Resend OTP to user."""
        try:
            user = User.query.get(user_id)
            if not user:
                return False, "User not found"
                
            otp = OTP(user_id=user_id)
            db.session.add(otp)
            db.session.commit()
            
            OnboardingService._send_otp_email(user.email, otp.code)
            return True, "OTP resent successfully"
        except Exception as e:
            db.session.rollback()
            return False, str(e)

    @staticmethod
    def verify_otp(user_id: str, code: str) -> Tuple[bool, str]:
        """Verify OTP (Step 3)."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"
                
            otp = OTP.query.filter_by(user_id=user_id, code=code).order_by(OTP.created_at.desc()).first()
            
            if not otp or not otp.is_valid():
                return False, "Invalid or expired OTP"
                
            otp.verified_at = datetime.utcnow()
            user.otp_verified = True
            
            if not user.terms_accepted:
                user.onboarding_status = OnboardingStatus.OTP_VERIFIED
            else:
                user.onboarding_status = OnboardingStatus.UNDER_REVIEW
                user.kyc_status = KycStatus.UNDER_REVIEW
            
            db.session.commit()
            return True, "OTP verified successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, f"OTP verification failed: {str(e)}"

    @staticmethod
    def accept_terms(user_id: str) -> Tuple[bool, str]:
        """Accept Terms & Conditions (Step 4)."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"
                
            user.terms_accepted = True
            user.onboarding_status = OnboardingStatus.UNDER_REVIEW
            user.kyc_status = KycStatus.UNDER_REVIEW
            user.has_entered_dashboard = True # Allow dashboard entry after terms
            
            db.session.commit()
            return True, "Terms accepted and KYC submitted for review"
            
        except Exception as e:
            db.session.rollback()
            return False, f"Failed to accept terms: {str(e)}"

    @staticmethod
    def get_admin_kyc_list() -> List[Dict[str, Any]]:
        """Get all GEP partners with their KYC status."""
        try:
            from app.models.role import Role
            from app.models.user_role import UserRole
            
            gep_role = Role.query.filter_by(name='gep_user').first()
            if not gep_role:
                return []
                
            partners = db.session.query(User, UserDetails).join(
                UserRole, User.id == UserRole.user_id
            ).outerjoin(
                UserDetails, User.id == UserDetails.user_id
            ).filter(
                UserRole.role_id == gep_role.id,
                User.deleted_at == None
            ).all()
            
            result = []
            for user, details in partners:
                result.append({
                    "id": str(user.id),
                    "name": f"{user.first_name} {user.last_name}".strip(),
                    "email": user.email,
                    "phone": details.phone_number if details else "N/A",
                    "onboarding_status": user.onboarding_status.value,
                    "kyc_status": user.kyc_status.value,
                    "created_at": user.created_at.isoformat()
                })
            return result
        except Exception as e:
            print(f"Error in get_admin_kyc_list: {e}")
            return []

    @staticmethod
    def get_admin_kyc_detail(user_id: str) -> Dict[str, Any]:
        """Get detailed KYC information for a specific partner."""
        try:
            user = User.query.get(user_id)
            if not user:
                return {"error": "User not found"}
                
            details = UserDetails.query.filter_by(user_id=user_id).first()
            documents = UserKycDocument.query.filter_by(user_id=user_id).all()
            
            # Safe serialization for personal details
            personal_details = {
                "first_name": getattr(user, "first_name", ""),
                "last_name": getattr(user, "last_name", ""),
                "email": getattr(user, "email", ""),
                "date_of_birth": None,
                "gender": None,
                "address": None,
                "state": None,
                "country": None,
                "city": None,
                "postal_code": None,
                "phone_number": None
            }
            
            if details:
                personal_details.update({
                    "date_of_birth": details.date_of_birth.isoformat() if getattr(details, "date_of_birth", None) else None,
                    "gender": getattr(details, "gender", None), # UserDetails model seems to lack this, using getattr
                    "address": getattr(details, "address", None),
                    "state": getattr(details, "state", None),
                    "country": getattr(details, "country", None),
                    "city": getattr(details, "city_code", None), # Database field is city_code
                    "postal_code": getattr(details, "pincode", None), # Database field is pincode
                    "phone_number": getattr(details, "phone_number", None)
                })
            
            # Debug log
            for doc in documents:
                print(f"KYC FILE URL for {doc.document_type}: {getattr(doc, 'file_url', 'NULL')}")

            return {
                "success": True,
                "user": {
                    "id": str(user.id),
                    "name": f"{user.first_name} {user.last_name}".strip(),
                    "email": user.email,
                    "phone": personal_details["phone_number"] or "N/A",
                    "onboarding_status": user.onboarding_status.value if hasattr(user.onboarding_status, 'value') else str(user.onboarding_status),
                    "kyc_status": user.kyc_status.value if hasattr(user.kyc_status, 'value') else str(user.kyc_status)
                },
                "personal_details": personal_details,
                "documents": [
                    {
                        "id": str(doc.id),
                        "document_type": getattr(doc, "document_type", ""),
                        "file_url": getattr(doc, "file_url", ""),
                        "status": doc.status.value if hasattr(doc.status, 'value') else str(doc.status),
                        "rejection_reason": getattr(doc, "rejection_reason", ""),
                        "uploaded_at": doc.uploaded_at.isoformat() if getattr(doc, "uploaded_at", None) else None
                    } for doc in documents
                ]
            }
        except Exception as e:
            print(f"Error in get_admin_kyc_detail: {e}")
            return {"error": str(e)}

    @staticmethod
    def approve_document(doc_id: str) -> Tuple[bool, str]:
        """Approve a specific document."""
        try:
            doc = UserKycDocument.query.get(doc_id)
            if not doc:
                return False, "Document not found"
            
            doc.status = DocumentStatus.APPROVED
            doc.rejection_reason = None
            db.session.commit()
            
            # Check if all docs are approved for this user
            OnboardingService._check_and_update_kyc_status(doc.user_id)
            
            return True, "Document approved"
        except Exception as e:
            db.session.rollback()
            return False, str(e)

    @staticmethod
    def reject_document(doc_id: str, reason: str) -> Tuple[bool, str]:
        """Reject a specific document."""
        try:
            doc = UserKycDocument.query.get(doc_id)
            if not doc:
                return False, "Document not found"
            
            doc.status = DocumentStatus.REJECTED
            doc.rejection_reason = reason
            
            # Update user status to REJECTED if any doc is rejected
            user = User.query.get(doc.user_id)
            user.kyc_status = KycStatus.REJECTED
            user.onboarding_status = OnboardingStatus.REJECTED
            
            db.session.commit()
            return True, "Document rejected"
        except Exception as e:
            db.session.rollback()
            return False, str(e)

    @staticmethod
    def _check_and_update_kyc_status(user_id: str):
        """Check if all documents are approved and update user status."""
        documents = UserKycDocument.query.filter_by(user_id=user_id).all()
        if not documents:
            return

        all_approved = all(doc.status == DocumentStatus.APPROVED for doc in documents)
        any_rejected = any(doc.status == DocumentStatus.REJECTED for doc in documents)
        
        user = User.query.get(user_id)
        if all_approved:
            user.kyc_status = KycStatus.APPROVED
            user.onboarding_status = OnboardingStatus.APPROVED
        elif any_rejected:
            user.kyc_status = KycStatus.REJECTED
            user.onboarding_status = OnboardingStatus.REJECTED
        else:
            user.kyc_status = KycStatus.UNDER_REVIEW
            user.onboarding_status = OnboardingStatus.KYC_PENDING
        
        db.session.commit()

    @staticmethod
    def get_onboarding_status(user_id: str) -> Dict[str, Any]:
        """Get current onboarding status for the user."""
        user = User.query.get(user_id)
        if not user:
            return {"error": "User not found"}
            
        documents = UserKycDocument.query.filter_by(user_id=user_id).all()
        rejected_docs = [
            {
                "document_type": doc.document_type,
                "rejection_reason": doc.rejection_reason
            } for doc in documents if doc.status == DocumentStatus.REJECTED
        ]

        return {
            "onboarding_status": user.onboarding_status.value,
            "kyc_status": user.kyc_status.value,
            "otp_verified": user.otp_verified,
            "terms_accepted": user.terms_accepted,
            "has_entered_dashboard": user.has_entered_dashboard,
            "has_rejected_documents": len(rejected_docs) > 0,
            "rejected_documents": rejected_docs,
            "is_superuser": user.is_superuser
        }

    @staticmethod
    def complete_onboarding(user_id: str, personal_data: Dict = None, files: Dict = None, skip_onboarding: bool = False) -> Tuple[bool, str]:
        """Legacy method or helper to complete all at once if needed."""
        # This might be used by old routes, but the new flow is step-by-step.
        # If skip_onboarding is true (for admins), set to APPROVED.
        user = User.query.get(user_id)
        if not user:
            return False, "User not found"
            
        if skip_onboarding or user.is_superuser:
            user.onboarding_status = OnboardingStatus.APPROVED
            user.kyc_status = KycStatus.APPROVED
            db.session.commit()
            return True, "Onboarding completed (skipped)"
            
        return False, "Step-by-step onboarding required"
