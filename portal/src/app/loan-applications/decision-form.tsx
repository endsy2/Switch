"use client";

import { useState } from "react";
import {
  mutedStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import type { Branch } from "../banks/types";
import { approveApplication, refuseApplication } from "./actions";
import { MeetingForm } from "./meeting-form";
import { ReasonForm } from "./reason-form";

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
      <ReasonForm
        save={refuseApplication.bind(null, applicationId)}
        question={`Why do you refuse? ${driverName} will see this.`}
        example="The income is too low for this loan"
        label="Refuse"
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
