import type { Metadata } from "next";
import { FormDialog } from "@/components/form-dialog";
import { PageTitle } from "@/components/page-title";
import { Pill } from "@/components/pill";
import { Shell } from "@/components/shell";
import {
  cardStyle,
  mutedStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { loadAsUser, requireUser } from "@/lib/auth";
import { setLoanProductVisible } from "./actions";
import { LoanProductForm } from "./loan-product-form";
import { type Bank, interestTypeNames, type LoanProduct } from "./types";

export const metadata: Metadata = { title: "Loan products | Switch portal" };

export default function LoanProductsPage() {
  return (
    <Shell>
      <LoanProducts />
    </Shell>
  );
}

async function LoanProducts() {
  const user = await requireUser();
  // Bank staff only see their own loans. The backend enforces that, and that only
  // the admin can change them.
  return user.bank ? <OwnLoans bank={user.bank} /> : <EveryBank />;
}

async function OwnLoans({ bank }: { bank: Bank }) {
  const products = await loadAsUser<LoanProduct[]>("/loan-products");

  return (
    <>
      <PageTitle
        title="Loan products"
        note={`Loans from ${bank.name}. Ask Switch if something needs to change.`}
      />
      <Loans products={products} canEdit={false} />
    </>
  );
}

/** For the admin: one block for each bank, also when it has no loans yet. */
async function EveryBank() {
  const [banks, products] = await Promise.all([
    loadAsUser<Bank[]>("/banks"),
    loadAsUser<LoanProduct[]>("/loan-products"),
  ]);

  return (
    <>
      <PageTitle title="Loan products" note="Loans from every bank" />
      {banks.length === 0 && (
        <p className={mutedStyle}>No banks yet. Add one on the Banks page.</p>
      )}
      <ul className="flex flex-col gap-4">
        {banks.map((bank) => (
          <li key={bank.id} className={cardStyle}>
            <div className="mb-4 flex items-center justify-between gap-4">
              <h2 className="min-w-0 text-xl font-bold break-words">
                {bank.name}
              </h2>
              <FormDialog
                label="Add a loan"
                title={`Add a loan for ${bank.name}`}
              >
                <LoanProductForm bankId={bank.id} />
              </FormDialog>
            </div>
            <Loans
              products={products.filter(
                (product) => product.bank.id === bank.id,
              )}
              canEdit
            />
          </li>
        ))}
      </ul>
    </>
  );
}

function Loans({
  products,
  canEdit,
}: {
  products: LoanProduct[];
  canEdit: boolean;
}) {
  if (products.length === 0) {
    return <p className={mutedStyle}>No loans yet.</p>;
  }
  return (
    <ul className="grid gap-4 md:grid-cols-2">
      {products.map((product) => (
        <li key={product.id} className="flex flex-col rounded-2xl bg-box p-5">
          <div className="flex items-start justify-between gap-3">
            <h3 className="min-w-0 text-lg font-semibold break-words">
              {product.name}
            </h3>
            {!product.is_active && <Pill color="grey">Hidden</Pill>}
          </div>
          <p className="font-semibold text-muted">
            <span className="text-4xl font-bold tracking-tight text-ink">
              {Number(product.interest_rate)}%
            </span>{" "}
            per year, {interestTypeNames[product.interest_type].toLowerCase()}
          </p>
          <dl className="mt-3 grid grid-cols-2 gap-4">
            <div>
              <dt className={mutedStyle}>Length</dt>
              <dd className="font-semibold">
                {product.min_months} to {product.max_months} months
              </dd>
            </div>
            <div>
              <dt className={mutedStyle}>Deposit</dt>
              <dd className="font-semibold">
                From {Number(product.min_deposit_percent)}%
              </dd>
            </div>
          </dl>
          {canEdit && (
            <div className="mt-4 flex gap-2">
              <FormDialog label="Edit" title={`Edit ${product.name}`}>
                <LoanProductForm bankId={product.bank.id} product={product} />
              </FormDialog>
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
            </div>
          )}
        </li>
      ))}
    </ul>
  );
}
