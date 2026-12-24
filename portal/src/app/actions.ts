"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { callBackend } from "@/lib/api";
import { getSessionToken } from "@/lib/auth";
import { SESSION_COOKIE } from "@/lib/session-cookie";

export type LoginState = { error?: string; email?: string };

export async function login(
  _previous: LoginState,
  form: FormData,
): Promise<LoginState> {
  const email = String(form.get("email") ?? "").trim();
  const password = String(form.get("password") ?? "");

  let response: Response;
  try {
    response = await callBackend("/auth/login", {
      method: "POST",
      body: { email, password },
    });
  } catch {
    return { email, error: "The service is unavailable. Try again soon." };
  }

  if (response.status === 429) {
    return { email, error: "Too many attempts. Try again in 15 minutes." };
  }
  if (response.status === 401 || response.status === 422) {
    return { email, error: "Wrong email or password." };
  }
  if (!response.ok) {
    return { email, error: "The service is unavailable. Try again soon." };
  }

  const { token, expires_at } = await response.json();
  (await cookies()).set(SESSION_COOKIE, token, {
    httpOnly: true,
    // HTTPS only, unless COOKIE_SECURE=false is set for local use.
    secure: process.env.COOKIE_SECURE !== "false",
    sameSite: "lax",
    path: "/",
    expires: new Date(expires_at),
  });
  redirect("/");
}

export async function logout(): Promise<void> {
  const token = await getSessionToken();
  if (token) await callBackend("/auth/logout", { method: "POST", token });
  (await cookies()).delete(SESSION_COOKIE);
  redirect("/login");
}
