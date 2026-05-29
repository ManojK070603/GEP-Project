#!/usr/bin/env python3
"""
Debug login response format
"""

import requests
import json

BASE_URL = "http://localhost:5000"
LOGIN_URL = f"{BASE_URL}/auth/login"

login_data = {
    "login": "superadmin@globalmindsindia.in",
    "password": "Globalmindsindia@1439"
}

response = requests.post(LOGIN_URL, json=login_data)
print(f"Status: {response.status_code}")
print(f"Response: {json.dumps(response.json(), indent=2)}")

if response.status_code == 200:
    data = response.json()
    print(f"\nAccess token path: {data.get('data', {}).get('access_token', 'NOT FOUND')}")