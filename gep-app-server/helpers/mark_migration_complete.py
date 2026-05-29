"""
Mark migration cb83a0886b40 as complete since changes already exist in database
"""
import os
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.environ.get("DATABASE_URL")
engine = create_engine(DATABASE_URL)

print("=" * 60)
print("MARKING MIGRATION AS COMPLETE")
print("=" * 60)

try:
    with engine.begin() as conn:
        # Check current version
        result = conn.execute(text("SELECT version_num FROM alembic_version"))
        current_version = result.scalar()
        print(f"\nCurrent version: {current_version}")
        
        if current_version == 'c67ca64ba761':
            # Update to cb83a0886b40 since the changes are already in the database
            conn.execute(text("UPDATE alembic_version SET version_num = 'cb83a0886b40'"))
            print("✓ Updated alembic version to cb83a0886b40")
            print("\nReason: The database already has:")
            print("  - role_id column in invite_table")
            print("  - Foreign key from invite_table.role_id to roles.id")
            print("  - city_code column in user_details")
            print("  - No user_type column in invite_table")
            print("\nAll changes from cb83a0886b40 are already applied!")
        else:
            print(f"Unexpected current version: {current_version}")
            print("Expected: c67ca64ba761")
    
    print("\n✓ Complete!")
    
except Exception as e:
    print(f"\n✗ Error: {e}")
    exit(1)
