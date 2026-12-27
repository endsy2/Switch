"use client";

import { useState } from "react";
import { inputStyle, mutedStyle } from "@/components/styles";
import { day } from "../loan-applications/dates";
import type { Referral } from "./types";

/** The list, with a menu to see only one driver's friends. */
export function ReferralTable({ referrals }: { referrals: Referral[] }) {
  const [driverId, setDriverId] = useState("");
  // Each driver once, even with many friends.
  const drivers = [
    ...new Map(referrals.map(({ driver }) => [driver.id, driver])).values(),
  ].sort((a, b) => a.full_name.localeCompare(b.full_name));
  const shown = referrals.filter(
    ({ driver }) => !driverId || driver.id === driverId,
  );

  return (
    <>
      <div className="mt-6 flex items-end gap-4">
        <label className="w-64 text-sm font-medium">
          Driver
          <select
            value={driverId}
            onChange={(event) => setDriverId(event.target.value)}
            className={inputStyle}
          >
            <option value="">All drivers</option>
            {drivers.map((driver) => (
              <option key={driver.id} value={driver.id}>
                {driver.full_name}
              </option>
            ))}
          </select>
        </label>
        <p className={`pb-2.5 ${mutedStyle}`} role="status">
          {shown.length === 1 ? "1 friend" : `${shown.length} friends`}
        </p>
      </div>
      <div className="mt-6 overflow-x-auto">
        <table className="w-full text-left">
          <thead className={mutedStyle}>
            <tr>
              <th className="py-2 pr-4 font-medium">Driver</th>
              <th className="py-2 pr-4 font-medium">Friend</th>
              <th className="py-2 font-medium">Loan started</th>
            </tr>
          </thead>
          <tbody>
            {shown.map(({ driver, friend, loan_started_at }) => (
              <tr
                key={friend.id}
                className="border-t border-zinc-300 dark:border-zinc-700"
              >
                <td className="py-2 pr-4">{driver.full_name}</td>
                <td className="py-2 pr-4">{friend.full_name}</td>
                <td className="py-2 whitespace-nowrap">
                  {day(loan_started_at)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  );
}
