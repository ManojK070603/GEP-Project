import requests
import json

BASE_URL = "http://localhost:5001/api"

def reinvite_user(user_id):
    """Calls the /api/reinvite-user endpoint to generate a new invite."""
    url = f"{BASE_URL}/reinvite-user"
    headers = {"Content-Type": "application/json"}
    data = {"user_id": user_id}
    try:
        response = requests.post(url, headers=headers, data=json.dumps(data))
        response.raise_for_status() # Raise an exception for HTTP errors
        print(f"Reinvite User Status Code: {response.status_code}")
        print(f"Reinvite User Response: {response.json()}")
        response_data = response.json()
        return response_data.get("token"), response_data.get("email")
    except requests.exceptions.RequestException as e:
        print(f"Error calling reinvite-user: {e}")
        if e.response:
            print(f"Response content: {e.response.text}")
        return None, None

def validate_invite(token, email):
    """Calls the /api/validate-invite endpoint to validate the invite token."""
    url = f"{BASE_URL}/validate-invite"
    params = {"token": token, "email": email}
    try:
        response = requests.get(url, params=params)
        response.raise_for_status() # Raise an exception for HTTP errors
        print(f"Validate Invite Status Code: {response.status_code}")
        print(f"Validate Invite Response: {response.json()}")
        return response.json()
    except requests.exceptions.RequestException as e:
        print(f"Error calling validate-invite: {e}")
        if e.response:
            print(f"Response content: {e.response.text}")
        return None

def get_user_id_from_db(email):
    """
    Placeholder: In a real scenario, you'd query your database directly
    to get a user ID for testing. For now, we'll assume a known user ID.
    """
    # For demonstration, let's assume a user with ID 'a1b2c3d4-e5f6-7890-1234-567890abcdef' exists
    # and their email is 'test@example.com'.
    # You would replace this with actual database query logic.
    if email == "test@example.com":
        return "a1b2c3d4-e5f6-7890-1234-567890abcdef" # Replace with a valid user ID from your DB
    return None

if __name__ == "__main__":
    # --- Test Scenario 1: Reinvite and Validate ---
    print("\n--- Test Scenario 1: Reinvite and Validate ---")
    test_email = "test@example.com" # Use an email that exists in your DB
    test_user_id = "a1b2c3d4-e5f6-7890-1234-567890abcdef" # Replace with a valid user ID from your DB

    # Step 1: Reinvite the user
    token, email = reinvite_user(test_user_id)
    
    if token and email:
        print("Reinvite successful. Now attempting to validate the invite.")
        validate_response = validate_invite(token, email)
        if validate_response and validate_response.get("status") == "VALID":
            print("Validation successful for the newly generated token!")
        else:
            print("Validation failed for the newly generated token or returned non-VALID status.")
    else:
        print("Reinvite failed. Cannot proceed with validation test.")
