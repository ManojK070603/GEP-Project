from flask import Blueprint, request, session, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from marshmallow import ValidationError
from datetime import timezone
import uuid

from app.extensions import db
from app.models.lead import Lead, LeadType
from app.models.pipeline_stage import PipelineStage
from app.models.student_lead_detail import StudentLeadDetail
from app.models.gep_partner_pipeline import GepPartnerPipeline
from app.models.user import User
from app.models.payment import Payment
from app.leads.services import LeadService
from app.leads.schemas import (
    CreateGepLeadSchema,
    CreateStudentLeadSchema,
    CreateLeadSchema,
    UpdateLeadStageSchema,
    LeadResponseSchema
)
from app.utils.response import success_response, error_response, validation_error_response

leads_bp = Blueprint('leads', __name__)


@leads_bp.route('/resolve-gep', methods=['GET'])
def resolve_gep():
    """
    Step 1: Validate QR token and bind GEP to session.
    
    Query param: t=<TOKEN>
    Response: 200 if valid (session set), 401/403 if invalid
    """
    try:
        token_str = request.args.get('t')
        if not token_str:
            return error_response('Token required', 400)
        
        success, gep_id, message = LeadService.resolve_qr_token(token_str)
        
        if not success:
            # Return 403 for invalid/inactive, 401 for not found
            status_code = 403 if "not found" not in message.lower() else 401
            return error_response(message, status_code)
        
        # Bind to session
        session['gep_id'] = gep_id
        session['qr_token'] = token_str
        
        return success_response(
            {'message': 'Session established'},
            'Token valid'
        )
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/submit-gep-lead', methods=['POST'])
def submit_gep_lead():
    """
    Step 2a: Save GEP lead.
    
    Requires: valid session with gep_id
    Body: name, mobile, email (opt), gep_details (opt)
    
    CRITICAL: lead_type is HARDCODED to GEP - never from frontend
    """
    try:
        # Check session
        gep_id = session.get('gep_id')
        if not gep_id:
            return error_response('No attribution context found', 403)
        
        # Validate input
        schema = CreateGepLeadSchema()
        data = schema.load(request.get_json() or {})
        
        # Create lead
        success, lead, message = LeadService.create_gep_lead(
            gep_id=gep_id,
            name=data['name'],
            mobile=data['mobile'],
            email=data.get('email'),
            gep_details=data.get('gep_details')
        )
        
        if not success:
            return error_response(message, 400)
        
        return success_response(
            {
                'lead_id': str(lead.id),
                'name': lead.name,
                'lead_type': 'GEP'
            },
            message,
            200
        )
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/submit-student-lead', methods=['POST'])
def submit_student_lead():
    """
    Step 2b: Save Student lead.
    
    Requires: valid session with gep_id
    Body: name, mobile, email (opt), student_details (opt)
    
    CRITICAL: lead_type is HARDCODED to STUDENT - never from frontend
    """
    try:
        # Check session
        gep_id = session.get('gep_id')
        if not gep_id:
            return error_response('No attribution context found', 403)
        
        # Validate input
        schema = CreateStudentLeadSchema()
        data = schema.load(request.get_json() or {})
        
        # Create lead
        success, lead, message = LeadService.create_student_lead(
            gep_id=gep_id,
            name=data['name'],
            mobile=data['mobile'],
            email=data.get('email'),
            student_details=data.get('student_details')
        )
        
        if not success:
            return error_response(message, 400)
        
        return success_response(
            {
                'lead_id': str(lead.id),
                'name': lead.name,
                'lead_type': 'STUDENT'
            },
            message,
            200
        )
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/gep-context', methods=['GET'])
def gep_context():
    """
    Step 3: Return GEP context for UI success screen.
    
    Returns: Display-only data (gep_name, gep_email)
    No sensitive data.
    """
    try:
        # Check session
        gep_id = session.get('gep_id')
        if not gep_id:
            return error_response('No attribution context found', 403)
        
        # Get context
        success, context, message = LeadService.get_gep_context(gep_id)
        
        if not success:
            return error_response(message, 404)
        
        return success_response(context, 'Context retrieved')
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/leads/my', methods=['GET'])
@jwt_required()
def get_my_leads():
    """Get leads created by the current user (JWT authenticated)."""
    try:
        current_user_id = get_jwt_identity()
        # Optional stage filter
        stage_name = request.args.get('stage_name')
        from sqlalchemy import or_
        from sqlalchemy.orm import aliased
        CreatedByUser = aliased(User)
        query = db.session.query(
            Lead,
            PipelineStage,
            StudentLeadDetail,
            User,
            GepPartnerPipeline,
            CreatedByUser
        ).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
        ).outerjoin(
            User, User.id == Lead.gep_id  # Now Lead.gep_id == User.id directly!
        ).outerjoin(
            GepPartnerPipeline, GepPartnerPipeline.user_id == User.id
        ).outerjoin(
            CreatedByUser, CreatedByUser.id == Lead.created_by
        ).filter(
            Lead.created_by == current_user_id,
            Lead.lead_type == LeadType.STUDENT
        )
        if stage_name:
            query = query.filter(PipelineStage.name == stage_name)
        leads = query.order_by(Lead.updated_at.desc()).all()
        result = []
        for lead, stage, student_details, gep_user, gep_pipeline, created_by_user in leads:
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
                'college_name': student_details.college_name if student_details else None,
                'level_of_study': student_details.level_of_study if student_details else None,
                'current_cgpa': student_details.current_cgpa if student_details else None,
                'country_interested': student_details.country_interested if student_details else None,
                'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat()
            })
        return success_response(result, f'Found {len(result)} leads')
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/leads/<uuid:lead_id>/details', methods=['GET'])
@jwt_required()
def get_lead_details(lead_id):
    """
    Get comprehensive lead details including student details and stage history.
    """
    try:
        from sqlalchemy.orm import aliased
        
        print("DETAIL LEAD ID:", lead_id)
        
        # Print all lead IDs in DB for debugging
        print("=== ALL LEAD IDS IN DB ===")
        all_leads = Lead.query.all()
        for l in all_leads:
            print(f"  ID: {l.id}, TYPE: {l.lead_type}")
        print("==========================")
        
        CreatedByUser = aliased(User)
        
        # First, just get the lead to check if it exists
        lead = Lead.query.filter_by(id=lead_id).first()
        print("FOUND LEAD:", lead)
        if not lead:
            return error_response('Lead not found', 404)
        
        print("LEAD TYPE:", lead.lead_type)
        
        # Now get the full details with proper joins
        if lead.lead_type == LeadType.STUDENT:
            query = db.session.query(
                Lead,
                PipelineStage,
                StudentLeadDetail,
                CreatedByUser
            ).join(
                PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
            ).outerjoin(
                StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
            ).outerjoin(
                CreatedByUser, CreatedByUser.id == Lead.created_by
            ).filter(Lead.id == lead_id)
        else:  # GEP Lead
            from app.models.gep_lead_detail import GepLeadDetail
            query = db.session.query(
                Lead,
                PipelineStage,
                GepLeadDetail,
                CreatedByUser
            ).join(
                PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
            ).outerjoin(
                GepLeadDetail, Lead.id == GepLeadDetail.lead_id
            ).outerjoin(
                CreatedByUser, CreatedByUser.id == Lead.created_by
            ).filter(Lead.id == lead_id)
        
        result = query.first()
        
        if not result:
            return error_response('Lead not found', 404)
        
        if lead.lead_type == LeadType.STUDENT:
            lead, stage, details, created_by_user = result
        else:
            lead, stage, details, created_by_user = result
        
        # Build lead details with all required fields
        lead_details = {
            'id': str(lead.id),
            'name': lead.name,
            'email': lead.email,
            'mobile': lead.mobile,
            'lead_type': str(lead.lead_type.value),
            'current_stage': stage.name,
            'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
            'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat(),
            'created_by_name': f"{(created_by_user.first_name or '').strip()} {(created_by_user.last_name or '').strip()}".strip() if created_by_user else "N/A",
        }
        
        # Add student-specific fields
        if lead.lead_type == LeadType.STUDENT:
            lead_details.update({
                'college_name': details.college_name if details else None,
                'current_cgpa': details.current_cgpa if details else None,
                'graduation_year': details.graduation_year if details else None,
                'country_interested': details.country_interested if details else None,
                'intake': details.intake if details else None,
                'budget': details.budget if details else None,
                'level_of_study': details.level_of_study if details else None,
                'services_interested': None,
            })
        else:
            # Add GEP-specific fields
            # Calculate student count: number of students where gep_id = lead.gep_id
            student_count = Lead.query.filter_by(gep_id=lead.gep_id, lead_type=LeadType.STUDENT).count()
            
            lead_details.update({
                'current_occupation': getattr(details, 'current_occupation', '') if details else '',
                'selected_city': getattr(details, 'city', '') if details else '',
                'highest_qualification': getattr(details, 'highest_qualification', '') if details else '',
                'time_dedication': getattr(details, 'daily_time_dedication', '') if details else '',
                'experience': '',
                'student_count': student_count,
                'partner_type': 'GEP Lead',
                'lead_status': stage.name,
                'notes': '',
            })
        
        # Get stage history with fallback
        stage_history_list = []
        try:
            from app.models.lead_stage_history import LeadStageHistory
            stage_history = LeadStageHistory.query.filter_by(lead_id=lead_id).order_by(LeadStageHistory.created_at.desc()).all()
            for entry in stage_history:
                stage_history_list.append({
                    'note': entry.note,
                    'from_stage': entry.from_stage,
                    'to_stage': entry.to_stage,
                    'lead_name': entry.lead_name,
                    'moved_by_name': entry.moved_by_name,
                    'created_at': entry.created_at.replace(tzinfo=timezone.utc).isoformat()
                })
        except Exception as e:
            print("Stage history error:", e)
            stage_history_list = []
        
        return success_response({
            'lead_details': lead_details,
            'notes': stage_history_list,
            'stage_history': stage_history_list,
            'timeline': stage_history_list
        }, 'Lead details retrieved')
        
    except Exception as e:
        db.session.rollback()
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)


