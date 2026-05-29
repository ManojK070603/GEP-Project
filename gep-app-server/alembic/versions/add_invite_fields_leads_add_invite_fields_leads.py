"""Add invite fields to leads table

Revision ID: add_invite_fields_leads
Revises: cb83a0886b40
Create Date: 2024-01-15 10:00:00.000000

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = 'add_invite_fields_leads'
down_revision = 'cb83a0886b40'
branch_labels = None
depends_on = None

def upgrade():
    # Create enum type for invite status
    invite_status_enum = postgresql.ENUM('NOT_INVITED', 'INVITED', 'ACCEPTED', name='invitestatus')
    invite_status_enum.create(op.get_bind())
    
    # Add invite fields to leads table
    op.add_column('leads', sa.Column('invite_status', invite_status_enum, nullable=True, server_default='NOT_INVITED'))
    op.add_column('leads', sa.Column('invite_sent_at', sa.DateTime(), nullable=True))
    op.add_column('leads', sa.Column('invite_token', sa.String(length=128), nullable=True))

def downgrade():
    # Remove invite fields from leads table
    op.drop_column('leads', 'invite_token')
    op.drop_column('leads', 'invite_sent_at')
    op.drop_column('leads', 'invite_status')
    
    # Drop enum type
    invite_status_enum = postgresql.ENUM('NOT_INVITED', 'INVITED', 'ACCEPTED', name='invitestatus')
    invite_status_enum.drop(op.get_bind())