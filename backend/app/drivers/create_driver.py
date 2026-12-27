"""Create a driver account: python -m app.drivers.create_driver"""

import sys
from getpass import getpass

from app.auth.service import MAX_PASSWORD_LENGTH, MIN_PASSWORD_LENGTH, WeakPassword
from app.database import SessionLocal
from app.drivers import service
from app.drivers.schemas import normalize_phone


def main() -> None:
    try:
        phone = normalize_phone(input("Phone number: "))
    except ValueError as error:
        sys.exit(f"{error}.")
    full_name = input("Full name: ").strip()
    if not full_name:
        sys.exit("The name can't be empty.")
    # Later, Grab can tell us this.
    answer = input("Has an EV? (y/n): ").strip().lower()
    if answer not in ("y", "n"):
        sys.exit("Type y or n.")
    password = getpass(f"Password (at least {MIN_PASSWORD_LENGTH} characters): ")
    if password != getpass("Same password again: "):
        sys.exit("The passwords don't match.")

    with SessionLocal() as db:
        try:
            service.create_driver(db, phone, full_name, password, has_ev=answer == "y")
        except WeakPassword:
            sys.exit(
                f"The password must be {MIN_PASSWORD_LENGTH} to "
                f"{MAX_PASSWORD_LENGTH} characters."
            )
        except service.PhoneAlreadyUsed:
            sys.exit("A driver with that phone number already exists.")
    print("Driver account created. They can log in now.")


if __name__ == "__main__":
    main()