@leads_bp.route('/leads/<uuid:lead_id>', methods=['GET'])
def get_lead(lead_id):
    """
    Get lead details (optional - for admin only later).
    """
    try:
        lead = LeadService.get_lead(lead_id)
        
        if not lead:
            return error_response('Lead not found', 404)
        
        response_data = {
            'id': str(lead.id),
            'name': lead.name,
            'email': lead.email,
            'mobile': lead.mobile,
            'lead_type': str(lead.lead_type.value),
            'gep_id': lead.gep_id,
            'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat()
        }
        
        return success_response(response_data, 'Lead retrieved')
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route("/leads/<uuid:lead_id>", methods=["PUT"])
@jwt_required()
def update_lead(lead_id):
    try:
        user_id = get_jwt_identity()
        lead = Lead.query.get_or_404(lead_id)
        data = request.json

        if 'name' in data:
            lead.name = data['name']
        if 'mobile' in data:
            lead.mobile = data['mobile']
        if 'email' in data:
            lead.email = data['email']
        if 'lead_type' in data:
            lead.lead_type = data['lead_type']

        db.session.commit()

        lead_schema = LeadResponseSchema()
        return jsonify({
            "success": True,
            "message": "Lead updated successfully",
            "data": lead_schema.dump(lead)
        }), 200

    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        db.session.rollback()
        return error_response(str(e), 500)


@leads_bp.route('/leads/gep/<gep_id>', methods=['GET'])
def get_leads_by_gep(gep_id):
    """Get all leads by GEP (optional - admin endpoint later)."""
    try:
        leads = LeadService.get_leads_by_gep(gep_id)
        
        response_data = [
            {
                'id': str(lead.id),
                'name': lead.name,
                'mobile': lead.mobile,
                'email': lead.email,
                'lead_type': str(lead.lead_type.value),
                'created_at': lead.created_at.isoformat()
            }
            for lead in leads
        ]
        
        return success_response(response_data, f'Found {len(leads)} leads')
        
    except Exception as e:
        return error_response(str(e), 500)


