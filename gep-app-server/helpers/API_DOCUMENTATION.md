# GEP App Server API Documentation

## Overview

This document provides comprehensive API documentation for the GEP App Server, a Flask-based application with Role-Based Access Control (RBAC), lead management, and user management capabilities.

### Base URL
```
http://localhost:5000
```

### Response Format
All API responses follow a consistent structure:

```json
{
  "success": true|false,
  "message": "Response message",
  "data": {...},
  "timestamp": "2024-01-01T00:00:00.000000",
  "request_id": "uuid-string"
}
```

### Authentication
Most endpoints require JWT authentication. Include the access token in the Authorization header:
```
Authorization: Bearer <access_token>
```

---

## Authentication APIs

### POST /auth/login
**Description**: User login endpoint  
**Authentication**: None  
**Rate Limit**: 5 per minute  

**Request Body**:
```json
{
  "login": "admin",
  "password": "Admin123!",
  "remember_me": false
}
```

**Response**:
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "access_token": "jwt_token",
    "refresh_token": "jwt_refresh_token",
    "expires_in": 3600,
    "user": {
      "id": "uuid",
      "username": "admin",
      "email": "admin@example.com",
      "first_name": "Admin",
      "last_name": "User"
    }
  }
}
```

### POST /auth/register
**Description**: User registration endpoint  
**Authentication**: None  
**Rate Limit**: 3 per 5 minutes  

**Request Body**:
```json
{
  "username": "newuser",
  "email": "user@example.com",
  "password": "SecurePass123!",
  "confirm_password": "SecurePass123!",
  "first_name": "John",
  "last_name": "Doe"
}
```

**Response**: Same as login response

### POST /auth/logout
**Description**: User logout endpoint  
**Authentication**: Optional JWT  

**Response**:
```json
{
  "success": true,
  "message": "Logout successful"
}
```

### POST /auth/refresh
**Description**: Refresh access token using refresh token  
**Authentication**: Refresh token in cookies  

**Response**:
```json
{
  "success": true,
  "message": "Token refreshed successfully",
  "data": {
    "access_token": "new_jwt_token",
    "refresh_token": "new_refresh_token",
    "expires_in": 3600
  }
}
```

### GET /auth/profile
**Description**: Get current user profile  
**Authentication**: JWT required  

**Response**:
```json
{
  "success": true,
  "message": "Profile retrieved successfully",
  "data": {
    "id": "uuid",
    "username": "admin",
    "email": "admin@example.com",
    "first_name": "Admin",
    "last_name": "User",
    "is_active": true,
    "is_superuser": false
  }
}
```

### PUT /auth/profile
**Description**: Update current user profile  
**Authentication**: JWT required  

**Request Body**:
```json
{
  "first_name": "Jane",
  "last_name": "Smith",
  "email": "jane@example.com"
}
```

### POST /auth/change-password
**Description**: Change user password  
**Authentication**: JWT required  

**Request Body**:
```json
{
  "current_password": "OldPass123!",
  "new_password": "NewPass123!",
  "confirm_password": "NewPass123!"
}
```

### POST /auth/verify-token
**Description**: Verify JWT token validity  
**Authentication**: JWT required  

**Response**:
```json
{
  "success": true,
  "message": "Token is valid",
  "data": {
    "valid": true,
    "user": {...},
    "token_info": {
      "jti": "token_id",
      "exp": 1234567890,
      "iat": 1234567890,
      "type": "access"
    }
  }
}
```

### POST /auth/forgot-password
**Description**: Request password reset (placeholder)  
**Authentication**: None  
**Rate Limit**: 3 per hour  

**Request Body**:
```json
{
  "email": "user@example.com"
}
```

### POST /auth/reset-password
**Description**: Reset password with token (placeholder)  
**Authentication**: None  

**Request Body**:
```json
{
  "token": "reset_token",
  "new_password": "NewPass123!",
  "confirm_password": "NewPass123!"
}
```

---

## Lead Management APIs

### GET /api/resolve-gep
**Description**: Validate QR token and bind GEP to session  
**Authentication**: None  

**Query Parameters**:
- `t` (required): QR token string

**Response**:
```json
{
  "success": true,
  "message": "Token valid",
  "data": {
    "message": "Session established"
  }
}
```

### POST /api/submit-gep-lead
**Description**: Submit GEP lead (requires valid session)  
**Authentication**: Session-based (gep_id in session)  

**Request Body**:
```json
{
  "name": "John Doe",
  "mobile": "1234567890",
  "email": "john@example.com",
  "gep_details": {}
}
```

**Response**:
```json
{
  "success": true,
  "message": "Lead created successfully",
  "data": {
    "lead_id": "uuid",
    "name": "John Doe",
    "lead_type": "GEP"
  }
}
```

### POST /api/submit-student-lead
**Description**: Submit Student lead (requires valid session)  
**Authentication**: Session-based (gep_id in session)  

**Request Body**:
```json
{
  "name": "Jane Student",
  "mobile": "1234567890",
  "email": "jane@example.com",
  "student_details": {}
}
```

**Response**:
```json
{
  "success": true,
  "message": "Lead created successfully",
  "data": {
    "lead_id": "uuid",
    "name": "Jane Student",
    "lead_type": "STUDENT"
  }
}
```

### GET /api/gep-context
**Description**: Get GEP context for UI success screen  
**Authentication**: Session-based (gep_id in session)  

**Response**:
```json
{
  "success": true,
  "message": "Context retrieved",
  "data": {
    "gep_name": "GEP Name",
    "gep_email": "gep@example.com"
  }
}
```

### GET /api/leads/{lead_id}
**Description**: Get lead details by ID  
**Authentication**: None (admin endpoint)  

**Response**:
```json
{
  "success": true,
  "message": "Lead retrieved",
  "data": {
    "id": "uuid",
    "name": "John Doe",
    "email": "john@example.com",
    "mobile": "1234567890",
    "lead_type": "GEP",
    "gep_id": "gep_uuid",
    "created_at": "2024-01-01T00:00:00"
  }
}
```

### GET /api/leads/gep/{gep_id}
**Description**: Get all leads by GEP ID  
**Authentication**: None (admin endpoint)  

**Response**:
```json
{
  "success": true,
  "message": "Found 2 leads",
  "data": [
    {
      "id": "uuid",
      "name": "John Doe",
      "mobile": "1234567890",
      "email": "john@example.com",
      "lead_type": "GEP",
      "created_at": "2024-01-01T00:00:00"
    }
  ]
}
```

### POST /api/leads
**Description**: Create a new lead (JWT authenticated)  
**Authentication**: JWT required  

**Request Body**:
```json
{
  "lead_type": "GEP",
  "name": "John Doe",
  "mobile": "1234567890",
  "email": "john@example.com",
  "current_occupation": "Engineer",
  "city": "Mumbai",
  "highest_qualification": "Bachelor's",
  "daily_time_dedication": "2-3 hours"
}
```

### GET /api/leads
**Description**: Get all leads with stage information  
**Authentication**: JWT required  

**Response**:
```json
{
  "success": true,
  "message": "Found 10 leads",
  "data": [
    {
      "id": "uuid",
      "name": "John Doe",
      "email": "john@example.com",
      "mobile": "1234567890",
      "stage_name": "New Lead",
      "lead_type": "GEP"
    }
  ]
}
```

### PATCH /api/leads/{lead_id}/stage
**Description**: Move lead to different pipeline stage  
**Authentication**: JWT required  

**Request Body**:
```json
{
  "pipeline_stage_id": "stage_uuid"
}
```

### GET /api/pipeline/stages
**Description**: Get all pipeline stages  
**Authentication**: JWT required  

**Response**:
```json
{
  "success": true,
  "message": "Found 5 pipeline stages",
  "data": [
    {
      "id": "uuid",
      "name": "New Lead",
      "description": "Initial stage",
      "order": 1
    }
  ]
}
```

---

## User Management APIs

### GET /api/users/me
**Description**: Get current user's full profile  
**Authentication**: JWT required  

**Response**:
```json
{
  "success": true,
  "message": "User profile retrieved successfully",
  "data": {
    "id": "uuid",
    "username": "admin",
    "email": "admin@example.com",
    "first_name": "Admin",
    "last_name": "User",
    "is_active": true,
    "is_superuser": false,
    "gep_id": "GEP001",
    "gmi_id": "GMI001"
  }
}
```

### POST /api/create-user
**Description**: Create a new user with GEP/GMI ID generation  
**Authentication**: None  

**Request Body**:
```json
{
  "first_name": "John",
  "last_name": "Doe",
  "city_code": "MUM",
  "phone": "1234567890",
  "email": "john@example.com",
  "role": "gep_user",
  "assigned_by_email": "admin@example.com"
}
```

### POST /api/set-password
**Description**: Set or reset user password  
**Authentication**: None  

**Request Body**:
```json
{
  "gep_id": "GEP001",
  "new_password": "NewPass123!"
}
```

---

## RBAC User APIs

### GET /users
**Description**: List users with pagination and filtering  
**Authentication**: JWT required  
**Permission**: `user:list`  

**Query Parameters**:
- `page` (int): Page number (default: 1)
- `per_page` (int): Items per page (default: 20, max: 100)
- `search` (string): Search in username, email, first_name, last_name
- `is_active` (boolean): Filter by active status
- `is_superuser` (boolean): Filter by superuser status

**Response**:
```json
{
  "success": true,
  "message": "Users retrieved successfully",
  "data": [...],
  "meta": {
    "pagination": {
      "page": 1,
      "per_page": 20,
      "total": 100,
      "total_pages": 5,
      "has_next": true,
      "has_prev": false
    }
  }
}
```

### POST /users
**Description**: Create a new user  
**Authentication**: JWT required  
**Permission**: `user:create`  

**Request Body**:
```json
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

### GET /users/{user_id}
**Description**: Get user by ID  
**Authentication**: JWT required  
**Permission**: `user:read` or self-access  

### PUT /users/{user_id}
**Description**: Update user by ID  
**Authentication**: JWT required  
**Permission**: `user:update` or self-access  

### DELETE /users/{user_id}
**Description**: Soft delete user by ID  
**Authentication**: JWT required  
**Permission**: `user:delete`  

### GET /users/{user_id}/roles
**Description**: Get user's roles  
**Authentication**: JWT required  
**Permission**: `user:read` or self-access  

### GET /users/{user_id}/permissions
**Description**: Get user's effective permissions  
**Authentication**: JWT required  
**Permission**: `user:read` or self-access  

### POST /users/{user_id}/unlock
**Description**: Unlock user account  
**Authentication**: JWT required  
**Permission**: `user:update`  

---

## Role Management APIs

### GET /roles
**Description**: List roles with pagination and filtering  
**Authentication**: JWT required  
**Permission**: `role:list`  

**Query Parameters**:
- `page` (int): Page number
- `per_page` (int): Items per page
- `search` (string): Search in name, display_name, description
- `is_active` (boolean): Filter by active status
- `include_hierarchy` (boolean): Return hierarchical structure

### POST /roles
**Description**: Create a new role  
**Authentication**: JWT required  
**Permission**: `role:create`  

