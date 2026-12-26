import type { interestTypeNames } from "../loan-products/types";

export const statusNames = {
  waiting: "Waiting",
  approved: "Approved",
  refused: "Refused",
};

export type LoanApplication = {
  id: string;
  status: keyof typeof statusNames;
  driver: { full_name: string; phone: string };
  car: { brand: string; model: string; year: number };
  loan_product: { name: string };
  /** Dollars and percents come as text, so they stay exact. */
  price: string;
  deposit: string;
  loan_amount: string;
  interest_rate: string;
  interest_type: keyof typeof interestTypeNames;
  months: number;
  payment_per_month: string;
  monthly_income: number;
  created_at: string;
  /** These two are empty while the application is waiting. */
  decided_by: { full_name: string } | null;
  decided_at: string | null;
  refusal_reason: string | null;
};
