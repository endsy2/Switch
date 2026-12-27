import type { interestTypeNames } from "../loan-products/types";

export const statusNames = {
  waiting: "Waiting",
  approved: "Approved",
  refused: "Refused",
  // After the meeting.
  started: "Loan started",
  cancelled: "Didn't go ahead",
};

/** In the order they are shown. */
export const documentNames = {
  id_card: "ID card",
  grab_income: "Grab income",
  driving_licence: "Driving licence",
  address_proof: "Family book or proof of address",
};

export type SentDocument = { id: string; kind: keyof typeof documentNames };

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
  /** Empty if it was sent before drivers could add documents. */
  documents: SentDocument[];
  created_at: string;
  /** These two are empty while the application is waiting. */
  decided_by: { full_name: string } | null;
  decided_at: string | null;
  /** Who saved what happened after the meeting. Empty until then. */
  closed_by: { full_name: string } | null;
  closed_at: string | null;
  /** Why the bank refused, or why the loan didn't go ahead. */
  refusal_reason: string | null;
  /** Booked when a loan is approved. The oldest ones don't have a meeting. */
  branch: { id: string; name: string } | null;
  meeting_at: string | null;
};

/** "BYD Seagull 2025" */
export function carName({ brand, model, year }: LoanApplication["car"]) {
  return `${brand} ${model} ${year}`;
}

const dollarFormat = new Intl.NumberFormat("en-US", {
  style: "currency",
  currency: "USD",
  trailingZeroDisplay: "stripIfInteger",
});

/** "$10,000", or "$251.23" when there are cents. */
export function dollars(amount: string | number): string {
  return dollarFormat.format(Number(amount));
}
