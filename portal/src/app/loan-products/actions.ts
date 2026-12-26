"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

export type LoanProductFormState = {
  error?: string;
  saved?: boolean;
  /** What was typed, so it isn't lost after an error. */
  values?: {
    name: string;
    interest_rate: string;
    interest_type: string;
    min_months: string;
    max_months: string;
    min_deposit_percent: string;
  };
  /** The bank that was chosen for a new loan. */
  bankId?: string;
};

/** Adds a loan, or changes the one with this id. */
export async function saveLoanProduct(
  productId: string | null,
  _previous: LoanProductFormState,
  form: FormData,
): Promise<LoanProductFormState> {
  const read = (name: string) => String(form.get(name) ?? "").trim();
  const values = {
    name: read("name"),
    interest_rate: read("interest_rate"),
    interest_type: read("interest_type"),
    min_months: read("min_months"),
    max_months: read("max_months"),
    min_deposit_percent: read("min_deposit_percent"),
  };
  const bankId = read("bank_id");
  const entered = { values, bankId };
  if (Number(values.min_months) > Number(values.max_months)) {
    return {
      ...entered,
      error: "The shortest length can't be longer than the longest.",
    };
  }

  const response = productId
    ? await callBackendAsUser(
        `/loan-products/${encodeURIComponent(productId)}`,
        { method: "PATCH", body: values },
      )
    : await callBackendAsUser("/loan-products", {
        method: "POST",
        body: { ...values, bank_id: bankId },
      });
  if (response.status === 409) {
    return {
      ...entered,
      error: "This bank already has a loan with that name.",
    };
  }
  if (response.status === 422) {
    return { ...entered, error: "Check the details and try again." };
  }
  if (!response.ok) {
    return { ...entered, error: "The service is unavailable. Try again soon." };
  }

  refresh();
  return { saved: true };
}

export async function setLoanProductVisible(
  productId: string,
  visible: boolean,
): Promise<void> {
  const response = await callBackendAsUser(
    `/loan-products/${encodeURIComponent(productId)}`,
    { method: "PATCH", body: { is_active: visible } },
  );
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  refresh();
}
