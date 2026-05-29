"""Add onBoarding field and user_kyc_documents table

Revision ID: add_onboarding_kyc
Revises: add_invite_fields_leads
Create Date: 2024-01-15 12:00:00.000000

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = 'add_onboarding_kyc'
down_revision = 'add_invite_fields_leads'
branch_labels = None
depends_on = None

def upgrade():
    # Add onBoarding field to users table
    op.add_column('users', sa.Column('onBoarding', sa.Boolean(), nullable=False, server_default='false'))
    
    # Create user_kyc_documents table
    op.create_table('user_kyc_documents',
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('document_type', sa.String(length=100), nullable=False),
        sa.Column('file_path', sa.String(length=500), nullable=False),
        sa.Column('uploaded_at', sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ),
        sa.PrimaryKeyConstraint('id')
    )

def downgrade():
    # Drop user_kyc_documents table
    op.drop_table('user_kyc_documents')
    
    # Remove onBoarding field from users table
    op.drop_column('users', 'onBoarding')