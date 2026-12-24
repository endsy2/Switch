import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { callBackendAsUser, requireUser } from "@/lib/auth";
import { setLoanProductVisible } from "./actions";
import { LoanProductForm } from "./loan-product-form";
import { interestTypeNames, type LoanProduct } from "./types";

export const metadata: Metadata = { title: "Loan products | Switch portal" };

export default function LoanProductsPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <LoanProducts />
      </Suspense>
    </main>
  );
}

async function LoanProducts() {
  const user = await requireUser();
  const response = await callBackendAsUser("/loan-products");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  const products: LoanProduct[] = await response.json();
  // The backend enforces this too. Here it only decides which buttons to show.
  const canEdit = user.role === "bank_manager";

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Loan products</h1>
      <p className={`mt-1 mb-4 ${mutedStyle}`}>
        {user.bank ? `Loans from ${user.bank.name}` : "Loans from every bank"}
        {!canEdit && ". Only bank managers can change them."}
      </p>
      {canEdit && (
        <details>
          <summary className="cursor-pointer font-medium">Add a loan</summary>
          <LoanProductForm />
        </details>
      )}
      {products.length === 0 && (
        <p className={`mt-8 ${mutedStyle}`}>No loans yet.</p>
      )}
      <ul className="mt-8 flex flex-col gap-4">
        {products.map((product) => (
          <li
            key={product.id}
            className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700"
          >
            <div className="flex items-start justify-between gap-4">
              <div className="min-w-0">
                {!user.bank && (
                  <p className={mutedStyle}>{product.bank.name}</p>
                )}
                <h2 className="text-lg font-semibold break-words">
                  {product.name}
                </h2>
                <p>
                  {Number(product.interest_rate)}% per year,{" "}
                  {interestTypeNames[product.interest_type].toLowerCase()}
                </p>
                <p className={mutedStyle}>
                  {product.min_months} to {product.max_months} months · Deposit
                  from {Number(product.min_deposit_percent)}% ·{" "}
                  {product.is_active ? "Visible" : "Hidden"}
                </p>
              </div>
              {canEdit && (
                <form
                  action={setLoanProductVisible.bind(
                    null,
                    product.id,
                    !product.is_active,
                  )}
                >
                  <button className={secondaryButtonStyle}>
                    {product.is_active ? "Hide" : "Show"}
                  </button>
                </form>
              )}
            </div>
            {canEdit && (
              <details className="mt-3">
                <summary className="cursor-pointer text-sm font-medium">
                  Edit
                </summary>
                <LoanProductForm product={product} />
              </details>
            )}
          </li>
        ))}
      </ul>
    </>
  );
}
