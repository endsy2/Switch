import type { Metadata } from "next";
import { FormDialog } from "@/components/form-dialog";
import { PageTitle } from "@/components/page-title";
import { Pill, type PillColor } from "@/components/pill";
import { Shell } from "@/components/shell";
import {
  cardStyle,
  mutedStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { setBranchVisible } from "./actions";
import { AddBankForm } from "./add-bank-form";
import { BranchForm } from "./branch-form";
import { InviteForm } from "./invite-form";
import type { Branch } from "./types";

export const metadata: Metadata = { title: "Banks | Switch portal" };

type Person = {
  id: string;
  email: string;
  full_name: string;
  status: "invited" | "active" | "blocked";
};

type Bank = { id: string; name: string; users: Person[] };

const statuses: Record<Person["status"], { name: string; color: PillColor }> = {
  invited: { name: "Invited", color: "yellow" },
  active: { name: "Active", color: "grey" },
  blocked: { name: "Blocked", color: "red" },
};

export default function BanksPage() {
  return (
    <Shell>
      <Banks />
    </Shell>
  );
}

async function Banks() {
  await requireAdmin();
  const [banks, branches] = await Promise.all([
    loadAsUser<Bank[]>("/banks"),
    loadAsUser<Branch[]>("/branches"),
  ]);

  return (
    <>
      <PageTitle title="Banks">
        <FormDialog label="Add a bank" isMain>
          <AddBankForm />
        </FormDialog>
      </PageTitle>
      {banks.length === 0 && <p className={mutedStyle}>No banks yet.</p>}
      <ul className="flex flex-col gap-4">
        {banks.map((bank) => (
          <li key={bank.id} className={cardStyle}>
            <h2 className="mb-4 text-xl font-bold break-words">{bank.name}</h2>
            <div className="grid gap-x-10 gap-y-6 md:grid-cols-2">
              <People bank={bank} />
              <Branches
                bank={bank}
                branches={branches.filter((item) => item.bank_id === bank.id)}
              />
            </div>
          </li>
        ))}
      </ul>
    </>
  );
}

function People({ bank }: { bank: Bank }) {
  return (
    <section>
      <div className="mb-2 flex items-center justify-between gap-4">
        <h3 className="font-semibold">People</h3>
        <FormDialog
          label="Invite someone"
          title={`Invite someone from ${bank.name}`}
        >
          <InviteForm bankId={bank.id} />
        </FormDialog>
      </div>
      {bank.users.length === 0 && (
        <p className={mutedStyle}>Nobody invited yet.</p>
      )}
      <ul>
        {bank.users.map((person) => (
          <li
            key={person.id}
            className="flex items-center justify-between gap-4 border-t border-line py-3"
          >
            <div className="min-w-0 break-words">
              <p className="font-semibold">{person.full_name}</p>
              <p className={mutedStyle}>{person.email}</p>
            </div>
            <Pill color={statuses[person.status].color}>
              {statuses[person.status].name}
            </Pill>
          </li>
        ))}
      </ul>
    </section>
  );
}

/** Where the bank's staff can book a meeting with a driver. */
function Branches({ bank, branches }: { bank: Bank; branches: Branch[] }) {
  return (
    <section>
      <div className="mb-2 flex items-center justify-between gap-4">
        <h3 className="font-semibold">Branches</h3>
        <FormDialog
          label="Add a branch"
          title={`Add a branch for ${bank.name}`}
        >
          <BranchForm bankId={bank.id} />
        </FormDialog>
      </div>
      {branches.length === 0 && (
        <p className={mutedStyle}>
          No branches yet. The bank needs one before it can approve loans.
        </p>
      )}
      <ul>
        {branches.map((branch) => (
          <li
            key={branch.id}
            className="flex items-start justify-between gap-4 border-t border-line py-3"
          >
            <div className="min-w-0 break-words">
              <p className="font-semibold">{branch.name}</p>
              <p className={mutedStyle}>{branch.address}</p>
              <p className={mutedStyle}>{branch.phone}</p>
              {branch.maps_url && (
                <a
                  href={branch.maps_url}
                  target="_blank"
                  rel="noreferrer"
                  className="text-sm font-medium text-good underline"
                >
                  Google Maps
                </a>
              )}
            </div>
            <div className="flex flex-wrap items-center justify-end gap-2">
              {!branch.is_active && <Pill color="grey">Hidden</Pill>}
              <FormDialog label="Edit" title={`Edit ${branch.name}`}>
                <BranchForm bankId={bank.id} branch={branch} />
              </FormDialog>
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
          </li>
        ))}
      </ul>
    </section>
  );
}
