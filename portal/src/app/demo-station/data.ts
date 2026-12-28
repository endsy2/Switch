// PRETEND: only for the demo. A real station does this on its own server.
import "server-only";
import { callBackend } from "@/lib/api";
import type { Charge } from "./types";

/** Calls the backend as the station, with its secret key. */
async function callAsStation<Data>(
  path: string,
  method: "GET" | "POST" | "PATCH",
  body?: unknown,
): Promise<Data> {
  const key = process.env.STATION_KEY;
  if (!key) throw new Error("Add STATION_KEY to .env");
  const response = await callBackend(path, { method, body, token: key });
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  return response.json();
}

function updateCharge(
  charge: Charge,
  changes: Partial<Pick<Charge, "payment_id" | "paid_at">>,
): Promise<Charge> {
  return callAsStation(`/demo-station/charges/${charge.id}`, "PATCH", changes);
}

/**
 * The station's own row. If a driver tapped Switch, it first asks Switch whether the
 * bill is paid, and then marks its own row.
 */
export async function getCharge(id: string): Promise<Charge | null> {
  const response = await callBackend(
    `/demo-station/charges/${encodeURIComponent(id)}`,
  );
  if (response.status === 404 || response.status === 422) return null;
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  const charge: Charge = await response.json();
  if (!charge.payment_id || charge.paid_at) return charge;

  const bill = await callAsStation<{ paid_at: string | null }>(
    `/station/bills/${charge.payment_id}`,
    "GET",
  );
  return bill.paid_at
    ? updateCharge(charge, { paid_at: bill.paid_at })
    : charge;
}

/** The car starts charging. Only the first time: after that, nothing changes. */
export async function startCharge(id: string): Promise<void> {
  await callAsStation(
    `/demo-station/charges/${encodeURIComponent(id)}/start`,
    "POST",
  );
}

/** Sends the bill to Switch. Returns the link that opens it in the driver app. */
export async function sendToSwitch(charge: Charge): Promise<string> {
  const bill = await callAsStation<{ id: string; link: string }>(
    "/station/bills",
    "POST",
    {
      station_id: charge.station.id,
      bill_number: String(charge.bill_number),
      kwh: charge.kwh,
      total: charge.total,
    },
  );
  await updateCharge(charge, { payment_id: bill.id });
  return bill.link;
}
