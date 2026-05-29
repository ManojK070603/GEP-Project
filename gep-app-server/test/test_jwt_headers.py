#!/usr/bin/env python3
"""
Test JWT header processing
"""

import requests
import json

BASE_URL = "http://localhost:5000"
LOGIN_URL = f"{BASE_URL}/auth/login"

# Get token
login_data = {
    "login": "superadmin@globalmindsindia.in",
    "password": "Globalmindsindia@1439"
}

response = requests.post(LOGIN_URL, json=login_data)
token = response.json()["data"]["access_token"]

# Test with different header formats
headers_to_test = [
    {"Authorization": f"Bearer {token}"},
    {"authorization": f"Bearer {token}"},
    {"Authorization": f"bearer {token}"},
    {"Authorization": token},
]

for i, headers in enumerate(headers_to_test):
    print(f"\nTest {i+1}: {headers}")
    response = requests.get(f"{BASE_URL}/api/leads", headers=headers)
    print(f"Status: {response.status_code}")
    if response.status_code != 200:
        print(f"Response: {response.text[:100]}...")