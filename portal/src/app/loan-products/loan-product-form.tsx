"use client";

import { useActionState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  mutedStyle,
  primaryButtonStyle,
} from "@/components/styles";
import { saveLoanProduct } from "./actions";
import { type Bank, interestTypeNames, type LoanProduct } from "./types";

/** Edits the loan it is given, or adds a new one for one of the banks. */
export function LoanProductForm({
  product,
  banks = [],
}: {
  product?: LoanProduct;
  banks?: Bank[];
}) {
  const [state, action, pending] = useActionState(
    saveLoanProduct.bind(null, product?.id ?? null),
    {},
  );
  const values = state.values ?? product;
  const interestType = values?.interest_type ?? "declining";

  return (
    <form action={action} className="mt-3 grid gap-3 sm:grid-cols-2">
      {/* A loan can't move to another bank, so this isn't here when editing. */}
      {!product && (
        <label className="text-sm font-medium sm:col-span-2">
          Bank
          <select
            // Without a new key, React doesn't put the chosen bank back.
            key={state.bankId}
            name="bank_id"
            defaultValue={state.bankId ?? ""}
            required
            className={inputStyle}
          >
            <option value="" disabled>
              Choose a bank
            </option>
            {banks.map((bank) => (
              <option key={bank.id} value={bank.id}>
                {bank.name}
              </option>
            ))}
          </select>
        </label>
      )}
      <label className="text-sm font-medium sm:col-span-2">
        Name
        <input
          name="name"
          defaultValue={values?.name}
          placeholder="EV Driver Loan"
          maxLength={200}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Interest per year (%)
        <input
          name="interest_rate"
          type="number"
          min={0}
          max={100}
          step={0.01}
          defaultValue={values?.interest_rate}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Interest type
        <select
          // Without a new key, React doesn't put the chosen type back.
          key={interestType}
          name="interest_type"
          defaultValue={interestType}
          className={inputStyle}
        >
          <option value="declining">{interestTypeNames.declining}</option>
          <option value="flat">{interestTypeNames.flat}</option>
        </select>
      </label>
      <p className={`sm:col-span-2 ${mutedStyle}`}>
        Declining: interest on what is still owed. Flat: interest on the full
        amount for the whole loan.
      </p>
      <label className="text-sm font-medium">
        Shortest length (months)
        <input
          name="min_months"
          type="number"
          min={1}
          max={120}
          defaultValue={values?.min_months}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Longest length (months)
        <input
          name="max_months"
          type="number"
          min={1}
          max={120}
          defaultValue={values?.max_months}
          required
          className={inputStyle}
        />
      </label>
      <label className="text-sm font-medium">
        Minimum deposit (% of the car price)
        <input
          name="min_deposit_percent"
          type="number"
          min={0}
          max={99.99}
          step={0.01}
          defaultValue={values?.min_deposit_percent}
          required
          className={inputStyle}
        />
      </label>
      <div className="flex flex-col items-start gap-2 sm:col-span-2">
        <FormError message={state.error} />
        <div className="flex items-center gap-3">
          <button disabled={pending} className={primaryButtonStyle}>
            {pending ? "Saving..." : product ? "Save changes" : "Add loan"}
          </button>
          <span
            role="status"
            className="text-sm text-green-700 dark:text-green-400"
          >
            {state.saved && !pending && (product ? "Saved." : "Loan added.")}
          </span>
        </div>
      </div>
    </form>
  );
}
