from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.api.deps import get_current_user, get_db, require_employee_subrole, require_roles
from app.crud.user import get_user_by_id, list_users, set_employee_subroles
from app.models.user import RoleEnum, User
from app.schemas.user import EmployeeSubrolesUpdate
from app.services.user_service import to_user_response

router = APIRouter()


@router.get("/me")
def me(current_user: User = Depends(get_current_user)):
    return to_user_response(current_user)


@router.get("/")
def get_all_users(
    _: User = Depends(require_roles(RoleEnum.OWNER)), db: Session = Depends(get_db)
):
    return [to_user_response(user) for user in list_users(db)]


@router.get("/owner/dashboard")
def owner_dashboard(_: User = Depends(require_roles(RoleEnum.OWNER))):
    return {"message": "Owner access granted"}


@router.get("/customer/dashboard")
def customer_dashboard(_: User = Depends(require_roles(RoleEnum.CUSTOMER))):
    return {"message": "Customer access granted"}


@router.get("/employee/dashboard")
def employee_dashboard(_: User = Depends(require_roles(RoleEnum.EMPLOYEE))):
    return {"message": "Employee access granted"}


@router.get("/employee/subrole/{subrole}")
def employee_subrole_dashboard(subrole: str, current_user: User = Depends(get_current_user)):
    checker = require_employee_subrole(subrole)
    checker(current_user)
    return {"message": f"Employee subrole '{subrole}' access granted"}


@router.put("/{user_id}/employee-subroles")
def update_employee_subroles(
    user_id: int,
    payload: EmployeeSubrolesUpdate,
    _: User = Depends(require_roles(RoleEnum.OWNER)),
    db: Session = Depends(get_db),
):
    user = get_user_by_id(db, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    updated = set_employee_subroles(db, user=user, subroles=payload.subroles)
    return to_user_response(updated)
