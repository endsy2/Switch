import { callBackendAsUser } from "@/lib/auth";

/**
 * Shows one photo of a driver's document. The backend checks every time that it
 * was sent to this person's bank.
 */
export async function GET(
  _request: Request,
  context: RouteContext<"/loan-applications/[id]/documents/[documentId]">,
) {
  const { id, documentId } = await context.params;
  const response = await callBackendAsUser(
    `/loan-applications/${encodeURIComponent(id)}/documents/${encodeURIComponent(documentId)}/photo`,
  );
  if (!response.ok) return new Response("Photo not found", { status: 404 });

  return new Response(response.body, {
    headers: {
      "Content-Type": "image/webp",
      // Unlike car photos, the browser must not keep a copy.
      "Cache-Control": "private, no-store",
      "X-Content-Type-Options": "nosniff",
    },
  });
}
