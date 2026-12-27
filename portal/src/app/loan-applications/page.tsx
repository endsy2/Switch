import type { Metadata } from "next";
import { Icon } from "@/components/icon";
import { PageTitle } from "@/components/page-title";
import { Pill, type PillColor } from "@/components/pill";
import { Shell } from "@/components/shell";
import {
  cardStyle,
  mutedStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { loadAsUser, requireBankUser } from "@/lib/auth";
import type { Branch } from "../banks/types";
import { interestTypeNames } from "../loan-products/types";
import { AfterMeeting } from "./after-meeting";
import { ApplicationPicker } from "./application-picker";
import { countWaiting, loadApplications } from "./data";
import { day, meetingTime } from "./dates";
import { DecisionForm } from "./decision-form";
import { ChangeMeeting } from "./meeting-form";
import {
  carName,
  documentNames,
  dollars,
  type LoanApplication,
  type SentDocument,
  statusNames,
} from "./types";

export const metadata: Metadata = { title: "Applications | Switch portal" };

type Props = PageProps<"/loan-applications">;

export default function LoanApplicationsPage({ searchParams }: Props) {
  return (
    <Shell>
      <LoanApplications searchParams={searchParams} />
    </Shell>
  );
}

async function LoanApplications({ searchParams }: Pick<Props, "searchParams">) {
  const user = await requireBankUser();
  // The backend sends only this bank's visible branches.
  const [applications, branches, { id, show }] = await Promise.all([
    loadApplications(),
    loadAsUser<Branch[]>("/branches"),
    searchParams,
  ]);

  return (
    <>
      <PageTitle
        title="Applications"
        note={`${user.bank?.name} · ${countWaiting(applications)} waiting for an answer`}
      />
      {applications.length === 0 ? (
        <p className={mutedStyle}>No applications yet.</p>
      ) : (
        <ApplicationPicker
          // Home can open another one while this page is still in memory.
          key={`${id} ${show}`}
          firstId={typeof id === "string" ? id : undefined}
          firstFilter={typeof show === "string" ? show : undefined}
          items={applications.map((application) => ({
            id: application.id,
            status: application.status,
            summary: <Summary application={application} />,
            details: <Details application={application} branches={branches} />,
          }))}
        />
      )}
    </>
  );
}

function Summary({ application }: { application: LoanApplication }) {
  return (
    <>
      <span className="flex items-start justify-between gap-3">
        <span className="min-w-0 font-semibold break-words">
          {application.driver.full_name}
        </span>
        <Status status={application.status} />
      </span>
      <span className={`block ${mutedStyle}`}>{carName(application.car)}</span>
      <span className={`block ${mutedStyle}`}>
        Applied {day(application.created_at)}
      </span>
    </>
  );
}

function Details({
  application,
  branches,
}: {
  application: LoanApplication;
  branches: Branch[];
}) {
  const { driver, status } = application;

  return (
    <article className={cardStyle}>
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0">
          <h2 className="text-2xl font-bold break-words">{driver.full_name}</h2>
          <a
            href={`tel:${driver.phone}`}
            className="mt-1 inline-flex items-center gap-1.5 hover:underline"
          >
            <Icon name="call" size={18} />
            {driver.phone}
          </a>
          <p className={mutedStyle}>Applied {day(application.created_at)}</p>
        </div>
        <Status status={status} />
      </div>
      <dl className="mt-5 grid gap-4 sm:grid-cols-2">
        <BigDetail name="Payment" amount={application.payment_per_month} />
        <BigDetail
          name="Income"
          amount={application.monthly_income}
          note="The driver typed this. Not checked."
        />
      </dl>
      <dl className="mt-5 grid grid-cols-2 gap-x-6 gap-y-4 xl:grid-cols-4">
        <Detail
          name="Car"
          value={carName(application.car)}
          note={dollars(application.price)}
        />
        <Detail name="Deposit" value={dollars(application.deposit)} />
        <Detail
          name="Loan"
          value={dollars(application.loan_amount)}
          note={`${application.months} months`}
        />
        <Detail
          name={application.loan_product.name}
          value={`${Number(application.interest_rate)}% per year`}
          note={interestTypeNames[application.interest_type]}
        />
      </dl>
      <Documents application={application} />
      <div className="mt-5 border-t border-line pt-5">
        {status === "waiting" ? (
          <DecisionForm
            applicationId={application.id}
            driverName={driver.full_name}
            branches={branches}
          />
        ) : (
          <Answer application={application} branches={branches} />
        )}
      </div>
    </article>
  );
}

/** What the bank answered, and what happened after that. */
function Answer({
  application,
  branches,
}: {
  application: LoanApplication;
  branches: Branch[];
}) {
  const { status, branch, meeting_at } = application;

  return (
    <div className="flex flex-col gap-4">
      <div className="break-words">
        <p className={mutedStyle}>
          {status === "refused" ? "Refused" : "Approved"} by{" "}
          {application.decided_by?.full_name}
          {application.decided_at && ` on ${day(application.decided_at)}`}
        </p>
        {branch && meeting_at ? (
          <p className="font-semibold">
            Meeting: {meetingTime(meeting_at)} at {branch.name}
          </p>
        ) : (
          status === "approved" && (
            <p className="font-semibold">No meeting yet</p>
          )
        )}
        {application.closed_at && (
          <p className={mutedStyle}>
            {statusNames[status]}: saved by {application.closed_by?.full_name}{" "}
            on {day(application.closed_at)}
          </p>
        )}
        {application.refusal_reason && (
          <p>Reason: {application.refusal_reason}</p>
        )}
      </div>
      {status === "approved" && (
        <>
          <ChangeMeeting application={application} branches={branches} />
          <AfterMeeting
            applicationId={application.id}
            driverName={application.driver.full_name}
          />
        </>
      )}
    </div>
  );
}

const documentKinds = Object.keys(documentNames) as SentDocument["kind"][];

/** Only names. A photo is loaded when someone clicks its name. */
function Documents({ application }: { application: LoanApplication }) {
  const { id, documents } = application;

  return (
    <div className="mt-5">
      <h3 className={mutedStyle}>Documents</h3>
      {documents.length === 0 && <p>No documents were sent.</p>}
      <ul className="mt-1.5 flex flex-wrap gap-2">
        {documentKinds.flatMap((kind) => {
          const pages = documents.filter((document) => document.kind === kind);
          return pages.map((page, index) => (
            <li key={page.id}>
              <a
                href={`/loan-applications/${id}/documents/${page.id}`}
                target="_blank"
                className={secondaryButtonStyle}
              >
                <Icon name="photo" size={17} />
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

const statusColors: Record<LoanApplication["status"], PillColor> = {
  waiting: "yellow",
  approved: "green",
  refused: "red",
  started: "black",
  cancelled: "grey",
};

function Status({ status }: { status: LoanApplication["status"] }) {
  return <Pill color={statusColors[status]}>{statusNames[status]}</Pill>;
}

/** Dollars a month, as a big number. */
function BigDetail({
  name,
  amount,
  note,
}: {
  name: string;
  amount: string | number;
  note?: string;
}) {
  return (
    <div className="rounded-2xl bg-box p-4">
      <dt className={mutedStyle}>{name}</dt>
      <dd className="font-semibold text-muted">
        <span className="text-3xl font-bold tracking-tight text-ink">
          {dollars(amount)}
        </span>{" "}
        a month
      </dd>
      {note && <dd className={mutedStyle}>{note}</dd>}
    </div>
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
      <dd className="font-semibold">{value}</dd>
      {note && <dd className={mutedStyle}>{note}</dd>}
    </div>
  );
}
