# Sonder Ingredients Compass

A public survey anyone can fill in with just a link. It's a static page (no build step) backed by Supabase.

- `index.html`: the survey
- `config.js`: your Supabase project URL and public key
- `supabase/schema.sql`: database table, functions and security rules

## How it works

- Respondents enter their name and answer the survey. No account needed.
- When they save, their browser creates a random private key and keeps it. The same browser loads their answers again next time, so they can edit or remove them.
- After saving they also get a private edit link (`?k=...`) to edit from another device.
- The public key can **only** save, load or delete the one response matching a private key. Nobody can list or read other people's answers through the website or API. Only you, in the Supabase dashboard, can see all responses.

## Set up (about 10 minutes)

### 1. Supabase

1. Create a free project at [supabase.com](https://supabase.com).
2. Open **SQL Editor > New query**, paste in all of `supabase/schema.sql` and click **Run**.
3. Open **Project Settings > API Keys** and copy:
   - the **Project URL** (looks like `https://abcd1234.supabase.co`)
   - the **publishable** key (`sb_publishable_...`), or the legacy **anon** key

   Never use the secret / `service_role` key in the website.

### 2. Configure

Put those two values in `config.js`. It's fine for them to be public.

### 3. Deploy on Vercel

1. Push this folder to a GitHub repository.
2. In Vercel: **Add New > Project**, import the repo.
3. Framework preset: **Other**. No build command, no output directory. Deploy.

Share the Vercel URL with respondents.

## Reading the answers

In Supabase **SQL Editor**:

```sql
select * from public.responses_export;
```

That gives one row per person and one column per question (scales run 1 = fully the left statement, to 7 = fully the right). Use **Download CSV** to take it into a spreadsheet. The raw data is also in **Table Editor > responses**.

To remove a response yourself, delete its row in the Table Editor.

## Later: sharing results

The data is ready for a results page (map, per-question spread, budget averages). The safe way to publish results is to add a function that returns only aggregates (averages and counts, no names or free text) and grant it to `anon`, then build a `results.html` that calls it. If you later want everyone to see full answers, that's a deliberate change to the security rules, best done once the survey closes.

## Good to know

- If someone clears their browser data and hasn't kept their edit link, they can't edit their earlier answers; saving again creates a second response. You can spot and delete duplicates by name in the dashboard.
- Anyone with the survey link can submit, so keep the link within the group. Supabase's free tier pauses projects after a week of no activity; reopen it from the dashboard if that happens.
