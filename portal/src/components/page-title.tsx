import type { ReactNode } from "react";
import { mutedStyle } from "./styles";

export function PageTitle({
  title,
  note,
  children,
}: {
  title: string;
  note?: ReactNode;
  /** The page's main button. */
  children?: ReactNode;
}) {
  return (
    <div className="mb-6 flex flex-wrap items-center justify-between gap-x-6 gap-y-4">
      <div className="min-w-0 flex-1 basis-72">
        <h1 className="text-3xl font-bold tracking-tight break-words">
          {title}
        </h1>
        {note && <p className={`mt-1 ${mutedStyle}`}>{note}</p>}
      </div>
      {children}
    </div>
  );
}
