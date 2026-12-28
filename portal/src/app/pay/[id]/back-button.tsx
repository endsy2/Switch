"use client";

import { primaryButtonStyle } from "@/components/styles";

/** Goes to the page they came from, because we don't know the station's address. */
export function BackButton() {
  return (
    <button
      type="button"
      onClick={() => window.history.back()}
      className={primaryButtonStyle}
    >
      Back to the station
    </button>
  );
}
