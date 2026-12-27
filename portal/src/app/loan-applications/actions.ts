"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";
import { fromCambodia } from "./dates";

export type DecisionState = {
  error?: string;
  /** What was typed, so it isn't lost after an error. */
  reason?: string;
};

export type MeetingState = {
  error?: string;
  /** What was chosen, so it isn't lost after an error. Cambodia's time. */
  values?: { branchId: string; date: string; time: string };
};

/** Approves the loan and books the meeting together. */
export async function approveApplication(
  applicationId: string,
  _previous: MeetingState,
  form: FormData,
): Promise<MeetingState> {
  return saveMeeting(applicationId, "POST", "approve", form);
}

export async function changeMeeting(
  applicationId: string,
  _previous: MeetingState,
  form: FormData,
): Promise<MeetingState> {
  return saveMeeting(applicationId, "PUT", "meeting", form);
}

async function saveMeeting(
  applicationId: string,
  method: string,
  address: string,
  form: FormData,
): Promise<MeetingState> {
  const read = (name: string) => String(form.get(name) ?? "");
  const values = {
    branchId: read("branch_id"),
    date: read("date"),
    time: read("time"),
  };

  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(applicationId)}/${address}`,
    {
      method,
      body: {
        branch_id: values.branchId,
        meeting_at: fromCambodia(values.date, values.time),
      },
    },
  );
  if (response.status === 400) {
    // Hidden since this page was opened. The new page has the right list.
    refresh();
    return { values, error: "That branch is closed. Choose another one." };
  }
  if (response.status === 422) {
    return { values, error: "Choose a date and time in the future." };
  }
  const answer = readAnswer(response);
  return answer.error ? { values, ...answer } : answer;
}

export async function refuseApplication(
  applicationId: string,
  _previous: DecisionState,
  form: FormData,
): Promise<DecisionState> {
  return sendReason(applicationId, "refuse", form);
}

/** After the meeting: the driver signed. This opens Tasks in their app. */
export async function startLoan(applicationId: string): Promise<DecisionState> {
  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(applicationId)}/start`,
    { method: "POST" },
  );
  return readAnswer(response);
}

/** After the meeting: it didn't go ahead. */
export async function cancelLoan(
  applicationId: string,
  _previous: DecisionState,
  form: FormData,
): Promise<DecisionState> {
  return sendReason(applicationId, "cancel", form);
}

async function sendReason(
  applicationId: string,
  address: string,
  form: FormData,
): Promise<DecisionState> {
  const reason = String(form.get("reason") ?? "").trim();
  if (!reason) return { error: "Write a reason for the driver." };

  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(applicationId)}/${address}`,
    { method: "POST", body: { reason } },
  );
  if (response.status === 422) {
    return { reason, error: "Check the reason and try again." };
  }
  return { reason, ...readAnswer(response) };
}

function readAnswer(response: Response): DecisionState {
  // 409: a coworker decided first. The new page shows who, and what they chose.
  if (response.ok || response.status === 409) {
    refresh();
    return {};
  }
  return { error: "The service is unavailable. Try again soon." };
}
