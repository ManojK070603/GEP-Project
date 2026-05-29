"""added invite and user details table

Revision ID: d7422b3182bf
Revises: adf0206bd08b
Create Date: 2026-01-22 16:09:59.255419

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'd7422b3182bf'
down_revision = 'adf0206bd08b'
branch_labels = None
depends_on = None


def upgrade():
    # Add boolean columns WITH server defaults
    op.add_column(
        'users',
        sa.Column(
            'lms_part_one',
            sa.Boolean(),
            nullable=False,
            server_default=sa.text('false')
        )
    )

    op.add_column(
        'users',
        sa.Column(
            'lms_part_two',
            sa.Boolean(),
            nullable=False,
            server_default=sa.text('false')
        )
    )


def downgrade():
    # Drop columns in reverse order
    op.drop_column('users', 'lms_part_two')
    op.drop_column('users', 'lms_part_one')
