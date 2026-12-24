import { connection } from "next/server";
import { Suspense } from "react";
import { isBackendHealthy } from "@/lib/api";

export default function Home() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-3 p-8">
      <h1 className="text-2xl font-semibold">Switch portal</h1>
      <Suspense fallback={<p>Checking the backend...</p>}>
        <BackendStatus />
      </Suspense>
    </main>
  );
}

async function BackendStatus() {
  // Check on every visit instead of saving the answer at build time.
  await connection();
  const healthy = await isBackendHealthy();

  return healthy ? (
    <p className="text-green-700 dark:text-green-400">Connected</p>
  ) : (
    <p className="text-red-700 dark:text-red-400">
      Not connected. Is the backend running?
    </p>
  );
}
