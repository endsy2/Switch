"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { dangerButtonStyle, inputStyle, mutedStyle } from "@/components/styles";
import type { DecisionState } from "./actions";
import { CancelButton } from "./cancel-button";

/** Asks why. Used to refuse a loan, and when an approved one didn't go ahead. */
export function ReasonForm({
  save,
  question,
  example,
  label,
  cancel,
}: {
  save: (previous: DecisionState, form: FormData) => Promise<DecisionState>;
  question: string;
  example: string;
  label: string;
  cancel: () => void;
}) {
  const [state, action, pending] = useActionState(save, {});

  return (
    <form action={action} className="flex flex-col gap-3">
      <label className="text-sm font-medium">
        {question}
        <input
          name="reason"
          defaultValue={state.reason}
          maxLength={200}
          required
          autoFocus
          placeholder={`Example: ${example}`}
          className={inputStyle}
        />
      </label>
      <p className={mutedStyle}>You can&apos;t change this later.</p>
      <FormError message={state.error} />
      <div className="flex gap-3">
        <button disabled={pending} className={dangerButtonStyle}>
          {pending ? "Saving..." : label}
        </button>
        <CancelButton cancel={cancel} pending={pending} />
      </div>
    </form>
  );
}
