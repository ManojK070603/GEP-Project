
from app import create_app
from app.extensions import db
from sqlalchemy import text

app = create_app()
with app.app_context():
    print("Creating otps table...")
    try:
        db.session.execute(text("""
            CREATE TABLE IF NOT EXISTS otps (
                id UUID PRIMARY KEY,
                user_id UUID NOT NULL REFERENCES users(id),
                code VARCHAR(6) NOT NULL,
                purpose VARCHAR(50) NOT NULL,
                expires_at TIMESTAMP NOT NULL,
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                verified_at TIMESTAMP,
                CONSTRAINT otps_user_id_fkey FOREIGN KEY (user_id) REFERENCES users(id)
            )
        """))
        db.session.commit()
        print("Done.")
    except Exception as e:
        db.session.rollback()
        print(f"Error: {e}")
