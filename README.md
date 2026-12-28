# Latch (working name)

Tap an NFC tag to block apps on your iPhone, tap again to unblock.

## How the paywall works
You sell the tag through Stripe. The app is free but does nothing until the
account claims a real tag. Each tag holds a random secret, and the database
only stores its hash.

## Setup

### 1. Supabase (accounts and database)
1. Make a project at supabase.com and install the Supabase CLI.
2. `supabase link`, then `supabase db push`
3. Authentication, Emails: put `{{ .Token }}` in BOTH the "Magic link" and
   "Confirm signup" templates so people get a code.
4. Before launch add your own SMTP provider. The built in sender is heavily limited.

### 2. Stripe (payments), start in test mode
1. Create a product with a one time price. Copy the price ID.
2. `cp .env.example .env` and fill it in.
3. `supabase secrets set --env-file .env`, then `supabase functions deploy`
4. Add a webhook to `https://YOUR_PROJECT.supabase.co/functions/v1/stripe_webhook`
   for `checkout.session.completed`, `checkout.session.async_payment_succeeded`
   and `charge.refunded`. Put its signing secret in `.env` and set secrets again.
5. Put your project URL in `web/index.html` and host the `web` folder.
6. Test with card 4242 4242 4242 4242 and check the `orders` table.

### 3. Tags
1. `node scripts/make_tags.mjs 25`
2. Run the new `insert.sql` in the Supabase SQL editor.
3. Write each line of `write_to_tags.txt` to its own NTAG213 tag as a URL
   record (the NFC Tools app works). Lock the tag, then delete the text file.

### 4. iPhone app (needs a Mac, a real iPhone and a paid Apple developer account)
1. `brew install xcodegen`, then `cd ios && xcodegen`
2. The team and bundle ID live in `project.yml`. Change them there, not in Xcode, then run `xcodegen` again.
3. Request the Family Controls distribution entitlement from Apple now.
   You can build to your own phone without it, but you cannot ship.

To look at the screens without signing up, run a debug build and press "Open sandbox".
It uses a pretend account, tag and apps. Release builds do not have it.

## Shipping orders
Orders with status `paid` need a tag mailed. Set them to `shipped` afterwards.

## Known limits
* NTAG213 tags can be copied. NTAG 424 DNA resists this if it matters later.
* Deleting the app removes the block. Stopping that takes more Screen Time work.
* A refund marks the order but does not turn off the tag, because orders are not
  linked to tags. To turn one off set its status to `disabled`.

## Database test
Against an empty scratch Postgres database:
`psql -f supabase/tests/stub.sql -f supabase/migrations/0001_init.sql -f supabase/tests/claim_test.sql`
