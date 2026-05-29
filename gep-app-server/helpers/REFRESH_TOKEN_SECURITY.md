# Production-Grade Refresh Token Rotation Implementation

## Overview

This implementation provides enterprise-level refresh token security using **Refresh Token Rotation** with **Reuse Detection**, following industry standards used by Google, Auth0, and AWS.

## Key Features

### 1. Refresh Token Rotation
- Every `/auth/refresh` call issues NEW access and refresh tokens
- Old refresh token is immediately blacklisted
- Prevents token replay attacks

### 2. Reuse Detection
- Tracks usage count per refresh token in Redis
- Configurable maximum usage limit (default: 10)
- Automatic blacklisting on suspicious activity

### 3. Redis-Based Security
- Per-token usage tracking: `refresh:<jti>` → usage_count
- Blacklist integration: `blacklist:<jti>` → "true"
- Automatic expiry matching token lifetime

### 4. Production Security
- Comprehensive audit logging
- Security event monitoring
- Graceful Redis failure handling
- Multiple browser tab support

## Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   Client App    │    │   Flask Server   │    │     Redis       │
└─────────────────┘    └──────────────────┘    └─────────────────┘
         │                       │                       │
         │ POST /auth/refresh    │                       │
         ├──────────────────────►│                       │
         │                       │ validate_token()      │
         │                       ├──────────────────────►│
         │                       │ track_usage()         │
         │                       │◄──────────────────────┤
         │                       │ blacklist_old()       │
         │                       ├──────────────────────►│
         │                       │ generate_new()        │
         │ New tokens (cookies)  │                       │
         │◄──────────────────────┤                       │
```

## Implementation Details

### Configuration (config.py)
```python
# Refresh Token Rotation Configuration
REFRESH_TOKEN_MAX_USES = int(os.environ.get("REFRESH_TOKEN_MAX_USES", 10))
REFRESH_TOKEN_REUSE_DETECTION = True
```

### Core Components

#### 1. RefreshTokenManager (`app/utils/refresh_token.py`)
- `track_refresh_token_usage()` - Usage counting and reuse detection
- `blacklist_refresh_token()` - Immediate token blacklisting
- `is_refresh_token_blacklisted()` - Blacklist checking
- `cleanup_refresh_token()` - Token cleanup

#### 2. JWT Utilities (`app/utils/jwt.py`)
- `validate_and_rotate_refresh_token()` - Complete token validation
- Enhanced blacklist integration
- Redis failure handling

#### 3. Refresh Endpoint (`app/auth/routes.py`)
- Production-grade `/auth/refresh` implementation
- Security event logging
- Comprehensive error handling

## Security Features

### Token Reuse Detection
```python
# Redis tracking
Key: refresh:<refresh_token_jti>
Value: usage_counter
TTL: 30 days (matches token expiry)

# Detection logic
if usage_count >= MAX_USES:
    blacklist_token()
    log_security_event("reuse_detected")
    return "Token reuse detected - potential security threat"
```

### Immediate Blacklisting
```python
# On successful refresh
1. Generate new tokens
2. Blacklist old refresh token
3. Update Redis counters
4. Log audit event
```

### Multi-Tab Support
- Each refresh generates completely new tokens
- Old tokens become invalid immediately
- Prevents race conditions between tabs

## Usage Examples

### Normal Token Refresh
```bash
curl -X POST http://localhost:5000/auth/refresh \
  -H "Cookie: refresh_token_cookie=<token>" \
  -H "Content-Type: application/json"
```

**Response:**
```json
{
  "success": true,
  "message": "Token refreshed successfully",
  "data": {
    "user": { ... }
  }
}
```

### Reuse Detection Response
```json
{
  "success": false,
  "message": "Token reuse detected - potential security threat",
  "error_code": "UNAUTHORIZED"
}
```

## Redis Data Structure

### Usage Tracking
```
Key: refresh:550e8400-e29b-41d4-a716-446655440000
Value: "3"
TTL: 2592000 (30 days)
```

### Blacklist
```
Key: blacklist:550e8400-e29b-41d4-a716-446655440000
Value: "true"
TTL: 2592000 (30 days)
```

## Security Events

### Logged Events
1. **TOKEN_REFRESHED** - Successful refresh
2. **refresh_token_reuse_detected** - Critical security event
3. **ACCOUNT_LOCKED** - Excessive failed attempts

### Audit Trail
```python
AuditLog.log_user_action(
    user_id=str(user.id),
    action="TOKEN_REFRESHED",
    resource_type="AUTH",
    details={
        "old_refresh_jti": old_jti,
        "usage_count": usage_count
    }
)
```

## Error Handling

### Graceful Degradation
- Redis unavailable → Skip usage tracking (fail open)
- Invalid token → Clear error message
- Expired token → Standard JWT handling

### Error Responses
```python
# Token reuse detected
return unauthorized_response("Token reuse detected - potential security threat")

# Invalid token
return unauthorized_response("Invalid refresh token")

# User inactive
return unauthorized_response("Invalid user")
```

## Testing

### Test Script Usage
```bash
cd gep-app-server
python test_refresh_tokens.py
```

### Test Scenarios
1. **Normal Refresh** - Standard token rotation
2. **Multiple Refreshes** - Consecutive refresh calls
3. **Reuse Detection** - Attempt to reuse old token
4. **Excessive Usage** - Trigger usage limit

## Configuration Options

### Environment Variables
```bash
# Maximum uses per refresh token
REFRESH_TOKEN_MAX_USES=10

# Redis connection
REDIS_URL=redis://localhost:6379/0

# JWT settings
JWT_REFRESH_TOKEN_EXPIRES=2592000  # 30 days
```

### Production Recommendations
- `REFRESH_TOKEN_MAX_USES=5` (stricter)
- Enable Redis persistence
- Monitor security events
- Set up alerting for reuse detection

## Integration with Frontend

### Auto-Refresh Implementation
```javascript
// Frontend token refresh
const refreshToken = async () => {
  try {
    const response = await fetch('/auth/refresh', {
      method: 'POST',
      credentials: 'include'  // Include cookies
    });
    
    if (response.ok) {
      // New tokens automatically set in cookies
      return true;
    } else {
      // Redirect to login
      window.location.href = '/login';
      return false;
    }
  } catch (error) {
    console.error('Token refresh failed:', error);
    return false;
  }
};
```

### Axios Interceptor
```javascript
// Automatic token refresh on 401
axios.interceptors.response.use(
  response => response,
  async error => {
    if (error.response?.status === 401) {
      const refreshed = await refreshToken();
      if (refreshed) {
        // Retry original request
        return axios.request(error.config);
      }
    }
    return Promise.reject(error);
  }
);
```

## Monitoring & Alerts

### Key Metrics
- Refresh token usage patterns
- Reuse detection frequency
- Failed refresh attempts
- Token rotation success rate

### Alert Conditions
- Multiple reuse detections from same IP
- Excessive refresh attempts
- Redis connection failures
- Unusual usage patterns

## Security Benefits

1. **Token Theft Mitigation** - Stolen tokens become useless quickly
2. **Replay Attack Prevention** - Each token can only be used once effectively
3. **Breach Detection** - Unusual usage patterns trigger alerts
4. **Automatic Cleanup** - Expired tokens are automatically removed
5. **Audit Trail** - Complete token lifecycle logging

This implementation provides enterprise-grade security while maintaining usability for legitimate users across multiple devices and browser tabs.