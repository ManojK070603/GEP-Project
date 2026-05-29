"""Add missing values to onboarding_status_enum

Revision ID: 0dd2b0d9b343
Revises: d0a46e4d876e
Create Date: 2026-05-07 12:59:04.991433

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '0dd2b0d9b343'
down_revision = 'd0a46e4d876e'
branch_labels = None
depends_on = None


def upgrade():
    # Fix null values first
    op.execute("UPDATE users SET onboarding_status = 'NOT_STARTED' WHERE onboarding_status IS NULL")
    
    # Add missing enum values to PostgreSQL
    # PostgreSQL 12+ supports ALTER TYPE ... ADD VALUE IF NOT EXISTS
    # Since we are using batch_op for other changes, we'll use op.execute for the enum alterations
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'OTP_PENDING'")
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'DETAILS_COMPLETED'")
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'DOCS_UPLOADED'")
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'OTP_VERIFIED'")
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'TERMS_ACCEPTED'")
    op.execute("ALTER TYPE onboarding_status_enum ADD VALUE IF NOT EXISTS 'UNDER_REVIEW'")


def downgrade():
    # Enum values cannot be easily removed from PostgreSQL types in a migration
    pass
