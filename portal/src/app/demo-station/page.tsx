import { headers } from "next/headers";
import { QRCodeSVG } from "qrcode.react";
import { Suspense } from "react";
import { requireAdmin } from "@/lib/auth";
import { dollars } from "../loan-applications/types";
import { Charging } from "./charging";
import { getCharge } from "./data";
import { KeepChecking } from "./keep-checking";
import { NewChargeButton } from "./new-charge-button";
import { type Charge, isFinished } from "./types";

/** The screen on the charger. Only the admin opens it, to show the demo. */
export default function ChargerPage({
  searchParams,
}: PageProps<"/demo-station">) {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-6 bg-slate-200 p-6">
      <Suspense fallback={<p>Loading...</p>}>
        {searchParams.then(({ charge }) => (
          <Charger chargeId={typeof charge === "string" ? charge : undefined} />
        ))}
      </Suspense>
    </main>
  );
}

async function Charger({ chargeId }: { chargeId?: string }) {
  await requireAdmin();
  const charge = chargeId ? await getCharge(chargeId) : null;

  return (
    <>
      <section className="flex min-h-[30rem] w-full max-w-sm flex-col items-center justify-center rounded-3xl bg-blue-950 p-8 text-center text-white">
        {charge ? (
          <Screen charge={charge} />
        ) : (
          <h1 className="text-2xl font-bold">Ready to charge</h1>
        )}
      </section>
      <NewChargeButton />
      {charge && !charge.paid_at && (
        // Faster before the scan, so this screen starts together with the phone.
        <KeepChecking seconds={charge.started_at ? 3 : 1} />
      )}
    </>
  );
}

async function Screen({ charge }: { charge: Charge }) {
  const numbers = (
    <dl className="mt-5 flex gap-12">
      {[
        ["Energy", `${Number(charge.kwh)} kWh`],
        ["Total", dollars(charge.total)],
      ].map(([label, value]) => (
        <div key={label} className="flex flex-col-reverse">
          <dt className="text-sm text-blue-200">{label}</dt>
          <dd className="text-3xl font-bold">{value}</dd>
        </div>
      ))}
    </dl>
  );
  const station = (
    <p className="text-sm text-blue-200">
      {charge.station.name} · Bill {charge.bill_number}
    </p>
  );

  if (charge.paid_at) {
    return (
      <>
        {station}
        <h1 className="mt-1 text-6xl font-bold text-brand">Paid</h1>
        {numbers}
        <p className="mt-6">Thank you. You can unplug your car.</p>
      </>
    );
  }

  if (charge.started_at && !isFinished(charge)) {
    return (
      <>
        <div className="mb-6">{station}</div>
        <Charging charge={charge} />
      </>
    );
  }

  const billPath = `/demo-station/bill/${charge.id}`;
  return (
    <>
      {station}
      <h1 className="mt-1 text-2xl font-bold">
        {charge.started_at ? "Charging finished" : "Plugged in"}
      </h1>
      {charge.started_at && numbers}
      {/* On a computer, clicking it is the same as scanning it. */}
      <a
        href={billPath}
        target="_blank"
        aria-label="Open the bill"
        className="mt-6 rounded-xl bg-white p-4"
      >
        <QRCodeSVG value={`${await websiteAddress()}${billPath}`} size={208} />
      </a>
      <p className="mt-4 text-lg font-semibold">
        {charge.started_at ? "Scan to pay" : "Scan to start"}
      </p>
    </>
  );
}

/** A phone needs the full address, like https://switch.komnottra.org. */
async function websiteAddress(): Promise<string> {
  const sent = await headers();
  // Not "host": right after New charge, Next.js asks itself for this page, and then
  // "host" is localhost.
  const host = sent.get("x-forwarded-host") ?? sent.get("host");
  return `${sent.get("x-forwarded-proto") ?? "http"}://${host}`;
}
