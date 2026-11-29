# Previewing readership-ranked homepage stories

The feature starts disabled. To preview it, use an isolated Supabase project with the article
schema and test articles. The preview site's article IDs must match the IDs in that database.

1. Apply these migrations in order after the isolated database's article table exists.
   - `supabase/migrations/20261129000001_article_readership.sql`
   - `supabase/migrations/20261129000002_article_readership_recency.sql`
   - `supabase/migrations/20261129000003_latest_issue_readership.sql`
   - `supabase/migrations/20261129000004_homepage_readership_issue_fallback.sql`
2. Set `ARTICLE_READERSHIP_ENABLED=true`, `ARTICLE_READERSHIP_SUPABASE_URL` and
   `ARTICLE_READERSHIP_SUPABASE_SERVICE_ROLE` in the local app or a branch-scoped Vercel preview.
   Set the app's regular database environment to the test data as well. Keep the service role
   server-side.
3. Open published articles in separate browser sessions, then reload the homepage after its
   one-minute revalidation interval. Check the featured story and its surrounding cards.

The homepage lead uses the editorial Featured flag. The four surrounding cards fill from
published articles in the newest issue first, excluding the lead. If any slots remain, earlier
issues fill them in order from newest to oldest, up to 48 months back. Within each issue,
articles are ordered by views from today and the previous six days in UTC. Ties, including
articles with zero views, follow article ID order. The previous homepage selection serves as
the fallback when ranking is unavailable.

The homepage receives article metadata in ranked order. The totals, random deduplication receipts,
and rate-limit counters stay in a private database schema. The API uses a keyed daily hash of the
requesting IP for rate limiting. Older rate-limit rows expire on the next accepted view. Receipts
and totals expire on the same basis after seven UTC dates.
