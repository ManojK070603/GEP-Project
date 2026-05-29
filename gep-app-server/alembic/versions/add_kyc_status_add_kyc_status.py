"""Add kyc_status field to users table

Revision ID: add_kyc_status
Revises: add_onboarding_kyc
Create Date: 2024-01-15 14:00:00.000000

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = 'add_kyc_status'
down_revision = 'add_onboarding_kyc'
branch_labels = None
depends_on = None

def upgrade():
    # Add kyc_status field to users table
    op.add_column('users', sa.Column('kyc_status', sa.String(length=20), nullable=False, server_default='PENDING'))

def downgrade():
    # Remove kyc_status field from users table
    op.drop_column('users', 'kyc_status')