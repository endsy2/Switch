"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

const UNAVAILABLE = "The service is unavailable. Try again soon.";

export type CarFormState = {
  error?: string;
  saved?: boolean;
  /** What was typed, so it isn't lost after an error. */
  values?: {
    brand: string;
    model: string;
    year: string;
    price: string;
    range_km: string;
    battery_kwh: string;
  };
};

/** Adds a car, or changes the car with this id. */
export async function saveCar(
  carId: string | null,
  _previous: CarFormState,
  form: FormData,
): Promise<CarFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    brand: read("brand"),
    model: read("model"),
    year: read("year"),
    price: read("price"),
    range_km: read("range_km"),
    battery_kwh: read("battery_kwh"),
  };

  const response = await callBackendAsUser(
    carId ? `/cars/${encodeURIComponent(carId)}` : "/cars",
    {
      method: carId ? "PATCH" : "POST",
      // The battery size is optional: null means it was left empty.
      body: { ...values, battery_kwh: values.battery_kwh || null },
    },
  );
  if (response.status === 409) {
    return {
      values,
      error: "A car with that brand, model and year already exists.",
    };
  }
  if (response.status === 422) {
    return { values, error: "Check the details and try again." };
  }
  if (!response.ok) return { values, error: UNAVAILABLE };

  const photo = form.get("photo");
  if (photo instanceof File && photo.size > 0) {
    const { id } = await response.json();
    const upload = new FormData();
    upload.set("photo", photo);
    const result = await callBackendAsUser(`/cars/${id}/photo`, {
      method: "PUT",
      body: upload,
    });
    if (!result.ok) {
      refresh();
      const reason =
        result.status === 413
          ? "It's larger than 5 MB."
          : result.status === 422
            ? "It isn't a JPEG, PNG or WebP picture."
            : "Try again soon.";
      return {
        error: `The car was saved, but not the photo. ${reason} Use Edit on the car to add it.`,
      };
    }
  }

  refresh();
  return { saved: true };
}

export async function setCarVisible(
  carId: string,
  visible: boolean,
): Promise<void> {
  const response = await callBackendAsUser(
    `/cars/${encodeURIComponent(carId)}`,
    { method: "PATCH", body: { is_active: visible } },
  );
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  refresh();
}
