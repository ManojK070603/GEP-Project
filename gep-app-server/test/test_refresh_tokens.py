#!/usr/bin/env python3
"""
Test script for refresh token rotation and reuse detection.

This script demonstrates:
1. Token refresh with rotation
2. Reuse detection
3. Usage counter tracking
4. Blacklist integration
"""

import requests
import json
import time
from typing import Dict, Optional


class RefreshTokenTester:
    """Test class for refresh token mechanism."""
    
    def __init__(self, base_url: str = "http://localhost:5000"):
        self.base_url = base_url
        self.session = requests.Session()
        self.access_token = None
        self.refresh_token = None
    
    def login(self, username: str, password: str) -> bool:
        """Login and get initial tokens."""
        url = f"{self.base_url}/auth/login"
        data = {
            "login": username,
            "password": password
        }
        
        response = self.session.post(url, json=data)
        
        if response.status_code == 200:
            # Tokens are in cookies
            print("✅ Login successful")
            return True
        else:
            print(f"❌ Login failed: {response.text}")
            return False
    
    def refresh_tokens(self) -> Dict:
        """Refresh tokens and return response."""
        url = f"{self.base_url}/auth/refresh"
        response = self.session.post(url)
        
        result = {
            "status_code": response.status_code,
            "response": response.json() if response.headers.get('content-type', '').startswith('application/json') else response.text,
            "cookies": dict(response.cookies)
        }
        
        return result
    
    def test_normal_refresh(self):
        """Test normal token refresh."""
        print("\n🔄 Testing normal token refresh...")
        
        result = self.refresh_tokens()
        
        if result["status_code"] == 200:
            print("✅ Token refresh successful")
            print(f"   Response: {result['response']['message']}")
        else:
            print(f"❌ Token refresh failed: {result['response']}")
    
    def test_multiple_refreshes(self, count: int = 5):
        """Test multiple consecutive refreshes."""
        print(f"\n🔄 Testing {count} consecutive refreshes...")
        
        for i in range(count):
            print(f"   Refresh #{i+1}")
            result = self.refresh_tokens()
            
            if result["status_code"] == 200:
                print(f"   ✅ Refresh #{i+1} successful")
            else:
                print(f"   ❌ Refresh #{i+1} failed: {result['response']}")
                break
            
            time.sleep(0.5)  # Small delay between requests
    
    def test_reuse_detection(self):
        """Test token reuse detection."""
        print("\n🚨 Testing token reuse detection...")
        
        # Save current cookies
        saved_cookies = dict(self.session.cookies)
        
        # First refresh - should work
        result1 = self.refresh_tokens()
        if result1["status_code"] != 200:
            print("❌ First refresh failed, cannot test reuse detection")
            return
        
        print("✅ First refresh successful")
        
        # Restore old cookies to simulate reuse
        self.session.cookies.clear()
        for name, value in saved_cookies.items():
            self.session.cookies.set(name, value)
        
        # Second refresh with old token - should fail
        result2 = self.refresh_tokens()
        
        if result2["status_code"] == 401:
            print("✅ Token reuse detected successfully")
            print(f"   Error message: {result2['response']['message']}")
        else:
            print(f"❌ Token reuse not detected: {result2['response']}")
    
    def test_excessive_usage(self, max_attempts: int = 15):
        """Test excessive token usage detection."""
        print(f"\n⚠️  Testing excessive usage (>{max_attempts-5} uses)...")
        
        success_count = 0
        for i in range(max_attempts):
            result = self.refresh_tokens()
            
            if result["status_code"] == 200:
                success_count += 1
                print(f"   ✅ Refresh #{i+1} successful")
            else:
                print(f"   ❌ Refresh #{i+1} failed: {result['response']['message']}")
                break
            
            time.sleep(0.1)
        
        print(f"   Total successful refreshes: {success_count}")
    
    def run_all_tests(self, username: str, password: str):
        """Run all refresh token tests."""
        print("🧪 Starting Refresh Token Tests")
        print("=" * 50)
        
        # Login first
        if not self.login(username, password):
            return
        
        # Test normal refresh
        self.test_normal_refresh()
        
        # Test multiple refreshes
        self.test_multiple_refreshes(3)
        
        # Test reuse detection
        self.test_reuse_detection()
        
        # Login again for excessive usage test
        print("\n🔄 Re-logging in for excessive usage test...")
        if self.login(username, password):
            self.test_excessive_usage()
        
        print("\n✅ All tests completed!")


if __name__ == "__main__":
    # Configuration
    BASE_URL = "http://localhost:5000"
    USERNAME = "admin"  # Change to your test user
    PASSWORD = "admin123"  # Change to your test password
    
    # Run tests
    tester = RefreshTokenTester(BASE_URL)
    tester.run_all_tests(USERNAME, PASSWORD)