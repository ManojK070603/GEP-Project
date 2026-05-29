"""merge migration heads

Revision ID: 25c352caad68
Revises: 1a09e604d393, 708a2d41bbae
Create Date: 2026-02-03 12:45:27.326414

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '25c352caad68'
down_revision = ('1a09e604d393', '708a2d41bbae')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass