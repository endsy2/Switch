import { Suspense } from "react";
import { requireUser } from "@/lib/auth";
import { logout } from "./actions";

const roleNames = {
  admin: "Admin",
  bank_manager: "Bank manager",
  bank_staff: "Bank staff",
};

export default function Home() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <Welcome />
      </Suspense>
    </main>
  );
}

async function Welcome() {
  const user = await requireUser();

  return (
    <div className="flex items-start justify-between gap-4">
      <div>
        <h1 className="text-2xl font-semibold">Welcome, {user.full_name}</h1>
        <p className="mt-1 text-sm text-zinc-600 dark:text-zinc-400">
          {roleNames[user.role]} · {user.email}
        </p>
      </div>
      <form action={logout}>
        <button className="rounded-md border border-zinc-400 px-3 py-1.5 text-sm hover:bg-zinc-100 dark:border-zinc-600 dark:hover:bg-zinc-800">
          Log out
        </button>
      </form>
    </div>
  );
}
