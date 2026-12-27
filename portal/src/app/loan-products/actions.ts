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
};

/** Adds a loan to this bank, or changes the loan with this id. */
export async function saveLoanProduct(
  bankId: string,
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
  if (Number(values.min_months) > Number(values.max_months)) {
    return {
      values,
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
    return { values, error: "This bank already has a loan with that name." };
  }
  if (response.status === 422) {
    return { values, error: "Check the details and try again." };
  }
  if (!response.ok) {
    return { values, error: "The service is unavailable. Try again soon." };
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
