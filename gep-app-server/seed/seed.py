#!/usr/bin/env python3
"""
Database seeding script for initial data setup.
Run this script after migrations: python seed.py
"""

import os
import sys
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Add project root to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.extensions import db
from app.models import User, Role, UserRole, PipelineStage


def seed_database():
    """Seed initial data into database."""
    app = create_app()
    
    with app.app_context():
        print("Starting database seeding...")
        
        # Clear existing data (optional - uncomment to reset)
        # db.drop_all()
        # print("🗑️  Cleared existing data")
        
        # 1. Create Roles
        print("\nCreating roles...")
        roles_data = [
            {'name': 'super_admin', 'display_name': 'Super Administrator', 'description': 'Super Administrator with full access'},
            {'name': 'gep_admin', 'display_name': 'GEP Administrator', 'description': 'GEP Administrator'},
            {'name': 'gep_user', 'display_name': 'GEP User', 'description': 'GEP User'}
        ]
        
        roles = {}
        for role_data in roles_data:
            existing_role = Role.query.filter_by(name=role_data['name']).first()
            if existing_role:
                print(f"  WARNING: Role '{role_data['name']}' already exists, skipping...")
                roles[role_data['name']] = existing_role
            else:
                role = Role(
                    name=role_data['name'],
                    display_name=role_data['display_name'],
                    description=role_data['description']
                )
                db.session.add(role)
                roles[role_data['name']] = role
                print(f"  SUCCESS: Created role: {role_data['name']}")
        
        db.session.commit()
        
        # 2. Create Super Admin User
        print("\nCreating super admin user...")
        super_admin_email = 'superadmin@globalmindsindia.in'
        
        existing_user = User.query.filter_by(email=super_admin_email).first()
        if existing_user:
            print(f"  WARNING: User '{super_admin_email}' already exists, skipping...")
            super_admin_user = existing_user
        else:
            super_admin_user = User(
                username='superadmin',
                email=super_admin_email,
                password='Globalmindsindia@1439',
                first_name='Super',
                last_name='Admin',
                is_active=True,
                is_verified=True,
                is_superuser=True,
                gep_id=''
            )
            db.session.add(super_admin_user)
            db.session.commit()
            print(f"  SUCCESS: Created super admin user: {super_admin_email}")
        
        # 3. Assign super_admin role to user
        print("\nAssigning roles to users...")
        existing_user_role = UserRole.query.filter_by(
            user_id=super_admin_user.id,
            role_id=roles['super_admin'].id
        ).first()
        
        if existing_user_role:
            print(f"  WARNING: User already has super_admin role, skipping...")
        else:
            user_role = UserRole(
                user_id=super_admin_user.id,
                role_id=roles['super_admin'].id
            )
            db.session.add(user_role)
            db.session.commit()
            print(f"  SUCCESS: Assigned super_admin role to {super_admin_email}")
        
        # 4. Create Pipeline Stages
        print("\nCreating pipeline stages...")
        stages_data = [
            {'name': 'Lead', 'order_no': 1},
            {'name': 'WatchList', 'order_no': 2},
            {'name': 'FollowUp', 'order_no': 3},
            {'name': 'Counselling', 'order_no': 4},
            {'name': 'Converted', 'order_no': 5},
            {'name': 'Rejected', 'order_no': 6}
        ]
        
        for stage_data in stages_data:
            existing_stage = PipelineStage.query.filter_by(name=stage_data['name']).first()
            if existing_stage:
                print(f"  WARNING: Pipeline stage '{stage_data['name']}' already exists, skipping...")
            else:
                stage = PipelineStage(
                    name=stage_data['name'],
                    order_no=stage_data['order_no']
                )
                db.session.add(stage)
                db.session.commit()
                print(f"  SUCCESS: Created pipeline stage: {stage_data['name']}")
        
        print("\nDatabase seeding completed successfully!")
        print("\nTest Credentials:")
        print(f"   Email: {super_admin_email}")
        print(f"   Password: Globalmindsindia@1439")
        print(f"   Role: super_admin")


if __name__ == '__main__':
    try:
        seed_database()
    except Exception as e:
        print(f"\nERROR: Error during seeding: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
