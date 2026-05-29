"""
Test file for User Management endpoints
"""
import pytest
import json
from datetime import datetime, timedelta
from app import create_app
from app.extensions import db
from app.models.user import User
from app.models.role import Role
from app.models.user_role import UserRole
from app.models.invite import invite_table, TokenStatus
from flask_jwt_extended import create_access_token


@pytest.fixture
def app():
    """Create application for testing"""
    import os
    # Set test environment variables
    os.environ['TESTING'] = 'True'
    os.environ['SQLALCHEMY_DATABASE_URI'] = 'postgresql+psycopg2://postgres:admin@localhost:5432/gep_partner_test_db'
    os.environ['JWT_SECRET_KEY'] = 'test-secret-key'
    
    app = create_app()
    app.config['TESTING'] = True
    app.config['SQLALCHEMY_DATABASE_URI'] = 'postgresql+psycopg2://postgres:admin@localhost:5432/gep_partner_test_db'
    app.config['RATELIMIT_ENABLED'] = False  # Disable rate limiting in tests
    
    with app.app_context():
        db.create_all()
        # Seed roles
        gep_admin_role = Role(name="gep_admin", description="GEP Admin")
        gep_user_role = Role(name="gep_user", description="GEP User")
        db.session.add_all([gep_admin_role, gep_user_role])
        db.session.commit()
        yield app
        db.session.remove()
        db.drop_all()


@pytest.fixture
def client(app):
    """Create test client"""
    return app.test_client()


@pytest.fixture
def admin_user(app):
    """Create admin user for testing"""
    with app.app_context():
        user = User(
            first_name="Admin",
            last_name="User",
            email="admin@test.com",
            username="admin@test.com",
            gep_id="GEPADMIN0001",
            is_active=True,
            is_verified=True
        )
        user.set_password("admin123")
        db.session.add(user)
        db.session.flush()
        
        # Assign admin role
        admin_role = Role.query.filter_by(name="gep_admin").first()
        user_role = UserRole(user_id=user.id, role_id=admin_role.id)
        db.session.add(user_role)
        db.session.commit()
        
        return user


@pytest.fixture
def auth_headers(app, admin_user):
    """Create JWT token for authentication"""
    with app.app_context():
        access_token = create_access_token(
            identity=str(admin_user.id),
            additional_claims={
                'name': f"{admin_user.first_name} {admin_user.last_name}",
                'roles': ['gep_admin']
            }
        )
        return {
            'Authorization': f'Bearer {access_token}',
            'Content-Type': 'application/json'
        }


