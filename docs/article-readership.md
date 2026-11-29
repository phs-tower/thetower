# Previewing Most Read This Week

The feature starts disabled. To preview it, use an isolated Supabase project with the article
schema and test articles. The preview site's article IDs must match the IDs in that database.

1. Apply `supabase/migrations/20261129000001_article_readership.sql` followed by
   `supabase/migrations/20261129000002_article_readership_recency.sql` after the isolated
   database's article table exists.
2. Set `ARTICLE_READERSHIP_ENABLED=true`, `ARTICLE_READERSHIP_SUPABASE_URL` and
   `ARTICLE_READERSHIP_SUPABASE_SERVICE_ROLE` in the local app or a branch-scoped Vercel preview.
   Set the app's regular database environment to the test data as well. Keep the service role
   server-side.
3. Open published articles in separate browser sessions, then reload the homepage after its
   one-minute revalidation interval. Check that only published articles are ranked and the
   section stays hidden when there are no results.

The ranking uses views from today and the previous six days in UTC. Eligible articles come
from published issues dated within 48 months of the current UTC month. The latest eligible
edition gets double weight, even during a gap between issues. Each older edition's weight
halves for every three months of distance from that edition. Ties favor the newer issue,
then the higher article ID. The homepage receives article metadata in ranked order. The totals, random deduplication receipts, and rate-limit counters
stay in a private database schema. The API hashes the requesting IP with a daily keyed hash
for rate limiting. The database receives the hash and discards older rate-limit rows upon
the next accepted view. Receipts and totals expire on the same basis after seven UTC dates.
