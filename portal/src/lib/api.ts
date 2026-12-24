const API_URL = process.env.API_URL ?? "http://127.0.0.1:8010";

export async function isBackendHealthy(): Promise<boolean> {
  try {
    const response = await fetch(`${API_URL}/health`, {
      signal: AbortSignal.timeout(5000),
    });
    return response.ok;
  } catch {
    return false;
  }
}
