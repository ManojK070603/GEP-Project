#!/usr/bin/env python3
"""
Debug single API call with token
"""

import requests
import json

BASE_URL = "http://localhost:5000"
LOGIN_URL = f"{BASE_URL}/auth/login"
LEADS_URL = f"{BASE_URL}/api/leads"

# Get token
login_data = {
    "login": "superadmin@globalmindsindia.in",
    "password": "Globalmindsindia@1439"
}

response = requests.post(LOGIN_URL, json=login_data)
if response.status_code != 200:
    print(f"Login failed: {response.text}")
    exit(1)

token = response.json()["data"]["access_token"]
print(f"Got token: {token[:50]}...")

# Test GET leads
headers = {"Authorization": f"Bearer {token}"}
print(f"Headers: {headers}")

response = requests.get(LEADS_URL, headers=headers)
print(f"GET /api/leads - Status: {response.status_code}")
print(f"Response: {response.text}")

# Test POST leads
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
print(f"POST /api/leads - Status: {response.status_code}")
print(f"Response: {response.text}")