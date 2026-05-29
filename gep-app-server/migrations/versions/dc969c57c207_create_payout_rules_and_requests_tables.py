"""create payout rules and requests tables

Revision ID: dc969c57c207
Revises: 2dad1575d0f8
Create Date: 2026-05-27 13:16:27.110612

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'dc969c57c207'
down_revision = '2dad1575d0f8'
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        'payout_rules',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('rule_key', sa.String(length=100), nullable=False),
        sa.Column('title', sa.String(length=255), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('amount', sa.Numeric(precision=15, scale=2), nullable=False),
        sa.Column('threshold', sa.Numeric(precision=10, scale=0), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(), nullable=True),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('rule_key')
    )
    op.create_index(op.f('ix_payout_rules_rule_key'), 'payout_rules', ['rule_key'], unique=True)
    
    op.create_table(
        'payout_requests',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('user_id', sa.UUID(), nullable=False),
        sa.Column('rule_key', sa.String(length=100), nullable=False),
        sa.Column('title', sa.String(length=255), nullable=False),
        sa.Column('amount', sa.Numeric(precision=15, scale=2), nullable=False),
        sa.Column('month', sa.Numeric(precision=2, scale=0), nullable=False),
        sa.Column('year', sa.Numeric(precision=4, scale=0), nullable=False),
        sa.Column('status', sa.Enum('pending', 'approved', 'rejected', 'paid', name='payoutstatus'), nullable=False),
        sa.Column('proof_data', sa.JSON(), nullable=True),
        sa.Column('admin_notes', sa.Text(), nullable=True),
        sa.Column('approved_by', sa.UUID(), nullable=True),
        sa.Column('approved_at', sa.DateTime(), nullable=True),
        sa.Column('created_at', sa.DateTime(), nullable=True),
        sa.ForeignKeyConstraint(['approved_by'], ['users.id'], ),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id', 'rule_key', 'month', 'year', name='uq_user_rule_month_year')
    )
    op.create_index(op.f('ix_payout_requests_rule_key'), 'payout_requests', ['rule_key'], unique=False)
    op.create_index(op.f('ix_payout_requests_status'), 'payout_requests', ['status'], unique=False)
    op.create_index(op.f('ix_payout_requests_user_id'), 'payout_requests', ['user_id'], unique=False)


def downgrade():
    op.drop_index(op.f('ix_payout_requests_user_id'), table_name='payout_requests')
    op.drop_index(op.f('ix_payout_requests_status'), table_name='payout_requests')
    op.drop_index(op.f('ix_payout_requests_rule_key'), table_name='payout_requests')
    op.drop_table('payout_requests')
    op.execute("DROP TYPE payoutstatus")
    
    op.drop_index(op.f('ix_payout_rules_rule_key'), table_name='payout_rules')
    op.drop_table('payout_rules')
