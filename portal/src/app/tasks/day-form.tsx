"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { saveDay } from "./actions";
import type { EvDriver } from "./types";

/** Types what a driver drove on one day, until Grab gives us these numbers. */
export function DayForm({
  drivers,
  today,
}: {
  drivers: EvDriver[];
  today: string;
}) {
  const [state, action, pending] = useActionState(saveDay, {});
  const { values } = state;

  return (
    <form action={action} className="mt-3 grid gap-3 sm:grid-cols-6">
      <label className="text-sm font-medium sm:col-span-4">
        Driver
        <select
          // Without a new key, React doesn't put the chosen driver back.
          key={values?.driver_id}
          name="driver_id"
          defaultValue={values?.driver_id ?? ""}
          required
          className={inputStyle}
        >
          <option value="" disabled>
            Choose a driver
          </option>
          {drivers.map((driver) => (
            <option key={driver.id} value={driver.id}>
              {driver.full_name} · {driver.phone}
            </option>
          ))}
        </select>
      </label>
      <label className="text-sm font-medium sm:col-span-2">
        Day
        <input
          name="day"
          type="date"
          max={today}
          defaultValue={values?.day ?? today}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-3">
        Trips
        <input
          name="trips"
          type="number"
          min={0}
          max={200}
          defaultValue={values?.trips}
          placeholder="12"
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-3">
        Km
        <input
          name="km"
          type="number"
          min={0}
          max={2000}
          defaultValue={values?.km}
          placeholder="140"
          required
          className={inputStyle}
        />
      </label>
      <div className="flex flex-col items-start gap-2 sm:col-span-6">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : "Save day"}
          </button>
          <span
            role="status"
            className="text-sm text-green-700 dark:text-green-400"
          >
            {state.saved && !pending && "Saved."}
          </span>
        </div>
      </div>
    </form>
  );
}
