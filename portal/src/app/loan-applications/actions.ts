"use server";

import { refresh } from "next/cache";
import { callBackendAsUser } from "@/lib/auth";

export type DecisionState = {
  error?: string;
  /** What was typed, so it isn't lost after an error. */
  reason?: string;
};

export async function approveApplication(
  applicationId: string,
): Promise<DecisionState> {
  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(applicationId)}/approve`,
    { method: "POST" },
  );
  return readAnswer(response);
}

export async function refuseApplication(
  applicationId: string,
  _previous: DecisionState,
  form: FormData,
): Promise<DecisionState> {
  const reason = String(form.get("reason") ?? "").trim();
  if (!reason) return { error: "Write a reason for the driver." };

  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(applicationId)}/refuse`,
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
