#!/usr/bin/env python3
"""
Test script for PHASE 2 Lead Creation API
"""

import requests
import json

# Configuration
BASE_URL = "http://localhost:5000"
LOGIN_URL = f"{BASE_URL}/auth/login"
LEADS_URL = f"{BASE_URL}/api/leads"

# Test credentials (from seed.py)
TEST_EMAIL = "shashank010520@gmail.com"
TEST_PASSWORD = "Globalmindsindia@1439"


def get_auth_token():
    """Get JWT token for authentication."""
    login_data = {
        "login": TEST_EMAIL,
        "password": TEST_PASSWORD
    }
    
    response = requests.post(LOGIN_URL, json=login_data)
    if response.status_code == 200:
        return response.json()["data"]["access_token"]
    else:
        print(f"Login failed: {response.text}")
        return None


def test_create_gep_lead(token):
    """Test creating a GEP lead."""
    headers = {"Authorization": f"Bearer {token}"}
    
    gep_lead_data = {
        "lead_type": "GEP",
        "name": "John Doe",
        "email": "john.doe@example.com",
        "mobile": "9876543210",
        "current_occupation": "Software Engineer",
        "city": "Bangalore",
        "highest_qualification": "B.Tech",
        "daily_time_dedication": "2-3 hours"
    }
    
    response = requests.post(LEADS_URL, json=gep_lead_data, headers=headers)
    print(f"Create GEP Lead - Status: {response.status_code}")
    print(f"Response: {response.text}")
    return response.status_code == 201


def test_create_student_lead(token):
    """Test creating a Student lead."""
    headers = {"Authorization": f"Bearer {token}"}
    
    student_lead_data = {
        "lead_type": "STUDENT",
        "name": "Jane Smith",
        "email": "jane.smith@example.com",
        "mobile": "9876543211",
        "country_interested": "Canada",
        "level_of_study": "Masters",
        "current_cgpa": 8.5,
        "college_name": "ABC University"
    }
    
    response = requests.post(LEADS_URL, json=student_lead_data, headers=headers)
    print(f"Create Student Lead - Status: {response.status_code}")
    print(f"Response: {response.text}")
    return response.status_code == 201


def test_get_leads(token):
    """Test getting all leads."""
    headers = {"Authorization": f"Bearer {token}"}
    
    response = requests.get(LEADS_URL, headers=headers)
    print(f"Get Leads - Status: {response.status_code}")
    print(f"Response: {response.text}")
    return response.status_code == 200


def main():
    """Run all tests."""
    print("=== PHASE 2 Lead Creation API Tests ===\n")
    
    # Get authentication token
    print("1. Getting authentication token...")
    token = get_auth_token()
    if not token:
        print("Failed to get auth token. Exiting.")
        return
    print("[OK] Authentication successful\n")
    
    # Test GEP lead creation
    print("2. Testing GEP lead creation...")
    if test_create_gep_lead(token):
        print("[OK] GEP lead created successfully\n")
    else:
        print("[FAIL] GEP lead creation failed\n")
    
    # Test Student lead creation
    print("3. Testing Student lead creation...")
    if test_create_student_lead(token):
        print("[OK] Student lead created successfully\n")
    else:
        print("[FAIL] Student lead creation failed\n")
    
    # Test getting all leads
    print("4. Testing get all leads...")
    if test_get_leads(token):
        print("[OK] Get leads successful\n")
    else:
        print("[FAIL] Get leads failed\n")
    
    print("=== Tests completed ===")


if __name__ == "__main__":
    main()