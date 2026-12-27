"use client";

import { useActionState, useState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  mutedStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import type { Branch } from "../banks/types";
import { approveApplication, refuseApplication } from "./actions";
import { CancelButton } from "./cancel-button";
import { MeetingForm } from "./meeting-form";

type Props = { applicationId: string; driverName: string; branches: Branch[] };

export function DecisionForm({ applicationId, driverName, branches }: Props) {
  // The first click only opens a question. The answer can't be changed later.
  const [choice, setChoice] = useState<"approve" | "refuse" | null>(null);
  const cancel = () => setChoice(null);

  if (choice === "approve") {
    return (
      <MeetingForm
        save={approveApplication.bind(null, applicationId)}
        branches={branches}
        label="Approve and book"
        cancel={cancel}
      >
        <p>
          Approve this loan for {driverName}, and book a meeting.{" "}
          <span className={mutedStyle}>
            You can change the meeting later, but not the answer.
          </span>
        </p>
      </MeetingForm>
    );
  }
  if (choice === "refuse") {
    return (
      <RefuseForm
        applicationId={applicationId}
        driverName={driverName}
        cancel={cancel}
      />
    );
  }
  return (
    <div className="mt-4 flex flex-col gap-2">
      <div className="flex gap-3">
        <button
          type="button"
          onClick={() => setChoice("approve")}
          disabled={branches.length === 0}
          className={primaryButtonStyle}
        >
          Approve
        </button>
        <button
          type="button"
          onClick={() => setChoice("refuse")}
          className={secondaryButtonStyle}
        >
          Refuse
        </button>
      </div>
      {branches.length === 0 && (
        <p className={mutedStyle}>
          To approve, you need a branch to meet the driver. Ask Switch to add
          one.
        </p>
      )}
    </div>
  );
}

function RefuseForm({
  applicationId,
  driverName,
  cancel,
}: Omit<Props, "branches"> & { cancel: () => void }) {
  const [state, action, pending] = useActionState(
    refuseApplication.bind(null, applicationId),
    {},
  );

  return (
    <form action={action} className="mt-4 flex flex-col gap-3">
      <label className="text-sm font-medium">
        Why do you refuse? {driverName} will see this.
        <input
          name="reason"
          defaultValue={state.reason}
          maxLength={200}
          required
          autoFocus
          placeholder="Example: The income is too low for this loan"
          className={inputStyle}
        />
      </label>
      <p className={mutedStyle}>You can&apos;t change this later.</p>
      <FormError message={state.error} />
      <div className="flex gap-3">
        <button
          disabled={pending}
          className="rounded-md bg-red-700 px-4 py-2 font-medium text-white hover:bg-red-800 disabled:opacity-60"
        >
          {pending ? "Saving..." : "Refuse"}
        </button>
        <CancelButton cancel={cancel} pending={pending} />
      </div>
    </form>
  );
}
