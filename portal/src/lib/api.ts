import "server-only";

const API_URL = process.env.API_URL ?? "http://127.0.0.1:8010";

/** Calls the backend. Only runs on the portal's server, never in the browser. */
export function callBackend(
  path: string,
  options: { method?: string; token?: string; body?: unknown } = {},
): Promise<Response> {
  const headers: Record<string, string> = {};
  if (options.token) headers.Authorization = `Bearer ${options.token}`;
  // Files are sent as a form. fetch sets the right header for those by itself.
  const isForm = options.body instanceof FormData;
  if (options.body !== undefined && !isForm) {
    headers["Content-Type"] = "application/json";
  }

  return fetch(`${API_URL}${path}`, {
    method: options.method ?? "GET",
    headers,
    body: isForm ? (options.body as FormData) : JSON.stringify(options.body),
    signal: AbortSignal.timeout(10_000),
  });
}
