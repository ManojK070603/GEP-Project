"""merge multiple heads

Revision ID: 0887c4041910
Revises: 1a09e604d393, 708a2d41bbae
Create Date: 2026-02-03 11:49:02.366409

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '0887c4041910'
down_revision = ('1a09e604d393', '708a2d41bbae')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass