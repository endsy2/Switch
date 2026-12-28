// PRETEND: only for the demo. At a real station, the charger does this.
"use server";

import { redirect } from "next/navigation";
import { callBackendAsUser } from "@/lib/auth";
import { startCharge } from "./data";
import type { Charge } from "./types";

export type NewChargeState = { error?: string };

/** Public on purpose: whoever scans the QR code starts the charging. */
export async function start(id: string): Promise<void> {
  await startCharge(id);
}

/** As if a car was just plugged in. The backend allows only admins. */
export async function newCharge(): Promise<NewChargeState> {
  const response = await callBackendAsUser("/demo-station/charges", {
    method: "POST",
  });
  if (response.status === 409) {
    return { error: "Add a charging station with a price first." };
  }
  if (!response.ok) return { error: "Something went wrong. Try again." };

  const charge: Charge = await response.json();
  redirect(`/demo-station?charge=${charge.id}`);
}
