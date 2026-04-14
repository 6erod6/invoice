from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.security import get_password_hash
from app.models.employee_subrole import EmployeeSubRole
from app.models.user import RoleEnum, User
from app.schemas.user import UserCreate


def get_user_by_email(db: Session, email: str) -> User | None:
    return db.execute(select(User).where(User.email == email)).scalar_one_or_none()


def get_user_by_id(db: Session, user_id: int) -> User | None:
    return db.execute(select(User).where(User.id == user_id)).scalar_one_or_none()


def list_users(db: Session) -> list[User]:
    return list(db.execute(select(User)).scalars().all())


def get_or_create_subroles(db: Session, names: list[str]) -> list[EmployeeSubRole]:
    normalized = sorted({name.strip().lower() for name in names if name.strip()})
    if not normalized:
        return []

    existing = list(
        db.execute(select(EmployeeSubRole).where(EmployeeSubRole.name.in_(normalized)))
        .scalars()
        .all()
    )
    existing_names = {row.name for row in existing}

    missing = [name for name in normalized if name not in existing_names]
    for name in missing:
        db.add(EmployeeSubRole(name=name))
    if missing:
        db.flush()

    return list(
        db.execute(select(EmployeeSubRole).where(EmployeeSubRole.name.in_(normalized)))
        .scalars()
        .all()
    )


def create_user(db: Session, user_in: UserCreate) -> User:
    user = User(
        email=user_in.email,
        hashed_password=get_password_hash(user_in.password),
        full_name=user_in.full_name,
        role=user_in.role,
    )
    if user_in.role == RoleEnum.EMPLOYEE:
        user.employee_subroles = get_or_create_subroles(db, user_in.employee_subroles)

    db.add(user)
    db.commit()
    db.refresh(user)
    return user


def set_employee_subroles(db: Session, user: User, subroles: list[str]) -> User:
    if user.role != RoleEnum.EMPLOYEE:
        raise ValueError("Only employee users can have subroles")

    user.employee_subroles = get_or_create_subroles(db, subroles)
    db.add(user)
    db.commit()
    db.refresh(user)
    return user
