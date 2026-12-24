import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle } from "@/components/styles";
import { callBackendAsUser, requireAdmin } from "@/lib/auth";
import { type Role, roleNames } from "@/lib/roles";
import { AddBankForm } from "./add-bank-form";
import { InviteForm } from "./invite-form";

export const metadata: Metadata = { title: "Banks | Switch portal" };

type Bank = {
  id: string;
  name: string;
  is_active: boolean;
  users: {
    id: string;
    email: string;
    full_name: string;
    role: Role;
    status: "invited" | "active" | "blocked";
  }[];
};

const statusNames = {
  invited: "Invited",
  active: "Active",
  blocked: "Blocked",
};

export default function BanksPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <Banks />
      </Suspense>
    </main>
  );
}

async function Banks() {
  const user = await requireAdmin();
  const response = await callBackendAsUser("/banks");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  const banks: Bank[] = await response.json();

  return (
    <>
      <Header user={user} />
      <h1 className="mb-4 text-2xl font-semibold">Banks</h1>
      <AddBankForm />
      {banks.length === 0 && (
        <p className={`mt-8 ${mutedStyle}`}>
          No banks yet. Add the first one above.
        </p>
      )}
      <ul className="mt-8 flex flex-col gap-4">
        {banks.map((bank) => (
          <li
            key={bank.id}
            className="rounded-lg border border-zinc-300 p-5 dark:border-zinc-700"
          >
            <h2 className="text-lg font-semibold">{bank.name}</h2>
            {bank.users.length === 0 ? (
              <p className={`mt-2 ${mutedStyle}`}>Nobody invited yet.</p>
            ) : (
              <ul className="mt-3 flex flex-col gap-2">
                {bank.users.map((person) => (
                  <li
                    key={person.id}
                    className="flex flex-wrap justify-between gap-x-4 text-sm"
                  >
                    <span className="break-all">
                      {person.full_name} · {person.email}
                    </span>
                    <span className={mutedStyle}>
                      {roleNames[person.role]} · {statusNames[person.status]}
                    </span>
                  </li>
                ))}
              </ul>
            )}
            <details className="mt-4">
              <summary className="cursor-pointer text-sm font-medium">
                Invite someone
              </summary>
              <InviteForm bankId={bank.id} />
            </details>
          </li>
        ))}
      </ul>
    </>
  );
}
