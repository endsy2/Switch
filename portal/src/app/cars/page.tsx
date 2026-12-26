import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { callBackendAsUser, requireAdmin } from "@/lib/auth";
import { setCarVisible } from "./actions";
import { CarForm } from "./car-form";
import type { Car } from "./types";

export const metadata: Metadata = { title: "Cars | Switch portal" };

const dollars = new Intl.NumberFormat("en-US", {
  style: "currency",
  currency: "USD",
});

export default function CarsPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <Cars />
      </Suspense>
    </main>
  );
}

async function Cars() {
  const user = await requireAdmin();
  const response = await callBackendAsUser("/cars");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  const cars: Car[] = await response.json();

  return (
    <>
      <Header user={user} />
      <h1 className="mb-4 text-2xl font-semibold">Cars</h1>
      <details>
        <summary className="cursor-pointer font-medium">Add a car</summary>
        <CarForm />
      </details>
      {cars.length === 0 && (
        <p className={`mt-8 ${mutedStyle}`}>
          No cars yet. Open &quot;Add a car&quot; to add the first one.
        </p>
      )}
      <ul className="mt-8 flex flex-col gap-4">
        {cars.map((car) => (
          <CarCard key={car.id} car={car} />
        ))}
      </ul>
    </>
  );
}

function CarCard({ car }: { car: Car }) {
  const name = `${car.brand} ${car.model}`;

  return (
    <li className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700">
      <div className="flex flex-wrap items-start gap-4">
        {car.photo ? (
          // eslint-disable-next-line @next/next/no-img-element -- already resized by the backend
          <img
            src={`/car-photos/${car.photo}`}
            alt={name}
            className="h-24 w-36 rounded-md object-cover"
          />
        ) : (
          <div
            className={`flex h-24 w-36 items-center justify-center rounded-md bg-zinc-100 dark:bg-zinc-800 ${mutedStyle}`}
          >
            No photo
          </div>
        )}
        <div className="min-w-48 flex-1">
          <h2 className="text-lg font-semibold break-words">
            {name} {car.year}
          </h2>
          <p>{dollars.format(Number(car.price))}</p>
          <p className={mutedStyle}>
            Up to {car.range_km} km ·{" "}
            {car.battery_kwh
              ? `${Number(car.battery_kwh)} kWh`
              : "No battery size"}{" "}
            · {car.is_active ? "Visible" : "Hidden"}
          </p>
        </div>
        <form action={setCarVisible.bind(null, car.id, !car.is_active)}>
          <button className={secondaryButtonStyle}>
            {car.is_active ? "Hide" : "Show"}
          </button>
        </form>
      </div>
      <details className="mt-3">
        <summary className="cursor-pointer text-sm font-medium">Edit</summary>
        <CarForm car={car} />
      </details>
    </li>
  );
}
