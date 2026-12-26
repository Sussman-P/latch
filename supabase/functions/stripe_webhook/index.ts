import Stripe from "npm:stripe@23";
import { createClient } from "npm:@supabase/supabase-js@2";

const stripe = new Stripe(Deno.env.get("STRIPE_SECRET_KEY")!);
const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

Deno.serve(async (req) => {
  let event: Stripe.Event;
  try {
    event = await stripe.webhooks.constructEventAsync(
      await req.text(),
      req.headers.get("stripe-signature") ?? "",
      Deno.env.get("STRIPE_WEBHOOK_SECRET")!,
    );
  } catch {
    return new Response("Bad signature", { status: 400 });
  }

  let error: unknown = null;

  if (
    event.type === "checkout.session.completed" ||
    event.type === "checkout.session.async_payment_succeeded"
  ) {
    const s = event.data.object;
    if (s.payment_status === "paid") {
      // Stripe can send the same event twice, so never overwrite an order
      ({ error } = await db.from("orders").upsert({
        stripe_session_id: s.id,
        stripe_payment_intent: s.payment_intent as string,
        email: s.customer_details?.email,
        amount_total: s.amount_total,
        currency: s.currency,
        shipping: s.collected_information?.shipping_details ?? null,
      }, { onConflict: "stripe_session_id", ignoreDuplicates: true }));
    }
  } else if (event.type === "charge.refunded" && event.data.object.refunded) {
    ({ error } = await db.from("orders").update({ status: "refunded" })
      .eq("stripe_payment_intent", event.data.object.payment_intent as string));
  }

  // A 500 makes Stripe retry later
  if (error) {
    console.error(error);
    return new Response("Database error", { status: 500 });
  }
  return new Response("ok");
});
