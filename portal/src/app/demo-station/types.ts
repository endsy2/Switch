/** The pretend car charges much faster than a real one. */
export const CHARGING_SECONDS = 10;

/** One car at the pretend station. */
export type Charge = {
  id: string;
  bill_number: number;
  station: { id: string; name: string };
  kwh: string;
  total: string;
  /** Both empty until someone scans the QR code. */
  started_at: string | null;
  seconds_charging: number | null;
  /** Empty until a driver taps Switch. */
  payment_id: string | null;
  paid_at: string | null;
  created_at: string;
};

export function isFinished(charge: Charge): boolean {
  return (charge.seconds_charging ?? 0) >= CHARGING_SECONDS;
}
