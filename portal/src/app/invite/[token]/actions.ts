"use server";

import { callBackend } from "@/lib/api";

export type PasswordState = { error?: string; done?: boolean };

export async function choosePassword(
  token: string,
  _previous: PasswordState,
  form: FormData,
): Promise<PasswordState> {
  const password = String(form.get("password") ?? "");
  if (password !== String(form.get("repeat") ?? "")) {
    return { error: "The passwords don't match." };
  }

  const response = await callBackend("/auth/invites/accept", {
    method: "POST",
    body: { token, password },
  });
  if (response.status === 404) {
    return { error: "This link has expired or was already used." };
  }
  if (response.status === 422) {
    return { error: "Use a password of 12 to 128 characters." };
  }
  if (!response.ok) {
    return { error: "The service is unavailable. Try again soon." };
  }
  return { done: true };
}
