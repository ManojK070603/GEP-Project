# GEP User Registration & QR Lead Test Guide

## 📋 Step 1: Required Fields for GEP User Registration

When registering a GEP user, provide these fields:

| Field | Type | Required | Max Length | Example |
|-------|------|----------|-----------|---------|
| `username` | string | ✅ | 80 | `gep_user_1` |
| `email` | string | ✅ | 120 | `gep1@globalmindsindia.in` |
| `password` | string | ✅ | 255 | `GepPassword@1234` |
| `first_name` | string | ✅ | 50 | `Raj` |
| `last_name` | string | ✅ | 50 | `Kumar` |
| `gep_id` | string | ❌ Optional | 100 | `gep-001` |

**Password Requirements:**
- Minimum 8 characters
- Can contain letters, numbers, special characters

---

## 🚀 Step 2: Seed GEP Users with QR Tokens

Run the seed script to create GEP users:

```bash
# Activate venv if not already
source venv/bin/activate

# Run seed script
python seed_gep_users.py
```

**Output:**
```
Creating GEP users...
✅ gep_user_1 created with ID: ...
✅ gep_user_2 created with ID: ...
✅ gep_user_3 created with ID: ...

Creating QR tokens...
[gep-001] QR Token created:
  Token: <OPAQUE_TOKEN>
  Status: ACTIVE
  Expires: 2027-01-20
  
  🔗 QR URLs for printing:
     GEP:     http://localhost:3000/#/GEP?t=<TOKEN>
     STUDENT: http://localhost:3000/#/STUDENT?t=<TOKEN>
```

---

## 🧪 Step 3: Test Lead Submission Flow

Run the test script:

```bash
python test_lead_submission.py
```

**When prompted:**
```
Enter QR token to test with:
Token: <PASTE_TOKEN_FROM_SEED_OUTPUT>
```

**Test Flow:**
```
1. STEP 1: Resolve QR Token
   ✅ Token validated → Session set with gep_id

2. STEP 2: Submit GEP Lead
   ✅ GEP lead created with:
      - name, mobile, email
      - gep_details (occupation, city, qualification, time_dedication)
      - Attribution: gep_id from SESSION

3. STEP 3: Submit Student Lead
   ✅ Student lead created with:
      - name, mobile, email
      - student_details (country, study_level, cgpa, college)
      - Attribution: gep_id from SESSION

4. STEP 4: Get GEP Context
   ✅ Returns display info:
      - GEP Name
      - GEP Email
```

---

## 📊 What Gets Stored

### GEP Lead Submission

**In `leads` table:**
```
id: uuid
gep_id: "gep-001"
lead_type: "GEP"  (server-controlled, never from frontend)
name: "Raj Kumar"
mobile: "9876543210"
email: "raj@example.com"
created_at: timestamp
```

**In `gep_lead_details` table:**
```
id: uuid
lead_id: <references leads.id>
current_occupation: "Software Engineer"
city: "Bangalore"
highest_qualification: "B.Tech"
daily_time_dedication: 3
```

### Student Lead Submission

**In `leads` table:**
```
id: uuid
gep_id: "gep-001"
lead_type: "STUDENT"  (server-controlled, never from frontend)
name: "Priya Singh"
mobile: "9876543211"
email: "priya@example.com"
```

**In `student_lead_details` table:**
```
id: uuid
lead_id: <references leads.id>
country_interested: "USA"
level_of_study: "Masters"
current_cgpa: 3.8
college_name: "IIT Delhi"
```

---

## 🔐 Security Features

✅ **Token-Based Attribution**
- QR token is random & opaque (no GEP IDs visible)
- Token validated on each request
- Status checking (ACTIVE/REVOKED/UNASSIGNED)
- Optional expiry support

✅ **Session-Based Context**
- `gep_id` stored in **server-side session**
- Frontend NEVER sends `gep_id` in requests
- Backend always controls attribution

✅ **Hardcoded Lead Type**
- `lead_type` is **NEVER** accepted from frontend
- GEP endpoint → `lead_type = GEP`
- Student endpoint → `lead_type = STUDENT`

---

## 📲 Frontend Integration

### Step 1: Resolve Token (on app load from QR)
```javascript
// When user scans QR with ?t=TOKEN parameter
const token = new URLSearchParams(window.location.search).get('t');
const response = await fetch('http://localhost:5000/api/resolve-gep?t=' + token, {
  method: 'GET',
  credentials: 'include'  // ← Important: send session cookie
});
```

### Step 2: Submit Lead
```javascript
// User fills form and clicks submit
const leadData = {
  name: "Raj Kumar",
  mobile: "9876543210",
  email: "raj@example.com",
  gep_details: {
    current_occupation: "Software Engineer",
    city: "Bangalore",
    highest_qualification: "B.Tech",
    daily_time_dedication: 3
  }
};

const response = await fetch('http://localhost:5000/api/submit-gep-lead', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  credentials: 'include',  // ← Important: send session cookie
  body: JSON.stringify(leadData)
});
```

### Step 3: Show Success (with GEP context)
```javascript
const response = await fetch('http://localhost:5000/api/gep-context', {
  credentials: 'include'
});

const { gep_name, gep_email } = await response.json();
// Show: "Thank you! Your response has been forwarded to {gep_name}"
```

---

## 🐛 Troubleshooting

**Issue:** Token resolution fails (401/403)
- Check token exists in `qr_tokens` table
- Check token status is `ACTIVE`
- Check gep_id exists in `users` table

**Issue:** Lead submission fails (403)
- Session not set → token wasn't resolved
- Make sure `credentials: 'include'` in frontend fetch calls
- Browser cookies must be enabled

**Issue:** Leads appear with wrong GEP
- Check `gep_id` in session was set correctly
- Verify frontend didn't send `gep_id` in request body

---

## 🎯 QR Code URLs for Printing

After running `seed_gep_users.py`, use these URLs for QR generation:

```
GEP Form:
http://localhost:3000/#/GEP?t=<TOKEN>

Student Form:
http://localhost:3000/#/STUDENT?t=<TOKEN>
```

Generate QR codes from these URLs using any QR code generator (online or npm package).

---

## ✅ Complete Checklist

- [ ] Run `seed_gep_users.py` to create GEP users
- [ ] Copy QR token from output
- [ ] Run `test_lead_submission.py` with token
- [ ] Verify leads in pgAdmin
- [ ] Test frontend integration with correct endpoints
- [ ] Ensure `credentials: 'include'` in all fetch calls
- [ ] Test with different QR tokens
