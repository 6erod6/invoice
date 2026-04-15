from pydantic import BaseModel, EmailStr, Field, field_validator

from app.models.user import RoleEnum


def _normalize_str(value: str | None) -> str | None:
    if value is None:
        return None
    normalized = value.strip().lower()
    return normalized if normalized else None


class UserAddressCreate(BaseModel):
    address: str

    @field_validator("address", mode="before")
    @classmethod
    def normalize_address(cls, value: str | None) -> str | None:
        return _normalize_str(value)


class UserAddressResponse(BaseModel):
    id: int
    address: str


class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(min_length=12)
    phone_number: str | None = None
    first_name: str | None = None
    middle_name: str | None = None
    last_name: str | None = None
    role: RoleEnum
    employee_subroles: list[str] = Field(default_factory=list)
    addresses: list[UserAddressCreate] = Field(default_factory=list)

    @field_validator("email", "phone_number", "first_name", "middle_name", "last_name", mode="before")
    @classmethod
    def normalize_optional_strings(cls, value: str | None) -> str | None:
        return _normalize_str(value)

    @field_validator("phone_number")
    @classmethod
    def validate_phone_number_digits(cls, value: str | None) -> str | None:
        if value is None:
            return value

        if not value.isdigit():
            raise ValueError("phone_number must contain only digits")

        return value

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, value: str) -> str:
        if len(value) < 12:
            raise ValueError("password must be at least 12 characters")
        if not any(char.islower() for char in value):
            raise ValueError("password must include a lowercase letter")
        if not any(char.isupper() for char in value):
            raise ValueError("password must include an uppercase letter")
        if not any(char.isdigit() for char in value):
            raise ValueError("password must include a digit")
        if not any(not char.isalnum() for char in value):
            raise ValueError("password must include a special character")

        return value

    @field_validator("role", mode="before")
    @classmethod
    def normalize_role(cls, value: RoleEnum | str) -> RoleEnum | str:
        if isinstance(value, str):
            return value.strip().lower()
        return value

    @field_validator("employee_subroles", mode="before")
    @classmethod
    def normalize_subroles(cls, value: list[str] | None) -> list[str]:
        if not value:
            return []

        normalized = [_normalize_str(item) for item in value]
        return [item for item in normalized if item is not None]


class UserResponse(BaseModel):
    id: int
    email: EmailStr
    phone_number: str | None = None
    first_name: str | None = None
    middle_name: str | None = None
    last_name: str | None = None
    role: RoleEnum
    employee_subroles: list[str]
    addresses: list[UserAddressResponse]


class EmployeeSubrolesUpdate(BaseModel):
    subroles: list[str]

    @field_validator("subroles", mode="before")
    @classmethod
    def normalize_subroles(cls, value: list[str] | None) -> list[str]:
        if not value:
            return []

        normalized = [_normalize_str(item) for item in value]
        return [item for item in normalized if item is not None]
