from flask import Blueprint, request, session, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from marshmallow import ValidationError
from app.models.user import User
#from app.middlewares.auth import auth_required
from app.models.user_details import UserDetails
from app.models.role import Role
from app.models.user_role import UserRole
from app.models.gep_partner_pipeline import GepPartnerPipeline
from app.user_management.services import UserManagement
from app.utils.response import success_response, error_response, validation_error_response, unauthorized_response
from app.middlewares.auth import AuthMiddleware
from app.auth.response_schemas import AuthResponseSerializer
from app.extensions import db
from app.models.invite import invite_table, TokenStatus
from datetime import datetime, timedelta
import secrets
import uuid


users = Blueprint('user_management', __name__, template_folder='templates')
user_bp = users # Alias for backward compatibility

@users.route('/profile-details', methods=['GET'])
@jwt_required()
def get_profile_details():
    try:
        user_id = get_jwt_identity()
        user = User.query.get(user_id)
        if not user:
            return unauthorized_response("User not found")
        user_details = UserDetails.query.filter_by(user_id=user_id).first()
        response = {
            "id": str(user.id),
            "first_name": user.first_name,
            "last_name": user.last_name,
            "email": user.email,
            "username": user.username,
            "phone_number": user_details.phone_number if user_details else None,
            "address": user_details.address if user_details else None,
            "city_code": user_details.city_code if user_details else None,
            "pincode": user_details.pincode if user_details else None,
            "date_of_birth": user_details.date_of_birth.isoformat() if user_details and user_details.date_of_birth else None,
            "highest_qualification": user_details.highest_qualification if user_details else None,
            "time_dedication": user_details.time_dedication if user_details else None
        }
        return success_response(response, "Profile loaded")
    except Exception as e:
        return error_response(str(e), 500)

@users.route('/users/me', methods=['GET'])
@jwt_required()
def get_current_user_profile():
    """Get current user's full profile - industry standard endpoint."""
    try:
        user_id = get_jwt_identity()

        if not user_id:
            return unauthorized_response("Invalid token")

        user = User.query.filter_by(id=uuid.UUID(user_id)).first()

        if not user:
            return unauthorized_response("User not found")

        # Use industry standard serializer
        profile_data = AuthResponseSerializer.serialize_user_profile(user)

        return success_response(profile_data, "User profile retrieved successfully")

    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)

@users.route('/gep-users', methods=['GET'])
@jwt_required()
def get_gep_users():
    """Fetch GEP partners from users table."""
    try:
        from sqlalchemy import or_
        from app.models.lead import Lead
        search = request.args.get('search')
        filter_converted = request.args.get('filter_converted', 'false').lower() == 'true'
        user_id = get_jwt_identity()
        current_user = User.query.get(uuid.UUID(user_id)) if user_id else None
        if not current_user or not current_user.is_superuser:
            return unauthorized_response("Admin access required")

        # Query users who have gep_user role
        gep_role = Role.query.filter_by(name='gep_user').first()
        if not gep_role:
            return success_response([], "No GEP partners found")
            
        query = db.session.query(
            User, 
            UserDetails,
            GepPartnerPipeline
        ).outerjoin(
            UserDetails, User.id == UserDetails.user_id
        ).outerjoin(
            GepPartnerPipeline, User.id == GepPartnerPipeline.user_id
        ).join(
            UserRole, User.id == UserRole.user_id
        ).filter(UserRole.role_id == gep_role.id)

        # Simple search filtering
        if search:
            search_term = f"%{search}%"
            query = query.filter(
                or_(
                    User.first_name.ilike(search_term),
                    User.last_name.ilike(search_term),
                    User.email.ilike(search_term)
                )
            )
            
        # Filter CONVERTED stage if requested
        if filter_converted:
            query = query.filter(GepPartnerPipeline.stage == 'CONVERTED')

        gep_users = query.all()

        data = []
        for user, details, pipeline in gep_users:
            total_leads = db.session.query(Lead)\
                .filter(Lead.gep_id == user.id)\
                .count()
            data.append({
                "id": str(user.id),
                "name": f"{user.first_name} {user.last_name}".strip(),
                "email": user.email,
                "phone": details.phone_number if details and details.phone_number else "N/A",
                "mobile": details.phone_number if details and details.phone_number else "N/A",
                "city": details.city_code if details and details.city_code else "N/A",
                "type": "GEP",
                "status": "Active" if user.is_active else "Inactive",
                "kyc_status": user.kyc_status.value if hasattr(user.kyc_status, 'value') else str(user.kyc_status),
                "stage": pipeline.stage if pipeline and pipeline.stage else "WATCHLIST",
                "pipeline_stage": pipeline.stage if pipeline and pipeline.stage else "WATCHLIST",
                "converted_date": pipeline.updated_at.isoformat() if pipeline and pipeline.stage == 'CONVERTED' else None,
                "total_leads": total_leads
            })

        return success_response(data, f"Found {len(data)} GEP partners")
    except Exception as e:
        return error_response(str(e), 500)

