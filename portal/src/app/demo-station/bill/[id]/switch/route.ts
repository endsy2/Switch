import { getCharge, sendToSwitch } from "../../../data";
import { isFinished } from "../../../types";

/** The driver tapped Switch: sends the bill, then goes to the link that opens the app. */
export async function POST(
  _request: Request,
  context: RouteContext<"/demo-station/bill/[id]/switch">,
) {
  const { id } = await context.params;
  const charge = await getCharge(id);
  if (!charge) return new Response("Bill not found", { status: 404 });

  const location =
    charge.paid_at || !isFinished(charge)
      ? `/demo-station/bill/${charge.id}`
      : await sendToSwitch(charge);
  // 303: go there with a normal GET.
  return new Response(null, { status: 303, headers: { Location: location } });
}
