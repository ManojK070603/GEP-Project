from app import create_app
from app.utils.email import send_email

def test_email_sending():
    app = create_app()
    with app.app_context():
        print("--- Starting Email Test ---")
        try:
            success = send_email(
                to='creativeputta@gmail.com',
                subject='Test from Trae - Final Verification',
                body='<h1>Success!</h1><p>The Zoho SMTP configuration is working correctly.</p>'
            )
            if success:
                print("--- Email Test Successful ---")
            else:
                print("--- Email Test Failed (send_email returned False) ---")
        except Exception as e:
            print(f"--- Email Test Failed with Exception: {e} ---")

if __name__ == "__main__":
    test_email_sending()
