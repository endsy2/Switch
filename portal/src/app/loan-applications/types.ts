import type { interestTypeNames } from "../loan-products/types";

export const statusNames = {
  waiting: "Waiting",
  approved: "Approved",
  refused: "Refused",
};

/** In the order they are shown. */
export const documentNames = {
  id_front: "ID card (front)",
  id_back: "ID card (back)",
  grab_income: "Grab income",
  driving_licence: "Driving licence",
  address_proof: "Family book or proof of address",
  bank_statement: "Bank statement",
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
  refusal_reason: string | null;
  /** Only for approved loans. The oldest ones don't have a meeting. */
  branch: { id: string; name: string } | null;
  meeting_at: string | null;
};
