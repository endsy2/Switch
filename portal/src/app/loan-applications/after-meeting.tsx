"use client";

import { useActionState, useState } from "react";
import { FormError } from "@/components/form-error";
import {
  mutedStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import { cancelLoan, startLoan } from "./actions";
import { CancelButton } from "./cancel-button";
import { ReasonForm } from "./reason-form";

type Props = { applicationId: string; driverName: string };

/** For approved loans: did the driver sign, or didn't it go ahead? */
export function AfterMeeting({ applicationId, driverName }: Props) {
  // The first click only opens a question. The answer can't be changed later.
  const [choice, setChoice] = useState<"start" | "cancel" | null>(null);
  const cancel = () => setChoice(null);

  if (choice === "start") {
    return (
      <StartForm
        applicationId={applicationId}
        driverName={driverName}
        cancel={cancel}
      />
    );
  }
  if (choice === "cancel") {
    return (
      <ReasonForm
        save={cancelLoan.bind(null, applicationId)}
        question={`Why didn't it go ahead? ${driverName} will see this.`}
        example="You didn't come to the meeting"
        label="Didn't go ahead"
        cancel={cancel}
      />
    );
  }
  return (
    <div className="mt-4">
      <p className={mutedStyle}>After the meeting:</p>
      <div className="mt-2 flex gap-3">
        <button
          type="button"
          onClick={() => setChoice("start")}
          className={primaryButtonStyle}
        >
          Loan started
        </button>
        <button
          type="button"
          onClick={() => setChoice("cancel")}
          className={secondaryButtonStyle}
        >
          Didn&apos;t go ahead
        </button>
      </div>
    </div>
  );
}

function StartForm({
  applicationId,
  driverName,
  cancel,
}: Props & { cancel: () => void }) {
  const [state, action, pending] = useActionState(
    startLoan.bind(null, applicationId),
    {},
  );

  return (
    <form action={action} className="mt-4 flex flex-col gap-3">
      <p>
        Is the paperwork done, and is {driverName} on this loan now?{" "}
        <span className={mutedStyle}>You can&apos;t change this later.</span>
      </p>
      <FormError message={state.error} />
      <div className="flex gap-3">
        <button disabled={pending} className={primaryButtonStyle}>
          {pending ? "Saving..." : "Yes, loan started"}
        </button>
        <CancelButton cancel={cancel} pending={pending} />
      </div>
    </form>
  );
}
