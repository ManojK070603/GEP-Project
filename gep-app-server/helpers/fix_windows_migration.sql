-- SQL Script to Fix Windows Migration Issues
-- Run this if your database is in a broken state

-- Step 1: Mark the current migration version
-- First check your current state:
-- SELECT * FROM alembic_version;

-- Step 2: If you're stuck at cb83a0886b40, roll back
-- DELETE FROM alembic_version WHERE version_num = 'cb83a0886b40';

-- Step 3: If invite_table doesn't exist but should, and you're at c67ca64ba761:
-- You need to ensure 2de5d71eb56d migration completed
-- Check if tables exist:
-- SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' AND table_name IN ('invite_table', 'user_details');

-- Step 4: Manual cleanup (only if needed)
-- If you need to completely reset from a specific point:

-- Option A: If you're stuck and want to go back to before invite_table
-- DROP TABLE IF EXISTS invite_table CASCADE;
-- DROP TABLE IF EXISTS user_details CASCADE;
-- DROP TYPE IF EXISTS usertype CASCADE;
-- DROP TYPE IF EXISTS tokenstatus CASCADE;
-- UPDATE alembic_version SET version_num = 'c67ca64ba761';

-- Option B: If invite_table exists but is incomplete (missing role_id)
-- You can manually complete the cb83a0886b40 migration:
-- ALTER TABLE invite_table ADD COLUMN IF NOT EXISTS role_id UUID NOT NULL DEFAULT gen_random_uuid();
-- ALTER TABLE invite_table ADD CONSTRAINT fk_invite_role FOREIGN KEY (role_id) REFERENCES roles(id);
-- ALTER TABLE invite_table DROP COLUMN IF EXISTS user_type;
-- ALTER TABLE user_details ADD COLUMN IF NOT EXISTS city_code VARCHAR(20);
-- UPDATE alembic_version SET version_num = 'cb83a0886b40';

-- After manual fixes, you can continue with:
-- alembic stamp head
