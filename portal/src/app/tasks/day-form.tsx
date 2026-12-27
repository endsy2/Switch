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
    <form
      action={action}
      className="mt-4 grid grid-cols-2 items-end gap-3 xl:grid-cols-[2fr_1.2fr_1fr_1fr_auto]"
    >
      <label className="text-sm font-medium">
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
      <label className="text-sm font-medium">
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
      <label className="text-sm font-medium">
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
      <label className="text-sm font-medium">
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
      <button disabled={pending} className={primaryButtonStyle}>
        {pending ? "Saving..." : "Save day"}
      </button>
      <div className="col-span-full">
        <FormError message={state.error} />
        <p role="status" className="text-sm font-medium text-good empty:hidden">
          {state.saved && !pending && "Saved."}
        </p>
      </div>
    </form>
  );
}
