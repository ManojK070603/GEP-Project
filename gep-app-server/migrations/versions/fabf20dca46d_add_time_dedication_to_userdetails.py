"""Add time_dedication to UserDetails

Revision ID: fabf20dca46d
Revises: 4be0ae08c557
Create Date: 2026-05-07 14:32:16.000707

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = 'fabf20dca46d'
down_revision = '4be0ae08c557'
branch_labels = None
depends_on = None


def upgrade():
    # Only add the missing column safely
    with op.batch_alter_table('user_details', schema=None) as batch_op:
        batch_op.add_column(sa.Column('time_dedication', sa.String(length=50), nullable=True))


def downgrade():
    with op.batch_alter_table('user_details', schema=None) as batch_op:
        batch_op.drop_column('time_dedication')
