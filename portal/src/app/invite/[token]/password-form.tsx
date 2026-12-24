"use client";

import Link from "next/link";
import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import { inputStyle, primaryButtonStyle } from "@/components/styles";
import { choosePassword, type PasswordState } from "./actions";

export function PasswordForm({
  token,
  email,
}: {
  token: string;
  email: string;
}) {
  const [state, action, pending] = useActionState<PasswordState, FormData>(
    choosePassword.bind(null, token),
    {},
  );

  if (state.done) {
    return (
      <p role="status">
        Your password is saved.{" "}
        <Link href="/login" className="font-medium underline">
          Log in
        </Link>
      </p>
    );
  }

  return (
    <form action={action} className="flex flex-col gap-4">
      <label className="text-sm font-medium">
        Email
        <input
          type="email"
          autoComplete="username"
          value={email}
          readOnly
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Password (at least 12 characters)
        <input
          name="password"
          type="password"
          autoComplete="new-password"
          minLength={12}
          maxLength={128}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Same password again
        <input
          name="repeat"
          type="password"
          autoComplete="new-password"
          maxLength={128}
          required
          className={inputStyle}
        />
      </label>
      <FormError message={state.error} />
      <button disabled={pending} className={primaryButtonStyle}>
        {pending ? "Saving..." : "Save password"}
      </button>
    </form>
  );
}
