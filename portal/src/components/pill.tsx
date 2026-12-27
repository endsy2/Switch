import type { ReactNode } from "react";

const colors = {
  green: "bg-brand",
  yellow: "bg-[#ffe9b8] text-[#5b3d00]",
  red: "bg-[#fde0dd] text-[#8c1d18]",
  black: "bg-ink text-white",
  grey: "bg-line text-[#45494a]",
};

export type PillColor = keyof typeof colors;

/** A short word in a coloured shape, like "Waiting" or "Hidden". */
export function Pill({
  color,
  children,
}: {
  color: PillColor;
  children: ReactNode;
}) {
  return (
    <span
      className={`shrink-0 rounded-full px-3 py-0.5 text-sm font-semibold whitespace-nowrap ${colors[color]}`}
    >
      {children}
    </span>
  );
}
