"use client";

import { useRouter } from "next/navigation";
import { startTransition, useEffect, useState } from "react";
import { start } from "./actions";
import { type Charge, CHARGING_SECONDS } from "./types";

/** The pretend car's battery. With it, 24 kWh is 48%, so that car starts at 52%. */
const BATTERY_KWH = 50;

/**
 * The battery filling up to 100%, on the charger and on the driver's phone. Both count
 * from the time the backend saved, so they show the same number.
 */
export function Charging({ charge }: { charge: Charge }) {
  const router = useRouter();
  // Only what it was when the page opened. From there, this page counts by itself.
  const [secondsBefore] = useState(charge.seconds_charging ?? 0);
  const [isStarted, setIsStarted] = useState(charge.seconds_charging !== null);
  const [seconds, setSeconds] = useState(secondsBefore);

  // The first person to open the page starts the charging.
  useEffect(() => {
    if (isStarted) return;
    startTransition(async () => {
      await start(charge.id);
      setIsStarted(true);
    });
  }, [isStarted, charge.id]);

  useEffect(() => {
    if (!isStarted) return;
    const openedAt = performance.now();
    const timer = setInterval(() => {
      const now = secondsBefore + (performance.now() - openedAt) / 1000;
      setSeconds(Math.min(now, CHARGING_SECONDS));
      if (now < CHARGING_SECONDS) return;
      clearInterval(timer);
      // Shows the bill.
      router.refresh();
    }, 100);
    return () => clearInterval(timer);
  }, [isStarted, secondsBefore, router]);

  const kwh = Number(charge.kwh);
  const done = seconds / CHARGING_SECONDS;
  const startPercent = 100 - (kwh / BATTERY_KWH) * 100;
  const percent = Math.floor(startPercent + (100 - startPercent) * done);

  return (
    <div className="w-full">
      <h1 className="text-center text-7xl font-bold tabular-nums">
        {percent}%
      </h1>
      <div
        role="progressbar"
        aria-label="Battery"
        aria-valuenow={percent}
        className="mt-5 h-6 overflow-hidden rounded-full bg-current/15"
      >
        <div
          className="h-full rounded-full bg-brand"
          style={{ width: `${percent}%` }}
        />
      </div>
      <p className="mt-3 text-center text-lg font-semibold">Charging...</p>
      <div className="mt-6 flex justify-between text-2xl font-bold tabular-nums">
        <span>{(kwh * done).toFixed(1)} kWh</span>
        <span>${(Number(charge.total) * done).toFixed(2)}</span>
      </div>
    </div>
  );
}
