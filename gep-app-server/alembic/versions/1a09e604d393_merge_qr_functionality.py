"""merge_qr_functionality

Revision ID: 1a09e604d393
Revises: 3b24e45bebb3, add_profile_fields
Create Date: 2026-02-02 17:35:53.644446

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '1a09e604d393'
down_revision = ('3b24e45bebb3', 'add_profile_fields')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass