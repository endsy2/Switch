export const interestTypeNames = {
  declining: "Declining",
  flat: "Flat",
};

export type Bank = { id: string; name: string };

export type LoanProduct = {
  id: string;
  bank: Bank;
  name: string;
  /** Percent per year as text, so it stays exact. */
  interest_rate: string;
  interest_type: keyof typeof interestTypeNames;
  min_months: number;
  max_months: number;
  min_deposit_percent: string;
  is_active: boolean;
};
