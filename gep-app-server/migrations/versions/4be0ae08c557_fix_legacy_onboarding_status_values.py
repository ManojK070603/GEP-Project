"""Fix legacy onboarding_status values

Revision ID: 4be0ae08c557
Revises: 0dd2b0d9b343
Create Date: 2026-05-07 13:10:00.000000

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '4be0ae08c557'
down_revision = '0dd2b0d9b343'
branch_labels = None
depends_on = None


def upgrade():
    # 1. Update KYC_PENDING to UNDER_REVIEW
    # We cast to text for comparison to avoid strict enum mismatch errors in PostgreSQL
    op.execute("UPDATE users SET onboarding_status = 'UNDER_REVIEW' WHERE onboarding_status::text = 'KYC_PENDING'")
    
    # 2. Update NULL to NOT_STARTED
    op.execute("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status IS NULL")
    
    # 3. Update 'True' to UNDER_REVIEW (likely legacy from boolean days)
    op.execute("UPDATE users SET onboarding_status = 'UNDER_REVIEW' WHERE onboarding_status::text = 'True'")
    
    # 4. Update 'False' to NOT_STARTED (likely legacy from boolean days)
    op.execute("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status::text = 'False'")


def downgrade():
    # Reversing these changes is not strictly necessary as they are data fixes for consistency
    pass
