#!/usr/bin/env python3
"""
Backend Performance Test Script
Run this to test backend performance independently
"""

import requests
import time
import json
import sys

BASE_URL = "http://localhost:5000"  # Adjust as needed

def test_health():
    """Test health endpoint."""
    print("Testing health endpoint...")
    start = time.perf_counter()
    
    try:
        response = requests.get(f"{BASE_URL}/health", timeout=5)
        duration = (time.perf_counter() - start) * 1000
        
        if response.status_code == 200:
            print(f"Health check: {duration:.2f}ms")
            data = response.json()
            if 'data' in data:
                print(f"   - Database: {data['data'].get('database', 'N/A')}")
                print(f"   - Redis: {data['data'].get('redis', 'N/A')}")
        else:
            print(f"Health check failed: {response.status_code}")
            
    except Exception as e:
        duration = (time.perf_counter() - start) * 1000
        print(f"Health check error after {duration:.2f}ms: {e}")

def test_login(email="admin@example.com", password="admin123"):
    """Test login endpoint."""
    print(f"Testing login with {email}...")
    start = time.perf_counter()
    
    try:
        response = requests.post(
            f"{BASE_URL}/auth/login",
            json={"login": email, "password": password},
            timeout=10
        )
        duration = (time.perf_counter() - start) * 1000
        
        if response.status_code == 200:
            print(f"Login successful: {duration:.2f}ms")
        elif response.status_code == 401:
            print(f"Login failed (unauthorized): {duration:.2f}ms")
        else:
            print(f"Login failed ({response.status_code}): {duration:.2f}ms")
            print(f"   Response: {response.text[:200]}")
            
    except requests.exceptions.Timeout:
        duration = (time.perf_counter() - start) * 1000
        print(f"Login timeout after {duration:.2f}ms")
    except Exception as e:
        duration = (time.perf_counter() - start) * 1000
        print(f"Login error after {duration:.2f}ms: {e}")

def test_simple():
    """Test simple endpoint without database."""
    print("Testing simple ping endpoint...")
    start = time.perf_counter()
    
    try:
        response = requests.get(f"{BASE_URL}/ping", timeout=2)
        duration = (time.perf_counter() - start) * 1000
        
        if response.status_code == 200:
            print(f"Ping successful: {duration:.2f}ms")
        else:
            print(f"Ping failed: {response.status_code}")
            
    except Exception as e:
        duration = (time.perf_counter() - start) * 1000
        print(f"Ping error after {duration:.2f}ms: {e}")
    """Test a simple database query."""
    print("Testing database performance...")
    start = time.perf_counter()
    
    try:
        # This assumes you have a users endpoint or similar
        response = requests.get(f"{BASE_URL}/auth/profile", timeout=5)
        duration = (time.perf_counter() - start) * 1000
        
        print(f"Database query: {duration:.2f}ms (status: {response.status_code})")
        
    except Exception as e:
        duration = (time.perf_counter() - start) * 1000
        print(f"Database test error after {duration:.2f}ms: {e}")

def run_performance_tests():
    """Run all performance tests."""
    print("Starting Backend Performance Tests")
    print("=" * 50)
    
    # Test health
    test_health()
    print()
    
    # Test login
    test_login()
    print()
    
    # Test simple endpoint
    test_simple()
    print()
    
    print("Performance tests completed")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        BASE_URL = sys.argv[1]
    
    print(f"Testing backend at: {BASE_URL}")
    run_performance_tests()