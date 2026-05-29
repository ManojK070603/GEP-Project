from app import create_app
from app.extensions import db
from sqlalchemy import text

app = create_app()
with app.app_context():
    print("Fixing onboarding_status values...")
    
    try:
        # 1. Update 'True', 'False', and NULL to 'NOT_STARTED'
        # We use text() to run raw SQL
        db.session.execute(text("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status = 'True'"))
        db.session.execute(text("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status = 'False'"))
        db.session.execute(text("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status IS NULL"))
        
        # 2. Update admins to 'APPROVED'
        db.session.execute(text("UPDATE users SET onboarding_status = 'APPROVED' WHERE is_superuser = true"))
        
        db.session.commit()
        print("Database update complete.")
        
        # 3. Verify data
        result = db.session.execute(text("SELECT DISTINCT onboarding_status FROM users")).fetchall()
        print("Current distinct onboarding_status values:")
        for row in result:
            print(f" - {row[0]}")
            
    except Exception as e:
        db.session.rollback()
        print(f"Error fixing database: {str(e)}")