**Request Body**:
```json
{
  "name": "manager",
  "display_name": "Manager",
  "description": "Management role",
  "is_active": true,
  "parent_id": null
}
```

### GET /roles/{role_id}
**Description**: Get role by ID  
**Authentication**: JWT required  
**Permission**: `role:read`  

### PUT /roles/{role_id}
**Description**: Update role by ID  
**Authentication**: JWT required  
**Permission**: `role:update`  

### DELETE /roles/{role_id}
**Description**: Soft delete role by ID  
**Authentication**: JWT required  
**Permission**: `role:delete`  

### GET /roles/{role_id}/users
**Description**: Get users assigned to role  
**Authentication**: JWT required  
**Permission**: `role:read`  

### POST /roles/{role_id}/assign-users
**Description**: Assign users to role  
**Authentication**: JWT required  
**Permission**: `role:assign`  

**Request Body**:
```json
{
  "user_ids": ["user-uuid-1", "user-uuid-2"]
}
```

### POST /roles/{role_id}/remove-users
**Description**: Remove users from role  
**Authentication**: JWT required  
**Permission**: `role:assign`  

### GET /roles/{role_id}/permissions
**Description**: Get permissions assigned to role  
**Authentication**: JWT required  
**Permission**: `role:read`  

### GET /roles/{role_id}/hierarchy
**Description**: Get role hierarchy tree starting from specified role  
**Authentication**: JWT required  
**Permission**: `role:read`  

