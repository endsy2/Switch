"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { roleNames } from "@/lib/roles";
import { inviteUser } from "./actions";
import { InviteLink } from "./invite-link";

export function InviteForm({ bankId }: { bankId: string }) {
  const [state, action, pending] = useActionState(
    inviteUser.bind(null, bankId),
    {},
  );

  return (
    <div className="mt-3 flex flex-col gap-4">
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
        <label className="text-sm font-medium">
          Role
          <select
            // Without a new key, React doesn't put the chosen role back.
            key={state.role}
            name="role"
            defaultValue={state.role ?? "bank_manager"}
            className={inputStyle}
          >
            <option value="bank_manager">{roleNames.bank_manager}</option>
            <option value="bank_staff">{roleNames.bank_staff}</option>
          </select>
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
