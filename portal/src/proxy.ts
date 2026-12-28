import { type NextRequest, NextResponse } from "next/server";
import { SESSION_COOKIE } from "@/lib/session-cookie";

/**
 * Sends visitors without a login cookie straight to the login page.
 * This is only for convenience: requireUser() and the backend do the real check.
 */
export function proxy(request: NextRequest) {
  if (!request.cookies.has(SESSION_COOKIE)) {
    return NextResponse.redirect(new URL("/login", request.url));
  }
}

// Everything except the pages that work without a login. Android reads .well-known/
// to check that the driver app is ours.
export const config = {
  matcher: [
    "/((?!login|invite/|demo-station/bill/|pay/|\\.well-known/|_next/|favicon.ico).*)",
  ],
};
