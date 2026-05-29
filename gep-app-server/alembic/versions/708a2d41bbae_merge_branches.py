"""merge branches

Revision ID: 708a2d41bbae
Revises: 3b24e45bebb3, add_profile_fields
Create Date: 2026-02-02 17:31:13.666260

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '708a2d41bbae'
down_revision = ('3b24e45bebb3', 'add_profile_fields')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass