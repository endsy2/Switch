import type { Metadata } from "next";
import { BackButton } from "./back-button";

export const metadata: Metadata = {
  title: "Pay with Switch",
  robots: { index: false },
};

/**
 * On a phone with the driver app, a link to /pay/... opens the app instead of this
 * page. Only people without the app get here, and they can't pay on the web.
 */
export default function PayPage() {
  return (
    <main className="mx-auto flex w-full max-w-sm flex-1 flex-col justify-center px-5 py-6">
      <h1 className="text-3xl font-bold tracking-tight">
        Open this in the Switch app
      </h1>
      <p className="mt-2 mb-6 text-muted">
        You need the app to pay with your Grab wallet.
      </p>
      <BackButton />
    </main>
  );
}
