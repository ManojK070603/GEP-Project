"""Check user details"""
import os
import sys
from dotenv import load_dotenv

load_dotenv()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.models.user import User

app = create_app()

with app.app_context():
    user = User.query.filter_by(id='baf97967-1c82-48f8-8aba-ab309c9b9544').first()
    if user:
        print(f"User found:")
        print(f"  ID: {user.id}")
        print(f"  Email: {user.email}")
        print(f"  Username: {user.username}")
        print(f"  First name: {user.first_name}")
        print(f"  Last name: {user.last_name}")
        print(f"  GEP ID: {user.gep_id}")
        print(f"  GMI ID: {user.gmi_id}")
        print(f"  Created at: {user.created_at}")
    else:
        print("User not found")
