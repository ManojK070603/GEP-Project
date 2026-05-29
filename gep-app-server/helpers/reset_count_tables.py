"""
Script to drop GEP/GMI count tables so migration can create them properly
"""
import os
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.environ.get("DATABASE_URL")
if not DATABASE_URL:
    print("ERROR: DATABASE_URL not found in environment variables")
    exit(1)

engine = create_engine(DATABASE_URL)

print("⚠️  This will drop gep_count_table and gmi_count_table")
print("   They will be recreated by running the migration again")
confirm = input("\nType 'YES' to proceed: ")

if confirm != 'YES':
    print("Aborted.")
    exit(0)

try:
    with engine.begin() as conn:
        # Drop the tables
        conn.execute(text("DROP TABLE IF EXISTS gmi_count_table CASCADE"))
        print("✓ Dropped gmi_count_table")
        
        conn.execute(text("DROP TABLE IF EXISTS gep_count_table CASCADE"))
        print("✓ Dropped gep_count_table")
        
        # Revert alembic version to before c67ca64ba761
        conn.execute(text("UPDATE alembic_version SET version_num = '2de5d71eb56d'"))
        print("✓ Reverted alembic version to 2de5d71eb56d")
    
    print("\n✓ Database reset complete!")
    print("\nNext steps:")
    print("1. Run: alembic upgrade head")
    print("   This will run migration c67ca64ba761 which now includes table creation")
    
except Exception as e:
    print(f"\n✗ Error: {e}")
    exit(1)
