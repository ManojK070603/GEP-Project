#!/usr/bin/env python3
"""
Test script for PHASE 3: Move lead across pipeline
"""

import requests
import json

# Configuration
BASE_URL = "http://localhost:5000"
LOGIN_URL = f"{BASE_URL}/auth/login"
LEADS_URL = f"{BASE_URL}/api/leads"
PIPELINE_URL = f"{BASE_URL}/api/pipeline/stages"

# Test credentials
TEST_EMAIL = "superadmin@globalmindsindia.in"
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


def test_get_pipeline_stages(token):
    """Test getting all pipeline stages."""
    headers = {"Authorization": f"Bearer {token}"}
    
    response = requests.get(PIPELINE_URL, headers=headers)
    print(f"Get Pipeline Stages - Status: {response.status_code}")
    
    if response.status_code == 200:
        stages = response.json()["data"]
        print(f"Found {len(stages)} pipeline stages:")
        for stage in stages:
            print(f"  - {stage['name']} (Order: {stage['order_no']}, ID: {stage['id']})")
        return stages
    else:
        print(f"Response: {response.text}")
        return []


def test_get_leads_with_stages(token):
    """Test getting leads with updated stage information."""
    headers = {"Authorization": f"Bearer {token}"}
    
    response = requests.get(LEADS_URL, headers=headers)
    print(f"Get Leads - Status: {response.status_code}")
    
    if response.status_code == 200:
        leads = response.json()["data"]
        print(f"Found {len(leads)} leads:")
        for lead in leads:
            stage = lead.get('pipeline_stage', {})
            print(f"  - {lead['name']} ({lead['lead_type']}) - Stage: {stage.get('name', 'N/A')}")
        return leads
    else:
        print(f"Response: {response.text}")
        return []


def test_move_lead_stage(token, lead_id, new_stage_id):
    """Test moving a lead to a different pipeline stage."""
    headers = {"Authorization": f"Bearer {token}"}
    
    update_data = {
        "pipeline_stage_id": new_stage_id
    }
    
    response = requests.patch(f"{LEADS_URL}/{lead_id}/stage", json=update_data, headers=headers)
    print(f"Move Lead Stage - Status: {response.status_code}")
    print(f"Response: {response.text}")
    
    return response.status_code == 200


def main():
    """Run all tests."""
    print("=== PHASE 3: Pipeline Movement Tests ===\n")
    
    # Get authentication token
    print("1. Getting authentication token...")
    token = get_auth_token()
    if not token:
        print("Failed to get auth token. Exiting.")
        return
    print("[OK] Authentication successful\n")
    
    # Test getting pipeline stages
    print("2. Testing get pipeline stages...")
    stages = test_get_pipeline_stages(token)
    if stages:
        print("[OK] Pipeline stages retrieved successfully\n")
    else:
        print("[FAIL] Failed to get pipeline stages\n")
        return
    
    # Test getting leads with stage info
    print("3. Testing get leads with stage information...")
    leads = test_get_leads_with_stages(token)
    if leads:
        print("[OK] Leads with stage info retrieved successfully\n")
    else:
        print("[FAIL] Failed to get leads\n")
        return
    
    # Test moving a lead to different stage
    if leads and stages and len(stages) > 1:
        print("4. Testing lead stage movement...")
        lead_id = leads[0]['id']
        current_stage = leads[0].get('pipeline_stage', {})
        
        # Find a different stage to move to
        new_stage = None
        for stage in stages:
            if stage['id'] != current_stage.get('id'):
                new_stage = stage
                break
        
        if new_stage:
            print(f"Moving lead '{leads[0]['name']}' from '{current_stage.get('name', 'Unknown')}' to '{new_stage['name']}'...")
            
            if test_move_lead_stage(token, lead_id, new_stage['id']):
                print("[OK] Lead moved successfully\n")
                
                # Verify the move
                print("5. Verifying the move...")
                updated_leads = test_get_leads_with_stages(token)
                if updated_leads:
                    updated_lead = next((l for l in updated_leads if l['id'] == lead_id), None)
                    if updated_lead and updated_lead['pipeline_stage']['id'] == new_stage['id']:
                        print("[OK] Lead stage update verified successfully")
                    else:
                        print("[FAIL] Lead stage update verification failed")
                else:
                    print("[FAIL] Could not verify lead stage update")
            else:
                print("[FAIL] Lead move failed")
        else:
            print("[SKIP] No different stage available for testing")
    else:
        print("[SKIP] No leads or stages available for movement testing")
    
    print("\n=== Tests completed ===")


if __name__ == "__main__":
    main()