import type { Metadata } from "next";
import { PageTitle } from "@/components/page-title";
import { Shell } from "@/components/shell";
import { mutedStyle } from "@/components/styles";
import { loadAsUser, requireAdmin } from "@/lib/auth";
import { ReferralTable } from "./referral-table";
import type { Referrals } from "./types";

export const metadata: Metadata = { title: "Invites | Switch portal" };

export default function ReferralsPage() {
  return (
    <Shell>
      <InvitedFriends />
    </Shell>
  );
}

async function InvitedFriends() {
  await requireAdmin();
  const { dollars_per_friend, referrals } =
    await loadAsUser<Referrals>("/referrals");

  return (
    <>
      <PageTitle
        title="Invites"
        note={`Drivers get $${dollars_per_friend} for each friend who gets an EV loan.`}
      />
      {referrals.length === 0 ? (
        <p className={mutedStyle}>No friends with a loan yet.</p>
      ) : (
        <ReferralTable referrals={referrals} />
      )}
    </>
  );
}
