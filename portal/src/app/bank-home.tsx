import Link from "next/link";
import { NumberBox } from "@/components/number-box";
import { mutedStyle, primaryButtonStyle } from "@/components/styles";
import { loadApplications } from "./loan-applications/data";
import { cambodiaDateAndTime, meetingTime } from "./loan-applications/dates";
import { carName, dollars } from "./loan-applications/types";

/** Enough to see what to do next. The rest is on the Applications page. */
const MAX_ROWS = 5;

export async function BankHome() {
  const applications = await loadApplications();
  const waiting = applications.filter(({ status }) => status === "waiting");
  const started = applications.filter(({ status }) => status === "started");
  const today = cambodiaDateAndTime(new Date()).date;
  // Today's meetings stay all day, soonest first.
  const meetings = applications
    .flatMap(({ id, status, driver, branch, meeting_at }) =>
      status === "approved" &&
      meeting_at &&
      cambodiaDateAndTime(new Date(meeting_at)).date >= today
        ? [{ id, driver, branch, meeting_at }]
        : [],
    )
    .sort((a, b) => Date.parse(a.meeting_at) - Date.parse(b.meeting_at));

  return (
    <>
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4">
        <NumberBox
          number={waiting.length}
          name="Waiting for your answer"
          href="/loan-applications?show=waiting"
          isGreen={waiting.length > 0}
        />
        <NumberBox
          number={meetings.length}
          name="Meetings coming up"
          href="/loan-applications?show=approved"
        />
        <NumberBox
          number={started.length}
          name="Loans started"
          href="/loan-applications?show=started"
        />
      </div>
      <div className="mt-8 grid gap-8 md:grid-cols-2">
        <section>
          <h2 className="mb-3 text-xl font-bold">Waiting for your answer</h2>
          {waiting.length === 0 && (
            <p className={mutedStyle}>Nobody is waiting.</p>
          )}
          <ul>
            {waiting.slice(0, MAX_ROWS).map(({ id, driver, car, ...loan }) => (
              <li
                key={id}
                className="flex items-center justify-between gap-4 border-t border-line py-3"
              >
                <div className="min-w-0 break-words">
                  <h3 className="font-semibold">{driver.full_name}</h3>
                  <p className={mutedStyle}>
                    {carName(car)} · {dollars(loan.loan_amount)} loan
                  </p>
                </div>
                <Link
                  href={`/loan-applications?id=${id}`}
                  aria-label={`Open ${driver.full_name}`}
                  className={primaryButtonStyle}
                >
                  Open
                </Link>
              </li>
            ))}
          </ul>
        </section>
        <section>
          <h2 className="mb-3 text-xl font-bold">Next meetings</h2>
          {meetings.length === 0 && (
            <p className={mutedStyle}>No meetings coming up.</p>
          )}
          <ul>
            {meetings
              .slice(0, MAX_ROWS)
              .map(({ id, driver, branch, meeting_at }) => (
                <li key={id} className="border-t border-line">
                  <Link
                    href={`/loan-applications?id=${id}`}
                    className="flex items-center justify-between gap-4 py-3 hover:underline"
                  >
                    <div className="min-w-0 break-words">
                      <h3 className="font-semibold">{driver.full_name}</h3>
                      <p className={mutedStyle}>{branch?.name}</p>
                    </div>
                    <p className="text-right font-semibold">
                      {meetingTime(meeting_at)}
                    </p>
                  </Link>
                </li>
              ))}
          </ul>
        </section>
      </div>
    </>
  );
}