---

## Permission Management APIs

### GET /permissions
**Description**: List permissions with pagination and filtering  
**Authentication**: JWT required  
**Permission**: `permission:list`  

**Query Parameters**:
- `page` (int): Page number
- `per_page` (int): Items per page
- `search` (string): Search in name, resource, action, description
- `resource` (string): Filter by resource
- `action` (string): Filter by action
- `is_active` (boolean): Filter by active status

### POST /permissions
**Description**: Create a new permission  
**Authentication**: JWT required  
**Permission**: `permission:create`  

**Request Body**:
```json
{
  "name": "user:create",
  "resource": "user",
  "action": "create",
  "description": "Create new users",
  "is_active": true
}
```

### GET /permissions/{permission_id}
**Description**: Get permission by ID  
**Authentication**: JWT required  
**Permission**: `permission:read`  

### PUT /permissions/{permission_id}
**Description**: Update permission by ID  
**Authentication**: JWT required  
**Permission**: `permission:update`  

### DELETE /permissions/{permission_id}
**Description**: Soft delete permission by ID  
**Authentication**: JWT required  
**Permission**: `permission:delete`  

### GET /permissions/{permission_id}/roles
**Description**: Get roles that have this permission  
**Authentication**: JWT required  
**Permission**: `permission:read`  

### POST /permissions/{permission_id}/assign-roles
**Description**: Assign roles to permission  
**Authentication**: JWT required  
**Permission**: `permission:assign`  

**Request Body**:
```json
{
  "role_ids": ["role-uuid-1", "role-uuid-2"]
}
```

### POST /permissions/{permission_id}/remove-roles
**Description**: Remove roles from permission  
**Authentication**: JWT required  
**Permission**: `permission:assign`  

### GET /permissions/{permission_id}/users
**Description**: Get users that have this permission through roles  
**Authentication**: JWT required  
**Permission**: `permission:read`  

### GET /permissions/resources
**Description**: Get list of all resources  
**Authentication**: JWT required  
**Permission**: `permission:list`  

### GET /permissions/actions
**Description**: Get list of all actions  
**Authentication**: None  

---

## Health & System APIs

### GET /health
**Description**: Basic health check endpoint  
**Authentication**: None  

**Response**:
```json
{
  "success": true,
  "data": {
    "status": "healthy",
    "database": "2.45ms",
    "redis": "1.23ms",
    "timestamp": 1234567890
  }
}
```

### GET /performance
**Description**: Get performance metrics from current request  
**Authentication**: None  

### POST /test/echo
**Description**: Echo endpoint for network testing  
**Authentication**: None  

### GET /ping
**Description**: Simple ping endpoint without database  
**Authentication**: None  

**Response**:
```json
{
  "success": true,
  "data": {
    "message": "pong",
    "timestamp": 1234567890
  }
}
```

### GET /test/fast
**Description**: Fast test endpoint  
**Authentication**: None  

---

## Error Codes

| Code | Description |
|------|-------------|
| `VALIDATION_ERROR` | Request validation failed |
| `UNAUTHORIZED` | Authentication required or invalid |
| `FORBIDDEN` | Insufficient permissions |
| `NOT_FOUND` | Resource not found |
| `CONFLICT` | Resource already exists |
| `RATE_LIMIT_EXCEEDED` | Too many requests |

---

## Rate Limits

| Endpoint | Limit |
|----------|-------|
| `/auth/login` | 5 per minute |
| `/auth/register` | 3 per 5 minutes |
| `/auth/forgot-password` | 3 per hour |

---

## Permission System

The application uses a hierarchical RBAC system with the following format:
- Permissions: `resource:action` (e.g., `user:create`, `role:read`)
- Roles can inherit permissions from parent roles
- Super admin users bypass all permission checks

### Default Roles
- `super_admin`: Full system access
- `admin`: Administrative access
- `user`: Standard user access
- `readonly`: Read-only access

### Common Permissions
- `user:list`, `user:create`, `user:read`, `user:update`, `user:delete`
- `role:list`, `role:create`, `role:read`, `role:update`, `role:delete`, `role:assign`
- `permission:list`, `permission:create`, `permission:read`, `permission:update`, `permission:delete`, `permission:assign`