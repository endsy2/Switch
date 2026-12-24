"""Create an admin account: python -m app.auth.create_admin"""

import sys
from getpass import getpass

from pydantic import EmailStr, TypeAdapter, ValidationError

from app.auth import service
from app.database import SessionLocal


def main() -> None:
    try:
        email = TypeAdapter(EmailStr).validate_python(input("Email: ").strip())
    except ValidationError:
        sys.exit("That is not a valid email address.")
    full_name = input("Full name: ").strip()
    if not full_name:
        sys.exit("The name can't be empty.")
    password = getpass(
        f"Password (at least {service.MIN_PASSWORD_LENGTH} characters): "
    )
    if password != getpass("Same password again: "):
        sys.exit("The passwords don't match.")

    with SessionLocal() as db:
        try:
            service.create_admin(db, email, full_name, password)
        except service.WeakPassword:
            sys.exit(
                f"The password must be {service.MIN_PASSWORD_LENGTH} to "
                f"{service.MAX_PASSWORD_LENGTH} characters."
            )
        except service.EmailAlreadyUsed:
            sys.exit("An account with that email already exists.")
    print("Admin account created. You can log in now.")


if __name__ == "__main__":
    main()
