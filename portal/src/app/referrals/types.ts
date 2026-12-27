type Person = { id: string; full_name: string };

/** One friend whose loan started, so the driver gets the dollars. */
export type Referral = {
  driver: Person;
  friend: Person;
  loan_started_at: string;
};

export type Referrals = {
  dollars_per_friend: number;
  /** Newest first. */
  referrals: Referral[];
};
