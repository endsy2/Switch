import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { setStationVisible } from "./actions";
import { StationForm } from "./station-form";
import { mapsLink, portFields, portNames, type Station } from "./types";

export const metadata: Metadata = { title: "Charging | Switch portal" };

export default function ChargingStationsPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <ChargingStations />
      </Suspense>
    </main>
  );
}

async function ChargingStations() {
  const user = await requireAdmin();
  const stations = await loadAsUser<Station[]>("/charging-stations");

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Charging stations</h1>
      <p className={`mt-1 mb-4 ${mutedStyle}`}>
        Drivers see the visible ones on the map in their app.
      </p>
      <details>
        <summary className="cursor-pointer font-medium">Add a station</summary>
        <StationForm />
      </details>
      {stations.length === 0 && (
        <p className={`mt-8 ${mutedStyle}`}>No stations yet.</p>
      )}
      <ul className="mt-8 flex flex-col gap-4">
        {stations.map((station) => (
          <StationCard key={station.id} station={station} />
        ))}
      </ul>
    </>
  );
}

function StationCard({ station }: { station: Station }) {
  const ports = portFields
    .filter((field) => station[field] > 0)
    .map((field) => `${portNames[field]} × ${station[field]}`);

  return (
    <li className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700">
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0 break-words">
          <h2 className="text-lg font-semibold">{station.name}</h2>
          <p>{station.address}</p>
          <p>
            {station.power_kw} kW · {ports.join(" · ")}
          </p>
          <p className={mutedStyle}>
            {station.price_per_kwh
              ? `$${Number(station.price_per_kwh)} per kWh`
              : "No price"}{" "}
            · {station.opening_hours ?? "No opening hours"} ·{" "}
            {station.is_active ? "Visible" : "Hidden"} ·{" "}
            <a
              href={mapsLink(station)}
              target="_blank"
              rel="noreferrer"
              className="underline"
            >
              Google Maps
            </a>
          </p>
        </div>
        <form
          action={setStationVisible.bind(null, station.id, !station.is_active)}
        >
          <button className={secondaryButtonStyle}>
            {station.is_active ? "Hide" : "Show"}
          </button>
        </form>
      </div>
      <details className="mt-3">
        <summary className="cursor-pointer text-sm font-medium">Edit</summary>
        <StationForm station={station} />
      </details>
    </li>
  );
}
