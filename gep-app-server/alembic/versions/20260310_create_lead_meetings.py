from alembic import op
import sqlalchemy as sa
import uuid
from sqlalchemy.dialects import postgresql

revision = '20260310_create_lead_meetings'
down_revision = None
branch_labels = None
depends_on = None

def upgrade():
    op.create_table(
        'lead_meetings',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, nullable=False),
        sa.Column('lead_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('leads.id'), nullable=False),
        sa.Column('partner_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id'), nullable=False),
        sa.Column('meeting_type', sa.String(length=100), nullable=False),
        sa.Column('meeting_mode', sa.String(length=50), nullable=False),
        sa.Column('meeting_link', sa.String(length=255), nullable=True),
        sa.Column('location', sa.String(length=255), nullable=True),
        sa.Column('meeting_date', sa.Date(), nullable=False),
        sa.Column('meeting_time', sa.Time(), nullable=False),
        sa.Column('duration_minutes', sa.Integer(), nullable=False),
        sa.Column('timezone', sa.String(length=64), nullable=True),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.Column('status', sa.String(length=50), nullable=False, server_default='scheduled'),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False)
    )
    op.create_index('ix_lead_meetings_lead_id', 'lead_meetings', ['lead_id'])
    op.create_index('ix_lead_meetings_partner_id', 'lead_meetings', ['partner_id'])

def downgrade():
    op.drop_index('ix_lead_meetings_partner_id', table_name='lead_meetings')
    op.drop_index('ix_lead_meetings_lead_id', table_name='lead_meetings')
    op.drop_table('lead_meetings')
