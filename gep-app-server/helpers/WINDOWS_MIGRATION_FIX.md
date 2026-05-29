# Windows Migration Fix Guide

## Problem Summary
The migration files had issues that prevented them from working on Windows:
1. `sa.false()` syntax doesn't work properly on Windows/PostgreSQL
2. Missing `downgrade` function in migration `d7422b3182bf`
3. Conflicting ENUM type names
4. Duplicate column additions across migrations

## What Was Fixed
1. ✅ Changed `sa.false()` to `sa.text('false')` for cross-platform compatibility
2. ✅ Added missing `downgrade()` function to `d7422b3182bf`
3. ✅ Fixed ENUM naming conflict (`onboardingstatus` → `usertype`)
4. ✅ Removed duplicate `lms_part_one` and `lms_part_two` column additions

## Solution for Windows Users

### Quick Start (Recommended for Fresh Setup)

If you haven't run migrations yet or can reset your database:

```powershell
# 1. Activate your virtual environment
.\venv\Scripts\Activate.ps1

# 2. Run the fix script
.\fix_migrations_windows.ps1

# Choose option 1 for a clean start
```

### If You're Stuck Mid-Migration

#### Scenario 1: Error at `cb83a0886b40` (invite_table does not exist)

This means `2de5d71eb56d` didn't create the tables. Fix:

```sql
-- Connect to PostgreSQL (pgAdmin, psql, or DBeaver)
-- Run these commands:

-- Check current version
SELECT * FROM alembic_version;

-- If it shows cb83a0886b40, roll back
UPDATE alembic_version SET version_num = 'c67ca64ba761';
```

Then try upgrading again:
```powershell
alembic upgrade head
```

#### Scenario 2: Cannot Downgrade (missing downgrade function)

The migrations are now fixed. Pull the latest changes and try:

```powershell
git pull origin main
alembic downgrade d167a2b41200  # Go back to a safe point
alembic upgrade head              # Reapply migrations
```

#### Scenario 3: Complete Reset Needed

```powershell
# Run the fix script
.\fix_migrations_windows.ps1

# Choose option 1 and follow the prompts
# This will guide you through a complete reset
```

## Manual SQL Reset (If Needed)

If automated solutions don't work, connect to your PostgreSQL database and run:

```sql
-- Drop all tables
DROP TABLE IF EXISTS alembic_version CASCADE;
DROP TABLE IF EXISTS invite_table CASCADE;
DROP TABLE IF EXISTS user_details CASCADE;
DROP TABLE IF EXISTS gep_lead_details CASCADE;
DROP TABLE IF EXISTS student_lead_details CASCADE;
DROP TABLE IF EXISTS leads CASCADE;
DROP TABLE IF EXISTS pipeline_stages CASCADE;
DROP TABLE IF EXISTS gep_count CASCADE;
DROP TABLE IF EXISTS gmi_count CASCADE;
DROP TABLE IF EXISTS qr_tokens CASCADE;
DROP TABLE IF EXISTS audit_logs CASCADE;
DROP TABLE IF EXISTS user_roles CASCADE;
DROP TABLE IF EXISTS role_permissions CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS roles CASCADE;
DROP TABLE IF EXISTS permissions CASCADE;

-- Drop custom types
DROP TYPE IF EXISTS usertype CASCADE;
DROP TYPE IF EXISTS tokenstatus CASCADE;
DROP TYPE IF EXISTS onboarding_status_enum CASCADE;
```

Then run migrations fresh:
```powershell
alembic upgrade head
```

## Migration Order (For Reference)

The correct migration sequence is:
1. `5d75373b02f6` - Initial migration
2. `bbb5093f8cdb` - Add GEP ID
3. `1e6a721f0463` - Add CRM tables
4. `00ef9c9b0325` - Add lead QR table
5. `d167a2b41200` - Add GMI ID
6. `861bfb2f87d2` - Change GEP lead details
7. `4807a24ce288` - Remove QR entry
8. `adf0206bd08b` - Revert table
9. `d7422b3182bf` - Add invite and user details (FIXED ✅)
10. `2de5d71eb56d` - Create invite_table and user_details (FIXED ✅)
11. `c67ca64ba761` - Add GEP and GMI count tables
12. `cb83a0886b40` - Update tables (FIXED ✅)

## Verification

After migration succeeds, verify:

```sql
-- Check all tables exist
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;

-- Should include:
-- - users (with lms_part_one, lms_part_two, onboarded columns)
-- - invite_table (with role_id column, no user_type)
-- - user_details (with city_code column)
-- - roles, permissions, etc.

-- Check migration version
SELECT * FROM alembic_version;
-- Should show: cb83a0886b40
```

## Common Errors and Solutions

### Error: "ENUM type already exists"
```powershell
# This means you have leftover ENUMs from failed migrations
# Connect to PostgreSQL and run:
DROP TYPE IF EXISTS usertype CASCADE;
DROP TYPE IF EXISTS tokenstatus CASCADE;
```

### Error: "Column already exists"
```powershell
# The database is partially migrated
# Either complete the migration or reset completely
# See Scenario 1 above
```

### Error: "module has no attribute 'downgrade'"
```powershell
# The migration file is outdated
# Pull latest changes:
git pull origin main
# The downgrade function has been added
```

## Need Help?

1. Check which migration you're stuck at:
   ```powershell
   alembic current
   ```

2. Check the database state:
   ```sql
   SELECT table_name FROM information_schema.tables WHERE table_schema = 'public';
   ```

3. Try the automated fix script:
   ```powershell
   .\fix_migrations_windows.ps1
   ```

4. If still stuck, use the manual SQL reset above and start fresh.

## After Successful Migration

Don't forget to seed your database:

```powershell
python seed.py
python seed_gep_users.py
```

## Prevention

These issues are now fixed in the migration files. Future migrations should work correctly on Windows without additional fixes.
