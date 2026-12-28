import { type ReactNode, Suspense } from "react";
import { cambodiaDateAndTime } from "@/app/loan-applications/dates";
import { dollars } from "@/app/loan-applications/types";
import { Charging } from "../../charging";
import { getCharge } from "../../data";
import { KeepChecking } from "../../keep-checking";
import { type Charge, CHARGING_SECONDS, isFinished } from "../../types";

/** What the QR code opens on the driver's phone. No login: it has no driver in it. */
export default function BillPage({
  params,
}: PageProps<"/demo-station/bill/[id]">) {
  return (
    <main className="mx-auto w-full max-w-sm flex-1 px-5 py-6">
      <Suspense fallback={<p>Loading...</p>}>
        {params.then(({ id }) => (
          <Bill id={id} />
        ))}
      </Suspense>
    </main>
  );
}

async function Bill({ id }: { id: string }) {
  const charge = await getCharge(id);
  if (!charge) return <h1 className="text-2xl font-bold">Bill not found</h1>;

  if (charge.paid_at) return <PaidBill charge={charge} />;
  if (!isFinished(charge)) {
    return (
      <>
        <p className="mb-10 font-semibold">{charge.station.name}</p>
        <Charging charge={charge} />
      </>
    );
  }
  return (
    <>
      <UnpaidBill charge={charge} />
      <KeepChecking />
    </>
  );
}

function PaidBill({ charge }: { charge: Charge }) {
  return (
    <>
      <p className="font-semibold">{charge.station.name}</p>
      <h1 className="mt-1 text-5xl font-bold text-good">Paid</h1>
      <p className="mt-2 text-muted">Thank you. You can unplug your car.</p>
      <Details
        rows={[
          ["Total", dollars(charge.total)],
          ["Energy", `${Number(charge.kwh)} kWh`],
          ["Paid with", "Switch"],
          ["Bill", charge.bill_number],
        ]}
      />
    </>
  );
}

function UnpaidBill({ charge }: { charge: Charge }) {
  const finishedAt = new Date(charge.started_at ?? charge.created_at);
  finishedAt.setSeconds(finishedAt.getSeconds() + CHARGING_SECONDS);
  return (
    <>
      <p className="font-semibold">{charge.station.name}</p>
      <h1 className="mt-1 text-5xl font-bold">{dollars(charge.total)}</h1>
      <Details
        rows={[
          ["Energy", `${Number(charge.kwh)} kWh`],
          ["Finished", cambodiaDateAndTime(finishedAt).time],
          ["Bill", charge.bill_number],
        ]}
      />
      <h2 className="mt-7 font-semibold">How do you want to pay?</h2>
      <div className="mt-3 flex flex-col gap-2.5">
        <PayButton letter="T" color="bg-blue-700" name="Station wallet" />
        <PayButton letter="K" color="bg-red-700" name="KHQR" />
        {/* A normal form, not a server action. The browser itself has to go to the
            link, or the phone doesn't open the app. */}
        <form action={`/demo-station/bill/${charge.id}/switch`} method="post">
          <PayButton
            letter="S"
            color="bg-brand"
            name="Switch"
            note="Grab wallet and rewards"
          />
        </form>
      </div>
    </>
  );
}

function Details({ rows }: { rows: [string, ReactNode][] }) {
  return (
    <dl className="mt-5">
      {rows.map(([label, value]) => (
        <div key={label} className="flex justify-between gap-4 py-1.5">
          <dt>{label}</dt>
          <dd className="font-semibold">{value}</dd>
        </div>
      ))}
    </dl>
  );
}

/** Without a note, it is only there to look like a real station. */
function PayButton({
  letter,
  color,
  name,
  note,
}: {
  letter: string;
  color: string;
  name: string;
  note?: string;
}) {
  return (
    <button
      type={note ? "submit" : "button"}
      disabled={!note}
      className="flex w-full items-center gap-3 rounded-xl border-[1.5px] border-line p-3 text-left enabled:border-ink enabled:hover:bg-box disabled:opacity-60"
    >
      <span
        aria-hidden="true"
        className={`flex size-10 shrink-0 items-center justify-center rounded-lg text-xl font-bold ${color} ${note ? "text-ink" : "text-white"}`}
      >
        {letter}
      </span>
      <span>
        <span className="block font-semibold">{name}</span>
        <span className="block text-sm text-muted">
          {note ?? "Not in this demo"}
        </span>
      </span>
    </button>
  );
}
