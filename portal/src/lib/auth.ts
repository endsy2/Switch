import "server-only";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { cache } from "react";
import { callBackend } from "@/lib/api";
import { SESSION_COOKIE } from "@/lib/session-cookie";

export type User = {
  id: string;
  email: string;
  full_name: string;
  role: "admin" | "bank_manager" | "bank_staff";
};

export async function getSessionToken(): Promise<string | undefined> {
  return (await cookies()).get(SESSION_COOKIE)?.value;
}

/** The logged-in user, checked with the backend. Sends everyone else to login. */
export const requireUser = cache(async (): Promise<User> => {
  const token = await getSessionToken();
  if (!token) redirect("/login");

  const response = await callBackend("/auth/me", { token });
  if (response.status === 401) redirect("/login");
  if (!response.ok) throw new Error(`Backend returned ${response.status}`);
  return response.json();
});