# PHASE 2: JWT-authenticated lead management endpoints
@leads_bp.route('/leads', methods=['POST'])
@jwt_required()
def create_lead():
    """Create a new lead (JWT authenticated)."""
    try:
        # Get current user from JWT
        current_user_id = get_jwt_identity()
        from app.models.user import User
        current_user = User.query.get(current_user_id)
        
        print("DEBUG CURRENT USER ID:", current_user.id if current_user else None)
        
        # Validate input
        schema = CreateLeadSchema()
        data = schema.load(request.get_json() or {})
        
        # --- STEP 1: CREATE/GET USER ---
        user = User.query.filter_by(email=data["email"]).first()
        
        if not user:
            print(f"DEBUG: Creating user for {data['email']}")
            
            # Generate username from email (before @)
            username = data["email"].split('@')[0]
            
            user = User(
                username=username,
                email=data["email"],
                first_name=data["name"],
                last_name="",
                is_active=True,
                is_password_set=False
            )
            
            db.session.add(user)
            db.session.flush()
            
            # Assign gep_user role if GEP lead
            lead_type_val = data.get('lead_type') or data.get('leadType') or 'GEP'
            if lead_type_val == 'GEP':
                from app.models.role import Role
                from app.models.user_role import UserRole
                
                gep_role = Role.query.filter_by(name='gep_user').first()
                if gep_role:
                    user_role = UserRole(
                        user_id=user.id,
                        role_id=gep_role.id
                    )
                    db.session.add(user_role)
                    db.session.flush()
        
        # --- STEP 2: CREATE GEP PARTNER PIPELINE IF NOT EXIST ---
        pipeline = GepPartnerPipeline.query.filter_by(user_id=user.id).first()
        
        if not pipeline:
            print(f"DEBUG: Creating pipeline for user {user.id}")
            
            pipeline = GepPartnerPipeline(
                user_id=user.id,
                stage="WATCHLIST"
            )
            
            db.session.add(pipeline)
            db.session.flush()
        
        # --- STEP 3: CHECK IF GEP LEAD ALREADY EXISTS ---
        existing_lead = None
        lead_type_val = data.get('lead_type') or data.get('leadType') or 'GEP'
        if lead_type_val == 'GEP':
            from app.models.lead import Lead, LeadType
            existing_lead = Lead.query.filter_by(
                email=data["email"],
                lead_type=LeadType.GEP
            ).first()
        
        lead = None
        if not existing_lead:
            # --- STEP 3.5: CREATE LEAD LINKED TO USER ---
            # Get first pipeline stage
            from app.models.pipeline_stage import PipelineStage
            pipeline_stage = PipelineStage.query.filter_by(name='Leads').first()
            if not pipeline_stage:
                pipeline_stage = PipelineStage.query.filter_by(order_no=1).first()
            
            if not pipeline_stage:
                return error_response("Pipeline stage not found", 400)
            
            # Create Lead
            from app.models.lead import Lead, LeadType
            from app.models.gep_lead_detail import GepLeadDetail
            from app.models.student_lead_detail import StudentLeadDetail
            
            # Map phone to mobile if mobile is not present
            mobile = data.get("mobile") or data.get("phone")
            if not mobile:
                return error_response("Mobile or phone number is required", 400)
            
            lead_type_val = data.get('lead_type') or data.get('leadType') or 'GEP'
            
            print("=" * 60)
            print("CREATE LEAD ONBOARDING")
            print("Lead Type:", lead_type_val)
            print("User ID:", user.id)
            print("User Name:", data["name"])
            print("Current User ID:", current_user_id)
            print("Data keys:", list(data.keys()))
            print("=" * 60)
            
            # Determine gep_id based on lead type
            lead_gep_id = None
            if lead_type_val == 'GEP':
                lead_gep_id = user.id  # GEP lead's own user ID
            else:
                # Student lead - check if data has gep_lead_id or something similar
                student_gep_id = data.get('gep_lead_id') or data.get('gepLeadId')
                if student_gep_id:
                    lead_gep_id = student_gep_id
                else:
                    # Fallback to current user if no GEP lead specified
                    lead_gep_id = current_user_id
            
            lead = Lead(
                name=data["name"],
                email=data["email"],
                mobile=mobile,
                lead_type=LeadType.GEP if lead_type_val == 'GEP' else LeadType.STUDENT,
                gep_id=lead_gep_id,  # Use correct gep_id based on type
                pipeline_stage_id=pipeline_stage.id,
                created_by=current_user_id,
                assigned_to=current_user_id
            )
            
            db.session.add(lead)
            db.session.flush()
            
            # Create specific details based on lead type
            if lead_type_val == 'GEP':
                detail = GepLeadDetail(
                    lead_id=lead.id,
                    current_occupation=data.get('current_occupation'),
                    city=data.get('city'),
                    highest_qualification=data.get('highest_qualification'),
                    daily_time_dedication=data.get('daily_time_dedication')
                )
            else:  # STUDENT
                detail = StudentLeadDetail(
                    lead_id=lead.id,
                    country_interested=data.get('country') or data.get('country_interested'),
                    level_of_study=data.get('level_of_study'),
                    current_cgpa=data.get('cgpa') or data.get('current_cgpa'),
                    college_name=data.get('college_name'),
                    graduation_year=data.get('graduation_year'),
                    intake=data.get('intake'),
                    budget=data.get('budget')
                )
            
            db.session.add(detail)
        else:
            # Use existing lead
            lead = existing_lead
        
        # --- STEP 4: SEND INVITE AUTOMATICALLY ---
        from app.user_management.services import UserManagement
        from app.models.role import Role
        from datetime import datetime, timedelta
        
        print(f"DEBUG: Auto sending invite to {user.email}")
        
        # Get role - default to gep_user
        role_obj = Role.query.filter_by(name='gep_user').first()
        
        # Call UserManagement.create_invite directly with correct params
        if role_obj and lead:
            UserManagement.create_invite(
                email=user.email, 
                role_id=role_obj.id, 
                role='gep_user', 
                invited_by=current_user.id, 
                expires_at=datetime.utcnow() + timedelta(days=7), 
                lead_id=lead.id,
                skip_commit=True  # Skip internal commit, let create_lead do final commit
            )
        
        # --- STEP 5: FINAL COMMIT ---
        db.session.commit()
        
        return success_response(
            {
                'id': str(lead.id),
                'name': lead.name,
                'email': lead.email,
                'mobile': lead.mobile,
                'lead_type': str(lead.lead_type.value)
            },
            "Lead created successfully",
            200
        )
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/leads', methods=['GET'])
@jwt_required()
def get_leads():
    """Get leads with filtering, searching, sorting, and date filtering (JWT authenticated)."""
    try:
        stage_name = request.args.get('stage_name')
        search = request.args.get('search')
        sort_by = request.args.get('sort_by')
        sort_order = request.args.get('sort_order')
        start_date = request.args.get('start_date')
        end_date = request.args.get('end_date')
        lead_type = request.args.get('lead_type')
        
        # --- STEP 2: MODIFY get_leads API (ONLY FOR GEP) ---
        if lead_type == 'GEP':
            from sqlalchemy.orm import aliased
            from app.models.user import User
            from app.models.user_role import UserRole
            from app.models.role import Role
            
            gep_role = Role.query.filter_by(name='gep_user').first()
            
            query = db.session.query(
                User,
                Lead,
                GepPartnerPipeline.stage
            ).outerjoin(
                Lead,
                (Lead.gep_id == User.id) & (Lead.lead_type == LeadType.GEP)
            ).outerjoin(
                GepPartnerPipeline,
                GepPartnerPipeline.user_id == User.id
            )
            
            if gep_role:
                query = query.join(UserRole, UserRole.user_id == User.id)\
                    .filter(UserRole.role_id == gep_role.id)
            
            results = query.all()
            
            data = []
            
            for user, lead, stage in results:
                # Get mobile from user details
                from app.models.user_details import UserDetails
                user_details = UserDetails.query.filter_by(user_id=user.id).first()
                
                data.append({
                    "id": str(lead.id) if lead else str(user.id),
                    "name": f"{user.first_name or ''} {user.last_name or ''}".strip(),
                    "email": user.email,
                    "mobile": user_details.mobile if user_details and hasattr(user_details, 'mobile') else None,
                    "lead_type": 'GEP',
                    
                    # User info
                    "user": {
                        "first_name": user.first_name,
                        "last_name": user.last_name
                    },
                    
                    # Lead info (optional)
                    "lead_id": str(lead.id) if lead else None,
                    
                    # Stage from pipeline
                    "stage": {
                        "name": stage if stage else "WATCHLIST"
                    },
                    "pipeline_stage": {
                        "name": stage if stage else "WATCHLIST"
                    }
                })
            
            print("DEBUG GEP LEADS COUNT:", len(data))
            
            return success_response(
                data,
                f'Found {len(data)} GEP partners'
            )
        else:
            # --- STEP 4: KEEP EXISTING LOGIC FOR STUDENT ---
            leads = LeadService.get_leads_by_stage(
                stage_name=stage_name,
                search=search,
                sort_by=sort_by,
                sort_order=sort_order,
                start_date=start_date,
                end_date=end_date,
                lead_type=lead_type
            )
            
            print("DEBUG LEADS COUNT:", len(leads))
            if leads:
                print("DEBUG FIRST LEAD KEYS:", list(leads[0].keys()))
                print("DEBUG FIRST LEAD:", leads[0])
                
            
            return success_response(
                leads,
                f'Found {len(leads)} leads'
            )
        
    except Exception as e:
        print("DEBUG ERROR IN GET LEADS:", str(e))
        return error_response(str(e), 500)


