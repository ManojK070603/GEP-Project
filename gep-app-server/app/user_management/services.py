from datetime import datetime, timedelta
from typing import Dict, Any, Tuple, Optional
from dotenv import load_dotenv
from flask import logging, render_template
import logging
from app.models.user import OnboardingStatus
from app.models.user_details import UserDetails
from app.extensions import db
from app.models.invite import invite_table, TokenStatus
from app.models.user import User
from app.models.GEP_Count_table import GEP_Count_table
from app.models.GMI_Count_table import GMI_Count_table
from app.models.user_role import UserRole
from app.models.role import Role
import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from email.mime.application import MIMEApplication
import os
from app.utils.badge_creator import BadgeCreator
from app.utils.qr_generator import QRCodeGenerator
from app.models.qr_token import QRToken
from flask import current_app

from app.utils.email import send_email

load_dotenv()

logger = logging.getLogger(__name__)

class UserManagement:

    """This is the service class for the user management activities like invite user and store the basic details in the database."""

    @staticmethod
    def save_gep_details(first_name, last_name, phone, email, role, city_code, assigned_by_id, lead_id=None, extra_details=None) -> dict:
        """1.Genarate a unique GEP ID based on the input string provided.
           2.Save the user details in the database
           first_name,last_name,phone,email,role,city_code
           3. assign the role to the user
           4.Generate two tokens 
           create 2 links:
           - /resolve-gep?t={token} (GEP lead capture)
           - /resolve-gep?t={token} (GMI lead capture - same token, different flow)
           5.Create Badge and QR code for the user
           6.Create both the QR codes and save the image paths in the user_details table
           7.Send an invite email to the user with the invite link
        """

        
        #1 Validate the input
        if not city_code or len(city_code) != 3 or not city_code.isalpha():
            raise ValueError("Input must be exactly 3 alphabetic characters.")
        
        prefix = "GEP"
        suffix = city_code.upper()
        #2 Fetch the current count from GEPCountTable
        # fetch the single counter row and lock it 
        counter_row = db.session.query(GEP_Count_table).with_for_update().first()
        if not counter_row:
            # If no row exists, create one with count 1
            counter_row = GEP_Count_table(global_count=1)
            db.session.add(counter_row)
            db.session.flush()  # Ensure the row is inserted before using its count
            count = 1
        else:
            # Increment the existing count
            counter_row.global_count += 1
            count = counter_row.global_count
        gep_id = f"{prefix}-{suffix}-{count:04d}"

        #save the received details into the user database
        user = User(
            username = email,
            email = email,
            password = None,
            first_name = first_name,
            last_name = last_name,
            gep_id = gep_id,
            role = "gep_user",
            onboarding_status=OnboardingStatus.NOT_STARTED,
            created_at = datetime.utcnow(),
            updated_at = datetime.utcnow()
        )
        db.session.add(user)
        db.session.flush()  # Generate user.id

        
        user_details = UserDetails(
            user_id = user.id,
            phone_number = phone,
            city_code = city_code
        )

        if extra_details:
            user_details.highest_qualification = extra_details.get('highest_qualification')
            user_details.time_dedication = extra_details.get('time_dedication')
            user_details.occupation = extra_details.get('occupation')

        db.session.add(user_details)
        db.session.flush()
        
        # --- CREATE GEP PARTNER PIPELINE ---
        from app.models.gep_partner_pipeline import GepPartnerPipeline
        
        pipeline = GepPartnerPipeline.query.filter_by(user_id=user.id).first()
        if not pipeline:
            print(f"DEBUG: Creating pipeline for user {user.id}")
            pipeline = GepPartnerPipeline(
                user_id=user.id,
                stage="WATCHLIST"
            )
            db.session.add(pipeline)

        # Generate 1 secure token per GEP user 
        qr_token = QRCodeGenerator.generate_secure_token(32)

        #Generate the lead capture links
        gep_lead_link = f"https://leads.globalmindsindia.in/#/GEP?t={qr_token}"
        student_lead_link = f"https://leads.globalmindsindia.in/#/STUDENT?t={qr_token}"

        # Create QR TOKEN WITH BOTH LINKS AND SAVE IT TO THE DATABASE
        print("QR TOKEN GEP ID:", gep_id)
        print("TYPE:", type(gep_id))
        qr_token_entry = QRToken(
            token = qr_token,
            user_id = user.id,
            gep_id = gep_id,
            gep_lead_capture_link = gep_lead_link,
            gmi_lead_capture_link = student_lead_link,
            status = 'ACTIVE'
        )
        db.session.add(qr_token_entry)
        
        gep_lead_qr_code_path = None
        gmi_lead_qr_code_path = None
        try:
            # Create BOTH badges for the QR codes
            gep_badge_image, gmi_badge_image = BadgeCreator.create_both_badges(
                first_name=first_name,
                last_name=last_name,
                gep_id=gep_id
            )

            # Create BOTH QR codes ( GEP and GMI)
            gep_lead_qr_code_path, gmi_lead_qr_code_path = QRCodeGenerator.generate_both_qr_codes(
                gep_lead_link=gep_lead_link,
                student_lead_link=student_lead_link,
                gep_badge_image=gep_badge_image,
                gmi_badge_image=gmi_badge_image,
                gep_id=gep_id
            )

            logger.info(f"Generated QR codes for user {gep_id}")
        except Exception as e:
            logger.error(f"Error generating badges or QR codes for user {gep_id}: {str(e)}")

        role_obj = Role.query.filter_by(name=role).first()
        if not role_obj:
            raise ValueError(f"Role '{role}' does not exist.")
        
        
        user_role = UserRole(
            user_id=user.id,
            role_id=role_obj.id,
            assigned_by=assigned_by_id
        )

        #Create and send invite
        UserManagement.create_invite(email, role_obj.id, role, assigned_by_id, datetime.utcnow() + timedelta(days=7), lead_id=lead_id)
        db.session.add(user_role)
        db.session.commit()

        gep_qr_url = QRCodeGenerator.get_public_url(gep_lead_qr_code_path) if gep_lead_qr_code_path else None
        gmi_qr_url = QRCodeGenerator.get_public_url(gmi_lead_qr_code_path) if gmi_lead_qr_code_path else None
        logger.info(f"GEP QR URL: {gep_qr_url}, GMI QR URL: {gmi_qr_url}")
        
        return {
            'success': True,
            'user_id': str(user.id),
            'gep_id': gep_id,
            'qr_token': qr_token,
            'gep_lead_capture_link': gep_lead_link,
            'student_lead_capture_link': student_lead_link,
            'gep_qr_url': gep_qr_url,
            'student_qr_url': gmi_qr_url,
            'message': f'GEP user {gep_id} created successfully'
        }

    


    

    @staticmethod
    def send_email(to, subject, body, from_email=None):
        """
        Sends an email using Zoho SMTP settings from the app configuration.
        """
        smtp_server = current_app.config.get("SMTP_HOST")
        smtp_port = current_app.config.get("SMTP_PORT")
        smtp_user = current_app.config.get("SMTP_USER")
        smtp_password = current_app.config.get("SMTP_PASSWORD")
        smtp_use_tls = current_app.config.get("SMTP_USE_TLS", True)

        # If SMTP credentials are missing, log and skip sending without failing the flow
        if not smtp_user or not smtp_password:
            logger.warning("SMTP credentials not configured - skipping email")
            return True

        from email.message import EmailMessage
        msg = EmailMessage()
        msg['Subject'] = subject
        msg['From'] = from_email if from_email else smtp_user
        msg['To'] = to
        
        msg.set_content("Please use HTML supported email")
        msg.add_alternative(body, subtype='html')

        # Send email
        try:
            with smtplib.SMTP(smtp_server, smtp_port, timeout=15) as server:
                server.starttls()  # Upgrade to TLS
                server.login(smtp_user, smtp_password)
                server.send_message(msg)
                logger.info(f"Email sent successfully to {to} from {msg['From']}")
                return True
        except smtplib.SMTPException as e:
            logger.warning(f"SMTP error sending email to {to}: {str(e)} - skipping email")
            return True
        except Exception as e:
            logger.warning(f"Unexpected error sending email to {to}: {str(e)} - skipping email")
            return True


    @staticmethod
    def create_invite(email: str, role_id: str, role, invited_by: str, expires_at: datetime, lead_id: str = None, subject: str = None, skip_commit: bool = False) -> invite_table:
        """Create or update an invite entry in the invite_table."""
        user = User.query.filter_by(email=email).first()
        if not user:
            raise ValueError(f"User with email '{email}' does not exist.")

        # Check if invite already exists
        existing_invite = invite_table.query.filter_by(email=email).first()
        
        if existing_invite:
            # Update existing invite with new token and reset status
            existing_invite.token_hash = os.urandom(16).hex()
            existing_invite.token_status = TokenStatus.PENDING
            existing_invite.expires_at = expires_at
            existing_invite.updated_at = datetime.utcnow()
            existing_invite.accepted_at = None
            if lead_id:
                existing_invite.lead_id = lead_id
            invite = existing_invite
        else:
            # Create new invite
            token_hash = os.urandom(16).hex()
            invite = invite_table(
                email=email,
                lead_id=lead_id,
                role_id=role_id,
                invited_by=invited_by,
                token_hash=token_hash,
                token_status=TokenStatus.PENDING,
                expires_at=expires_at,
                created_at=datetime.utcnow(),
                updated_at=datetime.utcnow()
            )
            db.session.add(invite)
        
        if not skip_commit:
            db.session.commit()
        
        if role.lower() == "gep_admin":
            template_to_use = "invite_admin.html"
            from_email = "connect@globalmindsindia.in"
        else:
            template_to_use = "invite_user.html"
            from_email = None

        if not subject:
            subject = "You're Invited To the GEP LEAD PORTAL!"
            
        reset_link = f"gepapp://accept-invite?token={invite.token_hash}&email={user.email}"
        print("SENDING LINK:", reset_link)
        html_body = render_template(
            template_to_use,
            user_name = f"{user.first_name} {user.last_name}",
            username = user.username,
            reset_link = reset_link,
            company_name = "Global Minds India",
            support_email = "admin@globalmindsindia.in"
        )
        UserManagement.send_email(email, subject, html_body, from_email=from_email)
        return invite
