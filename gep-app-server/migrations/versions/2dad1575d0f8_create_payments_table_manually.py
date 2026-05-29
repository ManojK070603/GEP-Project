"""create payments table manually

Revision ID: 2dad1575d0f8
Revises: fcea587dfd78
Create Date: 2026-05-26 16:35:10.687943

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '2dad1575d0f8'
down_revision = 'fcea587dfd78'
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        'payments',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('student_id', sa.UUID(), nullable=False),
        sa.Column('student_name', sa.String(length=255), nullable=False),
        sa.Column('gep_lead_id', sa.UUID(), nullable=False),
        sa.Column('gep_lead_name', sa.String(length=255), nullable=False),
        sa.Column('amount', sa.Float(), nullable=False),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.Column('status', sa.String(length=20), nullable=False, server_default='pending'),
        sa.Column('created_at', sa.DateTime(), nullable=True),
        sa.Column('created_by', sa.UUID(), nullable=False),
        sa.ForeignKeyConstraint(['student_id'], ['leads.id']),
        sa.ForeignKeyConstraint(['gep_lead_id'], ['users.id']),
        sa.ForeignKeyConstraint(['created_by'], ['users.id']),
        sa.PrimaryKeyConstraint('id')
    )


def downgrade():
    op.drop_table('payments')
