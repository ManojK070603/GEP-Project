"""
Script to check and fix the database state for GEP/GMI count tables
"""
import os
from sqlalchemy import create_engine, inspect, text
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.environ.get("DATABASE_URL")
if not DATABASE_URL:
    print("ERROR: DATABASE_URL not found in environment variables")
    exit(1)

engine = create_engine(DATABASE_URL)
inspector = inspect(engine)

print("=" * 60)
print("CURRENT DATABASE STATE")
print("=" * 60)

# Check all tables
all_tables = inspector.get_table_names()
print(f"\nAll tables in database ({len(all_tables)}):")
for table in sorted(all_tables):
    print(f"  - {table}")

# Check if GEP/GMI count tables exist
gep_exists = 'gep_count_table' in all_tables
gmi_exists = 'gmi_count_table' in all_tables

print(f"\n{'✓' if gep_exists else '✗'} gep_count_table exists")
print(f"{'✓' if gmi_exists else '✗'} gmi_count_table exists")

# Check users table columns
if 'users' in all_tables:
    user_columns = [col['name'] for col in inspector.get_columns('users')]
    print(f"\nUsers table columns ({len(user_columns)}):")
    for col in sorted(user_columns):
        print(f"  - {col}")
    
    print(f"\n{'✓' if 'lms_part_one' in user_columns else '✗'} lms_part_one column exists")
    print(f"{'✓' if 'lms_part_two' in user_columns else '✗'} lms_part_two column exists")
    print(f"{'✓' if 'onboarded' in user_columns else '✗'} onboarded column exists")

# Check alembic version
with engine.connect() as conn:
    result = conn.execute(text("SELECT version_num FROM alembic_version"))
    current_version = result.scalar()
    print(f"\nCurrent Alembic version: {current_version}")

print("\n" + "=" * 60)
print("RECOMMENDED ACTION")
print("=" * 60)

if gep_exists and gmi_exists:
    print("\n⚠️  GEP and GMI count tables exist in database")
    print("   These were likely created with db.create_all()")
    print("\nOptions:")
    print("1. Drop these tables manually and re-run migration c67ca64ba761")
    print("2. Keep them and mark migration as complete")
    print("\nTo drop the tables, run:")
    print("  python drop_count_tables.py")
else:
    print("\n✓ GEP/GMI count tables don't exist")
    print("  Safe to run migration c67ca64ba761")

print("\n")
