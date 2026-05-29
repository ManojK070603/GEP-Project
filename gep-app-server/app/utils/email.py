import smtplib
import logging
from email.message import EmailMessage
from flask import current_app

logger = logging.getLogger(__name__)

def send_email(to, subject, body):
    """
    Sends an email using Zoho SMTP settings from the app configuration.
    """
    smtp_server = current_app.config.get("SMTP_HOST")
    smtp_port = current_app.config.get("SMTP_PORT")
    smtp_user = current_app.config.get("SMTP_USER")
    smtp_password = current_app.config.get("SMTP_PASSWORD")
    smtp_use_tls = current_app.config.get("SMTP_USE_TLS", True)

    if not smtp_user or not smtp_password:
        error_msg = "Email failed: SMTP credentials not configured."
        logger.error(error_msg)
        print(f"DEBUG: {error_msg}")
        raise Exception(error_msg)

    msg = EmailMessage()
    msg['Subject'] = subject
    msg['From'] = smtp_user
    msg['To'] = to

    msg.set_content("Please use HTML supported email")
    msg.add_alternative(body, subtype='html')

    try:
        with smtplib.SMTP(smtp_server, smtp_port, timeout=15) as server:
            print("DEBUG: Connecting to SMTP server...")
            server.starttls()
            print("DEBUG: STARTTLS successful, logging in...")
            server.login(smtp_user, smtp_password)
            print("DEBUG: Login successful, sending mail...")
            server.send_message(msg)
            
            success_msg = f"Email sent successfully to {to} from {smtp_user}"
            logger.info(success_msg)
            print(f"DEBUG: {success_msg}")
            return True
    except smtplib.SMTPException as e:
        error_msg = f"Email failed: SMTP error sending email to {to}: {str(e)}"
        logger.error(error_msg)
        print(f"DEBUG: {error_msg}")
        import traceback
        traceback.print_exc()
        raise Exception(error_msg)
    except Exception as e:
        error_msg = f"Email failed: Unexpected error sending email to {to}: {str(e)}"
        logger.error(error_msg)
        print(f"DEBUG: {error_msg}")
        import traceback
        traceback.print_exc()
        raise Exception(error_msg)
