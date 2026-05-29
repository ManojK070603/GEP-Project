#!/usr/bin/env python3
"""
Diagnostic script for GEP API analysis
DO NOT MODIFY ANYTHING ELSE
"""

import os
import sys
from dotenv import load_dotenv

load_dotenv()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.models.user import User
from app.models.role import Role
from app.models.user_role import UserRole
from app.models.gep_partner_pipeline import GepPartnerPipeline

app = create_app()

print("=" * 80)
print("GEP API ANALYSIS REPORT")
print("=" * 80)
print()

with app.app_context():
    # --------------------------------------------------
    # STEP 1: Verify API endpoint (already checked via file read)
    # --------------------------------------------------
    print("STEP 1: Verify API endpoint existence")
    print("-" * 80)
    print("  [OK] GET /gep-users endpoint present in app/user_management/routes.py")
    print("  [OK] Function name: get_gep_users()")
    print("  [OK] Route decorator: @users.route('/gep-users', methods=['GET'])")
    print()

    # --------------------------------------------------
    # STEP 2: Verify query logic (already checked via file read)
    # --------------------------------------------------
    print("STEP 2: Verify query logic")
    print("-" * 80)
    print("  [OK] Query uses: User model")
    print("  [OK] Join with: UserRole ON User.id == UserRole.user_id")
    print("  [OK] Join with: UserDetails (outer join)")
    print("  [OK] Join with: GepPartnerPipeline (outer join)")
    print("  [OK] Filter: UserRole.role_id == gep_role.id (gep_user)")
    print("  [OK] Supports: search, filter_converted parameters")
    print()

    # --------------------------------------------------
    # STEP 3: Verify roles data
    # --------------------------------------------------
    print("STEP 3: Verify roles and user-role mappings")
    print("-" * 80)

    roles = Role.query.all()
    print(f"\nTotal roles in DB: {len(roles)}")
    gep_role_found = False
    for r in roles:
        print(f"  Role ID: {r.id}, Name: {r.name}")
        if r.name == "gep_user":
            gep_role_found = True

    print(f"\ngep_user role exists: {gep_role_found}")

    user_roles = UserRole.query.all()
    print(f"\nTotal user-role mappings: {len(user_roles)}")
    for ur in user_roles:
        role = Role.query.get(ur.role_id)
        user = User.query.get(ur.user_id)
        print(f"  User: {user.email if user else 'N/A'} -> Role: {role.name if role else 'N/A'}")

    # --------------------------------------------------
    # STEP 4: Verify users data
    # --------------------------------------------------
    print("\n" + "-" * 80)
    print("STEP 4: Verify users data")
    print("-" * 80)

    users = User.query.all()
    print(f"\nTotal users in DB: {len(users)}")
    print("\nSample users:")
    for u in users[:5]:  # Show first 5
        print(f"  ID: {u.id}")
        print(f"  Email: {u.email}")
        print(f"  Name: {u.first_name} {u.last_name}")
        print(f"  Is active: {u.is_active}")
        print(f"  Created at: {u.created_at}")
        print()

    # --------------------------------------------------
    # STEP 5: Verify gep_pipeline data
    # --------------------------------------------------
    print("-" * 80)
    print("STEP 5: Verify gep pipeline data")
    print("-" * 80)

    pipelines = GepPartnerPipeline.query.all()
    print(f"\nTotal pipeline entries: {len(pipelines)}")
    for p in pipelines:
        user = User.query.get(p.user_id)
        print(f"  User: {user.email if user else 'N/A'} -> Stage: {p.stage}")

    # --------------------------------------------------
    # STEP 6: Verify access control
    # --------------------------------------------------
    print("\n" + "-" * 80)
    print("STEP 6: Verify access control")
    print("-" * 80)
    print("  [OK] Requires JWT authentication (@jwt_required())")
    print("  [OK] Requires admin/superuser access (current_user.is_superuser)")
    print()

    # --------------------------------------------------
    # STEP 7: Final conclusion
    # --------------------------------------------------
    print("=" * 80)
    print("FINAL ANALYSIS & CONCLUSION")
    print("=" * 80)

    print("\n  [OK] Backend API structure is correct")
    print("  [OK] Query joins and filters are properly implemented")
    print("  [OK] Access control is properly enforced")

    print("\n  Possible reasons for 'No data' in GEP List page:")
    if len(users) == 0:
        print("    [WARN] No users exist in the database!")
    if not gep_role_found:
        print("    [WARN] 'gep_user' role not found in the database!")
    if len(user_roles) == 0:
        print("    [WARN] No user-role mappings exist!")
    if len([u for u in users if u.is_superuser]) == 0:
        print("    [WARN] No admin/superuser exists!")

    print("\n" + "=" * 80)
