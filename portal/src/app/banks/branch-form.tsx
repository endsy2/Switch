"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  mutedStyle,
  primaryButtonStyle,
} from "@/components/styles";
import { saveBranch } from "./actions";
import type { Branch } from "./types";

/** Edits the branch it is given, or adds a new one to this bank. */
export function BranchForm({
  bankId,
  branch,
}: {
  bankId: string;
  branch?: Branch;
}) {
  const [state, action, pending] = useActionState(
    saveBranch.bind(null, bankId, branch?.id ?? null),
    {},
  );
  const values = state.values ?? branch;

  return (
    <form action={action} className="mt-3 grid gap-3 sm:grid-cols-2">
      <label className="text-sm font-medium">
        Name
        <input
          name="name"
          defaultValue={values?.name}
          placeholder="Toul Kork"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Phone
        <input
          name="phone"
          type="tel"
          defaultValue={values?.phone}
          placeholder="023 123 456"
          maxLength={30}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-2">
        Address
        <input
          name="address"
          defaultValue={values?.address}
          placeholder="Street 315, Toul Kork, Phnom Penh"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium sm:col-span-2">
        Google Maps link (optional)
        <input
          name="maps_url"
          type="url"
          defaultValue={values?.maps_url ?? ""}
          placeholder="https://maps.app.goo.gl/..."
          maxLength={2000}
          className={inputStyle}
        />
      </label>
      <div className="flex flex-col gap-3 sm:col-span-2">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : branch ? "Save" : "Add branch"}
          </button>
          {state.saved && !pending && (
            <span role="status" className={mutedStyle}>
              Saved
            </span>
          )}
        </div>
      </div>
    </form>
  );
}
