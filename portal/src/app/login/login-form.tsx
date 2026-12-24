"use client";

import { useActionState } from "react";
import { login, type LoginState } from "../actions";

const inputStyle =
  "mt-1 w-full rounded-md border border-zinc-400 bg-transparent px-3 py-2 dark:border-zinc-600";

export function LoginForm() {
  const [state, action, pending] = useActionState<LoginState, FormData>(
    login,
    {},
  );

  return (
    <form action={action} className="flex flex-col gap-4">
      <label className="text-sm font-medium">
        Email
        <input
          name="email"
          type="email"
          autoComplete="username"
          defaultValue={state.email}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Password
        <input
          name="password"
          type="password"
          autoComplete="current-password"
          maxLength={128}
          required
          className={inputStyle}
        />
      </label>
      <p role="alert" className="text-sm text-red-700 empty:hidden dark:text-red-400">
        {state.error}
      </p>
      <button
        disabled={pending}
        className="rounded-md bg-green-700 px-4 py-2 font-medium text-white hover:bg-green-800 disabled:opacity-60"
      >
        {pending ? "Logging in..." : "Log in"}
      </button>
    </form>
  );
}
