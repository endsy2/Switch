"use client";

export default function ErrorPage({ retry }: { retry: () => void }) {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-4 p-8">
      <h1 className="text-xl font-semibold">The service is unavailable</h1>
      <button
        onClick={() => retry()}
        className="rounded-md border border-zinc-400 px-4 py-2 dark:border-zinc-600"
      >
        Try again
      </button>
    </main>
  );
}
