import Stripe from "npm:stripe@23";

const stripe = new Stripe(Deno.env.get("STRIPE_SECRET_KEY")!);
const site = Deno.env.get("SITE_URL")!;
const cors = {
  "Access-Control-Allow-Origin": new URL(site).origin,
  "Access-Control-Allow-Headers": "content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });

  // Price and quantity limits live on the server so buyers cannot change them
  const countries = (Deno.env.get("SHIPPING_COUNTRIES") ?? "US").split(",");
  const session = await stripe.checkout.sessions.create({
    mode: "payment",
    line_items: [{
      price: Deno.env.get("STRIPE_PRICE_ID")!,
      quantity: 1,
      adjustable_quantity: { enabled: true, minimum: 1, maximum: 5 },
    }],
    shipping_address_collection: {
      allowed_countries: countries as Stripe.Checkout.SessionCreateParams
        .ShippingAddressCollection.AllowedCountry[],
    },
    success_url: `${site}/thanks.html`,
    cancel_url: `${site}/`,
  });

  return Response.json({ url: session.url }, { headers: cors });
});
