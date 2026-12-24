import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle } from "@/components/styles";
import { requireUser } from "@/lib/auth";
import { roleNames } from "@/lib/roles";

export default function HomePage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <Home />
      </Suspense>
    </main>
  );
}

async function Home() {
  const user = await requireUser();

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Welcome, {user.full_name}</h1>
      <p className={`mt-1 ${mutedStyle}`}>
        {roleNames[user.role]}
        {user.bank && ` at ${user.bank.name}`} · {user.email}
      </p>
    </>
  );
}
