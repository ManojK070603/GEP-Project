#!/usr/bin/env python3
"""
Script to manually create GEP and GMI count tables
"""

import os
import sys
from dotenv import load_dotenv

load_dotenv()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.extensions import db
from app.models.GEP_Count_table import GEP_Count_table
from app.models.GMI_Count_table import GMI_Count_table

def create_count_tables():
    app = create_app()
    
    with app.app_context():
        print("Creating GEP and GMI count tables...")
        
        # Create tables
        db.create_all()
        
        print("SUCCESS: Count tables created!")

if __name__ == '__main__':
    create_count_tables()
"""
Manually create GEP and GMI count tables to match the schema
"""
import os
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.environ.get("DATABASE_URL")
engine = create_engine(DATABASE_URL)

print("=" * 60)
print("CREATING GEP AND GMI COUNT TABLES")
print("=" * 60)

try:
    with engine.begin() as conn:
        # Create GEP Count Table
        conn.execute(text("""
            CREATE TABLE IF NOT EXISTS gep_count_table (
                id UUID PRIMARY KEY,
                global_count INTEGER NOT NULL DEFAULT 1,
                created_at TIMESTAMP NOT NULL DEFAULT NOW(),
                updated_at TIMESTAMP NOT NULL DEFAULT NOW()
            )
        """))
        print("✓ Created gep_count_table")
        
        # Create GMI Count Table
        conn.execute(text("""
            CREATE TABLE IF NOT EXISTS gmi_count_table (
                id UUID PRIMARY KEY,
                global_count INTEGER NOT NULL DEFAULT 1,
                created_at TIMESTAMP NOT NULL DEFAULT NOW(),
                updated_at TIMESTAMP NOT NULL DEFAULT NOW()
            )
        """))
        print("✓ Created gmi_count_table")
    
    print("\n✓ Tables created successfully!")
    print("\nYour database is now in sync with the migration history.")
    
except Exception as e:
    print(f"\n✗ Error: {e}")
    exit(1)