@users.route('/gep-pipeline', methods=['GET'])
@jwt_required()
def get_gep_pipeline_data():
    """Fetch all GEP partners with their pipeline stages."""
    try:
        user_id = get_jwt_identity()
        current_user = User.query.get(uuid.UUID(user_id)) if user_id else None
        if not current_user or not current_user.is_superuser:
            return unauthorized_response("Admin access required")

        # Get gep_user role
        gep_role = Role.query.filter_by(name='gep_user').first()
        if not gep_role:
            return success_response([], "No GEP partners found")
            
        gep_partners_data = db.session.query(
            User, 
            UserDetails, 
            GepPartnerPipeline
        ).outerjoin(
            UserDetails, User.id == UserDetails.user_id
        ).outerjoin(
            GepPartnerPipeline, User.id == GepPartnerPipeline.user_id
        ).join(
            UserRole, User.id == UserRole.user_id
        ).filter(UserRole.role_id == gep_role.id).all()

        result = []
        for user, user_details, pipeline in gep_partners_data:
            stage = pipeline.stage if pipeline else "WATCHLIST"
            result.append({
                "id": str(user.id),
                "name": f"{user.first_name} {user.last_name}".strip(),
                "email": user.email,
                "mobile": user_details.phone_number if user_details else "N/A",
                "status": "Active" if user.is_active else "Inactive",
                "pipeline_stage": stage,
                "stage": stage, # Added for consistency with frontend expectations
                "lead_type": "GEP", # Added as per requested mapping
                "gep_id": str(user.id)  # Now use user.id directly!
            })
        return success_response(result, f"Found {len(result)} GEP partners with pipeline data")
    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)

@users.route('/gep-pipeline/<uuid:user_id>', methods=['PUT'])
@jwt_required()
def update_gep_pipeline_stage(user_id):
    """Update a GEP partner's pipeline stage."""
    try:
        admin_user_id = get_jwt_identity()
        current_user = User.query.get(uuid.UUID(admin_user_id)) if admin_user_id else None
        if not current_user or not current_user.is_superuser:
            return unauthorized_response("Admin access required")

        data = request.get_json()
        new_stage = data.get('stage')

        if not new_stage:
            return validation_error_response("Stage is required", 400)

        # Find or create GepPartnerPipeline entry
        pipeline_entry = GepPartnerPipeline.query.filter_by(user_id=user_id).first()

        if not pipeline_entry:
            # Create new entry with default WATCHLIST if not found
            pipeline_entry = GepPartnerPipeline(user_id=user_id, stage=new_stage)
            db.session.add(pipeline_entry)
            message = "GEP partner pipeline created and stage updated successfully"
        else:
            pipeline_entry.stage = new_stage
            message = "GEP partner pipeline stage updated successfully"
        
        db.session.commit()

        return success_response({
            "user_id": str(pipeline_entry.user_id),
            "stage": pipeline_entry.stage,
            "updated_at": pipeline_entry.updated_at.isoformat()
        }, message)

    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)

