import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle, secondaryButtonStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { type Role, roleNames } from "@/lib/roles";
import { setBranchVisible } from "./actions";
import { AddBankForm } from "./add-bank-form";
import { BranchForm } from "./branch-form";
import { InviteForm } from "./invite-form";
import type { Branch } from "./types";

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
  const [banks, branches] = await Promise.all([
    loadAsUser<Bank[]>("/banks"),
    loadAsUser<Branch[]>("/branches"),
  ]);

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
            <Branches
              bankId={bank.id}
              branches={branches.filter((item) => item.bank_id === bank.id)}
            />
          </li>
        ))}
      </ul>
    </>
  );
}

/** Where the bank's staff can book a meeting with a driver. */
function Branches({
  bankId,
  branches,
}: {
  bankId: string;
  branches: Branch[];
}) {
  return (
    <section className="mt-5 border-t border-zinc-300 pt-4 dark:border-zinc-700">
      <h3 className="font-semibold">Branches</h3>
      {branches.length === 0 && (
        <p className={`mt-1 ${mutedStyle}`}>
          No branches yet. The bank needs one before it can approve loans.
        </p>
      )}
      <ul className="mt-3 flex flex-col gap-4">
        {branches.map((branch) => (
          <li key={branch.id}>
            <div className="flex items-start justify-between gap-4">
              <div className="min-w-0 text-sm break-words">
                <p className="font-medium">{branch.name}</p>
                <p>{branch.address}</p>
                <p className={mutedStyle}>
                  {branch.phone} · {branch.is_active ? "Visible" : "Hidden"}
                  {branch.maps_url && (
                    <>
                      {" · "}
                      <a
                        href={branch.maps_url}
                        target="_blank"
                        rel="noreferrer"
                        className="underline"
                      >
                        Google Maps
                      </a>
                    </>
                  )}
                </p>
              </div>
              <form
                action={setBranchVisible.bind(
                  null,
                  branch.id,
                  !branch.is_active,
                )}
              >
                <button className={secondaryButtonStyle}>
                  {branch.is_active ? "Hide" : "Show"}
                </button>
              </form>
            </div>
            <details className="mt-1">
              <summary className="cursor-pointer text-sm font-medium">
                Edit
              </summary>
              <BranchForm bankId={bankId} branch={branch} />
            </details>
          </li>
        ))}
      </ul>
      <details className="mt-4">
        <summary className="cursor-pointer text-sm font-medium">
          Add a branch
        </summary>
        <BranchForm bankId={bankId} />
      </details>
    </section>
  );
}
