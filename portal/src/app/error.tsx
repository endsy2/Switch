"use client";

import { primaryButtonStyle } from "@/components/styles";

export default function ErrorPage({ retry }: { retry: () => void }) {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-4 p-8">
      <h1 className="text-xl font-bold">The service is unavailable</h1>
      <button onClick={() => retry()} className={primaryButtonStyle}>
        Try again
      </button>
    </main>
  );
}
