import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireBankUser } from "@/lib/auth";
import type { Branch } from "../banks/types";
import { interestTypeNames } from "../loan-products/types";
import { AfterMeeting } from "./after-meeting";
import { day, meetingTime } from "./dates";
import { DecisionForm } from "./decision-form";
import { ChangeMeeting } from "./meeting-form";
import {
  documentNames,
  type LoanApplication,
  type SentDocument,
  statusNames,
} from "./types";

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
  // The backend sends only this bank's applications, waiting ones first, and only
  // its visible branches.
  const [applications, branches] = await Promise.all([
    loadAsUser<LoanApplication[]>("/loan-applications"),
    loadAsUser<Branch[]>("/branches"),
  ]);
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
          <ApplicationCard
            key={application.id}
            application={application}
            branches={branches}
          />
        ))}
      </ul>
    </>
  );
}

function ApplicationCard({
  application,
  branches,
}: {
  application: LoanApplication;
  branches: Branch[];
}) {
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
      <Documents application={application} />
      {application.status === "waiting" ? (
        <DecisionForm
          applicationId={application.id}
          driverName={driver.full_name}
          branches={branches}
        />
      ) : (
        <div className="mt-4 border-t border-zinc-300 pt-3 dark:border-zinc-700">
          <p className={mutedStyle}>
            {application.status === "refused" ? "Refused" : "Approved"} by{" "}
            {application.decided_by?.full_name}
            {application.decided_at && ` on ${day(application.decided_at)}`}
          </p>
          {application.branch && application.meeting_at ? (
            <p className="font-medium break-words">
              Meeting: {meetingTime(application.meeting_at)} at{" "}
              {application.branch.name}
            </p>
          ) : (
            application.status === "approved" && (
              <p className="font-medium">No meeting yet</p>
            )
          )}
          {application.closed_at && (
            <p className={mutedStyle}>
              {statusNames[application.status]}: saved by{" "}
              {application.closed_by?.full_name} on {day(application.closed_at)}
            </p>
          )}
          {application.refusal_reason && (
            <p className="break-words">Reason: {application.refusal_reason}</p>
          )}
          {application.status === "approved" && (
            <>
              <ChangeMeeting application={application} branches={branches} />
              <AfterMeeting
                applicationId={application.id}
                driverName={driver.full_name}
              />
            </>
          )}
        </div>
      )}
    </li>
  );
}

const documentKinds = Object.keys(documentNames) as SentDocument["kind"][];

/** Only names. A photo is loaded when someone clicks its name. */
function Documents({ application }: { application: LoanApplication }) {
  const { id, documents } = application;

  return (
    <div className="mt-4">
      <h3 className={mutedStyle}>Documents</h3>
      {documents.length === 0 && <p>No documents were sent.</p>}
      <ul className="mt-1 flex flex-wrap gap-2">
        {documentKinds.flatMap((kind) => {
          const pages = documents.filter((document) => document.kind === kind);
          return pages.map((page, index) => (
            <li key={page.id}>
              <a
                href={`/loan-applications/${id}/documents/${page.id}`}
                target="_blank"
                className={`inline-block ${secondaryButtonStyle}`}
              >
                {documentNames[kind]}
                {pages.length > 1 && ` ${index + 1}`}
              </a>
            </li>
          ));
        })}
      </ul>
    </div>
  );
}

const statusStyles = {
  waiting: "bg-amber-100 text-amber-900",
  approved: "bg-green-100 text-green-900",
  refused: "bg-red-100 text-red-900",
  started: "bg-blue-100 text-blue-900",
  cancelled: "bg-zinc-200 text-zinc-900",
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
