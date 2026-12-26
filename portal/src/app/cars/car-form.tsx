"use client";

import { type ChangeEvent, useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { saveCar } from "./actions";
import type { Car } from "./types";

const MAX_PHOTO_BYTES = 5 * 1024 * 1024;

function checkPhotoSize(event: ChangeEvent<HTMLInputElement>) {
  const size = event.target.files?.[0]?.size ?? 0;
  event.target.setCustomValidity(
    size > MAX_PHOTO_BYTES ? "Choose a photo smaller than 5 MB." : "",
  );
  event.target.reportValidity();
}

/** Adds a new car, or edits the one it is given. */
export function CarForm({ car }: { car?: Car }) {
  const [state, action, pending] = useActionState(
    saveCar.bind(null, car?.id ?? null),
    {},
  );
  const values = state.values ?? car;

  return (
    <form action={action} className="mt-3 grid gap-3 sm:grid-cols-2">
      <label className="text-sm font-medium">
        Brand
        <input
          name="brand"
          defaultValue={values?.brand}
          placeholder="BYD"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Model
        <input
          name="model"
          defaultValue={values?.model}
          placeholder="Dolphin"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Year
        <input
          name="year"
          type="number"
          min={2000}
          max={2100}
          defaultValue={values?.year}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Price (US dollars)
        <input
          name="price"
          type="number"
          min={0.01}
          max={99999999.99}
          step={0.01}
          defaultValue={values?.price}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Official range (km)
        <input
          name="range_km"
          type="number"
          min={1}
          max={2000}
          defaultValue={values?.range_km}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Battery size (kWh, needed to show savings)
        <input
          name="battery_kwh"
          type="number"
          min={1}
          max={300}
          step={0.01}
          defaultValue={values?.battery_kwh ?? ""}
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        {car?.photo ? "Replace photo" : "Photo"} (optional, up to 5 MB)
        <input
          name="photo"
          type="file"
          accept="image/jpeg,image/png,image/webp"
          onChange={checkPhotoSize}
          className={`${inputStyle} py-1.5 text-sm font-normal`}
        />
      </label>
      <div className="flex flex-col items-start gap-2 sm:col-span-2">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : car ? "Save changes" : "Add car"}
          </button>
          <span
            role="status"
            className="text-sm text-green-700 dark:text-green-400"
          >
            {state.saved && !pending && (car ? "Saved." : "Car added.")}
          </span>
        </div>
      </div>
    </form>
  );
}
