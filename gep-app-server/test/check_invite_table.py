"""
Check invite_table structure to see what columns exist
"""
import os
from sqlalchemy import create_engine, inspect
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.environ.get("DATABASE_URL")
engine = create_engine(DATABASE_URL)
inspector = inspect(engine)

print("=" * 60)
print("INVITE_TABLE STRUCTURE")
print("=" * 60)

if 'invite_table' in inspector.get_table_names():
    columns = inspector.get_columns('invite_table')
    print(f"\nColumns ({len(columns)}):")
    for col in columns:
        print(f"  - {col['name']}: {col['type']}, nullable={col['nullable']}")
    
    column_names = [col['name'] for col in columns]
    print(f"\n{'✓' if 'role_id' in column_names else '✗'} role_id exists")
    print(f"{'✓' if 'user_type' in column_names else '✗'} user_type exists")
    
    # Check foreign keys
    fks = inspector.get_foreign_keys('invite_table')
    print(f"\nForeign Keys ({len(fks)}):")
    for fk in fks:
        print(f"  - {fk['constrained_columns']} -> {fk['referred_table']}.{fk['referred_columns']}")

print("\n" + "=" * 60)
print("USER_DETAILS TABLE STRUCTURE")
print("=" * 60)

if 'user_details' in inspector.get_table_names():
    columns = inspector.get_columns('user_details')
    print(f"\nColumns ({len(columns)}):")
    for col in columns:
        print(f"  - {col['name']}: {col['type']}, nullable={col['nullable']}")
    
    column_names = [col['name'] for col in columns]
    print(f"\n{'✓' if 'city_code' in column_names else '✗'} city_code exists")

print("\n")
