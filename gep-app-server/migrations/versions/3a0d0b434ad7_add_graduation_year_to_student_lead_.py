"""Add graduation_year to student_lead_details

Revision ID: 3a0d0b434ad7
Revises: ade23f05d40a
Create Date: 2026-04-27 15:14:52.027017

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '3a0d0b434ad7'
down_revision = 'ade23f05d40a'
branch_labels = None
depends_on = None


def upgrade():
    
    # Only add the columns we actually need for the fix
    with op.batch_alter_table('student_lead_details', schema=None) as batch_op:
        batch_op.add_column(sa.Column('graduation_year', sa.Integer(), nullable=True))
        batch_op.add_column(sa.Column('intake', sa.String(length=100), nullable=True))
        batch_op.add_column(sa.Column('budget', sa.String(length=100), nullable=True))

def downgrade():
    with op.batch_alter_table('student_lead_details', schema=None) as batch_op:
        batch_op.drop_column('budget')
        batch_op.drop_column('intake')
        batch_op.drop_column('graduation_year')
    # ### end Alembic commands ###