class TestCreateUser:
    """Test cases for /api/create-user endpoint"""
    
    def test_create_gep_user_success(self, client, auth_headers):
        """Test successful creation of GEP user"""
        payload = {
            "first_name": "John",
            "last_name": "Doe",
            "email": "john.doe@test.com",
            "phone": "+919876543210",
            "city_code": "BLR",
            "role": "gep_user"
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers=auth_headers
        )
        
        assert response.status_code == 201
        data = json.loads(response.data)
        assert data['success'] == True
        assert data['message'] == "User created successfully"
    
    def test_create_user_with_city_code_object(self, client, auth_headers):
        """Test creation with city_code as object (from frontend)"""
        payload = {
            "first_name": "Jane",
            "last_name": "Smith",
            "email": "jane.smith@test.com",
            "phone": "+919876543211",
            "city_code": {"label": "BLR - Bengaluru", "value": "BLR"},
            "role": "gep_user"
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers=auth_headers
        )
        
        assert response.status_code == 201
        data = json.loads(response.data)
        assert data['success'] == True
    
    def test_create_user_missing_fields(self, client, auth_headers):
        """Test creation with missing required fields"""
        payload = {
            "first_name": "John",
            "email": "john@test.com"
            # Missing: last_name, phone, city_code, role
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers=auth_headers
        )
        
        assert response.status_code == 400
        data = json.loads(response.data)
        assert data['success'] == False
    
    def test_create_user_invalid_city_code(self, client, auth_headers):
        """Test creation with invalid city code (not 3 characters)"""
        payload = {
            "first_name": "John",
            "last_name": "Doe",
            "email": "john.doe2@test.com",
            "phone": "+919876543212",
            "city_code": "BANGALORE",  # Invalid - should be 3 chars
            "role": "gep_user"
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers=auth_headers
        )
        
        assert response.status_code == 500
        data = json.loads(response.data)
        assert data['success'] == False
    
    def test_create_user_without_auth(self, client):
        """Test creation without authentication"""
        payload = {
            "first_name": "John",
            "last_name": "Doe",
            "email": "john.doe3@test.com",
            "phone": "+919876543213",
            "city_code": "BLR",
            "role": "gep_user"
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 401
    
    def test_create_gmi_admin(self, client, auth_headers):
        """Test successful creation of GMI admin"""
        payload = {
            "first_name": "Admin",
            "last_name": "Test",
            "email": "admin.test@test.com",
            "phone": "+919876543214",
            "city_code": "DEL",
            "role": "gep_admin"
        }
        
        response = client.post(
            '/api/create-user',
            data=json.dumps(payload),
            headers=auth_headers
        )
        
        assert response.status_code == 201
        data = json.loads(response.data)
        assert data['success'] == True


class TestSetPassword:
    """Test cases for /api/set-password endpoint"""
    
    def test_set_password_success(self, app, client):
        """Test successful password setting with valid token"""
        with app.app_context():
            # Create user
            user = User(
                first_name="Test",
                last_name="User",
                email="test@example.com",
                username="test@example.com",
                gep_id="GEPBLR0001"
            )
            db.session.add(user)
            db.session.flush()
            
            # Create invite
            role = Role.query.filter_by(name="gep_user").first()
            invite = invite_table(
                email=user.email,
                role_id=role.id,
                invited_by=user.id,
                token_hash="test_token_123",
                token_status=TokenStatus.PENDING,
                expires_at=datetime.utcnow() + timedelta(days=7)
            )
            db.session.add(invite)
            db.session.commit()
        
        payload = {"new_password": "NewPassword123!"}
        
        response = client.post(
            '/api/set-password?token=test_token_123',
            data=json.dumps(payload),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['success'] == True
    
    def test_set_password_invalid_token(self, client):
        """Test password setting with invalid token"""
        payload = {"new_password": "NewPassword123!"}
        
        response = client.post(
            '/api/set-password?token=invalid_token',
            data=json.dumps(payload),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 400
        data = json.loads(response.data)
        assert data['success'] == False
    
    def test_set_password_expired_token(self, app, client):
        """Test password setting with expired token"""
        with app.app_context():
            user = User(
                first_name="Test",
                last_name="User",
                email="expired@example.com",
                username="expired@example.com",
                gep_id="GEPBLR0002"
            )
            db.session.add(user)
            db.session.flush()
            
            role = Role.query.filter_by(name="gep_user").first()
            invite = invite_table(
                email=user.email,
                role_id=role.id,
                invited_by=user.id,
                token_hash="expired_token",
                token_status=TokenStatus.PENDING,
                expires_at=datetime.utcnow() - timedelta(days=1)  # Expired
            )
            db.session.add(invite)
            db.session.commit()
        
        payload = {"new_password": "NewPassword123!"}
        
        response = client.post(
            '/api/set-password?token=expired_token',
            data=json.dumps(payload),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 400
        data = json.loads(response.data)
        assert data['success'] == False
    
    def test_set_password_missing_token(self, client):
        """Test password setting without token"""
        payload = {"new_password": "NewPassword123!"}
        
        response = client.post(
            '/api/set-password',
            data=json.dumps(payload),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 400
    
    def test_set_password_missing_password(self, client):
        """Test password setting without password"""
        response = client.post(
            '/api/set-password?token=test_token',
            data=json.dumps({}),
            headers={'Content-Type': 'application/json'}
        )
        
        assert response.status_code == 400


if __name__ == '__main__':
    pytest.main([__file__, '-v'])
