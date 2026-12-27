"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";
import { readLocation } from "./types";

export type StationFormState = {
  error?: string;
  saved?: boolean;
  /** What was typed, so it isn't lost after an error. */
  values?: {
    name: string;
    address: string;
    location: string;
    power_kw: string;
    ccs2_ports: string;
    gbt_ports: string;
    type2_ports: string;
    price_per_kwh: string;
    opening_hours: string;
  };
};

/** Adds a station, or changes the station with this id. */
export async function saveStation(
  stationId: string | null,
  _previous: StationFormState,
  form: FormData,
): Promise<StationFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    name: read("name"),
    address: read("address"),
    location: read("location"),
    power_kw: read("power_kw"),
    ccs2_ports: read("ccs2_ports"),
    gbt_ports: read("gbt_ports"),
    type2_ports: read("type2_ports"),
    price_per_kwh: read("price_per_kwh"),
    opening_hours: read("opening_hours"),
  };
  const location = readLocation(values.location);
  if (!location) {
    return {
      values,
      error: "The location must be two numbers, like 11.562108, 104.916012.",
    };
  }
  const ports = {
    ccs2_ports: Number(values.ccs2_ports),
    gbt_ports: Number(values.gbt_ports),
    type2_ports: Number(values.type2_ports),
  };
  if (Object.values(ports).every((count) => count === 0)) {
    return { values, error: "Add at least one port." };
  }

  const response = await callBackendAsUser(
    stationId
      ? `/charging-stations/${encodeURIComponent(stationId)}`
      : "/charging-stations",
    {
      method: stationId ? "PUT" : "POST",
      body: {
        name: values.name,
        address: values.address,
        ...location,
        power_kw: values.power_kw,
        ...ports,
        // These two are optional: null means they were left empty.
        price_per_kwh: values.price_per_kwh || null,
        opening_hours: values.opening_hours || null,
      },
    },
  );
  if (response.status === 409) {
    return {
      values,
      error: "A station with that name and address already exists.",
    };
  }
  if (response.status === 422) {
    const { detail } = await response.json();
    const wrongPlace =
      Array.isArray(detail) &&
      detail.some(({ loc }) => /latitude|longitude/.test(String(loc)));
    return {
      values,
      error: wrongPlace
        ? "That location isn't in Cambodia. Are the two numbers swapped?"
        : "Check the details and try again.",
    };
  }
  if (!response.ok) {
    return { values, error: "The service is unavailable. Try again soon." };
  }

  refresh();
  return { saved: true };
}

export async function setStationVisible(
  stationId: string,
  visible: boolean,
): Promise<void> {
  const response = await callBackendAsUser(
    `/charging-stations/${encodeURIComponent(stationId)}/visibility`,
    { method: "PUT", body: { is_active: visible } },
  );
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  refresh();
}
