"use client";

import { useActionState, useState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  mutedStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { approveApplication, refuseApplication } from "./actions";

type Props = { applicationId: string; driverName: string };

export function DecisionForm({ applicationId, driverName }: Props) {
  // The first click only opens a question. The answer can't be changed later.
  const [choice, setChoice] = useState<"approve" | "refuse" | null>(null);
  const cancel = () => setChoice(null);

  if (choice === "approve") {
    return (
      <ApproveForm
        applicationId={applicationId}
        driverName={driverName}
        cancel={cancel}
      />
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
    <div className="mt-4 flex gap-3">
      <button
        type="button"
        onClick={() => setChoice("approve")}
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
  );
}

function ApproveForm({
  applicationId,
  driverName,
  cancel,
}: Props & { cancel: () => void }) {
  const [state, action, pending] = useActionState(
    approveApplication.bind(null, applicationId),
    {},
  );

  return (
    <form action={action} className="mt-4 flex flex-col gap-3">
      <p>
        Approve this loan for {driverName}?{" "}
        <span className={mutedStyle}>You can&apos;t change this later.</span>
      </p>
      <FormError message={state.error} />
      <div className="flex gap-3">
        <button disabled={pending} className={primaryButtonStyle}>
          {pending ? "Saving..." : "Yes, approve"}
        </button>
        <CancelButton cancel={cancel} pending={pending} />
      </div>
    </form>
  );
}

function RefuseForm({
  applicationId,
  driverName,
  cancel,
}: Props & { cancel: () => void }) {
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

function CancelButton({
  cancel,
  pending,
}: {
  cancel: () => void;
  pending: boolean;
}) {
  return (
    <button
      type="button"
      onClick={cancel}
      disabled={pending}
      className={secondaryButtonStyle}
    >
      Cancel
    </button>
  );
}
