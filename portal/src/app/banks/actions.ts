"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

const UNAVAILABLE = "The service is unavailable. Try again soon.";

export type AddBankState = { error?: string; name?: string };

export async function addBank(
  _previous: AddBankState,
  form: FormData,
): Promise<AddBankState> {
  const name = String(form.get("name") ?? "").trim();

  const response = await callBackendAsUser("/banks", {
    method: "POST",
    body: { name },
  });
  if (response.status === 409) {
    return { name, error: "A bank with that name already exists." };
  }
  if (response.status === 422) {
    return { name, error: "Enter a name of up to 200 characters." };
  }
  if (!response.ok) return { name, error: UNAVAILABLE };

  refresh();
  return {};
}

export type InviteState = {
  error?: string;
  email?: string;
  fullName?: string;
  role?: string;
  /** Set when the invite worked. */
  token?: string;
};

export async function inviteUser(
  bankId: string,
  _previous: InviteState,
  form: FormData,
): Promise<InviteState> {
  const email = String(form.get("email") ?? "").trim();
  const fullName = String(form.get("full_name") ?? "").trim();
  const role = String(form.get("role") ?? "");
  const entered = { email, fullName, role };

  const response = await callBackendAsUser(
    `/banks/${encodeURIComponent(bankId)}/invites`,
    { method: "POST", body: { email, full_name: fullName, role } },
  );
  if (response.status === 409) {
    return { ...entered, error: "That email already has an account." };
  }
  if (response.status === 422) {
    return { ...entered, error: "Check the name and email address." };
  }
  if (!response.ok) return { ...entered, error: UNAVAILABLE };

  const { token } = await response.json();
  refresh();
  return { email, token };
}