@users.route('/create-user', methods=['POST'])
@jwt_required()
def create_user():
    """ this endpoint does the following 
        1.accepts a json payload with firstname, lastname, citycode,phone number,email and role
        2.generates a unique GEP ID or GMI ID based on the role and city code
        3.saves the user details in the database
        4.returns the response that the user is generated successfully and send the user a invite link to the dashboard
        5.generates the user irrespective of admin or user role 
        6. sends the invite email from different email ids based on the role
        7. supports re-invite functionality for existing users
        8. supports sending invites to converted leads
    """

    try:
        # Get user_id directly from JWT (the 'id' field)
        current_user_id = get_jwt_identity()
        
        data = request.get_json()
        print("DEBUG create-user payload:", data)
        
        # Check if this is a lead invite request
        lead_id = data.get("lead_id")
        is_reinvite = data.get("is_reinvite", False)
        
        if lead_id:
            # Handle lead invite
            from app.models.lead import Lead, InviteStatus
            from app.models.gep_lead_detail import GepLeadDetail
            import secrets
            
            lead = Lead.query.filter_by(id=lead_id).first()
            if not lead:
                return error_response("Lead not found", 404)
            
            # Get lead details
            gep_detail = GepLeadDetail.query.filter_by(lead_id=lead.id).first()
            
            # Check if user already exists
            existing_user = User.query.filter_by(email=lead.email).first()
            
            if existing_user:
                # Re-invite existing user
                role_obj = Role.query.filter_by(name='gep_user').first()
                if not role_obj:
                    return error_response("GEP User role not found", 400)
                
                # Create new invite
                UserManagement.create_invite(
                    lead.email, 
                    role_obj.id, 
                    'gep_user', 
                    current_user_id, 
                    datetime.utcnow() + timedelta(days=7),
                    lead_id=lead.id
                )
                
                # Update lead status
                lead.invite_status = InviteStatus.INVITED
                lead.invite_token = secrets.token_urlsafe(32)
                db.session.commit()
                
                return success_response("Re-invite sent successfully", 200)
            else:
                # Create new user from lead data
                first_name = lead.name.split(' ')[0] if lead.name else ''
                last_name = ' '.join(lead.name.split(' ')[1:]) if ' ' in lead.name else ''
                phone = lead.mobile
                email = lead.email
                city_code = gep_detail.city[:3].upper() if gep_detail and gep_detail.city else 'DEF'
                
                # Create GEP user
                extra_details = {
                    "highest_qualification": gep_detail.highest_qualification if gep_detail else None,
                    "time_dedication": gep_detail.daily_time_dedication if gep_detail else None,
                    "occupation": gep_detail.current_occupation if gep_detail else None
                }
                UserManagement.save_gep_details(
                    first_name, last_name, phone, email, 'gep_user', city_code, current_user_id, lead_id=lead.id, extra_details=extra_details
                )
                
                # Update lead status
                lead.invite_status = InviteStatus.INVITED
                lead.invite_token = secrets.token_urlsafe(32)
                db.session.commit()
                
                return success_response("User created and invite sent successfully", 200)
        
        # Original create-user logic for manual user creation
        print("CREATE USER PAYLOAD:", data)
        
        # Backward compatibility mapping
        first_name = data.get("first_name", data.get("name", "")).strip()
        last_name = data.get("last_name", "").strip()
        phone = data.get("phone", data.get("mobile", "")).strip()
        city_code_data = data.get("city_code", data.get("city", ""))
        city_code = (city_code_data.get("value") if isinstance(city_code_data, dict) else city_code_data).strip()
        email = data.get("email", "").strip()
        role = data.get("role", "gep_user").strip()
        highest_qualification = data.get("highest_qualification", "").strip()
        occupation = data.get("occupation", "").strip()
        time_dedication = data.get("time_dedication", "2-3 hours").strip()
        
        # New fields for partner creation
        extra_details = {
            "highest_qualification": highest_qualification if highest_qualification else None,
            "time_dedication": time_dedication if time_dedication else None,
            "occupation": occupation if occupation else None
        }
        
        # Set default city code to DEF if empty
        if not city_code:
            city_code = "DEF"
        
        # Validate required fields
        if not first_name:
            print("VALIDATION FAILED: First name required")
            return error_response("First name required", 400)
        if not email:
            print("VALIDATION FAILED: Email required")
            return error_response("Email required", 400)
        if not phone:
            print("VALIDATION FAILED: Phone required")
            return error_response("Phone required", 400)
        
        # Check if user already exists
        existing_user = User.query.filter_by(email=email).first()
        
        if existing_user and not is_reinvite:
            return error_response("User already exists. Use re-invite option.", 400)
        
        if is_reinvite and existing_user:
            # Handle re-invite
            role_obj = Role.query.filter_by(name=role).first()
            if not role_obj:
                return error_response(f"Role '{role}' does not exist.", 400)
            
            # Create new invite
            UserManagement.create_invite(
                email, 
                role_obj.id, 
                role, 
                current_user_id, 
                datetime.utcnow() + timedelta(days=7)
            )
            
            return success_response("Re-invite sent successfully", 200)

        # Manual creation
        try:
            UserManagement.save_gep_details(
                first_name, last_name, phone, email, role, city_code, current_user_id, extra_details=extra_details
            )
            return success_response("User created and invite sent successfully", 201)
        except Exception as e:
            return error_response(str(e), 500)
        
        # Create new user
        if role == "gep_user":
            UserManagement.save_gep_details(first_name, last_name, phone, email, role, city_code, current_user_id)
                
        elif role == "gep_admin":
            UserManagement.save_gmi_details(first_name, last_name, phone, email, role, city_code, current_user_id)
        
        return success_response("User created successfully", 200)
    except ValidationError as e:
        return validation_error_response(str(e), 400)
    except Exception as e:
        import traceback
        traceback.print_exc()  # Print full traceback to console
        return error_response(str(e), 500)
    

