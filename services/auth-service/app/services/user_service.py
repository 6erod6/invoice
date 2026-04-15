from app.models.user import User
from app.schemas.user import UserAddressResponse, UserResponse


def to_user_response(user: User) -> UserResponse:
    return UserResponse(
        id=user.id,
        email=user.email,
        phone_number=user.phone_number,
        first_name=user.first_name,
        middle_name=user.middle_name,
        last_name=user.last_name,
        role=user.role,
        employee_subroles=[subrole.name for subrole in user.employee_subroles],
        addresses=[
            UserAddressResponse(id=address.id, address=address.address)
            for address in user.addresses
        ],
    )