@leads_bp.route('/leads/<uuid:lead_id>/stage', methods=['PUT'])
@jwt_required()
def update_lead_stage_put(lead_id):
    """Update lead pipeline stage by name (JWT authenticated)."""
    try:
        current_user_id = get_jwt_identity()
        data = request.get_json() or {}
        stage_name = data.get('stage')
        custom_note = data.get('note') or data.get('notes')
        
        if not stage_name:
            return error_response("Stage name is required", 400)
            
        # Update lead stage
        success, lead, message = LeadService.update_lead_stage_by_name(
            lead_id=str(lead_id),
            stage_name=stage_name,
            moved_by_user_id=current_user_id,
            custom_note=custom_note
        )
        
        if not success:
            return error_response(message, 400 if "not found" not in message.lower() else 404)
        
        return success_response(
            {
                'id': str(lead.id),
                'name': lead.name,
                'pipeline_stage_id': str(lead.pipeline_stage_id)
            },
            message
        )
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/leads/my/student', methods=['GET'])
@jwt_required()
def get_my_student_leads():
    """Get student leads: admin gets all, regular user gets own."""
    try:
        current_user_id = get_jwt_identity()
        stage_name = request.args.get('stage_name')
        
        current_user = User.query.get(current_user_id)
        
        CreatedByUser = db.aliased(User)
        
        query = db.session.query(
            Lead,
            PipelineStage,
            StudentLeadDetail,
            CreatedByUser
        ).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
        ).outerjoin(
            CreatedByUser, Lead.created_by == CreatedByUser.id
        ).filter(
            Lead.lead_type == LeadType.STUDENT
        )
        
        if not current_user or not current_user.is_superuser:
            query = query.filter(Lead.created_by == current_user_id)
        
        if stage_name:
            query = query.filter(PipelineStage.name == stage_name)
            
        leads = query.order_by(Lead.updated_at.desc()).all()
        
        result = []
        for lead, stage, student_details, created_by_user in leads:
            result.append({
                'id': str(lead.id),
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
                'created_by_name': f"{(created_by_user.first_name or '').strip()} {(created_by_user.last_name or '').strip()}".strip() if created_by_user else "N/A",
                'college_name': student_details.college_name if student_details else None,
                'level_of_study': student_details.level_of_study if student_details else None,
                'current_cgpa': student_details.current_cgpa if student_details else None,
                'country_interested': student_details.country_interested if student_details else None,
                'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat()
            })
            
        print(f"TOTAL STUDENT LEADS: {len(result)}")
        
        return success_response(result, f'Found {len(result)} student leads')
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/contacts/all', methods=['GET'])
@jwt_required()
def get_all_contacts():
    """Get all contacts (students and GEP leads) unified."""
    try:
        current_user_id = get_jwt_identity()
        search = request.args.get('search')
        lead_type = request.args.get('lead_type')  # "all", "student", "gep_lead"
        
        current_user = User.query.get(current_user_id)
        
        from app.models.gep_lead_detail import GepLeadDetail
        
        results = []
        
        # --- Get STUDENT leads ---
        if lead_type in [None, 'all', 'student']:
            CreatedByUser = db.aliased(User)
            student_query = db.session.query(
                Lead,
                PipelineStage,
                StudentLeadDetail,
                CreatedByUser
            ).join(
                PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
            ).outerjoin(
                StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
            ).outerjoin(
                CreatedByUser, Lead.created_by == CreatedByUser.id
            ).filter(
                Lead.lead_type == LeadType.STUDENT
            )
            
            if not current_user or not current_user.is_superuser:
                student_query = student_query.filter(Lead.created_by == current_user_id)
                
            if search:
                student_query = student_query.filter(
                    db.or_(
                        Lead.name.ilike(f'%{search}%'),
                        Lead.email.ilike(f'%{search}%'),
                        Lead.mobile.ilike(f'%{search}%')
                    )
                )
                
            student_leads = student_query.order_by(Lead.updated_at.desc()).all()
            
            for lead, stage, student_details, created_by_user in student_leads:
                results.append({
                    'id': str(lead.id),
                    'name': lead.name,
                    'email': lead.email,
                    'phone': lead.mobile,
                    'type': 'student',
                    'stage': stage.name,
                    'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                    'avatar': None
                })
        
        # --- Get GEP leads ---
        if lead_type in [None, 'all', 'gep_lead']:
            CreatedByUser = db.aliased(User)
            gep_query = db.session.query(
                Lead,
                PipelineStage,
                GepLeadDetail,
                CreatedByUser
            ).join(
                PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
            ).outerjoin(
                GepLeadDetail, Lead.id == GepLeadDetail.lead_id
            ).outerjoin(
                CreatedByUser, Lead.created_by == CreatedByUser.id
            ).filter(
                Lead.lead_type == LeadType.GEP
            )
            
            if not current_user or not current_user.is_superuser:
                gep_query = gep_query.filter(Lead.created_by == current_user_id)
                
            if search:
                gep_query = gep_query.filter(
                    db.or_(
                        Lead.name.ilike(f'%{search}%'),
                        Lead.email.ilike(f'%{search}%'),
                        Lead.mobile.ilike(f'%{search}%')
                    )
                )
                
            gep_leads = gep_query.order_by(Lead.updated_at.desc()).all()
            
            for lead, stage, gep_details, created_by_user in gep_leads:
                results.append({
                    'id': str(lead.id),
                    'name': lead.name,
                    'email': lead.email,
                    'phone': lead.mobile,
                    'type': 'gep_lead',
                    'stage': stage.name,
                    'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                    'avatar': None
                })
        
        # Sort all results by updated_at descending
        results.sort(key=lambda x: x['created_at'], reverse=True)
        
        return success_response(results, f'Found {len(results)} contacts')
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/leads/my/gep', methods=['GET'])
@jwt_required()
def get_my_gep_leads():
    """Get GEP leads created by the current user."""
    try:
        current_user_id = get_jwt_identity()
        stage_name = request.args.get('stage_name')
        
        from app.models.gep_lead_detail import GepLeadDetail
        CreatedByUser = db.aliased(User)
        
        query = db.session.query(
            Lead,
            PipelineStage,
            GepLeadDetail,
            CreatedByUser
        ).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            GepLeadDetail, Lead.id == GepLeadDetail.lead_id
        ).outerjoin(
            CreatedByUser, Lead.created_by == CreatedByUser.id
        ).filter(
            Lead.created_by == current_user_id,
            Lead.lead_type == LeadType.GEP
        )
        
        if stage_name:
            query = query.filter(PipelineStage.name == stage_name)
            
        leads = query.order_by(Lead.updated_at.desc()).all()
        
        result = []
        for lead, stage, gep_details, created_by_user in leads:
            result.append({
                'id': str(lead.id),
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
                'created_by_name': f"{(created_by_user.first_name or '').strip()} {(created_by_user.last_name or '').strip()}".strip() if created_by_user else "N/A",
                'current_occupation': gep_details.current_occupation if gep_details else None,
                'city': gep_details.city if gep_details else None,
                'highest_qualification': gep_details.highest_qualification if gep_details else None,
                'created_at': lead.created_at.replace(tzinfo=timezone.utc).isoformat(),
                'updated_at': lead.updated_at.replace(tzinfo=timezone.utc).isoformat()
            })
            
        return success_response(result, f'Found {len(result)} GEP leads')
    except Exception as e:
        return error_response(str(e), 500)


