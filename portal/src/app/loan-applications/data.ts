import "server-only";
import { cache } from "react";
import { loadAsUser } from "@/lib/auth";
import type { LoanApplication } from "./types";

/**
 * Only this bank's applications, waiting ones first. The menu and the page both need
 * them, so cache() asks the backend once.
 */
export const loadApplications = cache(() =>
  loadAsUser<LoanApplication[]>("/loan-applications"),
);

export function countWaiting(applications: LoanApplication[]): number {
  return applications.filter(({ status }) => status === "waiting").length;
}
