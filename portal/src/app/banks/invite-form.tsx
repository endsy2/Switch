"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { inviteUser } from "./actions";
import { InviteLink } from "./invite-link";

export function InviteForm({ bankId }: { bankId: string }) {
  const [state, action, pending] = useActionState(
    inviteUser.bind(null, bankId),
    {},
  );

  return (
    <div className="mt-4 flex flex-col gap-4">
      {state.token && state.email && (
        <InviteLink key={state.token} token={state.token} email={state.email} />
      )}
      <form action={action} className="flex flex-col gap-3">
        <label className="text-sm font-medium">
          Full name
          <input
            name="full_name"
            defaultValue={state.fullName}
            maxLength={200}
            required
            className={inputStyle}
          />
        </label>
        <label className="text-sm font-medium">
          Email
          <input
            name="email"
            type="email"
            defaultValue={state.token ? undefined : state.email}
            required
            className={inputStyle}
          />
        </label>
        <FormError message={state.error} />
        <button
          disabled={pending}
          className={`self-start ${primaryButtonStyle}`}
        >
          {pending ? "Creating..." : "Create invite link"}
        </button>
      </form>
    </div>
  );
}