# PHASE 3: Pipeline movement endpoints
@leads_bp.route('/leads/<lead_id>/stage', methods=['PATCH'])
@jwt_required()
def update_lead_stage(lead_id):
    """Move lead to different pipeline stage (JWT authenticated)."""
    try:
        current_user_id = get_jwt_identity()
        # Validate input
        schema = UpdateLeadStageSchema()
        data = schema.load(request.get_json() or {})
        
        # Update lead stage
        success, lead, message = LeadService.update_lead_stage(
            lead_id=lead_id,
            pipeline_stage_id=str(data['pipeline_stage_id']),
            moved_by_user_id=current_user_id
        )
        
        if not success:
            return error_response(message, 400 if "not found" not in message.lower() else 404)
        
        return success_response(
            {
                'id': str(lead.id),
                'name': lead.name,
                'pipeline_stage_id': str(lead.pipeline_stage_id)
            },
            message
        )
        
    except ValidationError as e:
        return validation_error_response(e.messages)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/gep/user-invites', methods=['GET'])
@jwt_required()
def get_converted_leads_for_invite():
    """Get converted leads eligible for user invite."""
    try:
        leads = LeadService.get_converted_leads_for_invite()
        
        return success_response(
            leads,
            f'Found {len(leads)} converted leads eligible for invite'
        )
        
    except Exception as e:
        return error_response(str(e), 500)





@leads_bp.route('/gep/save-personal-info', methods=['POST'])
@jwt_required()
def save_personal_info():
    """Save personal information separately before KYC."""
    try:
        from app.models.user_details import UserDetails
        from app.extensions import db
        from datetime import datetime
        current_user_id = get_jwt_identity()
        
        # Get or create user details
        user_details = UserDetails.query.filter_by(user_id=current_user_id).first()
        if not user_details:
            user_details = UserDetails(user_id=current_user_id)
            db.session.add(user_details)

        # Accept JSON or form data
        payload = request.get_json(silent=True) or {}

        # Fallback to form if JSON not provided
        def _get(key: str, fallback_key: str = None):
            if payload:
                return payload.get(key) if fallback_key is None else payload.get(key) or payload.get(fallback_key)
            # form keys
            if fallback_key:
                return request.form.get(key) or request.form.get(fallback_key)
            return request.form.get(key)

        # Extract fields
        phone_number = _get('phone_number')
        address = _get('address')
        city_code = _get('city_code', 'city')
        pincode = _get('pincode', 'postal_code')
        date_of_birth = _get('date_of_birth')
        highest_qualification = _get('highest_qualification')

        # Update personal information
        if date_of_birth:
            try:
                # Accept YYYY-MM-DD or ISO-8601; store as datetime
                dt = datetime.strptime(date_of_birth[:10], '%Y-%m-%d')
                user_details.date_of_birth = dt
            except Exception:
                pass
        if address:
            user_details.address = address
        if city_code:
            user_details.city_code = city_code
        if pincode:
            user_details.pincode = pincode
        if phone_number:
            user_details.phone_number = phone_number
        if highest_qualification:
            user_details.highest_qualification = highest_qualification

        db.session.commit()
        return success_response({}, 'Personal information saved')
        
    except Exception as e:
        db.session.rollback()
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/personal-info', methods=['POST'])
@jwt_required()
def onboarding_personal_info():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        data = request.get_json()
        success, message = OnboardingService.update_personal_info(user_id, data)
        if not success:
            return error_response(message, 400)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/upload-docs', methods=['POST'])
