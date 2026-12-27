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
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { setStationVisible } from "./actions";
import { StationForm } from "./station-form";
import { mapsLink, portFields, portNames, type Station } from "./types";

export const metadata: Metadata = { title: "Charging | Switch portal" };

export default function ChargingStationsPage() {
  return (
    <Shell>
      <ChargingStations />
    </Shell>
  );
}

async function ChargingStations() {
  await requireAdmin();
  const stations = await loadAsUser<Station[]>("/charging-stations");

  return (
    <>
      <PageTitle
        title="Charging stations"
        note="Drivers see the visible ones on the map in their app."
      >
        <FormDialog label="Add a station" isMain>
          <StationForm />
        </FormDialog>
      </PageTitle>
      {stations.length === 0 && <p className={mutedStyle}>No stations yet.</p>}
      <ul className="grid gap-4 md:grid-cols-2">
        {stations.map((station) => (
          <StationCard key={station.id} station={station} />
        ))}
      </ul>
    </>
  );
}

function StationCard({ station }: { station: Station }) {
  const ports = portFields.filter((field) => station[field] > 0);

  return (
    <li className={`flex flex-col ${cardStyle}`}>
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0 break-words">
          <h2 className="text-lg font-semibold">{station.name}</h2>
          <p className={mutedStyle}>{station.address}</p>
        </div>
        <p className="shrink-0 rounded-xl bg-brand px-3 py-1">
          <span className="font-bold">{station.power_kw}</span> kW
        </p>
      </div>
      <dl className="mt-4 grid grid-cols-3 gap-4">
        <div>
          <dt className={mutedStyle}>Price</dt>
          <dd className="font-semibold">
            {station.price_per_kwh
              ? `$${Number(station.price_per_kwh)} per kWh`
              : "No price"}
          </dd>
        </div>
        <div>
          <dt className={mutedStyle}>Plugs</dt>
          {ports.map((field) => (
            <dd key={field} className="font-semibold">
              {portNames[field]} × {station[field]}
            </dd>
          ))}
        </div>
        <div className="min-w-0 break-words">
          <dt className={mutedStyle}>Hours</dt>
          <dd className="font-semibold">
            {station.opening_hours ?? "No opening hours"}
          </dd>
        </div>
      </dl>
      <div className="mt-auto flex flex-wrap items-center gap-2 pt-4">
        <FormDialog label="Edit" title={`Edit ${station.name}`}>
          <StationForm station={station} />
        </FormDialog>
        <form
          action={setStationVisible.bind(null, station.id, !station.is_active)}
        >
          <button className={secondaryButtonStyle}>
            {station.is_active ? "Hide" : "Show"}
          </button>
        </form>
        <a
          href={mapsLink(station)}
          target="_blank"
          rel="noreferrer"
          className={secondaryButtonStyle}
        >
          Google Maps
        </a>
        {!station.is_active && <Pill color="grey">Hidden</Pill>}
      </div>
    </li>
  );
}
