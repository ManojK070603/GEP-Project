# RBAC Flask Backend

A production-ready Role-Based Access Control (RBAC) backend built with Flask, featuring comprehensive security, authentication, authorization, and audit logging.

## Features

### 🔐 Authentication & Security
- JWT-based authentication with access and refresh tokens
- Secure password hashing using bcrypt
- Brute-force login protection with account locking
- Token blacklisting for secure logout
- Rate limiting per IP and per user
- IP whitelisting/blacklisting support
- Comprehensive audit logging

### 🛡️ Authorization & RBAC
- Hierarchical role-based access control
- Fine-grained permissions with resource:action format
- Permission caching for performance
- Super admin bypass functionality
- Deny-by-default security strategy
- Dynamic permission evaluation

### 🏗️ Architecture & Quality
- Clean, scalable project structure
- Service-layer architecture
- Comprehensive middleware stack
- Input validation with Marshmallow schemas
- Structured logging with request tracing
- Health checks and metrics endpoints
- Database migrations with Alembic

### 📊 Monitoring & Observability
- Structured JSON logging
- Request/response logging with sanitization
- Security event logging
- System metrics endpoint
- Health checks for Kubernetes deployments
- Audit trail for all security-related actions

## Quick Start

### Prerequisites
- Python 3.8+
- PostgreSQL 12+
- Redis 6+

### Installation

1. **Clone and setup environment:**
```bash
git clone <repository-url>
cd rbac-flask-backend
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -r requirements.txt
```

2. **Configure environment:**
```bash
cp .env.example .env
# Edit .env with your database and Redis configurations
```

3. **Setup database:**
```bash
# Create PostgreSQL database
createdb rbac_db

# Initialize and seed database
python manage.py init-db
python manage.py seed-db
```

4. **Run the application:**
```bash
python manage.py run
```

The API will be available at `http://localhost:5000`

### Default Credentials
- **Admin User:** `admin` / `Admin123!`
- **Test User:** `testuser` / `Test123!`

## Environment Configuration

### Required Environment Variables

```bash
# Database
DATABASE_URL=postgresql://username:password@localhost:5432/rbac_db

# Flask
SECRET_KEY=your-super-secret-key-change-in-production
JWT_SECRET_KEY=your-jwt-secret-key-change-in-production

# Redis
REDIS_URL=redis://localhost:6379/0

# Security
BCRYPT_LOG_ROUNDS=12
MAX_LOGIN_ATTEMPTS=5
LOGIN_ATTEMPT_TIMEOUT=900

# Rate Limiting
RATE_LIMIT_PER_MINUTE=60
RATE_LIMIT_PER_HOUR=1000

# CORS
CORS_ORIGINS=http://localhost:3000,http://localhost:8080

# IP Whitelist (optional)
IP_WHITELIST=127.0.0.1,::1
```

## API Documentation

### Authentication Endpoints

#### Login
```http
POST /auth/login
Content-Type: application/json

{
  "login": "admin",
  "password": "Admin123!",
  "remember_me": false
}
```

#### Register
```http
POST /auth/register
Content-Type: application/json

{
  "username": "newuser",
  "email": "user@example.com",
  "password": "SecurePass123!",
  "confirm_password": "SecurePass123!",
  "first_name": "John",
  "last_name": "Doe"
}
```

#### Refresh Token
```http
POST /auth/refresh
Authorization: Bearer <refresh_token>
```

#### Logout
```http
POST /auth/logout
Authorization: Bearer <access_token>
```

### User Management

#### List Users
```http
GET /users?page=1&per_page=20&search=john&is_active=true
Authorization: Bearer <access_token>
```

#### Create User
```http
POST /users
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "username": "newuser",
  "email": "user@example.com",
  "password": "SecurePass123!",
  "first_name": "John",
  "last_name": "Doe",
  "is_active": true,
  "is_superuser": false
}
```

#### Get User
```http
GET /users/{user_id}
Authorization: Bearer <access_token>
```

#### Update User
```http
PUT /users/{user_id}
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "first_name": "Jane",
  "last_name": "Smith",
  "is_active": true
}
```

#### Delete User
```http
DELETE /users/{user_id}
Authorization: Bearer <access_token>
```

### Role Management

#### List Roles
```http
GET /roles?include_hierarchy=true
Authorization: Bearer <access_token>
```

#### Create Role
```http
POST /roles
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "name": "manager",
  "display_name": "Manager",
  "description": "Management role",
  "is_active": true,
  "parent_id": null
}
```

#### Assign Users to Role
```http
POST /roles/{role_id}/assign-users
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "user_ids": ["user-uuid-1", "user-uuid-2"]
}
```

### Permission Management

#### List Permissions
```http
GET /permissions?resource=user&action=create
Authorization: Bearer <access_token>
```