@users.route('/set-password', methods=['POST'])
def set_password():
    """set password for invite token"""
    try:
        data = request.get_json()
        token_hash = data.get("token")
        new_password = data.get("password")

        if not token_hash or not new_password:
            return validation_error_response("Token and password are required", 400)

        invite = invite_table.query.filter_by(token_hash=token_hash).first()
        if not invite:
            return validation_error_response("Invalid link", 400)
        
        # 1. Expired check
        if invite.expires_at < datetime.utcnow():
            return error_response("Link expired. Please request new invite", 400)
        
        user = User.query.filter_by(email=invite.email).first()
        if not user:
            return error_response("User not found", 404)
        
        # 2. Already used check
        if user.is_password_set:
            return error_response("Password already set for this account", 400)
        
        # 3. Set password
        user.set_password(new_password)
        user.is_password_set = True
        user.is_active = True
        
        # 4. Disable token (prevent reuse)
        invite.token_status = TokenStatus.ACCEPTED
        invite.accepted_at = datetime.utcnow()
        db.session.commit()
        
        return success_response(
            message=f"Password successfully set for {user.email}",
            status_code=200
        )
    except ValidationError as e:
        return validation_error_response(str(e), 400)
    except Exception as e:
        return error_response(str(e), 500)


@users.route('/invites', methods=['GET'])
@jwt_required()
def get_invites():
    """Get all invites with user details"""
    try:
        # Query invites with related user and user_details
        invites = db.session.query(
            invite_table,
            User,
            UserDetails
        ).join(
            User, invite_table.email == User.email
        ).outerjoin(
            UserDetails, User.id == UserDetails.user_id
        ).all()
        
        invites_data = []
        for invite, user, user_details in invites:
            invite_dict = {
                "id": str(invite.id),
                "name": f"{user.first_name} {user.last_name}" if user.first_name and user.last_name else "N/A",
                "email": invite.email,
                "phone": user_details.phone_number if user_details and user_details.phone_number else "N/A",
                "city": user_details.city_code if user_details and user_details.city_code else "N/A",
                "status": invite.token_status.value.lower(),
                "created_date": invite.created_at.isoformat() if invite.created_at else None,
                "accepted_at": invite.accepted_at.isoformat() if invite.accepted_at else None,
                "expires_at": invite.expires_at.isoformat() if invite.expires_at else None,
                "role": invite.role.name if invite.role else "N/A",
                "gep_id": str(user.id),  # Use user.id directly!
                "gmi_id": user.gmi_id if hasattr(user, 'gmi_id') and user.gmi_id else None
            }
            invites_data.append(invite_dict)
        
        return success_response(invites_data, "Invites retrieved successfully")
        
    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)



@users.route('/users', methods=['GET'])
@jwt_required()
def list_users():
    try:
        users = User.query.all()
        result = []
        for u in users:
            # Skip admin
            if u.email == "admin@test.com":
                continue
            
            full_name = f"{u.first_name or ''} {u.last_name or ''}".strip()
            if not full_name:
                full_name = u.email.split("@")[0]
            
            result.append({
                "id": str(u.id),
                "name": full_name,
                "email": u.email,
                "gep_id": str(u.id),  # Use user.id directly!
                "password_status": "SET" if u.is_password_set else "NOT_SET"
            })
        
        return {
            "success": True,
            "data": result
        }
    except Exception as e:
        return error_response(str(e), 500)

@users.route('/users/<user_id>', methods=['DELETE'])
@jwt_required()
def delete_user(user_id):
    try:
        user = User.query.get(uuid.UUID(user_id))
        if not user:
            return error_response("User not found", 404)
        
        # Also delete related invites to avoid foreign key constraints if needed
        # (Though cascade might handle it depending on model definition)
        invite_table.query.filter_by(email=user.email).delete()
        
        db.session.delete(user)
        db.session.commit()
        return success_response(None, "User deleted successfully")
    except Exception as e:
        db.session.rollback()
        return error_response(str(e), 500)

