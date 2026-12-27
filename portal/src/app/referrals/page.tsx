import type { Metadata } from "next";
import { Suspense } from "react";
import { Header } from "@/components/header";
import { mutedStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { ReferralTable } from "./referral-table";
import type { Referrals } from "./types";

export const metadata: Metadata = { title: "Invites | Switch portal" };

export default function ReferralsPage() {
  return (
    <main className="mx-auto w-full max-w-3xl flex-1 p-8">
      <Suspense fallback={<p>Loading...</p>}>
        <InvitedFriends />
      </Suspense>
    </main>
  );
}

async function InvitedFriends() {
  const user = await requireAdmin();
  const { dollars_per_friend, referrals } =
    await loadAsUser<Referrals>("/referrals");

  return (
    <>
      <Header user={user} />
      <h1 className="text-2xl font-semibold">Invites</h1>
      <p className={`mt-1 ${mutedStyle}`}>
        Drivers get ${dollars_per_friend} for each friend who gets an EV loan.
      </p>
      {referrals.length === 0 ? (
        <p className="mt-6">No friends with a loan yet.</p>
      ) : (
        <ReferralTable referrals={referrals} />
      )}
    </>
  );
}
