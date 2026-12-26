import "server-only";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { cache } from "react";
import { callBackend } from "@/lib/api";
import type { Role } from "@/lib/roles";
import { SESSION_COOKIE } from "@/lib/session-cookie";

export type User = {
  id: string;
  email: string;
  full_name: string;
  role: Role;
  bank: { id: string; name: string } | null;
};

export async function getSessionToken(): Promise<string | undefined> {
  return (await cookies()).get(SESSION_COOKIE)?.value;
}

/** Calls the backend as the logged-in user. Sends everyone else to login. */
export async function callBackendAsUser(
  path: string,
  options: { method?: string; body?: unknown } = {},
): Promise<Response> {
  const token = await getSessionToken();
  if (!token) redirect("/login");

  const response = await callBackend(path, { ...options, token });
  if (response.status === 401) redirect("/login");
  return response;
}

export const requireUser = cache(async (): Promise<User> => {
  const response = await callBackendAsUser("/auth/me");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  return response.json();
});

/** Hides admin pages from bank users. The backend also refuses them the data. */
export async function requireAdmin(): Promise<User> {
  const user = await requireUser();
  if (user.role !== "admin") redirect("/");
  return user;
}

/** The other way around: for pages that only managers and staff can use. */
export async function requireBankUser(): Promise<User> {
  const user = await requireUser();
  if (user.role === "admin") redirect("/");
  return user;
}
