import type { Metadata } from "next";
import { Suspense } from "react";
import { mutedStyle } from "@/components/styles";
import { Welcome } from "@/components/welcome";
import { callBackend } from "@/lib/api";
import { PasswordForm } from "./password-form";

export const metadata: Metadata = {
  title: "Accept invite | Switch portal",
  // Keep the secret link away from other sites and search engines.
  referrer: "same-origin",
  robots: { index: false },
};

export default function InvitePage({ params }: PageProps<"/invite/[token]">) {
  return (
    <Welcome>
      <Suspense fallback={<p>Loading...</p>}>
        {params.then(({ token }) => (
          <Invite token={token} />
        ))}
      </Suspense>
    </Welcome>
  );
}

async function Invite({ token }: { token: string }) {
  const response = await callBackend("/auth/invites/check", {
    method: "POST",
    body: { token },
  });
  if (response.status === 404 || response.status === 422) {
    return (
      <>
        <h1 className="text-3xl font-bold tracking-tight">
          This link doesn&apos;t work
        </h1>
        <p className={`mt-2 ${mutedStyle}`}>
          It has expired or was already used. Ask for a new one.
        </p>
      </>
    );
  }
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  const invite: { email: string; full_name: string; bank_name: string } =
    await response.json();

  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight break-words">
        Welcome, {invite.full_name}
      </h1>
      <p className={`mt-1 mb-6 ${mutedStyle}`}>
        Choose a password for your {invite.bank_name} account.
      </p>
      <PasswordForm token={token} email={invite.email} />
    </>
  );
}
