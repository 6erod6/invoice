from app.models.user import User
from app.schemas.user import UserResponse


def to_user_response(user: User) -> UserResponse:
    return UserResponse(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        role=user.role,
        employee_subroles=[subrole.name for subrole in user.employee_subroles],
    )
