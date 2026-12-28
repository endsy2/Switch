"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { primaryButtonStyle } from "@/components/styles";
import { newCharge } from "./actions";

export function NewChargeButton() {
  const [state, action, isPending] = useActionState(newCharge, {});

  return (
    <form action={action} className="flex flex-col items-center gap-3">
      <button disabled={isPending} className={primaryButtonStyle}>
        New charge
      </button>
      <FormError message={state.error} />
    </form>
  );
}
