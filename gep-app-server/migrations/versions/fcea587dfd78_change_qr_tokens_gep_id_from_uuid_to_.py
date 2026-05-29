"""change qr_tokens.gep_id from uuid to varchar

Revision ID: fcea587dfd78
Revises: fabf20dca46d
Create Date: 2026-05-13 12:23:18.113841

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = 'fcea587dfd78'
down_revision = 'fabf20dca46d'
branch_labels = None
depends_on = None


def upgrade():
    # Only change qr_tokens.gep_id column type to VARCHAR
    with op.batch_alter_table('qr_tokens', schema=None) as batch_op:
        batch_op.alter_column('gep_id',
               existing_type=sa.UUID(),
               type_=sa.String(length=50),
               nullable=True)


def downgrade():
    # Revert qr_tokens.gep_id column type to UUID
    with op.batch_alter_table('qr_tokens', schema=None) as batch_op:
        batch_op.alter_column('gep_id',
               existing_type=sa.String(length=50),
               type_=sa.UUID(),
               nullable=False)
