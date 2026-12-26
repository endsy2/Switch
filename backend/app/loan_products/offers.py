from decimal import Decimal

from app.loan_products.models import InterestType


def monthly_payment(
    loan: Decimal, yearly_rate: Decimal, months: int, interest_type: InterestType
) -> Decimal:
    """The same payment every month, for both types. A rate of 9.5 means 9.5%."""
    rate = yearly_rate / 100 / 12
    if interest_type == InterestType.FLAT:
        # Interest on the full loan every month, whatever is already paid back.
        return loan / months + loan * rate
    if rate == 0:
        return loan / months
    # Interest on what is still owed, evened out so nothing is owed at the end.
    return loan * rate / (1 - (1 + rate) ** -months)
