"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { addBank } from "./actions";

export function AddBankForm() {
  const [state, action, pending] = useActionState(addBank, {});

  return (
    <form action={action} className="flex flex-col gap-2">
      <div className="flex items-end gap-3">
        <label className="flex-1 text-sm font-medium">
          Bank name
          <input
            name="name"
            defaultValue={state.name}
            maxLength={200}
            required
            className={inputStyle}
          />
        </label>
        <button disabled={pending} className={primaryButtonStyle}>
          {pending ? "Adding..." : "Add bank"}
        </button>
      </div>
      <FormError message={state.error} />
    </form>
  );
}