@users.route('/admin/dashboard', methods=['GET'])
@jwt_required()
def get_admin_dashboard():
    """Fetch summary stats for admin dashboard."""
    try:
        from app.models.user import User, OnboardingStatus
        from app.models.user_details import UserDetails
        from app.models.audit_log import AuditLog
        from app.models.payout_request import PayoutRequest, PayoutStatus
        from sqlalchemy import func

        # Check if user is superuser
        user_id = get_jwt_identity()
        current_user = User.query.get(uuid.UUID(user_id))
        if not current_user or not current_user.is_superuser:
            return unauthorized_response("Admin access required")

        # 1. Total Converted/Approved GEP Partners (users with gep_user role)
        gep_role = Role.query.filter_by(name='gep_user').first()
        total_converted_geps = 0
        if gep_role:
            total_converted_geps = db.session.query(func.count(User.id)).join(
                UserRole, User.id == UserRole.user_id
            ).filter(UserRole.role_id == gep_role.id).scalar()

        # 2. Active Approved GEP Partners (users with gep_user role and onboarding_status APPROVED)
        active_gep_count = 0
        if gep_role:
            active_gep_count = db.session.query(func.count(User.id)).join(
                UserRole, User.id == UserRole.user_id
            ).filter(
                UserRole.role_id == gep_role.id,
                User.onboarding_status == OnboardingStatus.APPROVED
            ).scalar()

        # 3. Total GEP Partners (all users with gep_user role)
        total_gep_partners = total_converted_geps  # Same as total with gep_user role

        # 4. Total Payout Amount
        total_payouts = db.session.query(func.coalesce(func.sum(PayoutRequest.amount), 0)).scalar()
        total_payouts = float(total_payouts) if total_payouts else 0

        # 5. Pending & Approved Payout Count
        pending_payout_count = db.session.query(func.count(PayoutRequest.id)).filter(
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).scalar()
        approved_payout_count = db.session.query(func.count(PayoutRequest.id)).filter(
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved'])
        ).scalar()

        # 6. Recent GEP Partners (latest users with gep_user role)
        recent_gep_partners = []
        if gep_role:
            recent_partners_query = db.session.query(User, UserDetails).outerjoin(
                UserDetails, User.id == UserDetails.user_id
            ).join(
                UserRole, User.id == UserRole.user_id
            ).filter(UserRole.role_id == gep_role.id).order_by(User.created_at.desc()).limit(5).all()

            for user, user_details in recent_partners_query:
                recent_gep_partners.append({
                    "id": str(user.id),
                    "name": f"{user.first_name} {user.last_name}".strip(),
                    "email": user.email,
                    "partner_code": user.gep_id,
                    "approval_status": user.onboarding_status.value if hasattr(user.onboarding_status, 'value') else str(user.onboarding_status),
                    "created_at": user.created_at.isoformat()
                })

        # 7. Recent Activities (from AuditLog) with defensive coding
        recent_activity = []
        try:
            activities_query = AuditLog.query.order_by(AuditLog.created_at.desc()).limit(5).all()
            for a in activities_query:
                activity = {
                    "id": str(a.id),
                    "action": a.action,
                    "status": a.status,
                    "timestamp": a.created_at.isoformat()
                }
                # Try to get username from user relationship or details
                if hasattr(a, 'user') and a.user:
                    activity["username"] = a.user.username if hasattr(a.user, 'username') else getattr(a.user, 'email', None)
                elif a.details and 'username' in a.details:
                    activity["username"] = a.details['username']
                else:
                    activity["username"] = None
                recent_activity.append(activity)
        except Exception as e:
            print(f"Error fetching recent activity: {str(e)}")
            import traceback
            traceback.print_exc()
            recent_activity = []  # Return empty list on error

        # Print debug logs
        print("TOTAL PARTNERS:", total_gep_partners)
        print("APPROVED PARTNERS:", active_gep_count)
        print("RECENT PARTNERS COUNT:", len(recent_gep_partners))
        print("TOTAL PAYOUTS:", total_payouts)
        print("RECENT ACTIVITY COUNT:", len(recent_activity))
        print("PENDING PAYOUT COUNT:", pending_payout_count)
        print("APPROVED PAYOUT COUNT:", approved_payout_count)

        data = {
            "total_converted_geps": total_converted_geps,
            "active_geps": active_gep_count,
            "total_leads": total_gep_partners,
            "total_payouts": total_payouts,
            "recent_gep_leads": recent_gep_partners,  # Keep key name for frontend compatibility
            "pending_payout_count": pending_payout_count,
            "approved_payout_count": approved_payout_count,
            "recent_activity": recent_activity
        }

        return success_response(data, "Admin dashboard data retrieved")
    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)