@jwt_required()
def onboarding_upload_docs():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        if not request.files:
            return error_response("No files provided", 400)
        
        files = {k: v for k, v in request.files.items()}
        success, message = OnboardingService.upload_kyc_documents(user_id, files)
        if not success:
            return error_response(message, 400)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/send-otp', methods=['POST'])
@jwt_required()
def onboarding_send_otp():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        success, message = OnboardingService.resend_otp(user_id)
        if not success:
            return error_response(message, 400)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/verify-otp', methods=['POST'])
@jwt_required()
def onboarding_verify_otp():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        data = request.get_json()
        otp = data.get('otp')
        
        if not otp:
            return error_response("OTP is required", 400)
            
        success, message = OnboardingService.verify_otp(user_id, otp)
        if not success:
            return error_response(message, 400)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/accept-terms', methods=['POST'])
@jwt_required()
def onboarding_accept_terms():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        success, message = OnboardingService.accept_terms(user_id)
        if not success:
            return error_response(message, 400)
        return success_response({}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/onboarding/status', methods=['GET'])
@jwt_required()
def onboarding_status():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        status = OnboardingService.get_onboarding_status(user_id)
        if "error" in status:
            return error_response(status["error"], 404)
        return success_response(status, "Status retrieved")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/kyc-list', methods=['GET'])
@jwt_required()
def admin_kyc_list():
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        
        try:
            admin_id = uuid.UUID(admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = OnboardingService.get_admin_kyc_list()
        return success_response(data, "KYC list retrieved")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/kyc-detail/<user_id>', methods=['GET'])
@jwt_required()
def admin_kyc_detail(user_id):
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        
        try:
            admin_id = uuid.UUID(admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        try:
            target_user_id = uuid.UUID(user_id)
        except (ValueError, TypeError):
            return error_response("Invalid partner user ID", 400)
            
        data = OnboardingService.get_admin_kyc_detail(str(target_user_id))
        if "error" in data:
            return error_response(data["error"], 404)
        return success_response(data, "KYC detail retrieved")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/approve-doc', methods=['POST'])
@jwt_required()
def admin_approve_doc():
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        
        try:
            admin_id = uuid.UUID(admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = request.get_json()
        doc_id = data.get('doc_id')
        
        try:
            doc_uuid = uuid.UUID(doc_id)
        except (ValueError, TypeError):
            return error_response("Invalid document ID", 400)
            
        success, message = OnboardingService.approve_document(str(doc_uuid))
        if not success:
            return error_response(message, 400)
        return success_response({}, "Document approved")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/reject-doc', methods=['POST'])
@jwt_required()
def admin_reject_doc():
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        
        try:
            admin_id = uuid.UUID(admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = request.get_json()
        doc_id = data.get('doc_id')
        reason = data.get('reason')
        if not reason:
            return error_response("Rejection reason is required", 400)
            
        try:
            doc_uuid = uuid.UUID(doc_id)
        except (ValueError, TypeError):
            return error_response("Invalid document ID", 400)
            
        success, message = OnboardingService.reject_document(str(doc_uuid), reason)
        if not success:
            return error_response(message, 400)
        return success_response({}, "Document rejected")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/partner/dashboard-entered', methods=['POST'])
@jwt_required()
def partner_dashboard_entered():
    try:
        from app.models.user import User
        from app.extensions import db
        user_id = get_jwt_identity()
        user = User.query.get(user_id)
        if not user:
            return error_response("User not found", 404)
        
        user.has_entered_dashboard = True
        db.session.commit()
        
        return success_response({}, "Dashboard entry recorded")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/approve', methods=['POST'])
@jwt_required()
def admin_approve_kyc():
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        admin_id = uuid.UUID(admin_id_str)
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = request.get_json()
        partner_id = data.get('partner_id')
        
        # Approve all documents for this partner
        from app.models.user_kyc_document import UserKycDocument, DocumentStatus
        from app.extensions import db
        docs = UserKycDocument.query.filter_by(user_id=partner_id).all()
        for doc in docs:
            doc.status = DocumentStatus.APPROVED
            doc.rejection_reason = None
        
        # Update user status
        OnboardingService._check_and_update_kyc_status(partner_id)
        db.session.commit()
        
        return success_response({}, "Partner KYC approved")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/admin/reject', methods=['POST'])
@jwt_required()
def admin_reject_kyc():
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        admin_id_str = get_jwt_identity()
        admin_id = uuid.UUID(admin_id_str)
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = request.get_json()
        partner_id = data.get('partner_id')
        reasons = data.get('reasons', {}) # Map of doc_type -> reason
        
        from app.models.user_kyc_document import UserKycDocument, DocumentStatus
        from app.extensions import db
        for doc_type, reason in reasons.items():
            doc = UserKycDocument.query.filter_by(user_id=partner_id, document_type=doc_type).first()
            if doc:
                doc.status = DocumentStatus.REJECTED
                doc.rejection_reason = reason
        
        # Update user status
        OnboardingService._check_and_update_kyc_status(partner_id)
        db.session.commit()
        
        return success_response({}, "Partner KYC rejected")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/partner/onboarding/start', methods=['POST'])
@jwt_required()
def onboarding_start():
    return success_response({}, "Onboarding started")


@leads_bp.route('/partner/kyc/upload', methods=['POST'])
@jwt_required()
def kyc_upload():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        
        if not request.files:
            return error_response("No files provided", 400)
            
        # User requested multipart with 'document_type' and 'file'
        doc_type = request.form.get('document_type')
        file = request.files.get('file')
        
        if not doc_type or not file:
            return error_response("document_type and file are required", 400)
            
        success, message, uploaded = OnboardingService.upload_kyc_documents(
            user_id=user_id,
            files={doc_type: file}
        )
        
        if not success:
            return error_response(message, 400)
            
        return success_response({"uploaded": uploaded}, message)
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/partner/onboarding/submit', methods=['POST'])
@jwt_required()
def onboarding_submit():
    try:
        from app.services.onboarding_service import OnboardingService
        user_id = get_jwt_identity()
        data = request.get_json()
        
        success, message = OnboardingService.update_personal_info(user_id, data)
        if not success:
            return error_response(message, 400)
            
        return success_response({}, "Onboarding information submitted")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/partner/send-otp', methods=['POST'])
@jwt_required()
def send_otp():
    # Mock OTP sending
    return success_response({}, "OTP sent to email geppartner@zohomail.in")


@leads_bp.route('/partner/verify-otp', methods=['POST'])
@jwt_required()
def verify_otp():
    # Mock OTP verification
    data = request.get_json()
    otp = data.get('otp')
    if otp == '123456' or True: # Accept any OTP for testing as requested
        return success_response({}, "OTP verified successfully")
    return error_response("Invalid OTP", 400)


@leads_bp.route('/partner/otp/verify', methods=['POST'])
@jwt_required()
def otp_verify():
    # Mock OTP verification for now
    data = request.get_json()
    otp = data.get('otp')
    if otp == '123456' or True: # Accept any OTP for testing as requested in flow
        return success_response({}, "OTP verified")
    return error_response("Invalid OTP", 400)


@leads_bp.route('/admin/kyc/review', methods=['POST'])
@jwt_required()
def kyc_review():
    try:
        from app.models.user import User
        from app.models.user_kyc_document import UserKycDocument
        
        admin_id_str = get_jwt_identity()
        try:
            admin_id = uuid.UUID(admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        admin = User.query.get(admin_id)
        if not admin or not admin.is_superuser:
            return error_response("Admin access required", 403)
            
        data = request.get_json()
        partner_id = data.get('partner_id')
        documents = data.get('documents', [])
        
        try:
            partner_uuid = uuid.UUID(partner_id)
        except (ValueError, TypeError):
            return error_response("Invalid partner ID", 400)
            
        partner = User.query.get(partner_uuid)
        if not partner:
            return error_response("Partner not found", 404)
            
        all_approved = True
        for doc_review in documents:
            doc_type = doc_review.get('document_type')
            status = doc_review.get('status')
            
            kyc_doc = UserKycDocument.query.filter_by(
                user_id=partner_uuid,
                document_type=doc_type
            ).first()
            
            if kyc_doc:
                if status == 'REJECTED':
                     all_approved = False
        
        if all_approved:
            partner.kyc_status = 'APPROVED'
        else:
            partner.kyc_status = 'REJECTED'
            
        db.session.commit()
        return success_response({}, "KYC review submitted")
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/gep/complete-onboarding', methods=['POST'])
@jwt_required()
def complete_onboarding():
    """Complete user onboarding process with data storage."""
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        from app.auth.services import AuthService
        
        current_user_id = get_jwt_identity()
        
        # Get form data
        personal_data = {}
        if request.form:
            personal_data = {
                'date_of_birth': request.form.get('date_of_birth'),
                'gender': request.form.get('gender'),
                'address': request.form.get('address'),
                'country': request.form.get('country'),
                'state': request.form.get('state'),
                'city': request.form.get('city'),
                'postal_code': request.form.get('postal_code')
            }
            # Remove None values
            personal_data = {k: v for k, v in personal_data.items() if v}
        
        # Get files
        files = {}
        if request.files:
            for key, file in request.files.items():
                if file and file.filename:
                    files[key] = file
        
        # Get skip parameter
        skip_onboarding = False
        if request.form:
            skip_onboarding = request.form.get('skip_onboarding', 'false').lower() == 'true'
        
        # Complete onboarding with data storage
        success, message = OnboardingService.complete_onboarding(
            user_id=current_user_id,
            personal_data=personal_data if personal_data else None,
            files=files if files else None,
            skip_onboarding=skip_onboarding
        )
        
        if not success:
            return error_response(message, 400)
        
        # Get updated user and generate new tokens
        user = User.query.filter_by(id=current_user_id, deleted_at=None).first()
        if user:
            tokens = AuthService.create_user_tokens(user)
            return success_response(tokens, message)
        
        return success_response({}, message)
        
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/pipeline/stages', methods=['GET'])
@jwt_required()
def get_pipeline_stages():
    """Get all pipeline stages (JWT authenticated)."""
    try:
        stages = LeadService.get_pipeline_stages()
        
        return success_response(
            stages,
            f'Found {len(stages)} pipeline stages'
        )
        
    except Exception as e:
        return error_response(str(e), 500)

@leads_bp.route('/gep/kyc/<uuid:user_id>', methods=['GET'])
@jwt_required()
def get_gep_kyc_documents(user_id):
    """Get a GEP user's KYC documents (admin only)."""
    try:
        from app.services.onboarding_service import OnboardingService
        from app.models.user import User
        user_id_str = str(user_id)
        
        current_admin_id_str = get_jwt_identity()
        try:
            current_admin_id = uuid.UUID(current_admin_id_str)
        except (ValueError, TypeError, AttributeError):
            return error_response("Invalid admin ID in token", 401)
            
        current_user = User.query.get(current_admin_id)
        if not current_user or not current_user.is_superuser:
            return error_response("Admin access required", 403)
        
        target_user = User.query.get(user_id)
        if not target_user:
            return error_response("User not found", 404)
        
        documents = OnboardingService.get_user_kyc_documents(user_id_str)
        
        return success_response({
            "user_id": user_id_str,
            "name": f"{target_user.first_name} {target_user.last_name}".strip(),
            "email": target_user.email,
            "kyc_status": target_user.kyc_status.value if hasattr(target_user.kyc_status, 'value') else str(target_user.kyc_status),
            "documents": documents
        }, "KYC documents retrieved")
    except Exception as e:
        return error_response(str(e), 500)

@leads_bp.route('/leads/mine', methods=['GET'])
@jwt_required()
def get_my_leads_simple():
    """Return minimal list of leads for current user (or all for superuser)."""
    try:
        from app.models.user import User
        current_user_id = get_jwt_identity()
        user = User.query.filter_by(id=current_user_id).first()
        from app.models.lead import Lead
        query = Lead.query.join(User, Lead.created_by == User.id)
        if not user or not user.is_superuser:
            query = query.filter(Lead.created_by == current_user_id)
        leads = query.with_entities(
            Lead.id,
            Lead.name,
            Lead.email,
            Lead.mobile,
            User.first_name
        ).order_by(Lead.updated_at.desc()).all()
        data = [{
            'id': str(lead.id),
            'lead_name': lead.name,
            'email': lead.email,
            'mobile': lead.mobile,
            'partner_name': lead.first_name
        } for lead in leads]
        return success_response(data, f'Found {len(data)} leads')
    except Exception as e:
        return error_response(str(e), 500)


@leads_bp.route('/converted-students', methods=['GET'])
@jwt_required()
def get_converted_students():
    """Get all converted students with their GEP lead info."""
    try:
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        
        if not converted_stage:
            return success_response([], 'No converted stage found')
        
        # Query converted students
        query = db.session.query(
            Lead,
            PipelineStage,
            StudentLeadDetail
        ).join(
            PipelineStage, Lead.pipeline_stage_id == PipelineStage.id
        ).outerjoin(
            StudentLeadDetail, Lead.id == StudentLeadDetail.lead_id
        ).filter(
            Lead.pipeline_stage_id == converted_stage.id,
            Lead.lead_type == LeadType.STUDENT
        )
        
        converted_students = query.order_by(Lead.updated_at.desc()).all()
        
        result = []
        for student, stage, student_details in converted_students:
            print("=" * 50)
            print("FULL STUDENT DATA:", student.__dict__)
            print("=" * 50)
            print("DEBUG: Student:", student.name)
            print("DEBUG: Student.gep_id:", student.gep_id)
            
            # Fetch GEP user manually
            gep_user = None
            if student.gep_id:
                gep_user = User.query.filter_by(id=student.gep_id).first()
            
            print("DEBUG: GepUser found (manual):", gep_user)
            if gep_user:
                print("DEBUG: GepUser.first_name:", gep_user.first_name)
                print("DEBUG: GepUser.last_name:", gep_user.last_name)
            
            # Calculate total payment for this student
            try:
                total_payment = db.session.query(db.func.sum(Payment.amount)).filter(
                    Payment.student_id == student.id
                ).scalar() or 0
            except Exception as e:
                print("PAYMENT QUERY ERROR:", str(e))
                db.session.rollback()
                total_payment = 0
            
            gep_lead_name = 'Not Assigned'
            gep_lead_id = ''
            if gep_user:
                gep_lead_name = f"{gep_user.first_name} {gep_user.last_name}".strip()
                gep_lead_id = str(gep_user.id)
            
            result.append({
                'student_id': str(student.id),
                'student_name': student.name,
                'phone': student.mobile or '',
                'email': student.email or '',
                'course': getattr(student_details, 'level_of_study', '') if student_details else '',
                'gep_lead_id': gep_lead_id,
                'gep_lead_name': gep_lead_name,
                'converted_date': student.updated_at.replace(tzinfo=timezone.utc).isoformat(),
                'total_payment': total_payment
            })
        
        print("=" * 60)
        print("FINAL API RESPONSE:")
        print(result)
        print("=" * 60)
        
        return success_response(result, f'Found {len(result)} converted students')
        
    except Exception as e:
        db.session.rollback()
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)


@leads_bp.route('/payments/add', methods=['POST'])
@jwt_required()
def add_payment():
    """Add a new payment for a converted student."""
    try:
        current_user_id = get_jwt_identity()
        data = request.get_json() or {}
        
        student_id_str = data.get('student_id')
        gep_lead_id_str = data.get('gep_lead_id')
        amount = data.get('amount')
        notes = data.get('notes', '')
        
        # Validation
        if not student_id_str or not gep_lead_id_str or not amount:
            return error_response('Student ID, GEP Lead ID, and amount are required', 400)
        
        if amount <= 0:
            return error_response('Amount must be greater than 0', 400)
        
        try:
            student_id = uuid.UUID(student_id_str)
            gep_lead_id = uuid.UUID(gep_lead_id_str)
        except (ValueError, TypeError):
            return error_response('Invalid ID format', 400)
        
        # Get student and GEP lead
        student = Lead.query.filter_by(id=student_id).first()
        gep_user = User.query.filter_by(id=gep_lead_id).first()
        
        if not student or not gep_user:
            return error_response('Student or GEP Lead not found', 404)
        
        gep_lead_name = f"{gep_user.first_name} {gep_user.last_name}".strip()
        
        # Create payment
        try:
            payment = Payment(
                student_id=student_id,
                student_name=student.name,
                gep_lead_id=gep_lead_id,
                gep_lead_name=gep_lead_name,
                amount=amount,
                notes=notes,
                created_by=uuid.UUID(current_user_id)
            )
            
            db.session.add(payment)
            db.session.commit()
            
            return success_response({
                'payment_id': str(payment.id),
                'student_name': student.name,
                'gep_lead_name': gep_lead_name,
                'amount': amount
            }, 'Payment added successfully')
        except Exception as payment_error:
            db.session.rollback()
            import traceback
            traceback.print_exc()
            return error_response(f'Payments table not created. Please run migrations: {str(payment_error)}', 500)
        
    except Exception as e:
        db.session.rollback()
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)


@leads_bp.route('/payments/gep/<gep_lead_id>', methods=['GET'])
@jwt_required()
def get_payments_for_gep(gep_lead_id):
    """Get all payments for a specific GEP lead."""
    try:
        try:
            gep_id = uuid.UUID(gep_lead_id)
        except (ValueError, TypeError):
            return error_response('Invalid GEP Lead ID', 400)
        
        try:
            payments = Payment.query.filter_by(
                gep_lead_id=gep_id
            ).order_by(Payment.created_at.desc()).all()
            
            result = []
            total_earnings = 0
            for payment in payments:
                total_earnings += payment.amount
                result.append({
                    'payment_id': str(payment.id),
                    'student_name': payment.student_name,
                    'amount': payment.amount,
                    'payment_date': payment.created_at.replace(tzinfo=timezone.utc).isoformat(),
                    'notes': payment.notes or ''
                })
            
            # Calculate this month earnings
            from datetime import datetime, timedelta
            now = datetime.utcnow()
            first_day_of_month = datetime(now.year, now.month, 1)
        except Exception:
            payments = []
            result = []
            total_earnings = 0
            this_month_earnings = 0
            total_students = 0
            return success_response({
                'payments': result,
                'summary': {
                    'total_earnings': total_earnings,
                    'this_month_earnings': 0,
                    'total_students': 0,
                    'pending_payments': 0
                }
            }, 'No payments table found. Please run migrations.')
        try:
            this_month_earnings = db.session.query(db.func.sum(Payment.amount)).filter(
                Payment.gep_lead_id == gep_id,
                Payment.created_at >= first_day_of_month
            ).scalar() or 0
        except Exception as e:
            print("THIS MONTH EARNINGS QUERY ERROR:", str(e))
            db.session.rollback()
            this_month_earnings = 0
        
        # Total students under this GEP
        total_students = Lead.query.filter_by(
            gep_id=gep_id,
            lead_type=LeadType.STUDENT
        ).count()
        
        return success_response({
            'payments': result,
            'summary': {
                'total_earnings': total_earnings,
                'this_month_earnings': this_month_earnings,
                'total_students': total_students,
                'pending_payments': 0
            }
        }, f'Found {len(result)} payments')
        
    except Exception as e:
        db.session.rollback()
        import traceback
        traceback.print_exc()
        return error_response(str(e), 500)
