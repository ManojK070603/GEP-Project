"""
Pytest configuration file - runs before any tests
"""
import os
import sys

# Set environment variables BEFORE any imports
os.environ['TESTING'] = 'True'
os.environ['REDIS_URL'] = 'redis://localhost:6379/1'  # Use different DB for tests
os.environ['JWT_SECRET_KEY'] = 'test-secret-key'
os.environ['SECRET_KEY'] = 'test-secret'
os.environ['SQLALCHEMY_DATABASE_URI'] = 'postgresql+psycopg2://postgres:admin@localhost:5432/gep_partner_test_db'

# Add project root to Python path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
