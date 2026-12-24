import { callBackend } from "@/lib/api";

/** Passes car photos on from the backend, which browsers can't reach directly. */
export async function GET(
  _request: Request,
  context: RouteContext<"/car-photos/[name]">,
) {
  const { name } = await context.params;
  const response = await callBackend(`/car-photos/${encodeURIComponent(name)}`);
  if (!response.ok) return new Response("Photo not found", { status: 404 });

  return new Response(response.body, {
    headers: {
      "Content-Type": "image/webp",
      "Cache-Control": "private, max-age=31536000, immutable",
      "X-Content-Type-Options": "nosniff",
    },
  });
}
