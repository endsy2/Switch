"use client";

import { type ReactNode, useActionState, useState } from "react";
import { FormError } from "@/components/form-error";
import {
  inputStyle,
  primaryButtonStyle,
  secondaryButtonStyle,
} from "@/components/styles";
import type { Branch } from "../banks/types";
import { changeMeeting, type MeetingState } from "./actions";
import { CancelButton } from "./cancel-button";
import { cambodiaDateAndTime } from "./dates";
import type { LoanApplication } from "./types";

/** Asks where and when. Used to approve a loan, and to change its meeting. */
export function MeetingForm({
  save,
  branches,
  current,
  label,
  cancel,
  children,
}: {
  save: (previous: MeetingState, form: FormData) => Promise<MeetingState>;
  branches: Branch[];
  /** What is booked now. */
  current?: MeetingState["values"];
  label: string;
  cancel: () => void;
  children?: ReactNode;
}) {
  const [state, action, pending] = useActionState(save, {});
  const values = state.values ?? current;
  // A hidden branch isn't in the list anymore, so another one must be chosen.
  const branchId = branches.some((branch) => branch.id === values?.branchId)
    ? values?.branchId
    : "";

  return (
    <form action={action} className="flex flex-col gap-3">
      {children}
      <div className="grid gap-3 sm:grid-cols-2">
        <label className="text-sm font-medium sm:col-span-2">
          Branch
          <select
            // Without a new key, React doesn't put the chosen branch back.
            key={branchId}
            name="branch_id"
            defaultValue={branchId}
            required
            className={inputStyle}
          >
            <option value="" disabled>
              Choose a branch
            </option>
            {branches.map((branch) => (
              <option key={branch.id} value={branch.id}>
                {branch.name}
              </option>
            ))}
          </select>
        </label>
        <label className="text-sm font-medium">
          Date
          <input
            name="date"
            type="date"
            min={cambodiaDateAndTime(new Date()).date}
            defaultValue={values?.date}
            required
            className={inputStyle}
          />
        </label>
        <label className="text-sm font-medium">
          Time
          <input
            name="time"
            type="time"
            defaultValue={values?.time}
            required
            className={inputStyle}
          />
        </label>
      </div>
      <FormError message={state.error} />
      <div className="flex gap-3">
        <button disabled={pending} className={primaryButtonStyle}>
          {pending ? "Saving..." : label}
        </button>
        <CancelButton cancel={cancel} pending={pending} />
      </div>
    </form>
  );
}

/** For approved loans. The older ones may not have a meeting yet. */
export function ChangeMeeting({
  application,
  branches,
}: {
  application: LoanApplication;
  branches: Branch[];
}) {
  const [open, setOpen] = useState(false);
  const { id, branch, meeting_at } = application;
  const label = meeting_at ? "Change meeting" : "Book a meeting";

  if (!open) {
    return (
      <button
        type="button"
        onClick={() => setOpen(true)}
        className={`self-start ${secondaryButtonStyle}`}
      >
        {label}
      </button>
    );
  }
  return (
    <MeetingForm
      save={async (previous, form) => {
        const state = await changeMeeting(id, previous, form);
        if (!state.error) setOpen(false);
        return state;
      }}
      branches={branches}
      current={
        branch && meeting_at
          ? {
              branchId: branch.id,
              ...cambodiaDateAndTime(new Date(meeting_at)),
            }
          : undefined
      }
      label={label}
      cancel={() => setOpen(false)}
    />
  );
}
