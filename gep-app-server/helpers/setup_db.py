#!/usr/bin/env python3
"""
Database Setup and Test Script
"""

import os
import sys
import psycopg2
from psycopg2 import sql
from dotenv import load_dotenv

load_dotenv()

def test_postgres_connection():
    """Test PostgreSQL connection."""
    try:
        # Parse DATABASE_URL
        db_url = os.environ.get('DATABASE_URL', 'postgresql+psycopg2://postgres:admin@localhost:5432/gep_partner_db')
        print(f"Testing connection to: {db_url}")
        
        # Extract connection parameters
        if db_url.startswith('postgresql+psycopg2://'):
            # Format: postgresql+psycopg2://user:password@host:port/database
            parts = db_url.replace('postgresql+psycopg2://', '').split('@')
            user_pass = parts[0].split(':')
            host_port_db = parts[1].split('/')
            host_port = host_port_db[0].split(':')
            
            user = user_pass[0]
            password = user_pass[1] if len(user_pass) > 1 else ''
            host = host_port[0]
            port = int(host_port[1]) if len(host_port) > 1 else 5432
            database = host_port_db[1] if len(host_port_db) > 1 else 'postgres'
            
            print(f"Connection params: host={host}, port={port}, user={user}, database={database}")
            
            # Test connection to postgres database first
            try:
                conn = psycopg2.connect(
                    host=host,
                    port=port,
                    user=user,
                    password=password,
                    database='postgres'  # Connect to default postgres database
                )
                print("✅ Connected to PostgreSQL server")
                conn.close()
                
                # Now test connection to target database
                try:
                    conn = psycopg2.connect(
                        host=host,
                        port=port,
                        user=user,
                        password=password,
                        database=database
                    )
                    print(f"✅ Connected to database '{database}'")
                    conn.close()
                    return True
                    
                except psycopg2.OperationalError as e:
                    if "does not exist" in str(e):
                        print(f"❌ Database '{database}' does not exist")
                        return create_database(host, port, user, password, database)
                    else:
                        print(f"❌ Database connection failed: {e}")
                        return False
                        
            except psycopg2.OperationalError as e:
                print(f"❌ PostgreSQL server connection failed: {e}")
                print("Make sure PostgreSQL is running and credentials are correct")
                return False
                
    except Exception as e:
        print(f"❌ Connection test failed: {e}")
        return False

def create_database(host, port, user, password, database):
    """Create the database if it doesn't exist."""
    try:
        print(f"Creating database '{database}'...")
        
        # Connect to postgres database to create new database
        conn = psycopg2.connect(
            host=host,
            port=port,
            user=user,
            password=password,
            database='postgres'
        )
        conn.autocommit = True
        cursor = conn.cursor()
        
        # Create database
        cursor.execute(sql.SQL("CREATE DATABASE {}").format(sql.Identifier(database)))
        print(f"✅ Database '{database}' created successfully")
        
        cursor.close()
        conn.close()
        return True
        
    except psycopg2.Error as e:
        print(f"❌ Failed to create database: {e}")
        return False

def initialize_tables():
    """Initialize database tables."""
    try:
        print("Initializing database tables...")
        
        # Import Flask app and create tables
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        from app import create_app
        from app.extensions import db
        
        app = create_app()
        with app.app_context():
            db.create_all()
            print("✅ Database tables created successfully")
            return True
            
    except Exception as e:
        print(f"❌ Failed to create tables: {e}")
        return False

def main():
    """Main setup function."""
    print("🔧 PostgreSQL Database Setup")
    print("=" * 40)
    
    # Test connection
    if not test_postgres_connection():
        print("\n❌ Database setup failed")
        print("\nTroubleshooting steps:")
        print("1. Make sure PostgreSQL is installed and running")
        print("2. Check credentials in .env file")
        print("3. Verify PostgreSQL is listening on 127.0.0.1:5432")
        return False
    
    # Initialize tables
    if not initialize_tables():
        print("\n❌ Table initialization failed")
        return False
    
    print("\n✅ Database setup completed successfully!")
    return True

if __name__ == "__main__":
    main()