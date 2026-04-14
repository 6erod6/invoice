from pydantic import BaseModel, EmailStr, Field

from app.models.user import RoleEnum


class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8)
    full_name: str | None = None
    role: RoleEnum
    employee_subroles: list[str] = Field(default_factory=list)


class UserResponse(BaseModel):
    id: int
    email: EmailStr
    full_name: str | None = None
    role: RoleEnum
    employee_subroles: list[str]


class EmployeeSubrolesUpdate(BaseModel):
    subroles: list[str]
