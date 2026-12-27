export const taskTypeNames = {
  trips: "Trips",
  distance: "Distance (km)",
};

export const rewardTypeNames = {
  percent: "% off one charge",
  dollars: "$ off one charge",
};

export type Task = {
  id: string;
  type: keyof typeof taskTypeNames;
  goal: number;
  reward_type: keyof typeof rewardTypeNames;
  /** Percent or dollars, as text so it stays exact. */
  reward_amount: string;
  /** The most dollars a percent can take off. Empty for dollars. */
  reward_max: string | null;
  /** Days in Cambodia, like "2027-01-31". */
  starts_on: string;
  ends_on: string;
  is_visible: boolean;
};

export type EvDriver = { id: string; full_name: string; phone: string };

/** What one driver drove on one day. */
export type DriverDay = {
  driver: EvDriver;
  day: string;
  trips: number;
  km: number;
  saved_by: { full_name: string } | null;
};

/** "Drive 500 km" */
export function taskName({ type, goal }: Task): string {
  return type === "trips" ? `Finish ${goal} trips` : `Drive ${goal} km`;
}

/** "20%" in big letters, and "off one charge, up to $2" below it. */
export function rewardParts(task: Task): { amount: string; rest: string } {
  return task.reward_type === "percent"
    ? {
        amount: `${Number(task.reward_amount)}%`,
        rest: `off one charge, up to ${dollars(task.reward_max)}`,
      }
    : { amount: dollars(task.reward_amount), rest: "off one charge" };
}

/** Today is a day in Cambodia, like "2027-01-31". */
export function taskStatus({ starts_on, ends_on }: Task, today: string) {
  if (starts_on > today) return "Not started";
  return ends_on < today ? "Ended" : "Running";
}

const dollarFormat = new Intl.NumberFormat("en-US", {
  style: "currency",
  currency: "USD",
  trailingZeroDisplay: "stripIfInteger",
});

function dollars(amount: string | null): string {
  return dollarFormat.format(Number(amount));
}
