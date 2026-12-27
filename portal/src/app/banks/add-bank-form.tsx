"use client";

import { useSaveInDialog } from "@/components/form-dialog";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { addBank } from "./actions";

export function AddBankForm() {
  const [state, action, pending] = useSaveInDialog(addBank);

  return (
    <form action={action} className="mt-4 flex flex-col items-start gap-3">
      <label className="w-full text-sm font-medium">
        Bank name
        <input
          name="name"
          defaultValue={state.name}
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <FormError message={state.error} />
      <button disabled={pending} className={primaryButtonStyle}>
        {pending ? "Adding..." : "Add bank"}
      </button>
    </form>
  );
}
