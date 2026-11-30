# Sonder Ingredients Compass

A survey for Sonder Collective members that anyone with the link can fill in. It's a static site (no build step) backed by Supabase and hosted on Vercel.

## Files

- `index.html`: the survey (all markup, styles and script)
- `results/index.html`: the members' results page, at `/results` (anonymised charts only)
- `survey-data.js`: the questions, options and budget areas, shared by the survey and the results page
- `config.js`: Supabase project URL and public key
- `supabase/schema.sql`: database table, functions and security rules
- `assets/texture-paper.webp`: paper background
- `assets/collage-bulb.webp`: light-bulb collage on the thank-you screen
- `assets/fonts/`: Sonder brand fonts as web fonts (Museo 700 for headings; TT Commons 400/600/700 for text), Latin subset
- `og-image.jpg`: link preview image (1200 × 630, from the "OG Image – Survey" frame in the Sonder Website v.2 Figma file)
- `favicon.svg`, `favicon-32.png`, `apple-touch-icon.png`: browser and home-screen icons

## How the survey works

1. **Welcome**: intro text and the respondent's name (required).
2. **22 questions, one per page**: 18 scales, two tick-box questions, a budget split and two open questions. Each page has Back and Next; on a scale, Next reads "Skip" until it's answered. Scales work with the mouse or keyboard (arrow keys, Home, End).
3. **Budget**: all 100 points must be placed before moving on.
4. **Review**: every answer on one page, editable in place, then Submit.
5. **Thank you**: thanks the respondent and says anonymised results will be shared with members before the end of the year.

Progress is kept in the browser as people go, so closing the tab doesn't lose answers. Once submitted, answers can't be changed from the survey: anyone returning on the same browser just sees the thank-you screen. If someone needs a change, edit or delete their row in the Supabase dashboard.

## Privacy and security

- The respondent's browser creates a random private key on first save. Answers are stored against a hash of that key.
- The public key in `config.js` can **only** save, load or delete the single response matching a private key (the survey itself no longer offers editing or deleting after submission). Nobody can list or read other people's answers through the website or the API.
- Only people with access to the Supabase dashboard can see all responses.
- The welcome page tells respondents that results will be shared with members anonymously.

## Setup

### 1. Supabase

1. Create a project at [supabase.com](https://supabase.com).
2. Open **SQL Editor > New query**, paste in all of `supabase/schema.sql` and click **Run**. It's safe to run again.
3. Copy the **Project URL** and the **publishable** key (`sb_publishable_...`, or the legacy **anon** key) into `config.js`. Never use the secret / `service_role` key here.

### 2. Vercel

1. In Vercel: **Add New > Project**, import this repository.
2. Framework preset: **Other**. No build command, no output directory.
3. Every push to `main` deploys the live site; pushes to other branches get their own preview link.

### 3. Link previews

The `og:` and `twitter:` tags in `index.html` point at `https://sonder-compass.vercel.app`. If the site moves to another address, update those URLs: link previews in Slack, WhatsApp, LinkedIn and email need the full address to show the image.

## Members' results page (`/results`)

`sonder-compass.vercel.app/results` shows anonymised charts: the scenario map, the spread of answers to each scale, the average budget split, and how many people ticked each giving-and-receiving option. It never shows names, open answers or "Other" text.

It's **switched off** until you turn it on, and shows nothing until at least 5 people have responded. In the Supabase SQL Editor:

```sql
update public.survey_settings set results_open = true where id = 1;   -- publish
update public.survey_settings set results_open = false where id = 1;  -- hide again
update public.survey_settings set min_responses = 8 where id = 1;     -- change the minimum
```

Names and open answers for the board stay in Supabase: `select * from public.responses_export;`

## Reading the answers

In the Supabase **SQL Editor**:

```sql
select * from public.responses_export;
```

One row per person, one column per question. Scales run from 1 (fully the left statement) to 7 (fully the right). Use **Download CSV** to take it into a spreadsheet. The raw data is in **Table Editor > responses**, where you can also delete a row.

## Good to know

- If someone takes the survey again on another browser or after clearing their browser data, it creates a second response. Spot and delete duplicates by name in the dashboard.
- Anyone with the link can submit, so keep it within the group.
- Supabase's free tier pauses projects after a week of no activity. Reopen it from the dashboard if that happens.
