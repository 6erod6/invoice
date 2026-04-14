from sqlalchemy import Column, ForeignKey, Integer, String, Table, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base

user_employee_subroles = Table(
    "user_employee_subroles",
    Base.metadata,
    Column("user_id", ForeignKey("users.id"), primary_key=True),
    Column("subrole_id", ForeignKey("employee_subroles.id"), primary_key=True),
)


class EmployeeSubRole(Base):
    __tablename__ = "employee_subroles"
    __table_args__ = (UniqueConstraint("name", name="uq_employee_subrole_name"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)

    users: Mapped[list["User"]] = relationship(
        secondary=user_employee_subroles, back_populates="employee_subroles"
    )
