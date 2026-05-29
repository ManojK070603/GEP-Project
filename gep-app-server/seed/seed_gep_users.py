"""
Seed script to create GEP users with QR tokens for testing.
Run this AFTER the main seed.py
"""

import os
import sys
import secrets
from datetime import datetime, timedelta
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Add project root to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.extensions import db
from app.models.user import User
from app.models.user_role import UserRole
from app.models.role import Role
from app.models.qr_token import QRToken

# Create app context
app = create_app()

def seed_gep_users():
    """Seed GEP user (Pooja N) with QR token."""
    
    with app.app_context():
        print("=" * 70)
        print("SEEDING GEP USER - POOJA N WITH QR TOKEN")
        print("=" * 70)
        
        # Get gep_user role (3rd row in roles table)
        gep_user_role = Role.query.filter_by(name='gep_user').first()
        if not gep_user_role:
            print("ERROR: gep_user role not found. Run seed.py first!")
            return
        
        # GEP user to create
        gep_user_data = {
            'username': 'Pooja N',
            'email': 'pooja.n@globalmindsindia.in',
            'password': 'gep@1234',
            'first_name': 'Pooja',
            'last_name': 'N',
            'gep_id': 'GEPBLR0001',
            'phone': '8861875015'
        }
        
        qr_token_str = 'if_iTNymU6AASnn-1JdvTJWYLAHrRRVNaPoVPlXd9IY'
        
        print(f"\n[Creating] {gep_user_data['username']} (gep_id: {gep_user_data['gep_id']})")
        
        # Check if user already exists
        existing_user = User.query.filter_by(username=gep_user_data['username']).first()
        if existing_user:
            print(f"  WARNING: User already exists!")
            print(f"  User ID: {existing_user.id}")
            print(f"  Email: {existing_user.email}")
        else:
            # Create user
            user = User(
                username=gep_user_data['username'],
                email=gep_user_data['email'],
                password=gep_user_data['password'],
                first_name=gep_user_data['first_name'],
                last_name=gep_user_data['last_name'],
                gep_id=gep_user_data['gep_id'],
                is_active=True,
                is_verified=True
            )
            db.session.add(user)
            db.session.flush()
            
            # Assign gep_user role
            user_role = UserRole(user_id=user.id, role_id=gep_user_role.id)
            db.session.add(user_role)
            
            db.session.commit()
            
            print(f"  SUCCESS: User created with ID: {user.id}")
            print(f"  SUCCESS: Assigned role: gep_user")
        
        # Seed QR Token
        print("\n" + "-" * 70)
        print("SEEDING QR TOKEN")
        print("-" * 70)
        
        gep_id = gep_user_data['gep_id']
        
        # Get the user for QR token creation
        user = User.query.filter_by(gep_id=gep_user_data['gep_id']).first()
        if not user:
            print("ERROR: User not found for QR token creation")
            return
            
        # Check if token already exists
        existing_token = QRToken.query.filter_by(token=qr_token_str).first()
        if existing_token:
            print(f"\n[{gep_id}] Token already exists in database!")
            print(f"  Token: {existing_token.token}")
            print(f"  GEP ID: {existing_token.gep_id}")
            print(f"  Status: {existing_token.status}")
        else:
            # Create QR token
            qr_token = QRToken(
                token=qr_token_str,
                user_id=user.id,
                gep_id=gep_id,
                gep_lead_capture_link=f"http://127.0.0.1:5000/#/GEP?t={qr_token_str}",
                gmi_lead_capture_link=f"http://127.0.0.1:5000/#/STUDENT?t={qr_token_str}",
                status='ACTIVE'
            )
            db.session.add(qr_token)
            db.session.commit()
            
            print(f"\n[{gep_id}] QR Token seeded into database:")
            print(f"  Token: {qr_token_str}")
            print(f"  Status: ACTIVE")
        
        # Display QR URLs
        print(f"\n  QR URLs for printing:")
        print(f"     GEP:     http://127.0.0.1:5000/#/GEP?t={qr_token_str}")
        print(f"     STUDENT: http://127.0.0.1:5000/#/STUDENT?t={qr_token_str}")
        
        print("\n" + "=" * 70)
        print("SUCCESS: GEP USER & QR TOKEN SEEDING COMPLETE")
        print("=" * 70)
        print(f"\nGEP Details seeded across tables:")
        print(f"  SUCCESS: users table:")
        print(f"     - Username: {gep_user_data['username']}")
        print(f"     - Email: {gep_user_data['email']}")
        print(f"     - GEP ID: {gep_user_data['gep_id']}")
        print(f"\n  SUCCESS: user_roles table:")
        print(f"     - Role: gep_user")
        print(f"\n  SUCCESS: qr_tokens table:")
        print(f"     - Token: {qr_token_str}")
        print(f"     - GEP ID: {gep_id}")
        print(f"     - Status: ACTIVE")
        print(f"\nReady to test QR lead flow!")

if __name__ == '__main__':
    seed_gep_users()
