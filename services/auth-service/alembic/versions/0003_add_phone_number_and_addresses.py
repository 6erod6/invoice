"""add phone number and user addresses

Revision ID: 0003_phone_and_addresses
Revises: 0002_split_full_name
Create Date: 2026-04-15 00:00:01.000000

"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = "0003_phone_and_addresses"
down_revision: Union[str, Sequence[str], None] = "0002_split_full_name"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("users", sa.Column("phone_number", sa.String(length=50), nullable=True))

    op.create_table(
        "user_addresses",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("address", sa.String(length=512), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_user_addresses_id", "user_addresses", ["id"], unique=False)
    op.create_index("ix_user_addresses_user_id", "user_addresses", ["user_id"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_user_addresses_user_id", table_name="user_addresses")
    op.drop_index("ix_user_addresses_id", table_name="user_addresses")
    op.drop_table("user_addresses")
    op.drop_column("users", "phone_number")