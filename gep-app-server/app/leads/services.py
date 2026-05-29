from datetime import datetime, timezone
from typing import Dict, Any, Tuple, Optional, List
import os
import secrets

from app.extensions import db
from app.models.lead import Lead, LeadType, InviteStatus
from app.models.gep_lead_detail import GepLeadDetail
from app.models.student_lead_detail import StudentLeadDetail
from app.models.lead_meeting import LeadMeeting
from app.models.user import User, OnboardingStatus
from app.models.pipeline_stage import PipelineStage
from app.models.qr_token import QRToken
from app.models.user_kyc_document import UserKycDocument
from app.models.gep_partner_pipeline import GepPartnerPipeline
from app.user_management.services import UserManagement
from app.auth.services import AuthService


class LeadService:
    """
    Service for managing leads with QR-based attribution.
    
    Core principle:
    - Attribution comes ONLY from server-side session (gep_id)
    - Frontend NEVER sends gep_id in request
    - lead_type is NEVER accepted from frontend
    """
    @staticmethod
    def resolve_qr_token(token_str: str):
        """
        Validate QR token and return GEP details for session binding
        
        Args:
            token_str: The token from query param 't'
            
        Returns:
            Tuple of (success: bool, gep_id: str, message: str)
        """
        try:
            # Query the token
            qr_token = QRToken.query.filter_by(token=token_str).first()
            
            if not qr_token:
                return False, None, "Token not found"
            
            # Check if token is valid
            if not qr_token.is_valid():
                return False, None, "Token is not active"
            
            # Return GEP ID for session binding
            return True, qr_token.gep_id, "Token valid"
            
        except Exception as e:
            return False, None, f"Error validating token: {str(e)}"
    
    @staticmethod
    def create_gep_lead(
        gep_id: str,
        name: str,
        mobile: str,
        email: Optional[str] = None,
        gep_details: Optional[Dict[str, Any]] = None
    ) -> Tuple[bool, Optional[Lead], str]:
        """
        Create a GEP lead - gep_id comes from SESSION ONLY.
        
        Args:
            gep_id: From session (NEVER from frontend)
            name: Lead name
            mobile: Lead mobile
            email: Lead email (optional)
            gep_details: GEP-specific details dict
            
        Returns:
            (success, lead, message)
        """
        try:
            # Get GEP user - gep_id is now User.id!
            gep_user = User.query.filter_by(id=gep_id).first()
            if not gep_user:
                return False, None, "GEP user not found"
            
            # Get default pipeline stage
            pipeline_stage = PipelineStage.query.filter_by(name='Leads').first()
            if not pipeline_stage:
                # Create default if missing
                pipeline_stage = PipelineStage(name='Leads', order_no=1)
                db.session.add(pipeline_stage)
                db.session.flush()
            
            # Create Lead - lead_type is HARDCODED to GEP
            lead = Lead(
                gep_id=gep_id,
                lead_type=LeadType.GEP,  # ← NEVER from frontend
                name=name,
                email=email,
                mobile=mobile,
                pipeline_stage_id=pipeline_stage.id,
                created_by=gep_user.id,
                assigned_to=gep_user.id
            )
            db.session.add(lead)
            db.session.flush()
            
            # Create GEP Lead Detail
            detail = GepLeadDetail(
                lead_id=lead.id,
                current_occupation=gep_details.get('current_occupation') if gep_details else None,
                city=gep_details.get('city') if gep_details else None,
                highest_qualification=gep_details.get('highest_qualification') if gep_details else None,
                daily_time_dedication=gep_details.get('daily_time_dedication') if gep_details else None
            )
            db.session.add(detail)
            db.session.commit()
            
            return True, lead, "GEP lead submitted successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)
    
    @staticmethod
    def create_student_lead(
        gep_id: str,
        name: str,
        mobile: str,
        email: Optional[str] = None,
        student_details: Optional[Dict[str, Any]] = None
    ) -> Tuple[bool, Optional[Lead], str]:
        """
        Create a Student lead - gep_id comes from SESSION ONLY.
        
        Args:
            gep_id: From session (NEVER from frontend)
            name: Student name
            mobile: Student mobile
            email: Student email (optional)
            student_details: Student-specific details dict
            
        Returns:
            (success, lead, message)
        """
        try:
            # Get GEP user (attribution) - gep_id is now User.id!
            gep_user = User.query.filter_by(id=gep_id).first()
            if not gep_user:
                return False, None, "GEP user not found"
            
            # Get default pipeline stage
            pipeline_stage = PipelineStage.query.filter_by(name='Leads').first()
            if not pipeline_stage:
                pipeline_stage = PipelineStage(name='Leads', order_no=1)
                db.session.add(pipeline_stage)
                db.session.flush()
            
            print("=" * 60)
            print("CREATING STUDENT LEAD")
            print("Student Name:", name)
            print("Assigned gep_id:", gep_id)
            print("GEP User ID:", gep_user.id)
            print("GEP User Name:", f"{gep_user.first_name} {gep_user.last_name}")
            print("=" * 60)
            
            # Create Lead - lead_type is HARDCODED to STUDENT
            lead = Lead(
                gep_id=gep_id,
                lead_type=LeadType.STUDENT,  # ← NEVER from frontend
                name=name,
                email=email,
                mobile=mobile,
                pipeline_stage_id=pipeline_stage.id,
                created_by=gep_user.id,
                assigned_to=gep_user.id
            )
            db.session.add(lead)
            db.session.flush()
            
            # Create Student Lead Detail
            detail = StudentLeadDetail(
                lead_id=lead.id,
                country_interested=student_details.get('country_interested') if student_details else None,
                level_of_study=student_details.get('level_of_study') if student_details else None,
                current_cgpa=student_details.get('current_cgpa') if student_details else None,
                college_name=student_details.get('college_name') if student_details else None
            )
            db.session.add(detail)
            db.session.commit()
            
            return True, lead, "Student lead submitted successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)
    
    @staticmethod
    def get_gep_context(gep_id: str) -> Tuple[bool, Optional[Dict[str, Any]], str]:
        """
        Get GEP context for UI - safe display info only.
        
        Returns: gep_name, gep_phone (display-only, no sensitive data)
        """
        try:
            # Get GEP user - gep_id is now User.id!
            gep_user = User.query.filter_by(id=gep_id).first()
            if not gep_user:
                return False, None, "GEP not found"
            
            context = {
                'gep_name': f"{gep_user.first_name} {gep_user.last_name}",
                'gep_email': gep_user.email
            }
            
            return True, context, "Context retrieved"
            
        except Exception as e:
            return False, None, str(e)
    
    @staticmethod
    def get_lead(lead_id: str) -> Optional[Lead]:
        """Get lead by ID."""
        return Lead.query.filter_by(id=lead_id).first()
    
    @staticmethod
    def get_leads_by_gep(gep_id: str) -> list:
        """Get all leads attributed to a GEP."""
        return Lead.query.filter_by(gep_id=gep_id).all()
    
    # PHASE 2: JWT-authenticated lead creation methods
    @staticmethod
    def create_lead_jwt(
        user_id: str,
        lead_type: str,
        name: str,
        mobile: str,
        email: Optional[str] = None,
        gep_id: Optional[str] = None,
        **kwargs
    ) -> Tuple[bool, Optional[Lead], str]:
        """Create lead using JWT authentication."""
        try:
            # Get first pipeline stage
            pipeline_stage = PipelineStage.query.filter_by(name='Leads').first()
            if not pipeline_stage:
                pipeline_stage = PipelineStage.query.filter_by(order_no=1).first()
            
            if not pipeline_stage:
                return False, None, "Pipeline stage not found"
            
            print("=" * 60)
            print("CREATING LEAD (JWT)")
            print("Lead Name:", name)
            print("Lead Type:", lead_type)
            print("Assigned gep_id:", gep_id)
            print("User ID:", user_id)
            print("=" * 60)
            
            # Create Lead
            lead = Lead(
                lead_type=LeadType.GEP if lead_type == 'GEP' else LeadType.STUDENT,
                name=name,
                email=email,
                mobile=mobile,
                gep_id=gep_id,
                pipeline_stage_id=pipeline_stage.id,
                created_by=user_id
            )
            db.session.add(lead)
            db.session.flush()
            
            # Create specific details based on lead type
            if lead_type == 'GEP':
                detail = GepLeadDetail(
                    lead_id=lead.id,
                    current_occupation=kwargs.get('current_occupation'),
                    city=kwargs.get('city'),
                    highest_qualification=kwargs.get('highest_qualification'),
                    daily_time_dedication=kwargs.get('daily_time_dedication')
                )
            else:  # STUDENT
                detail = StudentLeadDetail(
                    lead_id=lead.id,
                    country_interested=kwargs.get('country_interested'),
                    level_of_study=kwargs.get('level_of_study'),
                    current_cgpa=kwargs.get('current_cgpa'),
                    college_name=kwargs.get('college_name')
                )
            
            db.session.add(detail)
            db.session.commit()
            
            return True, lead, "Lead created successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)
    
    @staticmethod
    def get_all_leads() -> List[Dict[str, Any]]:
        """Get all leads with stage information."""
        leads = db.session.query(Lead, PipelineStage, User, GepPartnerPipeline).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            User, User.id == Lead.gep_id  # Directly use User.id == Lead.gep_id!
        ).outerjoin(
            GepPartnerPipeline, GepPartnerPipeline.user_id == User.id
        ).order_by(Lead.updated_at.desc()).all()
        
        result = []
        for lead, stage, gep_user, gep_pipeline in leads:
            # DEBUG
            print("DEBUG LEAD GEP ID:", lead.gep_id)
            print("DEBUG PIPELINE USER:", gep_pipeline.user_id if gep_pipeline else None)
            print("DEBUG STAGE:", gep_pipeline.stage if gep_pipeline else "NO PIPELINE")
            
            result.append({
                'id': str(lead.id),
                'gep_id': lead.gep_id,
                'name': lead.name,
                'email': lead.email,
                'mobile': lead.mobile,
                'lead_type': str(lead.lead_type.value),
                'pipeline_stage': {
                    'id': str(stage.id),
                    'name': stage.name,
                    'order_no': stage.order_no
                },
                'stage': {
                    'name': gep_pipeline.stage if gep_pipeline else "WATCHLIST"
                },
                'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat()
            })
        
        return result
    
    @staticmethod
    def get_leads_by_stage(
        stage_name: Optional[str] = None,
        search: Optional[str] = None,
        sort_by: Optional[str] = None,
        sort_order: Optional[str] = None,
        start_date: Optional[str] = None,
        end_date: Optional[str] = None,
        lead_type: Optional[str] = None
    ) -> List[Dict[str, Any]]:
        """Get leads with filtering, searching, sorting, and date filtering."""
        from datetime import datetime
        from sqlalchemy import or_, and_
        
        CreatedByUser = db.aliased(User)
        GepUser = db.aliased(User)
        Meeting = db.aliased(LeadMeeting)
        
        query = db.session.query(
            Lead, 
            PipelineStage,
            StudentLeadDetail,
            CreatedByUser,
            GepUser,
            GepPartnerPipeline,
            Meeting
        ).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
        ).outerjoin(
            CreatedByUser, Lead.created_by == CreatedByUser.id
        ).outerjoin(
            GepUser, GepUser.id == Lead.gep_id
        ).outerjoin(
            GepPartnerPipeline, GepPartnerPipeline.user_id == GepUser.id
        ).outerjoin(
            Meeting, Meeting.lead_id == Lead.id
        )
        
        # Filter by lead type (GEP/STUDENT) - SAFE WAY
        if lead_type:
            try:
                lead_type_normalized = lead_type.strip().upper()
                print(f"DEBUG: FILTERING LEAD TYPE: {lead_type_normalized}")
                enum_lead_type = LeadType[lead_type_normalized]
                query = query.filter(Lead.lead_type == enum_lead_type)
            except Exception as e:
                print("DEBUG FILTER ERROR:", str(e))

        # Filter by pipeline stage
        if stage_name:
            query = query.filter(PipelineStage.name == stage_name)
        
        # Apply search on multiple fields
        if search:
            search_term = f"%{search}%"
            query = query.filter(
                or_(
                    Lead.name.ilike(search_term),
                    Lead.email.ilike(search_term),
                    Lead.mobile.ilike(search_term),
                    Lead.gep_id.ilike(search_term)
                )
            )
        
        # Apply date range filter on created_at
        if start_date:
            try:
                start_dt = datetime.fromisoformat(start_date.replace('Z', '+00:00'))
                query = query.filter(Lead.created_at >= start_dt)
            except ValueError:
                pass
        
        if end_date:
            try:
                end_dt = datetime.fromisoformat(end_date.replace('Z', '+00:00'))
                query = query.filter(Lead.created_at <= end_dt)
            except ValueError:
                pass
        
        # Apply sorting
        if sort_by and sort_order:
            if sort_by == 'created_at':
                if sort_order.lower() == 'desc':
                    query = query.order_by(Lead.created_at.desc())
                else:
                    query = query.order_by(Lead.created_at.asc())
            elif sort_by == 'name':
                if sort_order.lower() == 'desc':
                    query = query.order_by(Lead.name.desc())
                else:
                    query = query.order_by(Lead.name.asc())
            else:
                query = query.order_by(Lead.updated_at.desc())
        else:
            query = query.order_by(Lead.updated_at.desc())
        
        leads = query.all()
        print("DEBUG: TOTAL ROWS RETURNED:", len(leads))
        print("DEBUG: RETURNED LEAD TYPES:", [str(lead.lead_type.value) for lead, _, _, _, _, _, _ in leads])
        if leads:
            first_lead = leads[0]
            print(f"DEBUG: First row has {len(first_lead)} elements")
            print(f"DEBUG: First lead id={first_lead[0].id}, meeting={first_lead[6]}")
        
        result = []
        for lead, stage, student_details, created_by_user, gep_user, gep_pipeline, meeting in leads:
            created_by_name = None
            if created_by_user:
                created_by_name = f"{(created_by_user.first_name or '').strip()} {(created_by_user.last_name or '').strip()}".strip()
                created_by_name = created_by_name if created_by_name else "N/A"
            
            meeting_scheduled = False
            meeting_date = None
            if meeting:
                meeting_scheduled = True
                if meeting.meeting_date and meeting.meeting_time:
                    meeting_dt = datetime.combine(meeting.meeting_date, meeting.meeting_time)
                    meeting_dt_utc = meeting_dt.replace(tzinfo=timezone.utc)
                    meeting_date = meeting_dt_utc.isoformat()
                elif meeting.meeting_date:
                    meeting_dt_utc = datetime.combine(meeting.meeting_date, datetime.min.time()).replace(tzinfo=timezone.utc)
                    meeting_date = meeting_dt_utc.isoformat()
                print(f"DEBUG: Lead {lead.id} has meeting - scheduled={meeting_scheduled}, date={meeting_date}")
            else:
                print(f"DEBUG: Lead {lead.id} has NO meeting")

            result.append({
                'id': str(lead.id),
                'gep_id': lead.gep_id,
                'name': lead.name,
                'email': lead.email,
                'mobile': lead.mobile,
                'lead_type': str(lead.lead_type.value),
                'pipeline_stage': {
                    'id': str(stage.id),
                    'name': stage.name,
                    'order_no': stage.order_no
                },
                'user': {
                    'first_name': created_by_user.first_name if created_by_user else None,
                    'last_name': created_by_user.last_name if created_by_user else None
                },
                'stage': {
                    'name': gep_pipeline.stage if gep_pipeline else "WATCHLIST"
                },
                'created_by_name': created_by_name,
                'college_name': student_details.college_name if student_details else None,
                'level_of_study': student_details.level_of_study if student_details else None,
                'current_cgpa': student_details.current_cgpa if student_details else None,
                'country_interested': student_details.country_interested if student_details else None,
                'meeting_scheduled': meeting_scheduled,
                'meeting_date': meeting_date,
                'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat()
            })
        
        return result

    # PHASE 3: Pipeline movement methods
    @staticmethod
    def save_stage_history(lead, from_stage, to_stage, moved_by_user, custom_note: str = None):
        from app.models.lead_stage_history import LeadStageHistory
        moved_by_name = None
        if moved_by_user:
            moved_by_name = f"{(moved_by_user.first_name or '').strip()} {(moved_by_user.last_name or '').strip()}".strip()
        
        final_note = custom_note if custom_note else f"Lead moved from {from_stage} to {to_stage}"
        
        history = LeadStageHistory(
            lead_id=lead.id,
            lead_name=lead.name,
            note=final_note,
            from_stage=from_stage,
            to_stage=to_stage,
            moved_by_user_id=moved_by_user.id if moved_by_user else None,
            moved_by_name=moved_by_name
        )
        db.session.add(history)

    @staticmethod
    def update_lead_stage_by_name(lead_id: str, stage_name: str, moved_by_user_id: str = None, custom_note: str = None) -> Tuple[bool, Optional[Lead], str]:
        """Update lead pipeline stage by name."""
        try:
            # Validate lead exists
            lead = Lead.query.filter_by(id=lead_id).first()
            if not lead:
                return False, None, "Lead not found"
            
            # Get current stage before update
            from_stage = lead.pipeline_stage.name if lead.pipeline_stage else None
            
            # Validate pipeline stage exists
            pipeline_stage = PipelineStage.query.filter_by(name=stage_name).first()
            if not pipeline_stage:
                return False, None, f"Pipeline stage '{stage_name}' not found"
            
            # Update lead stage
            lead.pipeline_stage_id = pipeline_stage.id
            
            # Record stage history using central function
            from app.models.user import User
            moved_by_user = User.query.filter_by(id=moved_by_user_id).first() if moved_by_user_id else None
            LeadService.save_stage_history(
                lead=lead,
                from_stage=from_stage,
                to_stage=stage_name,
                moved_by_user=moved_by_user,
                custom_note=custom_note
            )
            
            db.session.commit()
            
            return True, lead, f"Lead moved to {stage_name} successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)

    @staticmethod
    def update_lead_stage(lead_id: str, pipeline_stage_id: str, moved_by_user_id: str = None, custom_note: str = None) -> Tuple[bool, Optional[Lead], str]:
        """Update lead pipeline stage."""
        try:
            # Validate lead exists
            lead = Lead.query.filter_by(id=lead_id).first()
            if not lead:
                return False, None, "Lead not found"
            
            # Get current stage before update
            from_stage = lead.pipeline_stage.name if lead.pipeline_stage else None
            
            # Validate pipeline stage exists
            pipeline_stage = PipelineStage.query.filter_by(id=pipeline_stage_id).first()
            if not pipeline_stage:
                return False, None, "Pipeline stage not found"
            
            # Update lead stage
            lead.pipeline_stage_id = pipeline_stage_id
            
            # Record stage history using central function
            from app.models.user import User
            moved_by_user = User.query.filter_by(id=moved_by_user_id).first() if moved_by_user_id else None
            LeadService.save_stage_history(
                lead=lead,
                from_stage=from_stage,
                to_stage=pipeline_stage.name,
                moved_by_user=moved_by_user,
                custom_note=custom_note
            )
            
            db.session.commit()
            
            return True, lead, "Lead stage updated successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, None, str(e)

    @staticmethod
    def get_pipeline_stages() -> List[Dict[str, Any]]:
        """Get all pipeline stages."""
        stages = PipelineStage.query.order_by(PipelineStage.order_no).all()
        
        return [
            {
                'id': str(stage.id),
                'name': stage.name,
                'order_no': stage.order_no
            }
            for stage in stages
        ]

    
    
    @staticmethod
    def get_converted_leads_for_invite() -> List[Dict[str, Any]]:
        """Get converted leads with invite status from joined tables."""
        from app.models.invite import invite_table, TokenStatus
        
        # Get converted stage
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        if not converted_stage:
            return []
        
        # Query leads with left join to invite_table
        leads_with_invites = db.session.query(
            Lead, 
            GepLeadDetail, 
            invite_table
        ).join(
            GepLeadDetail, Lead.id == GepLeadDetail.lead_id
        ).outerjoin(
            invite_table, Lead.id == invite_table.lead_id
        ).filter(
            Lead.pipeline_stage_id == converted_stage.id,
            Lead.lead_type == LeadType.GEP
        ).order_by(Lead.updated_at.desc()).all()
        
        result = []
        for lead, gep_detail, invite in leads_with_invites:
            if invite:
                if invite.token_status == TokenStatus.ACCEPTED:
                    invite_status = 'Accepted'
                    can_invite = False
                elif invite.token_status == TokenStatus.PENDING:
                    invite_status = 'Invited'
                    can_invite = True  # Allow re-invite
                else:
                    invite_status = 'Not Invited'
                    can_invite = True
            else:
                # No invite record exists yet
                invite_status = 'Not Invited'
                can_invite = True
            
            result.append({
                'id': str(lead.id),
                'name': lead.name,
                'email': lead.email,
                'phone': lead.mobile,
                'course_interest': gep_detail.current_occupation or 'N/A',
                'converted_date': lead.updated_at.replace(tzinfo=timezone.utc).isoformat(),
                'invite_status': invite_status,
                'can_invite': can_invite
            })
        
        return result
    

    @staticmethod
    def validate_invite_token(token: str) -> Tuple[bool, Optional[Dict[str, Any]], str]:
        """Validate invite token and return user data."""
        try:
            from app.models.invite import invite_table, TokenStatus
            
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
            
            # Get user data from email (assuming this is for lead conversion)
            # For now, return basic info from invite
            invite_data = {
                'email': invite.email,
                'name': invite.email.split('@')[0].title(),  # Basic name from email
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
            from app.models.invite import invite_table, TokenStatus
            
            # Validate token first
            success, invite_data, message = LeadService.validate_invite_token(token)
            if not success:
                return False, None, message
            
            # Get invite
            invite = invite_table.query.filter_by(token_hash=token).first()
            
            # Check if user already exists
            existing_user = User.query.filter_by(email=invite.email, deleted_at=None).first()
            if existing_user:
                return False, None, "User account already exists"
            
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
            from app.models.user_role import UserRole
            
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
    
    @staticmethod
    def complete_onboarding(user_id: str, skip_onboarding: bool = False) -> Tuple[bool, str]:
        """Complete user onboarding process."""
        try:
            user = User.query.filter_by(id=user_id, deleted_at=None).first()
            if not user:
                return False, "User not found"
            
            # Check user role
            user_roles = [role.name for role in user.get_roles()]
            is_gep_admin = 'gep_admin' in user_roles
            is_gep_user = 'gep_user' in user_roles
            
            if is_gep_admin:
                # GEP Admin: Can skip onboarding entirely
                if skip_onboarding:
                    user.onboarding_status = OnboardingStatus.APPROVED
                else:
                    user.onboarding_status = OnboardingStatus.APPROVED
            elif is_gep_user:
                # GEP User: Check if all required documents are uploaded
                required_docs = [
                    'aadhar_card', 'address_proof', 'pan_card', 
                    'bank_passbook', 'photograph', 'qualification_certificate'
                ]
                
                uploaded_docs = UserKycDocument.query.filter_by(user_id=user.id).all()
                uploaded_types = [doc.document_type for doc in uploaded_docs]
                
                missing_docs = [doc for doc in required_docs if doc not in uploaded_types]
                
                if missing_docs:
                    return False, f"Missing required documents: {', '.join(missing_docs)}"
                
                # Complete onboarding but KYC pending approval
                user.onboarding_status = OnboardingStatus.KYC_PENDING
                user.kyc_status = 'PENDING'
            else:
                return False, "Invalid user role"
            
            db.session.commit()
            
            return True, "Onboarding completed successfully"
            
        except Exception as e:
            db.session.rollback()
            return False, f"Onboarding completion failed: {str(e)}"
