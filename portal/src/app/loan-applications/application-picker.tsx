"use client";

import { type ReactNode, useState } from "react";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import type { LoanApplication } from "./types";

type Status = LoanApplication["status"];

/** The buttons above the list, and which applications each one shows. */
const filters = {
  all: { name: "All", statuses: null },
  waiting: { name: "Waiting", statuses: ["waiting"] },
  approved: { name: "Approved", statuses: ["approved"] },
  started: { name: "Loan started", statuses: ["started"] },
  closed: { name: "Closed", statuses: ["refused", "cancelled"] },
} satisfies Record<string, { name: string; statuses: Status[] | null }>;

type Filter = keyof typeof filters;

export type Item = {
  id: string;
  status: Status;
  /** For the list. */
  summary: ReactNode;
  /** Everything about it, next to the list. */
  details: ReactNode;
};

function filterItems(items: Item[], filter: Filter): Item[] {
  const statuses: Status[] | null = filters[filter].statuses;
  return statuses
    ? items.filter(({ status }) => statuses.includes(status))
    : items;
}

/** A list of applications. Clicking one shows it next to the list. */
export function ApplicationPicker({
  items,
  firstId,
  firstFilter,
}: {
  items: Item[];
  /** From the page's address, so Home can open one application or filter. */
  firstId?: string;
  firstFilter?: string;
}) {
  const [filter, setFilter] = useState<Filter>(
    firstFilter && firstFilter in filters ? (firstFilter as Filter) : "all",
  );
  const shown = filterItems(items, filter);
  const [chosenId, setChosenId] = useState(firstId ?? shown[0]?.id);
  // A phone shows the list or one application. A computer shows both.
  const [isOpen, setIsOpen] = useState(firstId !== undefined);
  // From all items: after an answer it may leave the filter, but it stays open.
  const chosen = items.find(({ id }) => id === chosenId) ?? shown[0];

  function changeFilter(next: Filter) {
    setFilter(next);
    setChosenId(filterItems(items, next)[0]?.id);
    setIsOpen(false);
  }

  return (
    <>
      <div className="mb-4 flex flex-wrap gap-2">
        {(Object.keys(filters) as Filter[]).map((key) => (
          <button
            key={key}
            type="button"
            onClick={() => changeFilter(key)}
            aria-pressed={filter === key}
            className={`${secondaryButtonStyle} aria-pressed:border-ink aria-pressed:bg-ink aria-pressed:text-white`}
          >
            {filters[key].name} {filterItems(items, key).length}
          </button>
        ))}
      </div>
      <div className="grid items-start gap-5 lg:grid-cols-[19rem_minmax(0,1fr)]">
        <div className={isOpen ? "max-lg:hidden" : undefined}>
          {shown.length === 0 && <p className={mutedStyle}>None.</p>}
          <ul className="flex flex-col gap-1">
            {shown.map(({ id, summary }) => (
              <li key={id}>
                <button
                  type="button"
                  onClick={() => {
                    setChosenId(id);
                    setIsOpen(true);
                  }}
                  aria-current={id === chosen?.id ? "true" : undefined}
                  className="w-full rounded-2xl border-l-4 border-transparent px-3.5 py-3 text-left hover:bg-box lg:aria-[current]:border-brand lg:aria-[current]:bg-box"
                >
                  {summary}
                </button>
              </li>
            ))}
          </ul>
        </div>
        {chosen && (
          <div className={isOpen ? undefined : "max-lg:hidden"}>
            <button
              type="button"
              onClick={() => setIsOpen(false)}
              className={`mb-4 lg:hidden ${secondaryButtonStyle}`}
            >
              Back to the list
            </button>
            {/* With a key, a half-typed answer never moves to another driver. */}
            <div key={chosen.id}>{chosen.details}</div>
          </div>
        )}
      </div>
    </>
  );
}
