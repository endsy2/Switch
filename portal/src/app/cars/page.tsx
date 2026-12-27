import type { Metadata } from "next";
import { FormDialog } from "@/components/form-dialog";
import { PageTitle } from "@/components/page-title";
import { Pill } from "@/components/pill";
import { Shell } from "@/components/shell";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { carName, dollars } from "../loan-applications/types";
import { setCarVisible } from "./actions";
import { CarForm } from "./car-form";
import type { Car } from "./types";

export const metadata: Metadata = { title: "Cars | Switch portal" };

export default function CarsPage() {
  return (
    <Shell>
      <Cars />
    </Shell>
  );
}

async function Cars() {
  await requireAdmin();
  const cars = await loadAsUser<Car[]>("/cars");

  return (
    <>
      <PageTitle title="Cars" note="Drivers see the visible ones in their app.">
        <FormDialog label="Add a car" isMain>
          <CarForm />
        </FormDialog>
      </PageTitle>
      {cars.length === 0 && <p className={mutedStyle}>No cars yet.</p>}
      <ul className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
        {cars.map((car) => (
          <CarCard key={car.id} car={car} />
        ))}
      </ul>
    </>
  );
}

function CarCard({ car }: { car: Car }) {
  const name = carName(car);

  return (
    <li className="flex flex-col rounded-2xl border-[1.5px] border-line p-3">
      <div className={car.is_active ? undefined : "opacity-60"}>
        {car.photo ? (
          // eslint-disable-next-line @next/next/no-img-element -- already resized by the backend
          <img
            src={`/car-photos/${car.photo}`}
            alt={name}
            className="aspect-[5/3] w-full rounded-xl object-cover"
          />
        ) : (
          <div
            className={`flex aspect-[5/3] items-center justify-center rounded-xl bg-box ${mutedStyle}`}
          >
            No photo
          </div>
        )}
      </div>
      <div className="flex flex-1 flex-col p-2 pt-3">
        <div className="flex items-start justify-between gap-3">
          <h2 className="min-w-0 font-semibold break-words">{name}</h2>
          {!car.is_active && <Pill color="grey">Hidden</Pill>}
        </div>
        <p className="text-xl font-bold">{dollars(car.price)}</p>
        <p className={mutedStyle}>
          Up to {car.range_km} km ·{" "}
          {car.battery_kwh
            ? `${Number(car.battery_kwh)} kWh`
            : "No battery size"}
        </p>
        <div className="mt-auto flex gap-2 pt-3">
          <FormDialog label="Edit" title={`Edit ${name}`}>
            <CarForm car={car} />
          </FormDialog>
          <form action={setCarVisible.bind(null, car.id, !car.is_active)}>
            <button className={secondaryButtonStyle}>
              {car.is_active ? "Hide" : "Show"}
            </button>
          </form>
        </div>
      </div>
    </li>
  );
}
