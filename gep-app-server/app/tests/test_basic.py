"""
Basic tests for RBAC Flask Backend
Run with: python -m pytest app/tests/test_basic.py -v
"""

import pytest
import json
from app import create_app
from app.extensions import db
from app.models import User, Role, Permission


@pytest.fixture
def app():
    """Create application for testing."""
    app = create_app('testing')
    
    with app.app_context():
        db.create_all()
        yield app
        db.drop_all()


@pytest.fixture
def client(app):
    """Create test client."""
    return app.test_client()


@pytest.fixture
def auth_headers(client):
    """Get authentication headers for testing."""
    # Create test user
    with client.application.app_context():
        user = User(
            username='testuser',
            email='test@example.com',
            password='Test123!',
            first_name='Test',
            last_name='User',
            is_active=True,
            is_superuser=True
        )
        db.session.add(user)
        db.session.commit()
    
    # Login to get token
    response = client.post('/auth/login', 
                          json={'login': 'testuser', 'password': 'Test123!'})
    
    assert response.status_code == 200
    data = json.loads(response.data)
    token = data['data']['tokens']['access_token']
    
    return {'Authorization': f'Bearer {token}'}


class TestHealthEndpoints:
    """Test health check endpoints."""
    
    def test_health_check(self, client):
        """Test basic health check."""
        response = client.get('/health')
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert 'data' in data
        assert data['data']['status'] in ['healthy', 'unhealthy']


class TestAuthEndpoints:
    """Test authentication endpoints."""
    
    def test_register_user(self, client):
        """Test user registration."""
        user_data = {
            'username': 'newuser',
            'email': 'new@example.com',
            'password': 'NewPass123!',
            'confirm_password': 'NewPass123!',
            'first_name': 'New',
            'last_name': 'User'
        }
        
        response = client.post('/auth/register', json=user_data)
        assert response.status_code == 201
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert 'tokens' in data['data']
        assert 'user' in data['data']
    
    def test_login_user(self, client):
        """Test user login."""
        # First register a user
        user_data = {
            'username': 'logintest',
            'email': 'login@example.com',
            'password': 'LoginPass123!',
            'confirm_password': 'LoginPass123!',
            'first_name': 'Login',
            'last_name': 'Test'
        }
        client.post('/auth/register', json=user_data)
        
        # Then login
        login_data = {
            'login': 'logintest',
            'password': 'LoginPass123!'
        }
        
        response = client.post('/auth/login', json=login_data)
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert 'tokens' in data['data']
    
    def test_invalid_login(self, client):
        """Test login with invalid credentials."""
        login_data = {
            'login': 'nonexistent',
            'password': 'wrongpassword'
        }
        
        response = client.post('/auth/login', json=login_data)
        assert response.status_code == 401
        
        data = json.loads(response.data)
        assert data['success'] is False


class TestUserEndpoints:
    """Test user management endpoints."""
    
    def test_list_users_unauthorized(self, client):
        """Test listing users without authentication."""
        response = client.get('/users')
        assert response.status_code == 401
    
    def test_list_users_authorized(self, client, auth_headers):
        """Test listing users with authentication."""
        response = client.get('/users', headers=auth_headers)
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert 'data' in data
    
    def test_create_user(self, client, auth_headers):
        """Test creating a new user."""
        user_data = {
            'username': 'createduser',
            'email': 'created@example.com',
            'password': 'CreatedPass123!',
            'first_name': 'Created',
            'last_name': 'User',
            'is_active': True
        }
        
        response = client.post('/users', json=user_data, headers=auth_headers)
        assert response.status_code == 201
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert data['data']['username'] == 'createduser'


class TestRoleEndpoints:
    """Test role management endpoints."""
    
    def test_list_roles(self, client, auth_headers):
        """Test listing roles."""
        response = client.get('/roles', headers=auth_headers)
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['success'] is True
    
    def test_create_role(self, client, auth_headers):
        """Test creating a new role."""
        role_data = {
            'name': 'testrole',
            'display_name': 'Test Role',
            'description': 'A test role',
            'is_active': True
        }
        
        response = client.post('/roles', json=role_data, headers=auth_headers)
        assert response.status_code == 201
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert data['data']['name'] == 'testrole'


class TestPermissionEndpoints:
    """Test permission management endpoints."""
    
    def test_list_permissions(self, client, auth_headers):
        """Test listing permissions."""
        response = client.get('/permissions', headers=auth_headers)
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['success'] is True
    
    def test_create_permission(self, client, auth_headers):
        """Test creating a new permission."""
        permission_data = {
            'name': 'test:action',
            'resource': 'test',
            'action': 'action',
            'description': 'A test permission',
            'is_active': True
        }
        
        response = client.post('/permissions', json=permission_data, headers=auth_headers)
        assert response.status_code == 201
        
        data = json.loads(response.data)
        assert data['success'] is True
        assert data['data']['name'] == 'test:action'


class TestValidation:
    """Test input validation."""
    
    def test_invalid_email_registration(self, client):
        """Test registration with invalid email."""
        user_data = {
            'username': 'testuser',
            'email': 'invalid-email',
            'password': 'TestPass123!',
            'confirm_password': 'TestPass123!',
            'first_name': 'Test',
            'last_name': 'User'
        }
        
        response = client.post('/auth/register', json=user_data)
        assert response.status_code == 422
        
        data = json.loads(response.data)
        assert data['success'] is False
        assert 'errors' in data
    
    def test_weak_password_registration(self, client):
        """Test registration with weak password."""
        user_data = {
            'username': 'testuser',
            'email': 'test@example.com',
            'password': 'weak',
            'confirm_password': 'weak',
            'first_name': 'Test',
            'last_name': 'User'
        }
        
        response = client.post('/auth/register', json=user_data)
        assert response.status_code == 422
        
        data = json.loads(response.data)
        assert data['success'] is False
        assert 'errors' in data


if __name__ == '__main__':
    pytest.main([__file__, '-v'])