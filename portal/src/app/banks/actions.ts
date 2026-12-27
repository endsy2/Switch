"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

const UNAVAILABLE = "The service is unavailable. Try again soon.";

export type AddBankState = { error?: string; saved?: boolean; name?: string };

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
  return { saved: true };
}

export type InviteState = {
  error?: string;
  email?: string;
  fullName?: string;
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
  const entered = { email, fullName };

  const response = await callBackendAsUser(
    `/banks/${encodeURIComponent(bankId)}/invites`,
    { method: "POST", body: { email, full_name: fullName } },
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

export type BranchFormState = {
  error?: string;
  saved?: boolean;
  /** What was typed, so it isn't lost after an error. */
  values?: { name: string; address: string; phone: string; maps_url: string };
};

/** Adds a branch to this bank, or changes the branch with this id. */
export async function saveBranch(
  bankId: string,
  branchId: string | null,
  _previous: BranchFormState,
  form: FormData,
): Promise<BranchFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    name: read("name"),
    address: read("address"),
    phone: read("phone"),
    maps_url: read("maps_url"),
  };
  // The link is optional: null means it was left empty.
  const details = { ...values, maps_url: values.maps_url || null };

  const response = branchId
    ? await callBackendAsUser(`/branches/${encodeURIComponent(branchId)}`, {
        method: "PATCH",
        body: details,
      })
    : await callBackendAsUser("/branches", {
        method: "POST",
        body: { ...details, bank_id: bankId },
      });
  if (response.status === 409) {
    return { values, error: "This bank already has a branch with that name." };
  }
  if (response.status === 422) {
    return {
      values,
      error: "Check the phone number and the Google Maps link.",
    };
  }
  if (!response.ok) return { values, error: UNAVAILABLE };

  refresh();
  return { saved: true };
}

export async function setBranchVisible(
  branchId: string,
  visible: boolean,
): Promise<void> {
  const response = await callBackendAsUser(
    `/branches/${encodeURIComponent(branchId)}`,
    { method: "PATCH", body: { is_active: visible } },
  );
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  refresh();
}
