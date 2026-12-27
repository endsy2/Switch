import type { ReactNode } from "react";

/** Pages before logging in: green on one side, a form on the other. */
export function Welcome({ children }: { children: ReactNode }) {
  return (
    <div className="flex flex-1 flex-col lg:flex-row">
      <div className="flex flex-col gap-6 bg-brand px-6 py-8 lg:w-[44%] lg:justify-between lg:p-14">
        <p className="text-3xl font-bold tracking-tight">Switch</p>
        <p className="max-w-md text-4xl leading-tight font-bold tracking-tight lg:text-5xl lg:leading-tight">
          EV loans for Grab drivers
        </p>
        <p>For the admin team and partner banks</p>
      </div>
      <main className="flex flex-1 justify-center p-6 lg:items-center">
        <div className="w-full max-w-sm">{children}</div>
      </main>
    </div>
  );
}
