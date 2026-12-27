export type Station = {
  id: string;
  name: string;
  address: string;
  latitude: number;
  longitude: number;
  power_kw: number;
  ccs2_ports: number;
  gbt_ports: number;
  type2_ports: number;
  /** US dollars as text, so it stays exact. */
  price_per_kwh: string | null;
  opening_hours: string | null;
  is_active: boolean;
};

/** How many cables of each shape a station has. */
export const portNames = {
  ccs2_ports: "CCS2",
  gbt_ports: "GB/T",
  type2_ports: "Type 2",
} as const;

export type PortField = keyof typeof portNames;

export const portFields = Object.keys(portNames) as PortField[];

export type Location = { latitude: number; longitude: number };

/** Reads what Google Maps copies, like "11.562108, 104.916012". */
export function readLocation(text: string): Location | null {
  const match = /^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$/.exec(text);
  return match && { latitude: Number(match[1]), longitude: Number(match[2]) };
}

export function mapsLink({ latitude, longitude }: Location): string {
  return `https://www.google.com/maps/search/?api=1&query=${latitude},${longitude}`;
}
