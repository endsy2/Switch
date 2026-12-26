export type Car = {
  id: string;
  brand: string;
  model: string;
  year: number;
  /** US dollars as text, so no cents are lost. */
  price: string;
  range_km: number;
  /** Without it, drivers see no savings for this car. */
  battery_kwh: string | null;
  photo: string | null;
  is_active: boolean;
};