@users.route('/partners', methods=['GET'])
@jwt_required()
def get_partners():
    try:
        from sqlalchemy import or_
        
        # Get gep_user role
        gep_role = Role.query.filter_by(name='gep_user').first()
        if not gep_role:
            return {
                "success": True,
                "data": []
            }
            
        query = db.session.query(User, UserDetails, GepPartnerPipeline).outerjoin(
            UserDetails, User.id == UserDetails.user_id
        ).outerjoin(
            GepPartnerPipeline, GepPartnerPipeline.user_id == User.id
        ).join(
            UserRole, User.id == UserRole.user_id
        ).filter(UserRole.role_id == gep_role.id)
        
        gep_users = query.all()
        
        result = []
        for user, details, gep_pipeline in gep_users:
            # Skip admin
            if user.email == "admin@test.com":
                continue
            
            full_name = f"{user.first_name or ''} {user.last_name or ''}".strip()
            if not full_name:
                full_name = user.email.split("@")[0]
            
            # DEBUG
            print("DEBUG USER:", user.email)
            print("DEBUG STAGE:", gep_pipeline.stage if gep_pipeline else "DEFAULT")
            
            result.append({
                "id": str(user.id),
                "name": full_name,
                "email": user.email,
                "gep_id": str(user.id),  # Use user.id directly!
                "password_status": "SET" if user.is_password_set else "NOT_SET",
                "stage": {
                    "name": gep_pipeline.stage if gep_pipeline else "WATCHLIST"
                },
                "pipeline_stage": gep_pipeline.stage if gep_pipeline else "WATCHLIST"
            })
        
        return {
            "success": True,
            "data": result
        }
    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)

@users.route('/admin/gep-partners', methods=['GET'])
@jwt_required()
def get_admin_gep_partners():
    """Unified admin list: users + pipeline stage."""
    try:
        # Check if user is admin
        user_id = get_jwt_identity()
        current_user = User.query.get(uuid.UUID(user_id)) if user_id else None
        if not current_user or not current_user.is_superuser:
            return unauthorized_response("Admin access required")

        # Get gep_user role
        gep_role = Role.query.filter_by(name='gep_user').first()
        if not gep_role:
            return success_response([], "No GEP partners found")
        
        # Query users with gep_user role and their pipeline stage
        query = db.session.query(
            User,
            UserDetails,
            GepPartnerPipeline.stage
        ).outerjoin(
            UserDetails, User.id == UserDetails.user_id
        ).outerjoin(
            GepPartnerPipeline, GepPartnerPipeline.user_id == User.id
        ).join(
            UserRole, User.id == UserRole.user_id
        ).filter(UserRole.role_id == gep_role.id)
        
        gep_partners = query.all()
        
        result = []
        
        for user, details, stage in gep_partners:
            result.append({
                "id": str(user.id),
                "name": f"{user.first_name or ''} {user.last_name or ''}".strip(),
                "email": user.email,
                "mobile": details.phone_number if details else None,
                "qualification": details.highest_qualification if details else None,
                "time_dedication": details.time_dedication if details else None,
                "stage": stage if stage else "WATCHLIST"
            })
        
        return success_response(result, "GEP partners loaded successfully")
        
    except Exception as e:
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)


def reinvite_user_direct_internal(user_id):
    """Internal helper to trigger an invite email for a specific user ID."""
    try:
        from app.user_management.services import UserManagement
        from app.models.role import Role
        from datetime import datetime, timedelta
        
        user = User.query.get(user_id)
        if not user:
            print(f"DEBUG: User not found for invite (user_id: {user_id})")
            return

        # Get role - default to gep_user
        role_obj = Role.query.filter_by(name='gep_user').first()
        if not role_obj:
            print("DEBUG: GEP User role not found")
            return

        # Use the existing service to create invite and send email
        # The service generates the token and sends the email with the deep link
        UserManagement.create_invite(
            user.email, 
            role_obj.id, 
            'gep_user', 
            None, # invited_by (system/internal)
            datetime.utcnow() + timedelta(days=7)
        )
        print(f"DEBUG: Invite sent internally to {user.email}")
    except Exception as e:
        print(f"DEBUG: Error in internal reinvite: {str(e)}")