#### Create Permission
```http
POST /permissions
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "name": "user:create",
  "resource": "user",
  "action": "create",
  "description": "Create new users",
  "is_active": true
}
```

#### Assign Roles to Permission
```http
POST /permissions/{permission_id}/assign-roles
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "role_ids": ["role-uuid-1", "role-uuid-2"]
}
```

### System Endpoints

#### Health Check
```http
GET /health
```

#### Metrics (requires system:read permission)
```http
GET /metrics
Authorization: Bearer <access_token>
```

## RBAC Model

### Entities

- **User**: System users with authentication credentials
- **Role**: Named collections of permissions that can be assigned to users
- **Permission**: Specific actions on resources (format: `resource:action`)
- **UserRole**: Many-to-many relationship between users and roles
- **RolePermission**: Many-to-many relationship between roles and permissions

### Default Roles

1. **super_admin**: Full system access (bypasses all permission checks)
2. **admin**: Administrative access to manage users, roles, and permissions
3. **user**: Standard user access with basic permissions
4. **readonly**: Read-only access to system resources

### Permission Format

Permissions follow the `resource:action` format:
- `user:create` - Create new users
- `user:read` - Read user information
- `user:update` - Update user information
- `user:delete` - Delete users
- `role:assign` - Assign roles to users
- `system:admin` - Full system administration

### Hierarchical Roles

Roles can have parent-child relationships where child roles inherit permissions from parent roles. This enables flexible permission management and reduces duplication.

## Security Features

### Authentication Security
- Password strength requirements (uppercase, lowercase, digit, special character)
- Bcrypt hashing with configurable rounds
- Account locking after failed login attempts
- JWT token expiration and refresh mechanism
- Token blacklisting for secure logout

### Authorization Security
- Deny-by-default strategy
- Permission-based access control
- Role-based access control
- Super admin bypass for emergency access
- Resource-level permission checking

### Network Security
- IP whitelisting/blacklisting
- Rate limiting per IP and per user
- CORS configuration
- Request ID tracking

### Audit & Monitoring
- Comprehensive audit logging
- Security event logging
- Failed login attempt tracking
- Permission denial logging
- Structured JSON logging

## Management Commands

### Database Management
```bash
# Initialize database
python manage.py init-db

# Seed with default data
python manage.py seed-db

# Reset database (drop, create, seed)
python manage.py reset-db
```

### User Management
```bash
# Create admin user
python manage.py create-admin

# List all users
python manage.py list-users

# List all roles
python manage.py list-roles

# List all permissions
python manage.py list-permissions
```

### Development Server
```bash
# Run development server
python manage.py run --host 0.0.0.0 --port 5000 --debug
```

## Database Migrations

This project uses Alembic for database migrations:

```bash
# Generate migration
flask db migrate -m "Description of changes"

# Apply migrations
flask db upgrade

# Downgrade migration
flask db downgrade
```

## Testing

### Manual Testing with curl

#### Login and get token:
```bash
curl -X POST http://localhost:5000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"login": "admin", "password": "Admin123!"}'
```

#### Use token for authenticated requests:
```bash
curl -X GET http://localhost:5000/users \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

## Production Deployment

### Environment Setup
1. Set `FLASK_ENV=production`
2. Use strong, unique secrets for `SECRET_KEY` and `JWT_SECRET_KEY`
3. Configure proper database connection with connection pooling
4. Set up Redis for caching and rate limiting
5. Configure proper logging levels and log rotation

### Security Checklist
- [ ] Change default admin password
- [ ] Configure IP whitelisting if needed
- [ ] Set up proper CORS origins
- [ ] Configure rate limiting based on your needs
- [ ] Set up SSL/TLS termination
- [ ] Configure proper logging and monitoring
- [ ] Set up database backups
- [ ] Configure Redis persistence if needed

### Docker Deployment

```dockerfile
FROM python:3.11-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

EXPOSE 5000
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "manage:create_cli_app()"]
```

### Kubernetes Health Checks

The application provides health check endpoints for Kubernetes:

- `/health` - General health check
- `/ready` - Readiness probe
- `/live` - Liveness probe

## Monitoring & Observability

### Structured Logging
All logs are output in structured JSON format with:
- Request ID for tracing
- User information
- Security events
- Performance metrics

### Metrics Endpoint
The `/metrics` endpoint provides:
- System metrics (CPU, memory, disk)
- Database metrics (connections, table sizes)
- Redis metrics (memory usage, hit rates)
- Application metrics (user counts, audit logs)

### Audit Trail
All security-related actions are logged:
- Login attempts (success/failure)
- Permission denials
- Role assignments
- User modifications
- System access

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue in the repository
- Check the documentation
- Review the audit logs for security issues

## Changelog

### v1.0.0
- Initial release with complete RBAC implementation
- JWT authentication with refresh tokens
- Comprehensive security features
- Audit logging and monitoring
- Production-ready architecture