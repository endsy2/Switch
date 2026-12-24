"use client";

import { useRef, useState } from "react";
import { inputStyle, secondaryButtonStyle } from "@/components/styles";

export function InviteLink({ token, email }: { token: string; email: string }) {
  const input = useRef<HTMLInputElement>(null);
  const [copied, setCopied] = useState(false);

  async function copy() {
    input.current?.select();
    try {
      await navigator.clipboard.writeText(input.current?.value ?? "");
      setCopied(true);
    } catch {
      // The link is selected, so it can still be copied by hand.
    }
  }

  return (
    <div
      role="status"
      className="rounded-md bg-green-50 p-4 text-sm dark:bg-green-950"
    >
      <p>
        Send this link to <strong>{email}</strong>. It works once, for 7 days,
        and is only shown now. Anyone who has it can set the password.
      </p>
      <div className="mt-2 flex items-center gap-2">
        <input
          ref={input}
          readOnly
          aria-label="Invite link"
          value={
            typeof window === "undefined"
              ? `/invite/${token}`
              : `${window.location.origin}/invite/${token}`
          }
          suppressHydrationWarning
          className={inputStyle}
        />
        <button type="button" onClick={copy} className={secondaryButtonStyle}>
          {copied ? "Copied" : "Copy"}
        </button>
      </div>
    </div>
  );
}
