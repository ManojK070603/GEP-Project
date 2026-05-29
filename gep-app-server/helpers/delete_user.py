from app import create_app
from app.extensions import db

app = create_app()
with app.app_context():
    # Delete using raw SQL to avoid relationship issues
    email = 'manohar.srimynanetworks@gmail.com'
    
    result = db.session.execute(db.text(f"DELETE FROM user_roles WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
    print(f'Deleted {result.rowcount} user_roles')
    
    result = db.session.execute(db.text(f"DELETE FROM user_details WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
    print(f'Deleted {result.rowcount} user_details')
    
    result = db.session.execute(db.text(f"DELETE FROM invite_table WHERE email = :email"), {"email": email})
    print(f'Deleted {result.rowcount} invites')
    
    result = db.session.execute(db.text(f"DELETE FROM users WHERE email = :email"), {"email": email})
    print(f'Deleted {result.rowcount} users')
    
    db.session.commit()
    print('✅ All records deleted successfully')
