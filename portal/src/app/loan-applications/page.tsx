import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle } from "@/components/styles";
import { callBackendAsUser, requireBankUser } from "@/lib/auth";
import { interestTypeNames } from "../loan-products/types";
import { DecisionForm } from "./decision-form";
import { type LoanApplication, statusNames } from "./types";

export const metadata: Metadata = { title: "Applications | Switch portal" };

export default function LoanApplicationsPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <LoanApplications />
      </Suspense>
    </main>
  );
}

async function LoanApplications() {
  const user = await requireBankUser();
  const response = await callBackendAsUser("/loan-applications");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  // The backend sends only this bank's applications, waiting ones first.
  const applications: LoanApplication[] = await response.json();
  const waiting = applications.filter((item) => item.status === "waiting");

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Applications</h1>
      <p className={`mt-1 ${mutedStyle}`}>
        {user.bank?.name} · {waiting.length} waiting for an answer
      </p>
      {applications.length === 0 && (
        <p className={`mt-8 ${mutedStyle}`}>No applications yet.</p>
      )}
      <ul className="mt-8 flex flex-col gap-4">
        {applications.map((application) => (
          <ApplicationCard key={application.id} application={application} />
        ))}
      </ul>
    </>
  );
}

function ApplicationCard({ application }: { application: LoanApplication }) {
  const { driver, car } = application;

  return (
    <li className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700">
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0">
          <h2 className="text-lg font-semibold break-words">
            {driver.full_name}
          </h2>
          <a href={`tel:${driver.phone}`} className="hover:underline">
            {driver.phone}
          </a>
          <p className={mutedStyle}>Applied {day(application.created_at)}</p>
        </div>
        <Status status={application.status} />
      </div>
      <dl className="mt-4 grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-3">
        <Detail
          name="Car"
          value={`${car.brand} ${car.model} ${car.year}`}
          note={dollars(application.price)}
        />
        <Detail name="Deposit" value={dollars(application.deposit)} />
        <Detail
          name="Loan"
          value={dollars(application.loan_amount)}
          note={`${application.months} months`}
        />
        <Detail
          name="Payment"
          value={`${dollars(application.payment_per_month)} a month`}
        />
        <Detail
          name={application.loan_product.name}
          value={`${Number(application.interest_rate)}% per year`}
          note={interestTypeNames[application.interest_type]}
        />
        <Detail
          name="Income"
          value={`${dollars(application.monthly_income)} a month`}
          note="The driver typed this. Not checked."
        />
      </dl>
      {application.status === "waiting" ? (
        <DecisionForm
          applicationId={application.id}
          driverName={driver.full_name}
        />
      ) : (
        <div className="mt-4 border-t border-zinc-300 pt-3 dark:border-zinc-700">
          <p className={mutedStyle}>
            {statusNames[application.status]} by{" "}
            {application.decided_by?.full_name}
            {application.decided_at && ` on ${day(application.decided_at)}`}
          </p>
          {application.refusal_reason && (
            <p className="break-words">Reason: {application.refusal_reason}</p>
          )}
        </div>
      )}
    </li>
  );
}

const statusStyles = {
  waiting: "bg-amber-100 text-amber-900",
  approved: "bg-green-100 text-green-900",
  refused: "bg-red-100 text-red-900",
};

function Status({ status }: { status: LoanApplication["status"] }) {
  return (
    <span
      className={`shrink-0 rounded-full px-3 py-1 text-sm font-medium ${statusStyles[status]}`}
    >
      {statusNames[status]}
    </span>
  );
}

function Detail({
  name,
  value,
  note,
}: {
  name: string;
  value: string;
  note?: string;
}) {
  return (
    <div className="min-w-0 break-words">
      <dt className={mutedStyle}>{name}</dt>
      <dd className="font-medium">{value}</dd>
      {note && <dd className={mutedStyle}>{note}</dd>}
    </div>
  );
}

// "$10,000", or "$251.23" when there are cents.
const dollarFormat = new Intl.NumberFormat("en-US", {
  style: "currency",
  currency: "USD",
  trailingZeroDisplay: "stripIfInteger",
});

function dollars(amount: string | number): string {
  return dollarFormat.format(Number(amount));
}

// The server's clock may be set to another country, so the time zone is fixed.
const dayFormat = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "medium",
  timeZone: "Asia/Phnom_Penh",
});

function day(date: string): string {
  return dayFormat.format(new Date(date));
}
