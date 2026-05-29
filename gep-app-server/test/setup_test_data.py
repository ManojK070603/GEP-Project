#!/usr/bin/env python3
"""
Script to add test data for leads API
"""

from app import create_app
from app.extensions import db
from app.models.user import User
from app.models.role import Role
from app.models.user_role import UserRole
from app.models.pipeline_stage import PipelineStage

app = create_app()

with app.app_context():
    # Create the test user
    test_user = User.query.filter_by(email='superadmin@globalmindsindia.in').first()
    if not test_user:
        test_user = User(
            username='superadmin',
            email='superadmin@globalmindsindia.in',
            password='Globalmindsindia@1439',
            first_name='Super',
            last_name='Admin',
            is_active=True,
            is_verified=True,
            is_superuser=True
        )
        db.session.add(test_user)
        print("Created superadmin user")
    
    # Create pipeline stage if it doesn't exist
    pipeline_stage = PipelineStage.query.filter_by(name='Lead').first()
    if not pipeline_stage:
        pipeline_stage = PipelineStage(
            name='Lead',
            order_no=1
        )
        db.session.add(pipeline_stage)
        print("Created Lead pipeline stage")
    
    # Assign admin role to the user
    admin_role = Role.query.filter_by(name='admin').first()
    if admin_role and test_user:
        existing_role = UserRole.query.filter_by(
            user_id=test_user.id,
            role_id=admin_role.id
        ).first()
        
        if not existing_role:
            user_role = UserRole(
                user_id=test_user.id,
                role_id=admin_role.id
            )
            db.session.add(user_role)
            print("Assigned admin role to superadmin user")
    
    db.session.commit()
    print("Test data setup completed!")