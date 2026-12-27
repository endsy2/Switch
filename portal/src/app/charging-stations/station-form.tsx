"use client";

import { useActionState, useRef, useState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  mutedStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { saveStation } from "./actions";
import {
  mapsLink,
  portFields,
  portNames,
  readLocation,
  type Station,
} from "./types";

/** Adds a new station, or edits the one it is given. */
export function StationForm({ station }: { station?: Station }) {
  const [state, action, pending] = useActionState(
    saveStation.bind(null, station?.id ?? null),
    {},
  );
  const values =
    state.values ??
    (station && {
      ...station,
      location: `${station.latitude}, ${station.longitude}`,
    });

  return (
    <form action={action} className="mt-3 grid gap-3 sm:grid-cols-6">
      <label className="text-sm font-medium sm:col-span-3">
        Name
        <input
          name="name"
          defaultValue={values?.name}
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-3">
        Address
        <input
          name="address"
          defaultValue={values?.address}
          placeholder="Street 271, Phnom Penh"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <LocationInput defaultValue={values?.location} />
      {portFields.map((field) => (
        <label key={field} className="text-sm font-medium sm:col-span-2">
          {portNames[field]} ports
          <input
            name={field}
            type="number"
            min={0}
            max={100}
            defaultValue={values?.[field] ?? 0}
            required
            className={inputStyle}
          />
        </label>
      ))}
      <label className="text-sm font-medium sm:col-span-2">
        Fastest charger (kW)
        <input
          name="power_kw"
          type="number"
          min={1}
          max={1000}
          defaultValue={values?.power_kw}
          placeholder="60"
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-2">
        Price per kWh ($, optional)
        <input
          name="price_per_kwh"
          type="number"
          min={0.0001}
          max={10}
          step={0.0001}
          defaultValue={values?.price_per_kwh ?? ""}
          placeholder="0.34"
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-2">
        Opening hours (optional)
        <input
          name="opening_hours"
          defaultValue={values?.opening_hours ?? ""}
          placeholder="Open 24 hours"
          maxLength={200}
          className={inputStyle}
        />
      </label>
      <div className="flex flex-col items-start gap-2 sm:col-span-6">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : station ? "Save changes" : "Add station"}
          </button>
          <span
            role="status"
            className="text-sm text-green-700 dark:text-green-400"
          >
            {state.saved && !pending && (station ? "Saved." : "Station added.")}
          </span>
        </div>
      </div>
    </form>
  );
}

/** Where the pin goes, with a button to look at it before saving. */
function LocationInput({ defaultValue }: { defaultValue?: string }) {
  const input = useRef<HTMLInputElement>(null);
  const [error, setError] = useState<string>();

  function check() {
    const location = readLocation(input.current?.value ?? "");
    setError(location ? undefined : "Paste the two numbers first.");
    if (location) window.open(mapsLink(location), "_blank", "noopener");
  }

  return (
    <div className="flex flex-col gap-1 sm:col-span-6">
      <div className="flex items-end gap-3">
        <label className="flex-1 text-sm font-medium">
          Location
          <input
            ref={input}
            name="location"
            defaultValue={defaultValue}
            placeholder="11.562108, 104.916012"
            maxLength={100}
            required
            className={inputStyle}
          />
        </label>
        <button type="button" onClick={check} className={secondaryButtonStyle}>
          Check on Google Maps
        </button>
      </div>
      <p className={mutedStyle}>
        In Google Maps on a computer, right-click the station and click the two
        numbers to copy them.
      </p>
      <FormError message={error} />
    </div>
  );
}
