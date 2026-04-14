"""init auth schema

Revision ID: 0001_init_auth_schema
Revises:
Create Date: 2026-04-13 00:00:00.000000

"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = "0001_init_auth_schema"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("email", sa.String(length=255), nullable=False),
        sa.Column("hashed_password", sa.String(length=255), nullable=False),
        sa.Column("full_name", sa.String(length=255), nullable=True),
        sa.Column("role", sa.String(length=32), nullable=False),
        sa.CheckConstraint("role IN ('owner', 'customer', 'employee')", name="chk_users_role"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("email"),
    )
    op.create_index("ix_users_email", "users", ["email"], unique=False)

    op.create_table(
        "employee_subroles",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("name", name="uq_employee_subrole_name"),
    )

    op.create_table(
        "user_employee_subroles",
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("subrole_id", sa.Integer(), nullable=False),
        sa.ForeignKeyConstraint(["subrole_id"], ["employee_subroles.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("user_id", "subrole_id"),
    )


def downgrade() -> None:
    op.drop_table("user_employee_subroles")
    op.drop_table("employee_subroles")
    op.drop_index("ix_users_email", table_name="users")
    op.drop_table("users")
