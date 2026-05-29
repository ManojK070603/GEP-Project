"""
Seed script to create GEP ADMIN user for testing.
Run this AFTER the main seed.py
"""

import os
import sys
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Add project root to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app import create_app
from app.extensions import db
from app.models.user import User
from app.models.user_role import UserRole
from app.models.role import Role

# Create app context
app = create_app()


def seed_gep_admin():
    """Seed GEP ADMIN user (Shashank S)."""

    with app.app_context():
        print("=" * 70)
        print("SEEDING GEP ADMIN USER - SHASHANK S")
        print("=" * 70)

        # Get gep_admin role
        gep_admin_role = Role.query.filter_by(name="gep_admin").first()
        if not gep_admin_role:
            print("❌ gep_admin role not found. Run seed.py first!")
            return

        # Admin users data
        admin_users_data = [
            {
                "username": "Shashank S",
                "email": "shashank010520@gmail.com",
                "password": "gep@admin123",
                "first_name": "Shashank",
                "last_name": "S",
                "gep_id": "GEPADMIN0001",
            },
            {
                "username": "Srujan S",
                "email": "srujan.k@globalmindsindia.com",
                "password": "gepadmin@1234",
                "first_name": "Srujan",
                "last_name": "Kashyap",
                "gep_id": "GMIBLR0001",
            },
            {
                "username": "Manohar S",
                "email": "manohar.s@globalmindsindia.com",
                "password": "gepadmin@1234",
                "first_name": "Manohar",
                "last_name": "S",
                "gep_id": "GMIBLR0002",
            }
        ]

        for admin_user_data in admin_users_data:
            print(
                f"\n[Creating] {admin_user_data['username']} (gep_id: {admin_user_data['gep_id']})"
            )

            # Check if user already exists
            existing_user = User.query.filter_by(email=admin_user_data["email"]).first()

            if existing_user:
                print("  ⚠️  Admin user already exists!")
                print(f"  User ID: {existing_user.id}")
                print(f"  Email: {existing_user.email}")

                # Ensure role exists
                role_exists = UserRole.query.filter_by(
                    user_id=existing_user.id, role_id=gep_admin_role.id
                ).first()

                if not role_exists:
                    user_role = UserRole(
                        user_id=existing_user.id, role_id=gep_admin_role.id
                    )
                    db.session.add(user_role)
                    db.session.commit()
                    print("  ✅ gep_admin role assigned to existing user")
                else:
                    print("  ✅ gep_admin role already assigned")

            else:
                # Create user
                user = User(
                    username=admin_user_data["username"],
                    email=admin_user_data["email"],
                    password=admin_user_data["password"],
                    first_name=admin_user_data["first_name"],
                    last_name=admin_user_data["last_name"],
                    gep_id=admin_user_data["gep_id"],
                    is_active=True,
                    is_verified=True,
                )
                db.session.add(user)
                db.session.flush()

                # Assign gep_admin role
                user_role = UserRole(user_id=user.id, role_id=gep_admin_role.id)
                db.session.add(user_role)

                db.session.commit()

                print(f"  ✅ Admin user created with ID: {user.id}")
                print(f"  ✅ Assigned role: gep_admin")

        print("\n" + "=" * 70)
        print("✅ GEP ADMIN SEEDING COMPLETE")
        print("=" * 70)
        print(f"\n{len(admin_users_data)} Admin user(s) seeded successfully!")
        print("\nReady to login as GEP Admin!")


if __name__ == "__main__":
    seed_gep_admin()
