"""enforce digits-only phone numbers

Revision ID: 0004_enforce_phone_digits
Revises: 0003_phone_and_addresses
Create Date: 2026-04-15 00:00:02.000000

"""

from typing import Sequence, Union

from alembic import op


# revision identifiers, used by Alembic.
revision: str = "0004_enforce_phone_digits"
down_revision: Union[str, Sequence[str], None] = "0003_phone_and_addresses"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Normalize any existing values before adding the constraint.
    op.execute(
        """
        UPDATE users
        SET phone_number = regexp_replace(phone_number, '[^0-9]', '', 'g')
        WHERE phone_number IS NOT NULL
        """
    )
    op.execute("UPDATE users SET phone_number = NULL WHERE phone_number = ''")

    op.create_check_constraint(
        "chk_users_phone_digits",
        "users",
        "phone_number IS NULL OR phone_number ~ '^[0-9]+$'",
    )


def downgrade() -> None:
    op.drop_constraint("chk_users_phone_digits", "users", type_="check")