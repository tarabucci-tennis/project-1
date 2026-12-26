# Court Report — Project Configuration

## What This Is

**Court Report** is an app that puts all of a racket sport player's tennis (and eventually other racket sport) life in one place — schedules, teams, leagues, availability, rosters. Today, players and captains jump between different apps and sites for different teams and leagues. Court Report is the "one app" that replaces that mess.

**In Tara's words:**
> "It's an app for players and captains to have all tennis platforms in one app. We jump from schedule to schedule for different teams and leagues. It would be extremely beneficial for all players, coaches and teams to have it all in one place."

- **Product name:** Court Report
- **Production URL:** https://yourcourtreport.com (SSL via Thruster + Let's Encrypt)
- **Droplet IP:** 146.190.112.29 (still works, but use the domain)
- **Who it's for:** Tennis players, captains, and coaches, in any league (not just USTA).
- **Tennis first (Tara, Oct 21 2026):** focus on tennis only for now. Other racket sports (pickleball, squash,
  padel) may come later, but the site must NOT mention them or say "every racket sport" until Tara decides.
- **End goal:** Tara is building this for herself first, but wants to turn it into a real product that other people pay for.

**Key people:**
- **Tara Bucci** — primary user, admin, captain of multiple USTA teams. **Building this app alone.**
- **Jaclyn ("Jaci") Staples** — Tara's teammate, first "real" user beyond Tara.
- **Tara's husband** — built the tiiny.host mockup as a design example to show Tara what Claude could do. **Not involved in building the Rails app.**

## TARA'S OPEN LIST — show it at the END of every reply until each item is done (Tara, Nov 30 2026)

Tara asked: "Keep reminding me… it gets lost in my ongoing list." End EVERY reply with a short "Your open list" (just
the open items, one line each). When she says she did one, CHECK it yourself (live site, curl, DigitalOcean connector)
before ticking it here; never tick on her word alone if it can be checked. Keep this list current in the same PR as the work.

Waiting on Tara (things only she can do):
- [ ] **Cloudflare CAPTCHA keys** → droplet Console: `echo 'SITE' > /root/secrets/turnstile_site_key`, same for
      `turnstile_secret_key`, then `SKIP_FETCH=1 bash /root/app/bin/force-deploy.sh`. Check: `curl -s https://yourcourtreport.com/signup | grep cf-turnstile`.
- [x] **RobertMah check** (Dec 11 2026, droplet): 0 RobertMah users and 0 feedback rows (whole feedback table empty);
      no sign-ups since Nov 29. Nothing to clean up.
- [x] **Password-reset check** (Dec 11 2026): the only user with reset_password_sent_at is Tara (Dec 7). Nobody else used it.
- [x] **Email sending WORKS (Dec 12 2026):** DigitalOcean blocks ports 25/465/587, so Gmail SMTP could never work.
      Site email now goes through **Brevo** (free, 300/day): smtp-relay.brevo.com port **2525**, sender "Your Court Report
      <hello@yourcourtreport.com>" (hello@ = free alias on tara@ in Google Admin). Droplet files /root/secrets/smtp_username,
      smtp_password (Brevo SMTP key, Tara pasted it), smtp_address, smtp_port, smtp_from (#414). yourcourtreport.com is
      authenticated in Brevo (GoDaddy: TXT @ brevo-code, CNAME brevo1/brevo2._domainkey). Tara tested Forgot password: received.
- [ ] **Form a Pennsylvania LLC** before charging anyone or inviting players beyond her own teams (Claude's advice,
      Dec 10 2026), then swap its name into /privacy and /terms. One-hour lawyer review of both pages before charging.
- [ ] **Try "Add USTA matches" with your own file**: Profile → Add USTA matches, follow the 4 steps, upload. Report what
      the green note says and whether your matches look right under Match History. Then share the page with players.
- [ ] **Kiss My Ace Winter Team Summary**: on the team page tap "Upload latest Team Summary", pick the TennisLink file,
      Save, then report what the green box says. Check: Schedule shows each date once, scores right. Then the other winter teams.

Claude features — using: Claude Code on the web, PR watching, DigitalOcean connector (read-only checks: droplet on,
backups). Recommended next: daily scheduled site check. Optional: Claude desktop app + Claude in Chrome on her computer
so Claude can run the droplet Console checks for her instead of copy-paste. Not recommended: multi-agent workflows (cost).

Done (keep the last few for context):
- [x] RobertMah spam deleted · old DigitalOcean tokens revoked · daily site check set up — all Dec 8 2026.
- [x] Feedback needs sign-in (#383) · Ask to join + no roster takeover (#384) · Reset-link hole closed (#385) ·
      CAPTCHA code live, off until keys (#386) — all verified live Nov 30.

## PRIVACY POLICY + TERMS OF USE (Dec 4 2026)

Public pages `/privacy` and `/terms` (`pages#privacy` / `pages#terms`, `app/views/pages/*.html.erb`, CSS block "LEGAL
PAGES" at the end of application.css). Linked from every footer: signed-in footer, a signed-out footer (now shown on every
main-layout page except sign-in, which has its own), the sign-in page footer, the public home page footer, and a "By
signing up you agree…" line under Sign Up. The text states facts about the code: **if you add an outside service (anything
that receives visitor data), a new kind of personal data, or change who can see what, update the pages and
`PagesController::LEGAL_UPDATED_ON` in the same PR.** Today's providers: DigitalOcean (hosting, backups), Google (Analytics,
Fonts), Brevo (site emails, since Dec 12 2026), Cloudflare (Turnstile), Anthropic (score screenshot reader, picture not kept). **The page names them by TYPE only** (hosting company, security
service, score-reading service; Google Analytics stays named) — Tara, Dec 10 2026, doesn't want copycats seeing her stack, and never the word "AI" on public pages (players don't trust AI yet); names given on request by email. Draft template, not legal advice. **Tara confirmed (Dec 10 2026):** operator = "Your
Court Report" (no personal name; an LLC name later), 18+, Pennsylvania law, liability = greater of $50 or 12 months'
payments, 30-day deletion with team scores kept and the name removed. **No founder name (Tara, Dec 10 2026, later):** the
"Founded by Tara Bucci" footer credit was added then REMOVED at her request; don't put her name on public pages. $50 cap kept.

## PLAYERS ADD THEIR OWN USTA MATCHES (Dec 8 2026)

Any signed-in player: profile → Match History → **Add USTA matches** → `/profile/usta-results` (4-step guide with drawn
illustrations + upload box). File = the player's TennisLink **Individual Player Record** "Send To Excel" (HTML, parsed by
`UstaResultsParser`). `UstaPlayerResultsImport` saves `player_matches` rows (source "usta", key "matchid-#1 Doubles"; re-upload
adds only new, never deletes) and the same lines into `UstaLine` (Ratings). The file's name must match the uploader (same last
name + first initial; admins exempt). `PlayerRecord` counts a USTA row once when the player has a Court Report USTA line that
day. Not verified against a REAL file in this PR (parser was built on one earlier; tests use made-up data). Tests:
`test/integration/usta_player_upload_test.rb`. The team-level Team Summary button is still Kiss My Ace Winter only.

## USTA RESULTS, EASIER (Tara, Dec 8 2026: "my biggest problem is uploading the results")

(1) **Player upload fills team lines:** the Individual Player Record upload (`UstaPlayerResultsImport`) now also calls
`UstaPlayerLineFill`: each match in the file fills HER line on her Court Report USTA team's match that day (exactly one
candidate match, else skipped; line number like the Scorecard import, Tri-Level by level), only when that line has NO
result; players = her + partner by name. Team score untouched. So roster cards / team stats count it. (2) The parser now
reads the "Championship Results" (Districts…) part too; layout never seen in a real file. (3) **Several Scorecards at
once:** the upload page's box is `files[]` multiple; 2+ files → `UstaUploadsController#bulk_scorecards` saves each straight
away (no preview), skips matches that already have line scores, lists every file (`bulk_result`). "Upload USTA scorecards"
button on every USTA team's Schedule tab for all members. (4) A Scorecard whose header says District/Sectional/National
Championship makes its new match that playoff stage. (5) Fixed: the 2nd match of a Districts day attached to the 1st
(`find_match` took the only same-day match whatever its opponent). Not done: paste-text and photo reading (photo = paid AI,
Tara said no in Sept; asked again Dec 8). Tests: `test/integration/usta_results_easy_test.rb`.

## ADD MY SCORE, NO LINEUP NEEDED (Tara, Dec 8 2026: "players aren't going to use this if it's not easy")

Any teammate can add her own line's score on a phone once the match day comes, even when no lineup was posted in Court
Report. `Match#can_add_my_score?(user)`: started, no team result yet, her line not scored yet, and she's on a line OR an
open line exists (`Match#open_lines` = no score and no players; with a posted lineup only lines it left empty).
`/teams/:id/matches/:id/my_line` shows "Which line did you play?" (big buttons, `.cr-ml-pick`, block "PICK YOUR LINE")
when she isn't on a line; saving claims that line (`line[position]`), makes the league's usual lines first if the match
has none (`prepare_open_lines`). A line someone else took meanwhile → "Someone just took that line." Button reads
"Add my score" on the team schedule / Upcoming rows / band cards (players only; captains keep Enter scores). Team result
fills only when every line is in (`fill_team_result`). Tests: `test/integration/quick_score_entry_test.rb`. Next: a paid
screenshot reader (Claude API) with cost caps; Tara chose both (Dec 8).

## SCREENSHOT READER (Tara, Dec 8 2026: chose "Both": free typing + paid photo reading)

On "Add my score" (`matches/edit_my_line`), a "Have a screenshot of the scores?" box (`.cr-sr-box`, block "SCREENSHOT
READER") posts the picture to `matches#read_score`. `ScoreReader` sends it to the Claude API (Ruby gem `anthropic`, model
`claude-opus-5-5` unless `SCORE_READER_MODEL` is set, effort low, JSON schema output) and the form opens FILLED (her line
by her name via `UstaPlayerResultsImport.same_person?`, sets, partner, opponents, W/L). Nothing saves until she taps Save.
**Cost guardrails (Tara worried about runaway bills):** sign-in + team member; off with no key; one paid read per match
(teammates reuse the match's successful read free; at most `ScoreReader::PER_MATCH` = 3 paid tries); none once the team
result is in; `ScoreRead::PER_USER_PER_DAY` = 5 a player a day; site-wide `ScoreRead.monthly_limit` (300, or the number in
`/root/secrets/score_reader_monthly_limit`) pauses it for the month; pictures only, max 5 MB. Every paid call is a
`score_reads` row (tokens, status); admins see **/admin/score-reads** ("Screenshot reads (N)" in the menu): count vs cap +
estimated $. **Key ONLY on the droplet:** `/root/secrets/anthropic_api_key`, read by `bin/server-secrets.sh`, passed by
force-/auto-deploy as `ANTHROPIC_API_KEY`. Tara must also set a monthly spend limit (~$20) in the Anthropic Console.
Never tested against the real API from here (tests use a fake client; request shape checked against a local stub).
Tests: `test/integration/screenshot_reader_test.rb`.
**Captains too (Tara, Dec 11 2026: "this is getting a little bit too complicated"):** the captain's Enter scores page (`matches/edit_results`) has the same photo box; `matches#read_scores` reads ONE picture and fills EVERY line (sets, W/L, players by name, opponents), same caps, nothing saves until Save results. Results-tab "Scores needed" rows use the Schedule's balanced columns (date | opponent | place | status | button) and the WHOLE row opens the score page (`.cr-row-link` stretched over the row; block "RESULTS ROWS" at the end of application.css).

## SIMPLE PHONE SCORES (Tara, Dec 21 2026: "really hard on a phone… I want simplicity all around")

Players never upload files. My Teams opens with an "Add your score" card (`@scores_due` in `teams#index`, `.cr-scores-due`):
matches from the last 7 days that are over, on teams WITHOUT a league-site link (those sync hourly), where the player
`can_add_my_score?` (button "Add my score") or a captain/admin has no line scores yet ("Enter scores"); max 3.
`can_add_my_score?` no longer closes on a team result alone (USTA Team Summary has none of the lines); `fill_team_result`
never rewrites a result/summary that is already in; `Match#line_scores_in?` gates the screenshot reader. Score pages
(`edit_my_line`, `edit_results`): photo box first, one tap ("Take or choose a photo" sends it), "or type it below",
no Feedback pill (it covered Save). TennisLink file buttons carry `.cr-file-only`
(hidden ≤720px): Team Summary upload, Upload USTA scorecards/file, scoresheet "Upload Send To Excel file", profile
"Add USTA matches". Tests: `test/integration/simple_phone_scores_test.rb`.

## THUMBS UP OR DOWN (Tara, Dec 24 2026: "let's have players get a private thumbs up or down on features")

One quiet question above the footer on the main feature pages (`shared/_feature_vote`, rendered by the main layout, CSS in
beta.css). Which pages ask, and the wording, live in one list: `FeatureVote::FEATURES`. One answer per player per feature;
tap the same thumb again to take it back; thumbs down offers "Tell us what to fix" (opens the Feedback popup). It's a Turbo
frame, so answering never reloads a half-typed score or lineup. PRIVATE: players never see votes or totals; only admins do,
with names, at the top of /admin/feedback. Tests: `test/integration/feature_votes_test.rb`.

## PROFILE BY LEAGUE (Tara, Dec 13 2026: "split my page details by league… I play with different players for different leagues")

Lineup Quick Facts = THIS season (lines on the player's current teams, same split as Teams / Past seasons, plus league-site
rows dated on/after the earliest current team's start), one row per league and one row per USTA team (Tri-Level counts as
USTA): matches W–L, usual line ("6D · 4 of 8", most played, tie → most recent), singles, best partner (3+ together, else
"most played with"). Replaced the old blended "Usual Doubles Line" (it said 3D from last season's Legacy 2). "Stats for"
now has All leagues / By league (`?league=USTA|Del-Tri|Bux-Mont|Cup`, `PlayerRecord.new(user, league:)`, all seasons of
that league) / By team. `ProfilesController#build_quick_facts`, CSS block "QUICK FACTS BY LEAGUE". Tara's stated lines:
Del-Tri 6 with Heather, USTA mostly 1 / singles. Tests: `test/integration/lineup_quick_facts_season_test.rb`.

## COURT REPORT RATING ESTIMATE (Tara, Dec 13 2026: "a rating system based on matches won on USTA. Just usta.")

`RatingEstimate` (app/services/rating_estimate.rb), computed on the fly from `RatingsHistory.lines` (uploaded UstaLines +
Court Report USTA line scores); no database column. Our OWN method, nothing from TennisRecord (Tara, Sept 2026: "I don't
want to take anything from tennis record"). Start = middle of the official USTA level's band (4.0 → 3.75), else the line's
level, else 3.25. Each line oldest first: sides' numbers (pair average) predict the game share (0.5 per point → a side 0.5
better should win 75%); match rating = number + (actual − expected)/0.5, capped ±0.5; partners move together; estimate =
start (worth 3 matches) blended with the last 12 match ratings; two passes so unknown opponents start from pass 1. Lines
under 6 games skipped. A match tiebreak as 3rd set ("1-0" or "10-8") counts as a 6-4 set, and a win always counts as at least a 0.52 game share (Dec 18 2026, shipped apart from #422). Shows only with 3+ matches; "plays like a 4.0" = 3.51–4.00. **Admins only**
(`RatingEstimate::SHOW_TO_EVERYONE = false`, Tara chose "only I see it at first"): estimate tile + "About the Court Report
estimate" note + Match rating column on /ratings/player, Estimate column on /ratings. Always labelled "not official". The old
hidden `RatingCalculator` (flight level as opponent strength) is untouched and still hidden. Del-Tri/Bux-Mont place players by
the OFFICIAL USTA rating, not this. Tests: `test/services/rating_estimate_test.rb`, `test/integration/rating_estimate_page_test.rb`.

## RECORD WITH EACH PARTNER (Tara, Dec 13 2026: "I love 1, 2 and 3, please build it")

Profile section "Your record with each partner" (`profiles/_partner_records`, `#partners`, CSS block "PARTNER RECORDS" at
the end of application.css), under Playing Stats. `PartnerRecords` (app/services/partner_records.rb) reads the same
`PlayerRecord` lines as the rest of the profile: doubles only, ONE CARD PER LEAGUE (USTA, Del-Tri, Bux-Mont, Inter-Club;
`PlayerRecord.group_for`), never blended. Columns: Partner (links to her profile when exactly one Court Report player
has that name) | W–L | Games won–lost | Last played. Order = most recent partner first, then most matches: NO win % and
NO ranking. Games: Court Report lines via `MatchLine#games_total`; league-site rows via `PlayerRecord.games_from_score`
(a player's own TennisLink file prints the WINNER's games first, Tenniscores prints hers first); lines without set
scores add to W–L only, with a note. Respects "Stats for <team>". Teammates see it too (plain facts). It REPLACED the old
blended, best-%-first "Doubles Partner Win %" list and the "Best Doubles Partner" line under it; the Best Partner tile in
Lineup Quick Facts is unchanged (Tara to decide). Not on the roster card yet. Tests: `test/integration/partner_records_test.rb`.

## PREVIEW THE OTHER TEAM (Tara, Dec 13 2026: "a preview of the other team before a match")

`/teams/:id/matches/:id/preview` (`matches#preview`, `OpponentScout`, view `matches/preview`, CSS block "OPPONENT PREVIEW").
Linked from the match page ("Preview <team>" next to Ask who can play) and the first chip in each upcoming Schedule row's
drop-down. Team members only. Players = every name typed (or uploaded from a Scorecard) as an OPPONENT on a scored line vs a
team with that name (name compared lowercased, punctuation ignored), on any Court Report team in the SAME league group.
Per player: official USTA level (only when exactly one Court Report person has that name and a rating), record + last 5,
top 2 partners (record together), usual line. Records stay per league: USTA = `RatingsHistory.lines`; others = Court Report
line scores in that league group. Facts row: standings (`division_teams` by name), past meetings W–L, players on file.
League-site teams (division team with source_url) also load the existing live roster pop-up body (`division_teams#roster`).
**No odds/win %** (Tara agreed predictions wait for more data). Tests: `test/integration/opponent_preview_test.rb`.

## COURT REPORT RATING (estimate), SPLIT TEST (Tara, Dec 13 2026: "go" on the plan)

`CourtReportRating` (app/services/court_report_rating.rb) replaces the `RatingEstimate` method once Tara approves.
Start mid-band (4.0 → 3.75; no level → line level, a mixed/55+ pair total halved); expected game share from the gap
(0.5 better → 75%); move = sensitivity × (actual − expected) × league weight (USTA 1, Del-Tri/Bux-Mont/Cup 0.5), capped
0.30 for a first match shrinking 0.02 a match to 0.10; repeat the season until settled; shown number blends the start
(worth 3 matches). Skips lines under 6 games. **Confirmation (Tara approved):** existing and uploaded scores count as
confirmed; only new player-typed scores will wait for a captain (not built yet). **Split test:** `RatingSplitTest`,
admin-only `/admin/rating-test` (settings can be tried as ?sensitivity=…), matches before Dec 1 2026 only. Tune on
GROUP A only; `?reveal=group-b` exactly once at the end, report misses honestly, NO retuning after. Nothing live
(players see nothing) until Tara approves group B. PR #422 (open Ratings to all) on hold until then; its tiebreak fix shipped separately Dec 18. Dec 13: Claude
uploaded the 9 test players' 2026 TennisLink Individual Player Records via /ratings/upload (264 new lines).

## ASK SUBS (Tara, Dec 13 2026: "Maybe texting a sub list to see if they're available"; chose "From your phone (free)")
No texting service: the captain's phone sends it (`crShare`). "Ask subs" button (`matches/_sub_poll_share_button`,
shown only when the team has subs) next to "Ask who can play" on the team Schedule and match page, and inside a
"You need N more players" box on Set Lineup (`.cr-lineup-short`, needed = `lineup_slot_plan` total). Link
`/a/:token/subs` = same match poll, listing only `sub_rows`; answers save as Availability. `availability_counts` is
roster-only now, with `:sub_in` apart. Subs who said Yes get a chip in Set Lineup's Players panel. Paid automatic
texting was rejected (monthly cost + carrier sign-up). Tests: `test/integration/match_poll_test.rb`.

## LINEUP RATING ORDER (Tara, Dec 13 2026: "higher ranked players play the higher lines"; chose "Warn me, let me decide")
Set Lineup shows "Check the order" (`.cr-lineup-order`, `lineup_pick_controller#_showOrder`) when a lower line's pair
average (or singles player) USTA rating beats a higher line's. A warning only, never blocks saving (USTA doesn't require
rating order). Lines with an empty spot or an unrated player are skipped. Not on Tri-Level. Ratings = `@line_ratings`
(roster + subs). Tests: `test/integration/lineup_rating_order_test.rb`.

## CALENDAR GAMES ARE MATCHES (Tara, Dec 11 2026: "They're always going to be a match unless somebody types in a friendly or a round robin")

A team-calendar entry that is a league game (`TeamEvent#should_be_match?`: not friendly/clinic/round robin/lesson/
dinner…, and it names an opponent or its kind says Match/Playoff) becomes a real `Match` when it's added
(`TeamEventsController#create` → `TeamEvent#convert_to_match!`), so it can hold scores and "Add my score" works.
Database update `20261211150000_calendar_games_become_matches` converted the existing ones (skips a day that already
has a match vs the same opponent). "Make this a match" stays for leftovers. Tests: `test/integration/event_to_match_test.rb`.

## USTA REFRESH LOOP (Tara, Dec 1 2026) — Kiss My Ace Winter only, others after she checks it live

Team page Schedule header (`.cr-usta-refresh`): "Upload latest Team Summary" (a label around a hidden file box; picking
the file opens the usual preview, nothing saves until Save; captains/co-captains/admins/team creator only) + "Last Team
Summary upload <time>" (`tennis_teams.usta_summary_uploaded_at`, set only by a Team Summary save, for everyone to see).
After Save: green box "X new, Y updated, Z already up to date" (`UstaTeamSummaryImport::Plan#counts`, passed in
`flash[:usta_import]`), the played matches still without a score, and how many have a team score but no line scores.
**The Team Summary has NO line scores** — only each match's Scorecard file has them. Fixed: a calendar entry ("Kiss My
Ace Winter vs Ball Busters (Away)") on a date the file covers became a SECOND copy of that match; now the file's match
takes its place (time, place, home/away kept) and the entry is removed. Gate: `TennisTeam::USTA_REFRESH_TEAMS`
(`usta_refresh_loop?`); add a team's name there to switch it on. Matching/scoring logic unchanged. Known limit: a match
TennisLink moved to a new date is added as a new match (old date stays; captain deletes it). Tests:
`test/integration/usta_refresh_loop_test.rb`.

## Critical Dates

**Known real first-match dates for each of Tara's four teams:**

| Date | Day | Team | League | First Match |
|------|-----|------|--------|-------------|
| **April 14, 2026** | Tue | Kiss My Ace | USTA 40+ | vs. Kinetix Deuces Wild (HOME, Bryn Mawr Racquet Club) |
| **April 17, 2026** | Fri | Pour Decisions | USTA 18+ | vs. No Drama Mamas |
| **April 27, 2026** | Mon | Philadelphia Country #2 | Inter-Club | vs. Laurel Creek #1 (AWAY, 10:00 AM) |
| (already over) | — | Legacy 2 | Del-Tri | Season ran Oct 3, 2025 – Mar 20, 2026 |

**April 21 note:** When Tara first mentioned "April 21" as the deadline for her second team, she was approximating. **No team actually has an April 21 first match.** The real next-after-April-14 date is **April 17 (Pour Decisions)**. So the practical "by when must Court Report work?" target is:
- **April 14:** Kiss My Ace opener. Tara will use MatchTime for this one.
- **April 17:** Pour Decisions opener. First real opportunity to use Court Report.
- **April 27:** PCC opener. Second real opportunity.

## How Tara Prefers to Work

**Tara is not a technical person.** Important working norms:

- **Plain language only.** No jargon. Don't say "migration" — say "database update." Don't say "turbo stream" — say "the page updates without reloading." Don't say "deploy" without explaining "push the code to the live server."
- **Be direct and specific.** Tell her exactly what to click, exactly what to type, exactly what URL to visit.
- **Be honest about uncertainty.** If code isn't tested, say so out loud. If you're guessing, say so.
- **Phase work in small pieces.** Don't try to build everything at once. Get one slice working and shippable before starting the next.
- **Verify before declaring victory.** Don't say "done" if you haven't actually tested it works in a browser.
- **Ask before building.** If the task doesn't match what's in the code, ask clarifying questions first — don't just start coding on assumptions.
- **Every design must look clean and professional** (Tara, Oct 16 2026). Even sizes and spacing, nothing cut off or
  needing a sideways swipe on a phone, no lopsided wrapping. Before shipping any visual change, render it: this sandbox
  has Playwright + Chromium (`require('/opt/node22/lib/node_modules/playwright')`). Build a static HTML mock that links
  the real `app/assets/stylesheets/*.css` with the page's markup, screenshot it at 360px, 390px and 1280px wide, and
  look at the screenshots. Fix what looks off before opening the PR.
- **No hollow areas** (Tara, Oct 16 2026): on computers, never let a name sit far left with its buttons far right
  across a wide empty gap. Cap widths for single-column pages (lists/forms ~680px via `.cr-rp-narrow`, friendly page
  760px, team page 760px) and use the width for content (e.g. the schedule's date | opponent | location | status row).
  Keep buttons in rows aligned (reserve space for a missing button). Check at 1280px, not just phones.
- **Balanced rows, no wasted space** (Tara, Nov 29 2026: "looks messy and AI… act as a high-end designer"): on computers,
  spread a row's columns across the whole card in proportion (`minmax(0, 1.2fr) minmax(0, 1fr) 150px`), like a printed
  fixture list. Never one big empty gap, and never everything bunched left with the right half empty (she rejected both).
  Fill a short row with useful facts (e.g. profile team rows got a Record column). Block "BALANCED ROWS" in application.css.
  Friendly "Who's playing" = two columns on computers, with the claim bar as the card's top strip.
- **One centered column per page** (Tara, Oct 23 2026; repeated Oct 30 2026 — she has had to ask about this
  MANY times, so treat it as a hard rule): every page and every new piece sits in one centered column with matching
  left/right edges, never stretched across a wide screen. **Widened Nov 18 2026 (Tara: "760px left ~450px of grey
  each side")**: every page column (My Teams, team page, calendar, lookup, lineups, ratings…) is **920px** (Tara, Nov 18 2026, later
  the same day: 1040/1200 felt too wide on her computer — "make it thinner"), set once as `--cr-col` in application.css. Forms stay narrow (`.cr-rp-narrow` 680px). Check at 1920px too, not just 1280px.
  **Before shipping ANY visual change, check the 1280px screenshot against this list:**
  1. Is the content as wide as (not wider than) the tab bar / header above it? Same left and right edges?
  2. Does any row have a name or title at the far left and its details/tags far away? → Put details right after
     the name: cap the name/info column (e.g. `minmax(0, 230px)`) and let the LAST column before the buttons flex.
  3. Do the columns line up from row to row? → Use fixed widths for tag/button columns (grid), never `auto` per row.
  4. Only action buttons may sit at the right edge, and they line up with each other.
  Examples that follow this: team page schedule rows, roster table (#271), My Teams Upcoming rows (#272).
- **Database update dates:** a migration's timestamp must not be more than ~1 day in the future, or Rails refuses to
  load the schema and every test fails (hit on PR #196).

## League Rules (REMEMBER THESE — per Tara + the verified Sept 2026 build brief)

Tara asked that all her leagues' rules be remembered across sessions. Store any
new rule she states here. The exact Bux-Mont EAST rules PDF
(`buxmont.tenniscores.com/leaguedata/library/94/EAST_version_4_rules___Buxmont_.pdf`)
is robots-blocked AND cannot be text-extracted in this sandbox (no PDF tooling —
renderer, pdftotext, and zlib stream extraction all fail on the embedded-font
PDF). **Tara supplied screenshots of the full rules on Sept 21 2026** (Sections
A–I) — the low-res but legible content is captured below and CONFIRMS the build
brief's Bux-Mont rules. Exact numbers on the rating chart (Section E) were too
small to read precisely; everything else is captured.

**From the PDF — "EAST 2026-27 Rules for players and captains (version 4)":**
- **Section A (Captain Responsibility):** roster due ≥ 5 days before the first
  match; add subs via the Tenniscores team-site tab *before* the match so they
  print on the score sheet; free defaults = 1 court/match, 48 h notice, 3/season
  (Mon notify by Fri 2 PM, Fri by Wed 2 PM); paid default $80 (B)/$100 (A);
  exchange printed scorecards at match start and lineups are then final; home
  captain enters score within 24 h, away confirms/disputes within 48 h, hard
  deadline **Wed 5 PM**, unconfirmed → official automatically.
- **Section C (Format of teams):** all players & subs must be **≥ 19** by the
  first match; **Division B = 6 doubles pairs / 12-player roster**, Division A =
  5 pairs / 10; **40% minimum play**; **C.4** a replacement inherits her
  predecessor's match count (they combine toward 40%); **C.5** a player who
  changes lines carries her own count; **C.7** a player may be rostered on only
  one team, double-rostering needs Director approval.
- **Section D (Rosters):** a new team must submit a complete roster to the League
  Director by **June 30**; roster is an order-of-strength list on Tenniscores;
  ratings are used for lineup order and are frozen at season start.
- **Section D (Substitutes):** a sub plays in place of an absent rostered player,
  **max 3 matches/day**; sub court-range is promoted/relegated by record (>60% win
  at a range → move up a level; <40% → move down); **USTA-rated subs are exempt**
  from the range cap; **B players who play courts 1–3 may not sub in A**, and A
  players who play courts 1–3 may sub in B only on courts 1 and 3; lineup shifting —
  a player may move UP any number of positions to prevent a default (subject to the
  rating chart), or DOWN exactly one; **club-loyalty/transfer:** a sub plays for one
  club, but from the first January match a player may transfer to finish the season
  with another club.
- **Section E (Rating chart):** each court position has a min/max rating and combined-
  pair caps (e.g. A1 combined max, B2 combined min); pairs must fit the chart.
- **Section F (Penalties / Retirement / Default scoring):** **late arrival** deducts
  games by 5-min band — **0–5 late = −2, 5–10 = −4, 10–15 = −6, 15–20 = −8, 20:01+ =
  automatic match default**; **leaving court mid-match −2 (0–5 min) / −5 (5–10) then
  default**; **phone sounds −2, actively answering −2 more**; penalty games come off
  at the very end. **Late/default scoring:** the punctual pair gets the win plus the
  average games won on that team's other courts; the defaulting pair gets a loss and
  0 games. **Injury retirement:** the retiring pair keeps games earned to that point;
  the winners get the greater of the games at retirement or their team's court average.
- **Section G (Reschedules & Makeups):** every match is expected to be played;
  postponement only for hazardous conditions / closures / acts of God / a Director
  directive; **one makeup week is built into the schedule**; a single unplayable court
  is recalculated, not rescheduled.
- **Section H (Rules & Grievance Committee):** grievances by **email only, ≤250 words**,
  filed **within 3 days** of the match (to Director + opposing captain), response due
  within a week; the committee may adjust scores or issue sanctions; the Director may
  rule directly on clear infractions.
- **Section I (Determining League Winners):** standings by total **match points**;
  ties broken by **court/line wins**, then total games; **promotion/relegation** —
  win your division and you **move up a division**, finish low and you drop; a team
  must meet the 40% roster-play requirement to be eligible; **no district/sectional/
  national rounds** (top division simply wins its division).


### Bux-Mont (Tenniscores)
- **Everything is counted in TOTAL GAMES.** A court/line is won by the pair with the
  **most total games across the whole match** — sum every set in the string, NOT most
  sets won (Rule B.7). The **team match** goes to whoever wins **more courts**; a 3–3
  court tie is broken by **total games across all courts** (Rule B.8).
- **Advancement = win your division → move UP one division (promotion).** Finish low →
  relegated down a division. **There are NO districts / sectionals / nationals** (that's
  USTA). If you're already in the **top division**, winning it just means you won that
  division — there's nowhere higher to go. *(stated by Tara, Sept 21 2026)*
- **Timed play:** 10 min warmup, then **1 h 15 m** of play + 5 min reserved for a
  tiebreak. Play stops on the signal; **only fully completed games count** — so partial
  scores like `5-5`, `4-3`, `6-5`, `0-2` are NORMAL, never parse errors.
- Tied on total games in a line → 9-point sudden-death tiebreak (first to 5); winner
  **adds 1 game**. Tied team match after everything → each team gets **half a point**
  (records need decimals, not a tie boolean).
- **Division B = 6 doubles pairs / 12-player roster** (Advantage Us is B). Division A =
  5 pairs / 10 players.
- **Defaults (A.6):** 1 free default per match, one court, different lines, 48 h notice,
  **3 free per season**. Monday matches: notify by **Fri 2:00 PM**; Friday matches: Wed
  2:00 PM. Past that it's $80 (Div B) / $100 (Div A); default at 20:01 late.
- **Score confirmation (A.11):** home captain enters within 24 h, away confirms/disputes
  within 48 h, hard deadline **Wed 5:00 PM**. **Unconfirmed scores become official
  automatically** — this is the real data-integrity risk, not tampering.
- **40% minimum play (C.3):** a rostered player must play ≥ 40% of the season's matches
  (18 dates → 8). Open Q: do the 3 byes count toward the denominator (→ 9)?
- **Penalty games** are deducted at the very END, after the tiebreak (phone sounds −2,
  answering −2, lateness −2/−4/−6/−8 by 5-min band, leaving court −2/−5). **A published
  score may have been reduced for reasons unrelated to play.**

### How a line is won, per league (Tara's rules comparison, Nov 22 2026)
- **Del-Tri and Bux-Mont: TOTAL GAMES** across every set played (timed play; an unfinished last set counts its games).
  Tara's example: win 6–5, lose 3–6 → you lose the line 9–11. Del-Tri team: most lines, 3–3 is a tie. Bux-Mont team:
  most courts, 3–3 broken by total games. **USTA: SETS**, best of 3, 10-point match tiebreak in lieu of a 3rd set
  (TennisLink stores it as "1-0"). **Cup (Inter-Club): SETS**, best of 3 FULL sets, never a tiebreak instead of a 3rd.
- Code: `TennisTeam#line_rule` (:games / :sets), `#line_rule_text`; `MatchLine#games_total` / `#sets_total`.
- **Nov 20 Legacy 1 vs Penn Oaks 1 is a real L 2-4.** The QA checker read the winning (opponent) pair, which the match page
  listed first, as Legacy's and asked to flip it to W 5-1 (items #122/#127). Don't. Since Nov 22 the scoresheet puts OUR pair
  first, labels both pairs with their team, adds Set 1/2/3 headers and the line total, and states the league rule.
- Still wanted (Tara's Section Q, not built): a per-league ruleset that COMPUTES W/L from scores and flags a stored W/L that
  disagrees, a "How this league scores" card, ruleset-driven standings columns/tiebreaks, default/retirement entry types,
  score-entry deadlines (Del-Tri Mon 5 PM; Bux-Mont 24 h / 48 h / Wed 5 PM; USTA confirm 48 h). Del-Tri ratings = the USTA
  rating issued the previous December, fixed for the season.

### Ratings — who owns them (stated by Tara, Sept 22 2026)
- **USTA is the ONLY league that sets a player's rating.** Your USTA results feed the
  year-end USTA/NTRP computer rating (e.g. Tara is 4.0). USTA is "completely different"
  from the other leagues in this one way: it's the rating authority.
- **Bux-Mont, Inter-Club ("club"), and Del-Tri do NOT change your rating.** Playing (or
  winning/losing) in those leagues has zero effect on your USTA/NTRP number. They each
  run their own separate systems.
- **But your USTA rating STILL matters inside those leagues** — it's used to decide
  which lines/courts you're eligible to play and the lineup order (see each league's
  rating chart / court-eligibility rules). So the flow is one-directional: USTA rating →
  determines your lines everywhere; other leagues' play → never feeds back to the rating.
- **Implication for Court Report:** a player has ONE true USTA rating (store on the
  person), which drives line eligibility across all four teams. Per-league "ratings"
  like Tara's Del-Tri 3.5 are that league's own internal number, not her real rating —
  keep them clearly labeled and separate, never averaged with the USTA figure.

### USTA (TennisLink)
- **Points per position**, untimed, standard sets.
- **Games-won % EXCLUDES defaulted matches and CANNOT be recomputed** from the published
  games columns (Kiss My Ace shows 56.83%; 390/(390+278) = 58.38%). **Store USTA's
  published figure; never recalculate it.**
- **Advancement:** Adult 18+/40+ (Middle States) → Flight → **District → Sectionals →
  Nationals**. **Tri-Level** → Flight → **Sectionals (Hershey), NO district round.**

### USTA Tri-Level (stated by Tara, Oct 8 2026)
- **Its own USTA league.** Each team plays **three levels**, one **doubles** line per level,
  no singles: AGC Aces = 4.5 / 4.0 / 3.5, Tri Hards = 4.0 / 3.5 / 3.0. Team scores are
  out of 3 (2-1, 3-0). **A line is a level, not a player limit: players can play UP**
  (e.g. a 3.5 on the 4.0 line). Never restrict who can be picked for a line by rating.
- In code: `TennisTeam#tri_level?`, `#tri_levels` (from the flight name). Lines are labelled
  by level ("4.5 Doubles"), so their internal order (line 1 = highest) doesn't matter to users.

### Del-Tri (Tenniscores — same platform as Bux-Mont, stricter privacy)
- **Divisions 1–6 with promotion/relegation, NO postseason.** Points = total games won.
- Sub eligibility is by rating AND court (Div 3: 4.0 subs only on courts 1–2; Div 4: 4.0
  players only on courts 1–3). Ratings frozen at season start. 2026-27: 10/02–12/04 +
  01/08–03/12.

### Cross-league display rules (from the build brief)
- **Never put the two leagues' games-% in one ranked column** — Bux-Mont's is
  penalty-contaminated and clock-truncated; USTA's is not. Label each with its basis.
- **Line win rate is the honest cross-league number.**
- Always show **both sides of a count** (`41–63`), never one (`63 games lost`), and show
  sample size next to every percentage. Suppress percentages under 5 lines played.

---

## LOCKED PALETTE — teal wins (Tara's final decision, Nov 22 2026) — SUPERSEDES every palette note below

Do not revisit, do not propose alternatives; if anything older (the SITE PALETTE, WARM-UP, FINAL LOCKED PALETTE and
DESIGN SYSTEM notes below, or an older prompt) contradicts this, THIS wins. Lives in one place in code: the
"LOCKED PALETTE — teal wins" block at the END of `app/assets/stylesheets/application.css`.
- **Text:** navy **#1B2A4A**, ALL text everywhere (never grey text).
- **Buttons:** blue **#3F6C8A** (option C, Tara's Nov 19 pick), hover **#335A74**, **white** text — EVERY primary button
  site-wide (Set lineup, Edit scores, Sync scores, + New Team, Make this a match, Search, + Book a friendly, + Add Match,
  lineup Save/Post…). One style. Classes: `.cr-btn-gold` (name kept, now blue), `.cr-btn-primary`, `.cr-cu-btn`,
  `.cr-lu-btn.is-primary`, `.cr-sb-newbtn`, `.cr-chip-btn-primary`, `.cr-band-btn`, `.cr-sync-btn`, `.cr-match-scores-btn`.
- **Accent:** Court Green **#6CAF7E**, tint **#E4F3E8** — Header Band, small marks, scores-section background. NOT the win colour.
- **Wins:** teal **#1B6B5A** chip, white letter. **Postseason banner** (team page "AGC Aces — Districts / Sectionals / Nationals", `.cr-playoff-banner`) is the same teal with white words (Tara, Nov 23 2026; was near-black + gold). **Losses:** grey **#6B7688** chip, white letter. Every W/L chip, every page.
- **DEEP GREEN = the win teal, used more (Tara, Nov 23 2026, option B "bolder"):** team-page banner, Ratings banner and the
  Team Standings header bar are solid #1B6B5A with white words (white side cards inside stay white/navy); a 3px deep-green line
  under the header; current left-menu item, current tab and today on the calendar marked in deep green; standings league rows
  and Upcoming week headings use it as their side mark. Still NOT on buttons (blue) or text (navy). Block "DEEP GREEN" at the end
  of application.css.
- **Page:** pale blue; **cards** white/cream, 1px border. **Headings** Fraunces; body clean sans.
- **NO GOLD on the site** (#C9A227, #E3C84F, #D9C08A all tried and rejected). Exceptions (separate assets, don't touch):
  the logo ball, the bouncing ball, the gold net in `court-side-gold.jpg`. The six colourful feature-tile icons on the
  sign-in / public home pages (#329) are also untouched. Emails (LineupMailer, password reset) were not recoloured.
- Check for regressions with a computed-style scan (a Playwright script flagging gold-ish colours and navy-filled
  buttons on every page) rather than grepping CSS: old rules are overridden, not deleted.

## RULEBOOK — sizes, fonts, buttons (Tara approved the design audit, Dec 8 2026)

Audit: https://claude.ai/artifact/UR85grxRwWnVrzR2oybjNf. Block "RULEBOOK" at the end of application.css (tokens
`--cr-fs-*`, `--cr-s1..8`, `--cr-r-*`). Text sizes ONLY 12/14/16/18/24/28/36px (nothing under 12; one temporary exception:
phone month-calendar chips, until the My Teams step); Fraunces for titles/names, Inter for everything else (Bebas Neue and
JetBrains Mono removed; logo untouched); buttons = Main (blue) / Second (white + #b9c6d4 outline), radius 8px, 44px or 36px
in list rows, sentence-case labels ("Set lineup", never "Set Lineup"); corners 8 / 14 / pill (status pills only); page
widths 920 (pages) and 680 (forms) only. Every page title = `.cr-page-title` / main h1 at 36px (28 on phones).
Tara's answers: phone team page shows ONE tab at a time; doodles stay but never behind titles/tabs; remove the team page's
four boxes (Wins/Losses/To play/Players). Rollout, one PR per step: 1 rulebook (done) → 2 team page (done: phones show the tab bar as an even 3-across grid and ONE
tab at a time, the old ≤720px "hide tabs, stack every panel" rule is gone; 4 stat boxes removed, Players moved into the banner;
banner eyebrow no longer repeats the team name; "Team colors: not set" only for captains/creator/admins; team-page titles sit
on a page-coloured strip so doodles never run behind them) → 3 My Teams (done Dec 24: every `.cr-page-header` sits on a soft
page-coloured strip so doodles stay off titles; standings W/L headings plain; Upcoming hides the redundant "Upcoming" pill and
shows 6 "Later" games + "Show N more games"; phones get Players & Teams / Ratings / + New team in one row; a location typed as
just "Away"/"Home" no longer prints as the venue; "+ New team" sentence case. Test: `my_teams_polish_test.rb`) →
4 match/lineup (done Dec 24: match page = one white `.cr-mh` header card, opponent as the 36px title, date · time · side,
venue, ONE action row (Set/Edit lineup, Ask who can play, Ask subs, "Preview opponent") with share + calendar icons at its end
(top-right corner on phones); lineup card has a "Lineup" title strip with Share lineup; Time column only when lines start at
different times; your row in the green tint. Set lineup: help folded into "How to set the lineup", line cards two across ≥900px.
Test: `match_page_design_test.rb`) → 5 profile/ratings/players (first pass Dec 24: Settings / Site members moved into the profile card's top
line, no floating buttons; player name = h1 28px serif (24 phones); team league badges a green-tint pill, not black;
`.cr-rp-page` lost its 16px side inset on computers so Ratings/Friendlies/members match the footer edges) → 6 friendlies + forms (first pass Dec 24: friendly Scores form = Court | Pair 1 | Pair 2 and Set 1 | 2 | 3 in even
columns, the open form's summary is a heading not a 2nd button, Lock scores at the card's right; Friendlies title + every
`h1.cr-page-title` on the doodle-free strip; form labels navy) → 7 public home/sign-in/sign-up (first pass Dec 24: buttons sentence case "Get started, it's free" / "Sign in" /
"Create your account"; home + sign-in feature tiles share one height (were square); home grey text → navy; sign-up badge =
deep-green tile with the drawn ball, no 🎾 emoji; "Sign up" title; sign-in headline on the doodle-free strip).

**Tablet + stats pass (Dec 25 2026, block "TABLET + STATS PASS"):** fixed the title strip covering the line under page titles (bug from
#442); 720–899px: team banner two columns, schedule and Availability rows on one line; match page uses the page's full column;
phones: a player's rating history = one card per match (`.cr-rp-hist`; it used to hide opponents and push the score off
screen), Recent Matches two-line rows. Judge stats pages with sample line scores in the local database (none are seeded).

**Feedback in the menu (Dec 25 2026):** signed in, the floating Feedback pill is gone (it covered row buttons); "Feedback · Still in
beta" is in the left menu under Explore and opens the same popup. Signed-out pages have no menu and keep the pill.

## NO WASTED SPACE (Tara, Dec 14 2026: "I keep being surprised… go through every single page")

Tara checks pages at TABLET width too (~820px), not just phone and 1280. Before shipping any visual change run the
checker: app on localhost:3000, then `CHECK_EMAIL=… CHECK_PASSWORD=… node test/visual/space_check.js /tmp/space-check`
(widths 390/820/1024/1280, every main page signed in + out). It flags cards with an empty band at the bottom, short
cards whose content stops far from the right edge, and sideways scroll; must print nothing. Fixed in this sweep: team
banner "Next match" card at 560–899px (fits its content, or Next match | Last 5 side by side), match page uses the 920
column + a short "No lineup posted yet" card, Create a Team / Find a Team = 680 form column (`.cr-form-col`,
`.cr-form-card`), friendly claim strip has its prompt text, Find a Team result rows two columns. Block "NO WASTED
SPACE" at the end of application.css. Still open: single upcoming friendly card at half width; Availability rows at 820px.

## PLAYER STATS = PROFILE (Tara, Dec 8 2026: "too much on one team page")

The team page's "Player stats" tab is GONE. Roster rows show the player's line record for that team (W–L, after the
rating) and the name opens a small stats card (`teams/_player_peek`, `player_peek_controller.js`, CSS block "ROSTER STATS
CARD"): hover on computers (clicking the name still opens the profile), first tap on phones (tap again / outside / Esc
closes). Card = rating, team · season, Record / Won % · N lines / Usual line, last 3 matches, "See full stats" →
`player_path(user, team: team.id)` (the profile's "Stats for <team>" view). Numbers come from `PlayerRecord.team_cards`
(same lines as `PlayerRecord.new(user, team:)`). Moved: "Open full stats sheet" → Roster header; Doubles Pairs → Captain tab
(replaced the old Doubles Pairings table). Dropped: the team charts (Team Record, Singles vs Doubles, Win % by Line, Matches
per Player, Recent Results); the banner shows record + last 5. Phone tab bar is a 6-column grid (5 tabs = 3 + 2 halves).
PR #85 closed (replaced by #399). **Cue (Tara, Dec 8: players won't know names open a card):** dotted underline + small
stats icon after every roster name, and a hint above the roster ("Tap a player's name to see their stats." on phones,
"Point at a player's name…" with a mouse).

## UPCOMING LAYOUT (Tara, Nov 23 2026): option B

My Teams → Upcoming keeps band cards two across, under week headings "This week / Next week / Later" (`week_bucket` in
ApplicationHelper, Mon–Sun on the Eastern clock; `.cr-week-head`). Tara found two-across hard to read in order without them.
The team Schedule tab is still rows (its drop-down holds captain actions); not changed yet — ask Tara.

**Ratings → USTA teams (Tara, Nov 23 2026):** one "Team" dropdown (`.cr-rp-team-select`) shows one team's ratings at a time
(`section.cr-rp-team[data-rp-team]`), replacing the stack of fold-open `<details>` sections. First team shows by default.

**New Team → "Start from a previous team" (Tara, Nov 23 2026, like MatchTime's Replicate Team):** pick a team you captain or
co-captain (current or past) from a menu grouped by year ("2026 Teams", "2025 Teams"; each "Team – League Season"); the form fills in and "Bring the roster" (on by default) copies its current players with their
roles. Copied: league, league name, type, section, district, flight, rating, home court + address, line format, standings
style, team colors (`TeamsController::REPLICATED_TEAM_FIELDS`). NOT copied: matches, scores, league-site links, USTA
standings, playoff level. The old team is never changed. Teams you only play on can't be copied.

**Create a Team → League menu (Tara, Nov 23 2026):** grouped like MatchTime's Organization menu — National: USTA;
Philadelphia area: Del-Tri, Bux-Mont, Inter-Club (Cup); Other areas: ALTA (Atlanta), USTA NorCal, HLTA (Houston), NITTL
(Northern Illinois), Local / club league (typed name); Not listed: Other (typed name). `TennisTeam::LEAGUE_CHOICES` maps each
to league_category + league_name + standings_style, so league_group / line_rule (Del-Tri & Bux-Mont = total games) keep
working. A "League name" box appears only for Local/Other (required). Season field suggests Winter/Spring/Summer/Fall + year.
Atlanta/Houston/Chicago leagues are stored and grouped by name, but Court Report knows nothing special about their rules yet.

**Friendlies → Archive (Tara, Nov 23 2026):** `friendlies.archived_at`. The organizer (or an admin) taps **Archive** on a friendly's
page, or **Archive all friendlies I booked (N)** on /friendlies (with a confirm). Archived friendlies leave every list (My Teams
Upcoming/Friendlies tab, calendar, /friendlies, search) for everyone, but are never deleted; "Archived friendlies (N)" on
/friendlies lists them with **Restore**. **Past friendlies = one "Look back" menu by date** (Tara, Nov 23 2026: "a lot on one page"), on /friendlies and the My Teams Friendlies tab (`friendlies/_past_picker`); nothing shows until a date is picked, then just that card. Upcoming stay as cards. **Friendly scores, no sign-in (Tara, Nov 23 2026):** a "Scores" card on every friendly page (above everything once it has started): anyone with the link picks a court, types the two pairs, set scores (up to 3, partial sets fine) and their name; same court again replaces it; every save is logged with name + time (organizer sees "Changes (N)"); organizer can Remove a court or **Lock scores**. `friendly_scores` table, `friendlies.scores_locked_at`. Separate from the older per-court scores inside a generated lineup (still there). Tara's first use: Advantage Us vs Advantage Gold practice, Nov 23. **Round robin vs Friendly (Tara, Nov 24 2026):** `friendlies.kind` ("round_robin" / "friendly", old rows = friendly). Booking form has a Type menu (new ones default to Round robin); My Teams menu has "+ Book a round robin" and "+ Book a friendly"; page buttons read "+ Round robin / friendly". **Both types work the same since Nov 24 evening (Tara: "nobody wants to take time to go to a round robin and then sit out"): full courts only, partners rotate every set, nobody sits out a set; anyone past a full court is on the WAITLIST until 4 more join.** (Earlier the same day round robins let everyone play with extras sitting out in turn; Tara reversed it.) **Singles/doubles (Tara, Nov 24 2026):** `friendlies.format` ("doubles"/"singles", default doubles). A **Friendly** is singles
(2 a court, one-on-one, new opponents each set where possible) or doubles (4 a court); a **Round robin is always doubles**
(forced in `before_validation`). `Friendly#per_court` drives courts, waitlist, "N more for a court" and the lineup builder
(`FriendlyLineupGenerator` per_court: 2 → courts are [a, b]). Booking form shows "Singles or doubles" only for Friendly. Labels everywhere use `kind_label`. **No repeat partners (Tara, Nov 24):** nobody partners the same person twice in a round robin/friendly. The generator already achieved this (0 repeats in 6,500 random lineups, 4–16 players, 3 sets, including players joining/leaving after set 1); `Friendly#swap_players!` now REFUSES an organizer swap that would repeat a partner (`repeat_partners`, flash names the pair). **Courts available + courts by level (Tara, Dec 7 2026):** `friendlies.max_courts` (blank = no limit; with a limit, names past the
last booked court go on the waitlist, first come first served; "all N courts full") and `friendlies.level_mode` ("any" = mix,
the default; "same" = one level per court, extras share a court with the nearest level; "adjacent" = 3.5 with 4.0 / 4.0 with 4.5
allowed, never two steps apart, and it alternates which neighbours mix set to set). A player's level = `friendly_spots.level`
(organizer picks it next to the name; guests have none) else the account's USTA `ntrp_rating`; no level = grouped with other
no-level players. Courts are labelled "Court 1 · 4.5". Logic in `FriendlyLineupGenerator#pools`; tests in
`test/integration/round_robin_six_courts_test.rb` (24 players / 6 courts end to end). **Levels per court (Tara, Dec 8 2026):** level mode
"courts" ("I'll pick a level for each court"): the organizer sets a level per court on the friendly page ("Level for each
court" card, `friendlies.court_levels` JSON list, blank = any); each court fills with exact-level players first, then the
nearest level, courts with no level take the rest; same-level courts share players so partners rotate
(`FriendlyLineupGenerator#courts_by_target`). Players pick their own level when they add their name and can change it on
their own row (`can_set_level?` = organizer or own spot). Swaps work across courts and change only that set; regenerating
redraws the unplayed sets. **Invite text (Tara, Nov 24):** short: title, date/time, place, blank line, "Can you play? Add your name:" then the link on the next line INSIDE the text (#355). Correction: the link was never dropped; iPhone Messages put it as a separate bubble ABOVE the text, so "…the lineup:" pointed at nothing. Inside the text it reads in order. **DEPLOYS BROKEN since Nov 23 ~21:09 UTC (#351 onward):** the repo turned private and the droplet fetches over anonymous HTTPS ("could not read Username for github.com"). Tara is choosing: make it public again, or give the droplet a read-only deploy key. ALWAYS check the live CSS (curl the /assets/application-*.css) before telling Tara something is live. "You play friendlies with" still counts archived ones (they were played). Also fixed:
the white number box on the friendly and player-ratings banners (`.cr-rp-hero-level`) had turned white-on-white with #349.

**Any number of courts (Tara, Dec 7 2026: "coaches might sign up… as many courts as somebody wants"):** friendlies and round robins never had a court cap for sign-ups or lineups (every 4 names = 1 court, 2 for singles). The only cap was the Scores card (20 courts); now `FriendlyScore::MAX_COURT = 500`. Lineup builder timed: 25 courts 0.3s, 50 courts 1.5s for 3 sets. Test: `test/integration/friendly_many_courts_test.rb` (120 players → 30 courts).

**BETA tag REMOVED from the header (Tara, Nov 25 2026: "remove the beta banner next to Your Court Report").** The floating Feedback pill, its popup, the one-time welcome card and /admin/feedback all stay. History: **BETA tag (Tara, Nov 24 2026):** a small "BETA" pill (`.cr-beta-pill`, deep-green outline on the deep-green tint) right after the
logo on every page. **A + D (Tara, Nov 24 evening):** the tag is a button that opens a popup (browser popover, no script:
`shared/_beta_popover`) with "We're still building" + a feedback box; a one-time welcome card (`shared/_beta_welcome`, shown
while `users.beta_welcomed_at` is nil; "Got it" or sending feedback sets it). Feedback is saved in the `feedbacks` table
(user or typed name, message, page path) and read by admins at **/admin/feedback** ("Beta feedback (N)" in the admin menu).
Styles live in `app/assets/stylesheets/beta.css` (the public home page links it). Rate limit: 10 messages/hour. **Send anonymously** checkbox (Tara, Nov 24): `feedbacks.anonymous`; no account or name saved; admin page shows "Anonymous". **Floating "Feedback" pill** (Tara, Nov 24, from a SitterLink screenshot; in Court Report blue, not their colors): `shared/_feedback_fab`, bottom right on every page, opens the same popup; on phones it sits 84px up so it clears the bottom menu bar. **Popup (Tara, Nov 24):** opens in the LOWER RIGHT just above the pill (also when opened from the BETA tag), compact (2-line box that grows on focus/typing), with a round **✕** to close; the old "Close" link is gone.

**LOGO, no rolling (Tara, Nov 29 2026, latest):** the rolling seams "gave me a headache". The ball keeps the same slow hop
(`cr-logo-hop-soft` 1.8s) but no longer turns: still white seams. "YCR" on the ball was tried and REMOVED the same day (Tara: "just have it look like a
standalone tennis ball"). Header and public home page. Supersedes the roll below.
**Friendly lineup names (Tara, Nov 29 2026):** chips looked "kid-like" and some were grey by accident (colour came from
position math). Now each pair is one quiet box with plain names and a thin divider; LEFT pair blue #D3E4F2 (darkened from #EEF4FA, Tara: "so the names pop"), RIGHT pair
white, on every court (`.cr-fr-pair-side-0/1`). **Print = one page:** only title, date, place and the lineup print; sets
side by side in three columns, each court boxed with a "Score ___ – ___" write-in line (block "FRIENDLY PRINTOUT").
**PRINTOUT LAYOUT LOCKED (Tara, Nov 30 2026: "moving forward, please keep those margins the way they are"):** don't change
the friendly printout's margins or layout: kind · organizer, title and date on the LEFT above the green line, "N courts
needed" on the RIGHT of the same line, place under the line, then LINEUP and the three set columns (partners stacked one
per line, equal court heights). Phone printing must match (#382).
**LOGO update (Tara, Nov 29 2026, later):** tile = the site deep green `var(--cr-deep-green)` (same as the Team Standings bar); the ball ROLLS like a real ball: round yellow ball (`.cr-brand-ball-inner`, overflow hidden) with its seams (`ball-seams.svg`) sliding across it (`.cr-brand-ball-skin`, `cr-logo-roll` 2.4s) plus soft shading, and a lower, slower hop (`cr-logo-hop-soft` 1.8s). Seams are WHITE like a real ball (Tara, Nov 29). The public home page logo (`pages/courtreport.html.erb`, `.cr-logo-*`) matches: same tile, rolling white-seam ball, hop, text colours and dotted trail. Supersedes the tile colour and flat spin below. **LOGO (Tara's own file, Nov 29 2026):** header tile #7bad82, ball #e9f06a with tile-green seams (`app/assets/images/logo-ball.svg`),
"YOUR" #496b87, "Court Report" Fraunces 700 #1e2a48, a dotted bounce trail + small ball after the wordmark (`.cr-brand-trail`,
computers only; hidden ≤720px). The ball hops (`cr-logo-hop` on `.cr-brand-ball-inner`) and slowly turns (`cr-logo-spin` on its
`::before`; kept on separate elements so the turn never tilts the hop). Reduced-motion users get a still ball. Block "LOGO" at the end of
application.css. The public home page uses the same ball file but has no trail yet.

**Browser-tab / search icon (Tara, Nov 29 2026, from her "main green" logo file):** deep green #35695b. Tabs, bookmarks and
Google results use the BALL ONLY on the green (`public/icon.svg`, `icon.png` 192px, `favicon.ico` 16/32/48) because the
words can't be read that small. Phone home screens and the app install use her full design with "YOUR Court Report"
(`public/apple-touch-icon.png` 180px, `icon-512.png`). Links are `?v=4` in both layouts; the manifest is named Court Report.
Google refreshes a site's search icon on its own schedule (days to weeks).

**Time zones (Tara, Nov 28 2026):** the app runs on UTC and times are stored as typed wall-clock. "Today" (calendar
marker, upcoming lists, `Match#started?`, calendar-entry / external-event upcoming) now uses `PlayClock.today` (Eastern);
it used `Date.current` (UTC), so after 7 PM Eastern tomorrow showed as today (Muse sweep, Nov 27). **USTA NorCal, HLTA and
NITTL are hidden** from Create a Team (`hidden: true` in `LEAGUE_CHOICES`, `TennisTeam.league_menu_choices`) because
"Completed"/"today" assume Eastern. Planned, not built: a time zone per team (from the league; existing teams Eastern) for
when a match is over, and each viewer's "today" from their phone. Unhide those leagues once that ships.

**No TennisRecord links anywhere (Tara, Nov 24 2026):** roster "Matches" opened TennisRecord by NAME and showed the wrong
Diane Walsh (Vancouver, WA, 3.0). Name-only links can't be made reliable (no TennisRecord id is stored, and this sandbox
can't reach the site to check), so every TennisRecord link was removed (`tennis_record_url` helpers deleted): roster
names → Court Report profile, **Matches** → `player_path(user, anchor: "league-history")`, captain stats "TR" column →
"Profile", scoresheet chart icons and the Ratings "TennisRecord" chip gone. The nightly `TennisrecordPlayoffs` import still
runs (it's not a link); Tara hasn't decided on it.

**SPAM / ACCESS (Tara, Nov 30 2026, after "RobertMah" bot posts):** (1) **Beta feedback = signed-in members only**
(#383); signed-out visitors see "Sign in to send feedback"; 10/hour per account. (2) **Find a Team = "Ask to join"**: it no
longer hands out the team's join link (that let anyone join any team and see rosters/lineups/scores). A `join_requests`
row waits for a captain, co-captain, the team's creator or an admin (`TennisTeam#can_approve_joins?`) to Approve/Decline on
the team page ("Asking to join (N)" card, `teams/_join_requests`); My Teams shows a banner. Approving someone whose name
matches ONE never-signed-in roster spot on that team merges them (`JoinRequest#roster_match`, `UserMerge`). Captain-sent
join links still add you instantly. (3) **Sign-up no longer claims a roster spot by name** (#324's `claimable_roster_entry`
removed: typing "Helen Lee" took over Helen's teams). Still open: honeypot on feedback, admin approval of cold sign-ups,
Turnstile; and any join code a stranger already saw via Find a Team still works (captains can't reset it yet).
**PASSWORD RESET HOLE CLOSED (found Nov 30 2026):** /forgot-password used to SHOW the reset link on the page to whoever
typed an email ("so nobody gets locked out" while email isn't set up), so anyone could reset ANY account, including the
admin's, and sign in as them (reproduced in a test). Now it only emails (SMTP still not configured, so nothing arrives) and
gives the same answer for every email; 5 requests/hour per address. A locked-out player asks the admin, who opens Site
members → Edit → **Make reset link** (`users#reset_link`) and texts it. Never show a reset link to the requester again.
**CAPTCHA = Cloudflare Turnstile (Tara approved Nov 30 2026)** on sign-up and forgot-password only (not sign-in).
`app/services/turnstile.rb`, `shared/_turnstile`. Keys ONLY on the droplet: `/root/secrets/turnstile_site_key` and
`/root/secrets/turnstile_secret_key`, read by `bin/server-secrets.sh` and passed to the container by force-/auto-deploy.
No keys = check off (forms work as before). If Cloudflare can't be reached, the person is let through (honeypot, timing,
rate limits still apply). Sandbox can't load Cloudflare's script, so the widget was never seen rendered here.
**Stale form = friendly message (Tara, Nov 24 2026):** adding a name to a round robin showed the bare "422 Unprocessable Entity"
page: the form's hidden security code had gone stale (adding players works; reproduced every path). `ApplicationController`
now rescues `InvalidAuthenticityToken` and sends you back to the page with "That page had been open a while… Please try again."
Nothing is saved either way.

## BALL DOODLES background (Tara, Nov 23 2026) — SUPERSEDES the LOCKED COURT background below

The court photo behind signed-in pages was "too much detail and hard to read". Tara picked Instagram-style doodles instead:
plain light-blue page + thin line-drawn tennis balls with dashed bounce trails in court blue (`#a6c4d7`, 1.3px), "all over the background, light but there, cute but not too much" (Tara): 16 small balls (r 9–17) per tile, half with bounce trails.
Drawing: `app/assets/images/ball-doodles.svg` (960px tile; phones use `ball-doodles-sm.svg`, a 420px tile with smaller balls but a normal-weight line so they stay visible (Tara, Nov 23: "a little bit smaller but visible"); signed-out pages get it on body::before); CSS block "BALL DOODLES" at the end of
application.css; the public home page `body::before` uses it too. The left menu stays plain white. The court photo stays
ONLY in the public home hero (`court-net.jpg`). Net behind signed-in pages: asked Tara (Claude advised no — it's the most
detailed part of the photo).

## LOCKED COURT — Tara's original court photo, portrait, HORIZONTAL net (Nov 22 2026) — supersedes #9/#29 and #340

The net runs ACROSS the width of the court; the court stands portrait (tall). **Never a vertical net anywhere.** Colours:
**Tara's original photo, unchanged** — pale blue court, white lines, pale blue net (Tara, Nov 22: "Please keep this one. I
love the colors."). A gold-net / green-surround / navy-border version was drawn the same day and REJECTED in favour of the
original — don't redraw or recolour the court. Images: `court-tall.jpg` (the whole court, every background) and
`court-net.jpg` (the public home hero: a wide crop of the same court with the net near the bottom; wide slots are cropped,
never rotated). The sideways `court-wide.jpg` / `court-side-gold.jpg` are deleted. **Computers (≥1000px): "option A"** —
ONE big court centred behind the page (Tara: two courts in the margins "looks a little messy"), sized
`(var(--cr-col) + 380px) / 0.705` wide so its sidelines and the net's two ends show in the margins, at FULL strength (opacity 1 — Tara, Nov 23: at 0.55
it nearly vanished on her ~1500px laptop). Nov 23 ("it still looks like 2 courts"): the light-blue band behind the column
(`.cr-shell-main::after`) is hidden on computers, so ONE court shows behind the whole page, under the header to the bottom
edge; cards stay white, so data sits on cards. This supersedes "court only in the margins". Phones: one faded court.

## Current Status (as of Nov 17, 2026 — PRs #302–#308: "numbers that contradict each other" + player profiles)

Tara sent numbered priority lists (Priority 1 = numbers that contradict each other, items 1–6; Priority 2 = player
profiles, items 7–15) and re-checks each on the live site, by item number. All PRs squash-merged after green CI.

**Nov 18 2026 (#320):** column widened to 1040px; **tennis background = Tara's own court photo** (#321; replaced the squiggle and then my drawn
court): `app/assets/images/court-wide.jpg` (rotated, computers) / `court-tall.jpg` (phones) behind the light pages and
the public home page under a 78% pale wash (`--cr-court-wash`); `court-net.jpg` (cropped to the net) at full strength
in the public home page hero, words on a white panel above the net. Gold net SVG on the navy team hero. Keep it pale; team "⋯" menu holds Archive team + Delete team (Delete is greyed out with a reason
when the team has results); simple footer on every signed-in page; Friendlies tab gained Recent friendlies / You play
friendlies with / How friendlies work.

**Nov 18 2026 (#322, wasted-space follow-up):** standings rows = # | Team (250px) | W | L | Win% | Last result | Next
match (date · time / vs opponent · Home); team banner right half = Next match + last 5 results; Ratings hero = your USTA
record + last 5, table has a Last 5 column; profile Win % by Line / Partner / Team side by side; calendar entries show
the time on its own line; upcoming friendlies two across; court background = ONE full-page layer (#323): `.cr-shell-main::before` (and `body::before` on the public home page), position: fixed, the WHOLE court `contain`-ed to the screen at 20% opacity, ALWAYS the upright court (`court-tall.jpg`, Tara: "up and down, not side to side"); on computers (#328) a ROW of whole upright courts (`repeat-x`, 38%) so the margins beside the 920px column read as court. Never a cropped band (Tara: a top band read as a fragment);
time ranges print "12:00 – 1:30 PM" and bare times in titles get AM/PM (`LineStartTime.normalize_range`, `mark_times`).

**DESIGN SYSTEM (Tara, Nov 19 2026, #331+, one PR per page):** navy **#1B2A4A** for all text, gold **#C9A227** primary
buttons with navy text, Court Green #6CAF7E / tint #E4F3E8 as the only other accent. Every card: solid cream/white, 1px
`--cr-card-border #cfd9e4`, `--cr-card-radius 14px`. **Every match/friendly/calendar-entry card = Header Band card**
(`shared/_band_card`): green-tint band with date · time · HOME/AWAY/kind pill (+ status pill right), then league label,
serif title, teams line, venue, divider, ONE gold button left (label by state) + calendar/share icons right. Matches:
`teams/_match_band_card`. Two across ≥900px (`.cr-band-grid`). Page-by-page plan Tara sent: Home (Up next hero, Needs
your attention, This week, Your teams, Recent results), My Teams (team cards grid + standings), Team page (hero stat
tiles, tabs, band cards), Calendar (bordered cells, palette-only pills, this-week band strip, convert button), Friendlies,
Lookup (big search bar), Ratings (Top 5 strip), Profile (stat tiles, bars, match timeline), Match/score entry (per-line
cards, auto W/L, one Save). Done so far: #331 tokens + band cards on My Teams Upcoming/Friendlies; #332 cards match Tara's "C. Header Band" mockup exactly (WHITE cards site-wide, border #dde3ea, radius 16, band date left + white AWAY tag right, serif team name + slate "vs. Opponent", navy chip with gold text "You're on 6D", venue name bold + slate address line, inset divider, pill gold button, plain outline icons). Secondary lines use slate `--cr-slate #5d6b85` (Tara's mockup), not navy. #334: band = TWO pills (date · time pill left, status pill right: Upcoming / Completed / Playoffs); Home/Away moved to a navy line under the title; ALL card text navy (--cr-slate is now navy, overriding #332); only the team/event name is serif ("vs. …" split off in sans, also for calendar-entry titles); "Needs scores" note on started unscored matches; Friendlies tab shows Past friendlies as band cards. Logo tile = SOLID court green #6CAF7E + a DRAWN yellow tennis ball (`logo-ball.svg`) with a clear hop + squash (`cr-logo-hop`), replacing the 🎾 emoji (Android/Windows showed a racket) — Tara Nov 19: "just green with a bouncing yellow tennis ball". #336: card buttons (`.cr-band-btn`) deep court blue #3F6C8A + white text (Tara picked option C over gold); "You're on 6D" chip navy + white. Other gold buttons (+ New Team, Book a friendly…) and the gold W chip NOT changed yet — ask Tara. #333: logo wordmark in Fraunces 700 like the headings ("Court Report" title case, small "YOUR" in spaced Inter caps), header + public home page.

**Section A of Tara's live-site list (Nov 21 2026):** calendar entries a captain added as a match (`TeamEvent#match_like?`)
read like match cards: `#opponent` / `#side` / `#title_without_side` pull "vs X" and "(Away)" out of the typed title
(Home/Away on its own line), `#playoff?` (kind or title says playoff) → PLAYOFFS pill. "Completed" = END time passed on
the Eastern clock (`PlayClock`: end of a typed range, else start + 2 h; times are stored wall-clock), not midnight/start;
`Match#over?`, `Match#playoff_like?`. /friendlies uses the band cards. Standings "Next match" counts match-like calendar
entries (Over Served's schedule is all calendar entries). Only the name is serif in split titles (`vs_title_tag`).

**Repeat fixes from Tara's 96-item live-site list (Nov 22 2026):** `Match#finished?` (scores in, or end time passed)
hides Set lineup / Ask who can play everywhere (match page, schedule rows + chips, playoff rows, Upcoming cards, Lineups);
captains get Edit scores instead. "Needs scores"/Enter scores wait for `over?` (not match morning). Team hero: "Scheduled"
(not "Matches"); the Next match tile hides when the right-hand card shows the same match; Last 5 = newest first. My Teams
standings have a T column (phones: W · L · T) + a footnote on the half-win formula. Player Stats Team Record + Recent
Results count ties. "Team colors:" always shown, navy ("not set" when blank). **Items in that list that REVERSE locked
decisions were NOT built** (asked Tara): 1200px column (#8), all-gold primaries (#28), plain-text W/L (#30), no green
accents (#35), gold court net (#9/#29), flagging timed/total-games scores as invalid (#40/#41/#61/#63 — Bux-Mont and
Del-Tri lines are won on total games; USTA stores a match tiebreak as 1-0).

**Tara's answers, Nov 22 2026:** KEEP the 920px column (#8), the blue card buttons / no all-gold primaries (#28/#94), and
the small court-green accents (#35). CHANGE the court net (#9/#29) → **gold, up and down**: `court-side-gold.jpg` (the
sideways court photo with its net drawn in gold). ≥1536px: one sideways court per margin, its gold net standing up the
middle of the margin; 1000–1535px: one sideways court centered on the page (net behind the column, margins show court
lines, never the old horizontal net). Phones unchanged. Not answered (left as is): W/L chips (#30), score flagging (#40…).

**FINAL LOCKED PALETTE (Tara, Nov 19 2026, #330) — "do not change them again".** Light blue page, Fraunces headings,
cream cards (all kept). Accent = **tennis-court light green** (the green surround of a blue hard court): `--cr-court-green
#6CAF7E` for small accents (section markers, the rank-1 ring, underlines), `--cr-court-green-tint #E4F3E8` for YOUR OWN row
(`.cr-me-row`: ratings table, roster, Players & Teams; `.cr-standings-tbl-self`). Small doses only. **Green is NOT the win
colour** (W gold, L grey, no red/yellow/traffic-light chips). **ALL text dark navy #182740**, secondary text and links too
(links underlined); no pale text on pale blue, no green text. The blush rose (#326) is GONE (its vars now = green/navy). Never
use clay/terracotta (Tara rejected it). Tables, stat tiles and bars sit on solid cream/white cards with a visible border;
bars = white track + `#b9c6d4` border + navy fill, the value (`60% · 3/5`) in navy at the end. The court shows only in the
margins: `.cr-shell-main::after` is a solid light-blue band behind the column on computers. Win % shows the real number
whenever there's ≥1 match (Tara asked; no more "% from 3"); Best Partner still needs 3+. Block: end of application.css,
"FINAL LOCKED PALETTE".

**SITE PALETTE (Tara, Nov 18 2026, #325) — follow on every page:** light-blue page `#eaf5fc` (from the court photo)
with the faded court; banners `#d6ecf9` with navy text (NO dark navy hero/header blocks); white header with a navy
wordmark + gold ball tile; white left menu; navy `#182740` text, headings and primary buttons (white text); soft grey
`#5f6b7e` secondary text, `#dbe3ec` borders; white rounded cards. **Gold `#c9a24a` (`--cr-accent`) ONLY for the logo
ball, Enter scores, active states (current tab/menu item, today), and win chips.** `--cr-gold` is now soft slate for old
"gold" spots. Results: **W = gold chip `#dcb862` + navy W; L = light grey `#e6eaf0` + navy L; T = white + navy outline
+ navy T.** **No red, green or bright yellow anywhere; no grid/squares patterns** (the hero grid and gold net SVG are off). **One exception (Tara, Nov 19 2026, #329):** the six feature tiles on the sign-in and public home pages keep their original colourful icons (`cr-tone-*`: red, green, blue, lime, orange, purple).
The block lives at the end of application.css ("SITE PALETTE"); courtreport.css and pages/courtreport.html.erb were
recoloured too (both load on their pages). Emails (LineupMailer, password reset) were NOT recoloured.

**WARM-UP (Tara, Nov 18 2026, #326) on top of the palette:** dusty blush rose `--cr-rose #c48b8e` (tint `#f8ecea`,
ink `#8c585c`) in TINY doses only (friendlies "Upcoming" pill, the soft tint behind "needs scores" / "confirm your spot"
cards, the "Next match" label); deeper court blue `--cr-court #78a0b8` (sampled from the photo's net) for the active menu
item, tab underlines and today; links in `--cr-court-ink #3f6c8a`; the page's PRIMARY button is gold with navy text
(`.cr-btn-gold`: Set Lineup, Book a friendly, Enter scores, Add Match) — one gold moment per page; headings + team names
in **Fraunces** (Google Fonts) with `text-transform: none` (body text and scores stay sans; the logo stays Bebas Neue);
cards cream `--cr-card #fffcf7` (header and menu stay white); faded court at 30%. courtreport.css loads AFTER
application.css on every page, so overrides of its classes (.cr-btn, .cr-section-title) need `html body` in front.

**Rows fill the wide column (Tara, Nov 18 2026, #327):** every My Teams Upcoming row and team-schedule row is date |
match info | venue (or "Place TBD") | status pill | ONE real action button | icons/▾. The button: Enter scores (gold) once
a match has started with no scores and you're a captain; Enter my line for a player on a line; otherwise Set lineup
(captains/co-captains/admins) or View lineup / View match. Friendlies: Open / Sign up / See lineup. `_cu_match_action`
partial; `@captain_team_ids` in teams#index. /friendlies uses the full column with cards two-across (forms stay
`.cr-rp-narrow`). Footer sits right under the content (main padding-bottom 12px). Fill the column with content.

**Decisions (REMEMBER):**
- **One definition of a player's "match" everywhere on the profile:** one line (court) played with a result.
  Source = `PlayerRecord` (`app/services/player_record.rb`): Court Report line scores + league-website rows
  (`player_matches`) that have no Court Report score. A league row is the SAME match as a Court Report line when it's
  the same day and its "Team vs Team" label names that line's team or opponent (league only if no label). Playing Stats,
  Overall/per-league tables, Lineup Quick Facts and **Match History** (was "League Match History") all read it.
- The hand-typed `tennis_stats` seed table (59 matches, 49-10, from April) is no longer shown; rows still in the DB.
- **Ties:** record shows W-L-T (3-3-1); a tie counts as half a win in win %.
- **Team page header:** Matches = played + need scores + to play (+ playoff), with a breakdown line; "Starts" only
  before the first match, then "Next match". Calendar entries a captain added as a match (any kind but Friendly /
  Clinic) are listed in the schedule and counted; friendlies/clinics are listed and named but not counted.
- **Calendar entries can't hold scores** → captains have **Make this a match** on the team schedule (#304).
- **Win % and Best Partner need 3+ matches** together (`ProfilesController::MIN_SAMPLE`); no matches → "No singles yet".
  Partners group by person ignoring case/spacing/accents (league sites type "Joanne", Court Report has "JoAnne").
- **Profile:** current teams first, "Past seasons" below (past = team archived, or the player's spot archived). Badge =
  `league_group`. Subtitle always league · level · season (falls back to flight/league name, start date). "Stats for"
  lists current teams only. The Playing Stats heading names the team ("Playing Stats — Legacy 1" / "— All Teams", Nov 23 2026); a
  team with no scored matches keeps the heading plus a "No matches with scores on … yet" note instead of the section vanishing. Own page titled "My Profile". Rating caption "USTA rating / year-end 2025" or "date not on
  file"; no rating → "No USTA rating yet". City is player-entered only (never filled in for them).
- **Private links live on /settings** (Google Calendar iCal masked like a password; league player-page link). The profile
  only has a Refresh button. "Remove this account" is only on Site members, never on a profile.
- **Duplicate people:** admin page **Possible duplicates** (`DuplicatePeople`, `UserMerge`). Merge keeps the record that
  can sign in, moves everything, refuses when both can sign in, records old id → kept id in `merged_users` so old
  `/players/:id` links forward. Merged Nov 16: JoAnne Steinberg (26 → 35), Sarah Dougherty (40 → 155). **Kriste/Kristen
  Davidse was skipped by the data update** (both can sign in, or not exactly 2 records): check Possible duplicates.
- **Why duplicates appear:** sign-up and the captain's "add player by name + email" create a new person without reusing a
  same-name roster placeholder. Deliberately NOT auto-claiming (anyone could join a stranger's teams by typing a name).
- Kiss My Ace and Kiss My Ace Winter are two teams (separate seasons). **Season link (Tara, Dec 8 2026):** `tennis_teams.next_season_team_id`
  (Kiss My Ace → Kiss My Ace Winter, set by a database update). `/teams/:id` and `/teams/:id/matches` redirect to the newest
  linked season the viewer is on; `?season=ID` keeps an older one. Season row `teams/_season_switch` (`.cr-season-switch`).
  Other teams have no link yet: set the column to link a new season. Tri Hards dropped to Past Seasons on Nov 16–17
  because someone tapped Archive (nothing archives by date); a captain can tap **Restore to active**.

**Lessons:**
- **Unclosed `@media` blocks** (#297, #298) made every later style phone-only. After editing application.css, check the
  braces balance (strip comments, count `{` vs `}`).
- **League-site dates have no year** ("5/4"): `DeltriPlayerHistory#infer_date` assumed a fall season and filed spring
  Inter-Club matches under the NEXT year, so they never paired with Court Report scores (Joanne showed 9, not 6). Now the
  most recent past date; `PlayerRecord.played_date` corrects old rows.
- A merge **page** merges nothing until the admin taps Merge — say so plainly; Tara expected #306 to merge her pairs.
- Tara's re-checks can run against the pre-deploy site: quote the new wording ("My Profile", "Match History") so she can
  tell which version she's seeing.
- Run Playwright screenshot scripts from the scratchpad (or give absolute output paths), or the PNGs land in the repo.
- Gems install in this sandbox now (`bundle install`), so `bin/rails test` and `bin/rubocop` run locally.

## Current Status (as of Oct 21, 2026 — PRs #219–#244)

All squash-merged after green CI. Visual changes were checked in Playwright mocks at 360/390/1280px; Tara confirmed
the live site looks right at the end of the session.

**Shipped (recent highlights):**
- **Scorecard uploads (#229, #242):** TennisLink match "Scorecard" (Send To Excel) fills every line. The result
  pop-up shows "Upload Send To Excel file" when a USTA match has no lines. **Any teammate** can upload a match
  Scorecard; Team/Match Summary uploads stay captain-only. Re-uploading over existing line scores warns
  "Scores are already added… Are you sure you want to replace them?" (Tara chose warn, not block). The pasted
  TennisLink scorecard-link feature was REMOVED (links can't be read: USTA login). `matches.scorecard_url` column remains.
- **Doubles Pairs (#230)**, ROADMAP.md (investigation doc).
- **Branding (#231–#241):** logo reads small "YOUR" above "COURT REPORT"; logo tile keeps the 🎾 emoji with its slow
  bounce (Tara rejected a drawn SVG ball). Sign-in page: six small square feature tiles above the form; home page:
  same short square tiles; both use coloured line icons on soft circles (`cr-tone-*`). Sign-up perks = 2×3 checklist.
  Feature-card hover lift only with a mouse. "Tennis first" wording (no "every racket sport").
- **Profiles (#235, #239):** city sits beside the name, never split; each player can add/edit/clear their own city
  (`POST /profile/city`), optional.
- **Friendlies (#243):** each pair's name chips share a colour (by court/side).
- **Google Analytics (#244):** GA4 `G-0MP1TBSLQM`, production only, via `app/views/shared/_google_analytics.html.erb`
  in the shared layout AND the standalone public home page. A script before Google's tag sets page_title
  "Court Report" and a cleaned page_location (ids → `:id`, `/f|join|reset-password/…` → `:token`, no query) so no
  names/emails reach Google; Turbo navigations send page_view on `turbo:load`. Tara turned off Enhanced measurement.

**Decisions / open items:**
- **Trademark:** "COURT REPORT" is a LIVE registered mark of The Tennis Channel (class 41, TV programs). Tara has a
  "Name and Trademark Plan" doc and should consult a trademark lawyer before printing or filing. No rename yet;
  backup names listed in that doc. Logo files (icon + light/dark full logo) were made in a session scratchpad, not
  committed.
- **Standings FORM column (pending Tara's pick A/B/C):** on computers the 104px Form column is too narrow for 5
  dots and they overlap Next; on phones they're clipped. A = 3 dots phone/5 computer; B = one Record column with
  W n / L n pills replacing W, L, Form; C = like A with soft rounded squares. Recommended B.
- Tara's email: tara@yourcourtreport.com (text-only signature suggested). **Public address = hello@yourcourtreport.com** (alias on tara@): every page, mailto link and email sender uses hello@, never tara@ or a gmail address (Tara, Dec 13 2026). Test: legal_pages_test.rb.

---

## Current Status (as of Oct 8, 2026 — PRs #173–#182)

All squash-merged after green CI. **None viewed in a browser by Claude.**
- **#173 / #177** — Court Report rating limited to USTA lines, then HIDDEN (`User::SHOW_COURT_REPORT_RATING = false`):
  it scored lines at team level, so a 3.0 outranked Tara. Rebuild planned on top of the Ratings data below.
- **#175 / #176** — Opponent pop-ups on Bux-Mont / Del-Tri: scorecards (`DeltriResults#card_for`) + rosters.
- **#178** — "⬆️ Upload USTA file" (TennisLink Team Summary): published standings/points/match status + roster
  NTRP. Nightly `TenniscoresRosterSync` adds Bux-Mont/Del-Tri/Cup roster members (never removes, never writes
  ratings). Rosters sorted by USTA NTRP. USTA standings now use USTA's published points (#172's formula was wrong:
  points are weighted per position).
- **#179** — 📊 TennisRecord link next to every player on USTA scorecards (link only; nothing copied).
- **#180 / #181** — **/ratings** pages (Ratings button on My Teams): every player's USTA history (partner,
  opponents, score). Fed AUTOMATICALLY from line scores entered on Court Report for USTA teams
  (`RatingsHistory`), plus optional captain-only uploads of TennisLink "Individual Result" files (`usta_lines`
  table, deduped per match ID + line; an uploaded copy replaces the entered one). Court Report rating tile =
  "Coming soon".
- **#182** — Tri-Level teams get 3 doubles lines labelled by level; Enter Results builds lines from the team's
  format (also fixed Del-Tri/Cup getting 1S+4D).

**Decisions (Oct 5–8):**
- Tara wants players' ratings "legitimate to TennisRecord." Agreed plan: build Court Report's OWN estimate
  (USTA's published method: per-match rating from all four players' ratings + score, averaged with recent
  matches), USTA lines only, admin-only first, compared against TennisRecord for a few weeks. Do NOT copy
  TennisRecord's numbers into the app (Claude advised against; links only).
- No team uploads every match: uploads are a captain option. Ratings depend on players typing OPPONENT NAMES
  in Enter Results.
- TennisLink public pages verified Oct 8: standings → login, scorecards → "Record Not Found", player record →
  placeholder "Rebecca Zimberg". TennisRecord most likely reads TennisLink while logged in.

**League sync schedule (verified on the droplet Oct 12):** a root crontab line runs
`docker exec project-1 bin/rails scores:sync` **every hour** (log: `/var/log/cr-sync.log`). That is the
ONLY schedule. `config/recurring.yml` / Solid Queue is NOT running in production (`SOLID_QUEUE_IN_PUMA` is
unset, no `db/queue_schema.rb`). Since #186 the rake task runs `NightlySyncJob` (isolated steps + status shown
under "Sync scores" in the admin menu). Since #185 the Sync scores button queues that job in the background
(it used to run in the request and time out). Lesson: check `crontab -l` on the droplet before claiming a
schedule does or doesn't run.

**Waiting on Tara:** right-side tabs on team pages (desktop only?), add Kiss My Ace Winter (11/2/2026–3/31/2027,
1S + 3D, Bryn Mawr Racquet Club), TennisRecord playoff import keep/remove.

---

## Current Status (as of Oct 1, 2026 — session of Sept 27–Oct 1, PRs #162–#172)

**Site is up at https://yourcourtreport.com.** Every PR below passed CI and was squash-merged to main.
**None of them were viewed in a real browser by Claude.** Tara viewed #169/#170 (the result pop-up) and confirmed it looks right.

**Shipped:**
- **#162 / #163 — Legacy 1** (Del-Tri **Division 1**, 2026-27). It's a different team from Legacy 2 (Div 4). 18 matches from the
  team's Tenniscores `.ics` export. In that export the titles read "Away vs Home", so home/away comes from the *site*:
  Legacy Tennis = home. 12-player roster with **Annie Duke as captain**. "Beth Overley-Adamson" is a GUESS: the
  screenshot cut the name off at "Overley-Adamsc". Del-Tri ratings (4.0/4.5) were deliberately NOT written to users.
- **#164 — My Teams grouped by league.** New `TennisTeam#league_group` sorts every USTA team (any league_name,
  e.g. "USTA Adult Tri-Level") under **USTA**, Inter-Club under **Cup**, and local leagues under their own name.
  Order: USTA → Del-Tri → Bux-Mont → Cup. Each league has its own section in the My Teams standings table and its own
  ranking (leagues are never ranked against each other). The header league menu uses the same grouping.
- **#165 — Past Seasons** is now a small collapsed `<details>` link ("📦 Past Seasons (N)"). It opens to compact
  rows grouped by league: season · team · record.
- **#166 / #167 / #168 — AGC Aces**: Tara's second USTA Tri-Level team (**Tri Level Womens 4.5-3.5 Wednesday**,
  home court Aronimink Golf Club). **Gwynne Barnes captain, Stephanie Finnerty co-captain**, 22-player roster
  (TennisLink player numbers 11–32). 8 matches built from the TennisLink "Match Schedule by Team" export, which is an
  HTML table despite the `.xls` name. TennisLink's "4:00 AM" times are junk, so match times are blank. Results so
  far: 9/9 W 2-1 Whitchester Tri, 9/16 W 3-0 Alley Cats, 9/23 W 2-1 @ Cynwyd Ringers (that one was reported but
  not confirmed as of 9/27). **Team scores only — no line scores yet.**
- **#169 / #170 — Results open in a pop-up.** Each Results-tab row is a `<button>` that opens a native `<dialog>`
  showing "<Team> vs. <Opponent>", the score, line scores and actions. Each row also shows our team name in gold.
  **Gotcha:** the global reset `* { margin: 0 }` breaks the default centering of a modal `<dialog>`, so it needs
  `position: fixed; inset: 0; margin: auto; height: fit-content`.
- **#171 — Any player can enter scores.** `matches#edit_results/update_results` only ever required team membership;
  the problem was the UI hiding the buttons from non-captains. "Enter them now →" and Enter/Edit Results now show to
  every member. **Edit Match stays captain-only.**
- **#172 — USTA standings points = lines won** ("Points per Position"). This used to be 2 × team wins, which was
  wrong for every USTA team: AGC Aces showed 6 instead of 7. The count uses match_line results; if a match has no
  lines, it uses the first number of `score_summary` (our lines first).

**Decisions Tara made this session (REMEMBER):**
- **No TennisRecord. "I don't want to take anything from tennis record."** A TennisRecord regular-season importer
  was built and then thrown away, unpushed. NOTE: the *existing* `TennisrecordPlayoffs` (Kiss My Ace postseason,
  nightly) still runs. Tara hasn't said whether to remove it — ASK before touching it.
- **No paid per-use AI** (e.g. Claude API reading scorecard screenshots). Players enter their own scores instead.
- **No stored USTA password / automated USTA login.** Explained the risks (account lock, the site's security checks
  breaking it, stored secret). Tara wants USTA data but hasn't picked a path. The free options left are the
  TennisLink "Send To Excel" upload (phase 2 of #161, ~1 session) or Claude-in-Chrome on her own computer.
- **Tri-Level teams:** Tara is on both Tri Hards (4.0-3.0) and AGC Aces (4.5-3.5). Both play every Wednesday
  9/9–10/28. She doesn't play every week for either one: the captain texts her and she says yes or no. Proposed (not
  built): fade the matches she said "no" to on her home page.

**Pending / waiting on Tara:**
1. AGC Aces line scores: screenshots of the 3 TennisLink scorecards (Match ID → View Score).
2. AGC Aces flight standings: a screenshot of the TennisLink Stats & Standings table, which is login-walled. Enter
   it via "Edit opponent standings" / a data migration. Also check USTA's official points against our new formula.
3. Keep or remove the TennisRecord playoff import for Kiss My Ace.
4. ~~Confirm "Beth Overley-Adamson"~~ — CONFIRMED from the Legacy 1 Tenniscores page (Oct 2).
5. **Legacy 1 Tenniscores link** saved (Oct 2): `deltri.tenniscores.com/?mod=nndz-TjJiOWtORzkwTlJFb0NVU1NzOD0%3D&team=nndz-WnllK3lMOD0%3D`.
   Nightly sync now pulls its results + Division 1 standings. schedule_sync left OFF (schedule came from the .ics).

**New lessons:**
- **Links to TennisLink Stats & Standings (`...StatsAndStandings.aspx?t=R-3#&&s=...`) are useless to Claude.** The
  team is identified only by the `#` part, which is never sent to the server, and the page is login-walled anyway.
  Ask for a screenshot or the "Send To Excel"/export file. Exports come through cleanly.
- **Tenniscores `.ics` exports have no roster.** Ask for the roster separately (a screenshot of the team page works).
- **This sandbox can't reach tennisrecord.com** (TLS failure via the proxy; WebFetch gets 503). The droplet can.
- **Data for a new team = a data migration** in the Tri Hards pattern: idempotent find-or-create, reuse users by
  lowercased name, never overwrite a match that already has a result, bump the version in schema.rb. Roster in a
  separate migration that no-ops if the team doesn't exist.

---

## Current Status (as of May 3, 2026 — end of Session 15)

**Site is up at https://yourcourtreport.com.** Session 15 shipped **PR #86** (squash-merged as `78fa12c`, auto-deployed): the TennisLink fetch POC from Session 14's plan. Smallest possible scaffolding — admin-only `GET /admin/tennislink_test?person_id=X&year=Y` server-side fetches the public `IndividualPlayerRecord.aspx` page via `Net::HTTP` stdlib (no new gems), 15s timeout, prints raw response in a scrollable `<pre>`, with a loud red banner specifically for HTTP 503, HTTP 403, timeouts, and generic errors. Migration adds nullable `tennislink_person_id` string to `users`; admin-editable on `/users/:id/edit`. **Tara has not yet visited the endpoint from her phone — that's the first action of Session 16.** Full Session 15 write-up at the bottom of this file. Other Session 15 activity:

- **Branch cleanup inventory.** 60 remote branches surveyed. Bucket A: 24 already-merged zombies (commits ARE on main). Bucket B: ~20 ahead-of-main but stale, mostly post-squash-merge zombies whose intent is on main. Bucket C: 1 real candidate — **PR #85 `claude/player-stats-deltri-records`** (ahead:1 behind:1, "Player Stats: Del-Tri per-player W-L table + clickable score popup"), deferred for review. Phase 1 partially executed: **PR #16 closed via MCP (worked)**, but **all 33 branch deletions failed with HTTP 403** because this sandbox's git proxy lacks delete permission and the MCP toolset has no `delete_branch` tool. Tara has to finish the deletions herself via the GitHub branches UI or `gh api -X DELETE` from desktop. Phase 2 (12 truly-abandoned branches) deferred — Tara didn't want to risk a wrong delete.
- **Two API-key incidents (must address).** Tara pasted DigitalOcean API tokens into chat twice, asking Claude to commit them to CLAUDE.md. Both times Claude refused, then on the third paste (after Tara confirmed the repo was now private) Claude pushed back one more time on the basis that DO's secret scanning auto-revokes leaked tokens within minutes regardless of repo visibility. Both leaked tokens MUST be revoked at https://cloud.digitalocean.com/account/api/tokens — they're in the session transcript and are compromised whether or not they made it into a commit.

**Still pending from Session 14 (carried forward):**
- TennisLink POC test from Tara's phone — this decides whether Session 16 writes the parser or pivots to a "captain pastes HTML" fallback.
- PR #85 (Del-Tri player stats) — never reviewed, may be real unmerged feature work.
- Branch cleanup Phase 1 finish — 33 branches still on GitHub (PR #16 is closed but its branch is one of the 33).

**Still pending from Session 11/12/13 (carried forward, untouched in Session 14/15):**
- Home page layout alignment between "Coming Up" cards and month calendar
- Paste Roster form diagnostic (PR #58 alert popup) never tested
- Google Sheets integration proposed, not built
- Coming Up 2-week cap / limit question (time window vs count)

---

## Current Status (as of April 20, 2026 — end of Session 13)

**Site is up at https://yourcourtreport.com.** Session 14 (April 20, 2026 evening) shipped PR #83 — a substantial captain-toolkit batch (live W-L on My Teams, expandable Results cards, Edit Match form, Opponents field on Enter Results, Archive Season with Past Seasons list, per-player TennisRecord match-history link) — plus research that identified TennisLink's per-player `IndividualPlayerRecord.aspx` as a public data source. **Next session goal is a TennisLink fetch POC** to verify the droplet can reach that page. Full Session 14 write-up is at the bottom of this file. Session 13 was a short mobile-nav polish + `MessageEncryptor::InvalidMessage` outage recovery. Summary:

- **PR #79** — Mobile Roster/Standings bnav now scrolls the selected panel into view. The `@media (max-width: 720px)` rule in `application.css` hides the sub-tab strip and forces all panels to `display: block !important` (stacked), so the existing `team_tabs_controller` tab-switch was visually a no-op on mobile. Fixed in `team_tabs_controller.js` — after `showTab(idx)`, on viewports <= 720px, `panel.scrollIntoView({ behavior: "smooth", block: "start" })`.
- **PR #80** — Bottom nav now swaps based on page context. On `/teams/:id` and its nested routes, render the existing 5-tab bnav unchanged (Home / Lineups / Standings / Roster / WhatsApp). Everywhere else (My Teams, Lineups dashboard, Profile, etc.) render a site-level bnav (Home / Lineups / Find Team / Profile / WhatsApp). Rationale: Standings and Roster are team-scoped and were falling back to `/teams` from non-team pages, doing nothing.
- Mid-session outage: site returned `ERR_CONNECTION_REFUSED` — fourth time now for the same `MessageEncryptor::InvalidMessage` pattern (Sessions 9, 11, 12, 13). Recovery is unchanged: `cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh`.

**Still pending from Session 12 (carried forward, not touched in Session 13):**
- Home page layout alignment between "Coming Up" cards and month calendar
- Paste Roster form diagnostic (PR #58 alert popup) never tested
- Google Sheets integration proposed, not built
- Coming Up 2-week cap / limit question (time window vs count)

---

## Current Status (as of April 16, 2026 — end of Session 12)

**Site is back up at https://yourcourtreport.com** after a deploy outage caused by PRs #72/#73 was recovered in Session 12. Full Session 12 write-up is at the very bottom of this file. Summary:

- PRs #72/#73 broke `deploy.yml` (wrong thruster volume path + destructive `db:seed` in the pipeline)
- Site recovered via manual `bash /root/app/bin/force-deploy.sh` on the droplet
- **PR #74** — `deploy.yml` now delegates to `bin/force-deploy.sh` so the docker config can't drift from the script again
- **PR #75** — auto-fixed 12 rubocop offenses (lint CI green for the first time since Session 9) and restored the `DEPLOY_SSH_KEY_BASE64` decode step

**Still pending from Session 11 (carried forward):**
- Home page layout still not quite right per Tara's end-of-Session-11 feedback (alignment between "Coming Up" cards and month calendar)
- Paste Roster form diagnostic (PR #58 alert popup) never tested — Tara pivoted to direct-DB Rails runner scripts
- Google Sheets integration proposed, not built
- Coming Up 2-week cap / limit question (is it a time window or a count?)

---

## Current Status (as of April 14, 2026 — Session 11, in progress)

### What's actually live at https://yourcourtreport.com
**Phase 1 is live with SSL, mobile polish, and a Lineups feature:**
- **HTTPS/SSL** — Auto-provisioned via Thruster + Let's Encrypt. Works on both `yourcourtreport.com` and `www.yourcourtreport.com`
- **Court Report marketing homepage** — shown to logged-out users ("All Your Teams. One App." + feature cards + Sign In/Sign Up + mobile bottom nav)
- **Email-only login** (tarabucci@gmail.com)
- **My Teams page** with real team data (43 users, 16 matches)
- **Team detail pages** with hero, schedule, roster, availability
- **Player profile pages** with NTRP rating + match stats
- **Admin user management** (Players page)
- **`/stats-test` page** — pulls live data from a public Google Sheet on every page load. Sheet: `1OvOObnk_Sq5wZOX8sQHnUfn_PNTXrgSgGnqqS8QeIjI`
- **`/lineups` page** — dashboard showing all upcoming matches across user's teams with lineup status, confirm/decline buttons, and captain "Set Lineup" button
- **Mobile polish** — no wrapping on Sign In/Up, top tabs scroll horizontally, bottom nav has glass-morphism and gold accent line, bouncing tennis ball logo
- **LineupMailer** — sends branded HTML email when captain publishes a lineup (needs Gmail SMTP credentials on server to actually send)

### What was fixed / added in Session 9 (April 11–12, 2026)
- Enabled SSL/HTTPS via Thruster + Let's Encrypt (port 443, TLS_DOMAIN env var, thruster cert storage volume)
- Fixed DNS: `www` CNAME now points to `yourcourtreport.com` (was pointing to `teamcourtreport.com`)
- Opened port 443 in the DigitalOcean firewall
- Created SSH `deploy_key` on the droplet for GitHub Actions auto-deploy
- Added GitHub Actions deploy workflow (`.github/workflows/deploy.yml`)
- **Consolidated main branch** — main is now the single source of truth, matching the deployed code. Previously, many parallel `claude/*` branches had diverged and main was outdated. Main was reset to `claude/clarify-team-members-1ycVZ` (the last known-good branch without the bcrypt Gemfile.lock mismatch) and then layered with new changes.
- Added `/stats-test` page pulling from Google Sheets
- Added `/lineups` page + Lineups bottom-nav button (replaces "Docket")
- Fixed `LineupMailer` URLs to use `yourcourtreport.com` instead of bare IP
- Added bouncing tennis ball animation to `.logo-mark` (alongside existing gold glow)
- Comprehensive mobile CSS: `white-space: nowrap !important` on header buttons, horizontal-scroll on `.team-tabs` and `.cr-subtabs`, compact spacing, glass-morphism bottom nav with gold accent line and tap feedback
- Updated deploy workflow to decode SSH key from base64 (`DEPLOY_SSH_KEY_BASE64` secret) so it can be copied from mobile without losing newlines

### Morning recovery: container crash after droplet reboot
- Droplet rebooted overnight (likely auto system update — saw "System restart required" banner)
- Container was stuck in a restart loop: `ActiveSupport::MessageEncryptor::InvalidMessage` on boot
- Root cause was unclear — master.key was 32 bytes, credentials.yml.enc unchanged, branch was clean
- **Fix that worked:** `docker stop && rm && docker build && docker run` with `RAILS_MASTER_KEY=$(cat /root/app/config/master.key)` — a clean rebuild from scratch resolved it
- Lesson: if you see `ActiveSupport::MessageEncryptor::InvalidMessage` after a droplet reboot, try a full rebuild before digging deeper

### What was added / fixed in Session 10 (April 13, 2026)
Six PRs all merged to main and auto-deployed: **#20, #21, #22, #23, #24, #25.**

- **PR #20 — Mobile nav + ball bounce + logo unity + bottom tab bar.** Fixed the "click Lineups → bounces to opening page" bug on the marketing page (the bnav's `<a href="/lineups">` was redirecting logged-out visitors through `login → sessions/new.html.erb`, which looks identical to the landing page — felt like a redirect loop). For logged-out visitors the Lineups bnav button now calls `switchPage('lineups')` and shows an inline mock panel. Logged-in users still get the real `/lineups` page. Also contained the ball-bounce animation to just the 🎾 (wrapped emoji in an inner `<span>` with the animation, outer tile now only glows). Unified the logo font across marketing and app layouts (Bebas Neue 2.2rem / 5px tracking; app layout loads it from Google Fonts). Added `white-space: nowrap !important` + `flex-shrink: 0` to Sign In/Sign Up/Sign Out pills. Added a mobile bottom nav bar (Schedule / Lineups / Standings / Roster / WhatsApp) to logged-in pages via `application.html.erb` + `.cr-bottom-nav` in `application.css`.
- **PR #21 — Auth page cleanup.** Removed the top-right Sign In / Sign Up pills from the main marketing page header (`courtreport.html.erb`) because they were wrapping on mobile. Added small "Sign In · Sign Up" links in the app-footer as the way in. Also hid the pills on `/login` and `/signup` themselves via a `controller_name ∈ {sessions, registrations}` check in `application.html.erb`. Simplified `/signup` to a clean name + email form — removed password fields because the User model has no `has_secure_password` (bcrypt was reverted in Session 8). Tara initially had Claude strip the hero from `/login` too; she preferred the marketing content, so it was restored.
- **PR #22 — Gold tennis-ball favicon.** The old `public/icon.svg` was literally `<circle fill="red"/>`. Replaced with a hand-written SVG (gold gradient tile + yellow-green ball + white seam curves) and a matching 256×256 RGBA PNG generated with pure-Python stdlib (zlib + struct) since no image conversion libraries were available in the sandbox.
- **PR #23 — Set Lineup form end-to-end + captain buttons + Apr 14 seed.** Three related fixes:
  - `submit_tag("Save Draft", value: "false")` was rendering the button label as literally "false" because `value:` on `<input type="submit">` is the visible label. Switched to `button_tag "Save Draft", type: :submit, name: "publish", value: "false"` which keeps label and form value separate.
  - `lineups#edit` was doing `@match.build_lineup` (which doesn't persist) and gating `build_default_slots` on `&& @lineup.persisted?`, so brand-new lineups never got slots created and only the hand-seeded 1S slot was visible. Switched to `@match.create_lineup!` so the lineup is always saved first, then all 9 slots (1S + 4×2D) get built.
  - New "Already confirmed" checkbox next to every lineup slot, checked by default. Matches how real captains work (text player, get yes, then enter lineup). `LineupMailer` now only emails slots where `confirmation == "pending"` — pre-confirmed slots are skipped.
  - `teams/show.html.erb` now has a **+ Add Match** button at the top of the Schedule section and **📋 Set Lineup** / **🎾 Enter Results** / **✏️ Edit Results** buttons on every match card for captains. No more digging through sub-tabs.
  - `db/seeds.rb` now seeds the real April 14 Kiss My Ace lineup from TennisLink (Jaclyn 1S; Alison+Tara 1D; Amanda+Rachel 2D; Sarah+Stephanie 3D; Helen+Kerry 4D), all confirmed, published.
- **PR #24 — Documented auto-merge permission** in `CLAUDE.md` (the "Auto-merge authorization" section further down). Tara gave Claude standing permission to auto-merge PRs in this repo without asking each time, with safety exceptions for destructive migrations, large refactors, low-confidence changes, deploy infra/secrets, and anything outside this repo.
- **PR #25 — Mobile header hardening + force-reset Apr 14 lineup seed.** Mobile header was still wrapping ("COURT / REPORT", "My / Teams", "Sign / Out" all on two lines). Fixed by: (a) shrinking the logo to 1.1rem / 1.2px tracking on mobile and adding `overflow: hidden; text-overflow: ellipsis;` as a safety net, (b) adding `white-space: nowrap !important` to all header pills with `word-break: keep-all`, (c) hiding the "My Teams" pill entirely on mobile via a new `.cr-header-my-teams` class (users navigate via logo click or bottom nav Schedule button), (d) adding `flex-wrap: nowrap` and `flex-shrink: 0` to the header-right container. Also fixed the Apr 14 seed: the original version was gated on `if lineup_slots.empty?` but Tara had a stray single slot from an earlier test session with the broken form, so the canonical 9 slots were never written. Now `destroy_all` runs before recreate, so the canonical lineup always wins on the next `db:seed`.
- **PR #26 — Updated CLAUDE.md for Session 10** (this file, earlier in the session).
- **PR #27 — Run db:migrate + db:seed at the end of bin/auto-deploy.sh.** The cron-based deploy script was rebuilding the image and restarting the container but never applying migrations or seeds, so data changes like the canonical Apr 14 lineup never made it live. Added the docker exec step.
- **PR #28 — Seed Apr 21 lineup, favicon cache bust, tappable mobile match cards, mobile lineup table.** Seeded the real Apr 21 Kiss My Ace vs Unmatchables lineup (Tara 1S; Alison + Bridget 1D; Sarah + Vanessa 2D; Lynn + Mary 3D; Christina + Jody 4D). Added `?v=3` to every favicon link in both layouts so Chrome/Safari re-fetch the gold tile instead of serving the stale red dot. Added onclick handlers to team-show match cards so they navigate to the match detail page on tap. Added mobile @media rules for `.cr-lineup-table-*` so the lineup table on the match detail page fits narrow iPhone viewports.
- **PR #29 — Password authentication with forgot-password + set-password flows.** Big change. Uncommented `bcrypt` in Gemfile, regenerated Gemfile.lock with bundler 2.5.23 (avoided the Session 8 mismatch this time by running on desktop). Added `has_secure_password validations: false` to User so legacy seeded users can still be saved. Sessions controller now requires a password if one is set, but lets legacy users (no password_digest yet) sign in with just email and redirects them to `/set-password` to pick one. Registrations controller requires password + confirmation on sign-up. New PasswordsController + `/set-password` route + view for legacy users to set their first password. Added helper methods on User for reset tokens (matching what the Session 8 PasswordResetsController already expected). Added Tara's temp password "changeme" to seeds (only set if password_digest is blank, so it doesn't clobber a real password after she sets one).
- **PR #30 — Mobile cleanup: match cards, bottom nav taps, lineup cards, Set Lineup button.** Match cards on team show page were overflowing on narrow iPhone viewports — opponent names wrapping to 4 lines, captain buttons running off-screen. Added proper mobile rules. Bottom nav taps weren't registering — added `pointer-events: auto` + `z-index: 9999` + `touch-action: manipulation` + `pointer-events: none` on the inner icon/label spans so taps bubble up. Set Lineup button on match detail was wrapping "Set / Lineup" — moved styling to `.cr-set-lineup-btn` class with a mobile compact rule. Lineup cards on `/lineups` dashboard now tappable via onclick.
- **PR #31 — Clean match card layout + bin/force-deploy.sh.** Match cards got dedicated white tile styling with 1px gold-tinged border, rounded corners, subtle hover. Captain actions moved to their own bottom bar. **Initial commit went too aggressive** with `white-space: nowrap; text-overflow: ellipsis` on opponent and location — truncated "vs. Kinetix Deuces Wild" down to "V." on some viewports. Also added `bin/force-deploy.sh`, a single-file script that replaces the long one-line chained deploy command so paste from iPhone doesn't corrupt it.
- **PR #32 — Fix card truncation + password visibility toggle.** Reverted the over-aggressive truncation (back to natural wrapping with `overflow-wrap: break-word`), gave `.cr-match-info` a `flex: 1 1 200px` guaranteed minimum width. Added an eye-icon show/hide password toggle to every password field (sign-in, sign-up, set-password, reset-password) — uses a tiny inline JS function `togglePassword(btn)` added to `application.html.erb`.

### Key discussions and decisions in Session 10
- **Render cancelled.** Tara had a legacy Render service running in parallel with the DigitalOcean droplet. She cancelled it.
- **GoDaddy DNS verified.** A record `@` → `146.190.112.29`, CNAME `www` → `yourcourtreport.com.`, Forwarding off. All correct.
- **Scraping vs in-app forms vs Google Sheets vs Claude Cowork.** Tara asked about scraping TennisLink. `WebFetch` confirmed the stats page redirects to USTA OAuth login — server-side scraping would need stored credentials and token management. Rejected. Discussed Claude Cowork (real product, runs on Mac/Windows desktop, operates the browser for her) and Google Sheets as alternatives. Eventually found the app already has `matches#new`, `matches#edit_results`, and `lineups#edit` forms built — they just weren't surfaced on the team page. Final decision: use the in-app forms for April 14 first, reassess other options after real-world use.
- **Mobile browser cache** was a recurring source of confusion. Private/Incognito mode is the reliable way to see a fresh version after deploy. Documented in lessons.
- **Sign-in page design waffling.** Claude stripped the "All Your Teams" hero from `/login` to differentiate it from `/`, Tara preferred the hero, Claude restored it. Takeaway: don't guess at design preferences.

### What happened in Session 11 (April 14, 2026 — Kiss My Ace match day morning, in progress)

**Today is the Kiss My Ace season opener.** Scope was to keep the site usable on Tara's phone through match prep. Three things happened in order:

**1. Branch-off-main verification at session start**
- Session opened on `claude/add-branch-verification-7wqfi`, which was **~180 commits behind `origin/main`**. HEAD was an ancestor of origin/main — not a valid feature-branch starting point.
- Caught by running `git rev-parse HEAD` / `git rev-parse origin/main` / `git merge-base HEAD origin/main` at session start (merge-base equaled HEAD, proving HEAD was an ancestor of origin/main).
- Reset the working copy to `origin/main` before doing any code work so local context matched what was actually deployed.
- Later Tara asked to switch to `claude/fix-mobile-lineups-nav-m3fIC` — the branch where Session 10/early-Session-11 Paste Roster work (PRs #55 and #56) lived — to "go back to where she left off." That branch was code-equivalent to main (one merge-commit behind).
- **Lesson:** the "what branch am I on and is it branched off origin/main?" pre-flight check Tara added after Session 9's parallel-branch fiasco actually works. Run it at the start of every session.

**2. Site down — `MessageEncryptor::InvalidMessage` crash loop, same as Session 9 morning**
- Tara reported `yourcourtreport.com` wasn't loading.
- Droplet MOTD showed **"System restart required"** — same signal as Session 9. The droplet auto-rebooted overnight for a system update.
- `docker ps -a --filter name=project-1` showed status `Restarting (1) 10 seconds ago` — container stuck in a restart loop with exit code 1.
- `docker logs project-1 --tail 50` showed exactly the Session 9 pattern, on repeat:
  ```
  ActiveSupport::MessageEncryptor::InvalidMessage
  /rails/config/environment.rb:5:in `<main>'
  Tasks: TOP => db:prepare => db:load_config => environment
  bin/rails aborted!
  ```
- **Fix (documented Session 9 lesson, worked first try):**
  ```
  cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh
  ```
- Container rebuilt cleanly, migrations ran, `DEPLOY COMPLETE`. Site came back in about 3 minutes total.
- Small UX stumble: Claude's response included a literal example block `[HH:MM:SS] DEPLOY COMPLETE` to show her what success would look like. Tara pasted those example lines into her terminal as commands. Fixed by clarifying which block was "paste this" and which was "look for this." New Session 11 lesson recorded below.

**3. PR #57 — Paste Roster nbsp fix + Find-a-Team clickable joined cards**

Two fixes bundled in one PR, both merged to main + auto-deployed:

**Fix A — Paste Roster returning 0 matches on real TennisLink copies.** Tara tried pasting her actual TennisLink 3-column roster grid and got the "Couldn't find any player names in that paste" alert. Running the current parser locally against her exact text produced all 24 names — which was the clue. Traced to TennisLink HTML-table copies containing **non-breaking spaces (U+00A0)** between first and last names instead of regular spaces. They look identical to the eye but the regex `NAME_REGEX = /[A-Z][a-zA-Z'\-]*(?:[ \t]+[A-Z][a-zA-Z'\-]*)+/` only matches ASCII space and tab, so `raw.scan(NAME_REGEX)` returned `[]`. Fix is a one-line gsub at the top of `extract_names_from_paste`:
```ruby
raw = raw.to_s.gsub(/[\u00A0\u2000-\u200A\u202F\u205F\u3000]/, " ")
```
Verified locally: 24/24 names on nbsp-corrupted input, 24/24 on regular-space input (no regression), stopword filter still works, "Ming Chen Pu" 3-word name still works.

**Fix B — Find a Team search results: joined-team cards now clickable.** Tara wanted any search result card — including teams she's already on — to click through to the team detail page. Scope decision: `teams#show` blocks non-members with a redirect (`"You're not a member of that team"`), so making unjoined cards clickable would bounce with an error. Only joined cards get `onclick` / `cursor: pointer` / `role="link"`; unjoined cards stay as-is with the Join button.

**4. Paste Roster STILL not working after PR #57 deployed**

- After `force-deploy.sh` confirmed PR #57 was live, Tara tried the Paste Roster again with her real TennisLink text and still got no green flash and no players added.
- Form code is fine (`form_with url:, method: :post, local: true`, CSRF auto-added). Flash IS rendered in `application.html.erb` layout. No visible HTML nesting issue. No Turbo interference (Rails 8 defaults `form_with` to local anyway).
- **`docker logs -f --tail 0` on the droplet while Tara clicked Add These Players → no `POST /teams/:id/paste_roster` ever appeared.** Only GETs to other pages. That narrowed the problem to "the form submission isn't leaving the browser at all" — i.e., client-side, not server-side.

**5. PR #58 — Paste Roster rewritten as plain `<form>` + JS onsubmit alert diagnostic**

- Rewrote the paste_roster form: dropped `form_with`, used a hand-written `<form action="..." method="post" accept-charset="UTF-8" data-turbo="false">`, explicit `<input type="hidden" name="authenticity_token" value="<%= form_authenticity_token %>">`, plain `<button type="submit">`.
- Added `onsubmit="alert('Submitting ' + roster.length + ' chars to ' + this.action); return true;"` as an intentional, temporary diagnostic — if the form fires, Tara sees an alert. If she clicks and no alert appears, the button is DOM-orphaned from the form.
- **Tara never actually tested PR #58 in the end** — she pivoted to the direct-database workaround below because the match day was advancing and she just needed the test team populated. The diagnostic is still sitting there in `app/views/teams/show.html.erb` for next session.

**6. Pivot: direct Rails runner scripts for Baby Got Backhands (test team)**

Rather than keep debugging the form, Tara asked Claude to just add the roster and schedule directly. Built two `docker exec -i project-1 bin/rails runner - <<'RUBY' ... RUBY` one-liners she pasted into the droplet terminal:

- **Roster script** — 23 players with `team.members.any? { |u| u.name.downcase == n.downcase }` idempotent check, `User.where("LOWER(name) = ?", ...).first || User.create!` to reuse placeholders without duplicating, then `TeamMembership.create!` with `role: "player"`. Output shows "Added N new players" and "Already on team (M)" so it's safe to re-run. (First version had 24 names with Chloe Seaver; Tara later sent an updated list of 23 without her.)
- **Schedule script** — 9 matches (first pass was 8, missed the 6/12 Netchix match which Tara caught on review). Safety check: `abort "SAFETY: N match(es) have results entered. Refusing to delete."` if any existing match has `result` set. Otherwise `team.matches.destroy_all` and recreate from the 9-match data array. Each match gets `home_away:` + `notes: "Home match"/"Away match"` so the existing view logic (`match.notes&.include?("Home")`) renders the right badge. Also fills in missing `home_court`, `league_category`, `section`, `rating`, `gender`, `team_type`, `season_name` if blank.
- Both scripts work cleanly via docker-exec-heredoc → no need for browser or form at all. **This is now the documented workaround for "the app's form is broken but I need the data in the DB anyway."**

**7. Scraping vs Google Sheets — Tara's decision for the spring season**

- Tara asked "can you scrape all my teams' data?" Claude laid out the honest cost: 3 different websites (TennisLink / Inter-Club / Del-Tri) each with different HTML, TennisLink requires USTA OAuth (credentials stored on droplet, session cookie management, OAuth flow), plus scheduled job + error handling. Multi-session project. Not buildable today.
- Tara pivoted: **"How can I get the data entered into my spreadsheets to connect to my site?"** Much better path. The plumbing already exists — `PagesController#stats_test` fetches a public Google Sheet as CSV via the `export?format=csv` URL with no API key. Reusable pattern.
- **Proposed design:** one public Google Sheet per team with tabs for Roster / Schedule / Results in a fixed column format. `TennisTeam` gets a `google_sheet_url` column. A "Sync from Sheet" button on the team page (or nightly Solid Queue job) fetches + upserts. Tara edits the sheet from any device; Court Report reflects it. No OAuth, no credentials, no scraping, works across every league equally.
- **Not yet implemented.** Proposed, Tara endorsed in principle, deferred until after today's layout work is stable. Logged in the pending section below.

**8. Home page CSS polish — PRs #59, #60, #61, #62, #63, #64 (many iterations)**

Tara wanted the My Teams home page to look "very professional, clean and balanced." What should have been one or two small CSS tweaks turned into six PRs because Claude can't see the rendered result in a browser and kept getting the spec slightly wrong or introducing regressions. Details below so we don't repeat the same loop next time.

- **PR #59 — Dark calendar + darker header + equal columns.** Claude interpreted Tara's "I'd like the calendar and left games to be even" as "make both columns same width AND same height," and layered `align-items: stretch` + `.cr-dash-cal { height: 100%; flex }` + `.cr-dash-cal-grid { flex: 1 1 auto }`. Also dark-themed the whole calendar. New CSS variables: `--cr-header-bg: #030a1a` (header), `--cr-dark-panel: #0a1a33` / `--cr-dark-panel-soft: #142545` / `--cr-dark-border: rgba(201, 162, 74, 0.18)` (calendar surfaces).
- **PR #60 — Revert calendar dark theme, match days → dark blue.** Tara clarified: she did NOT want the whole calendar dark. She just wanted the tiles that were ALREADY black (match days) changed to dark blue. Reverted every `.cr-dash-cal*` surface back to the light palette from before PR #59, kept the darker header bg and the equal-width grid. Changed `.cr-dash-cal-day-match` from `#1a1a1a` to `var(--cr-black)` (#0a1628) which is the navy brand color — reads as dark blue rather than pure black. Hover bumps to `var(--cr-black-soft)` (#111f36). The unused `--cr-dark-*` variables were left in `:root` because they don't cost anything.
- **PR #61 — "Coming Up" title top alignment.** Tara noticed "Coming Up" was slightly above "April 2026" at the top of the row. Root cause: `.cr-my-week-title` is an h2 with no explicit `margin-top`, so it got the browser default (~0.83em), pushing the text down inside the left column while the calendar panel on the right had no such offset. Fix: `margin-top: 0` + `padding-top: 14px` to match the calendar panel's internal top padding. Got them level.
- **PR #62 — Fix calendar blowing up past its column.** Tara reported the calendar was way oversized after PR #59's stretch hack shipped. Root cause: `.cr-dash-cal-day { aspect-ratio: 1 / 1 }` + `align-items: stretch` → grid grew tall → day cells' height grew → aspect-ratio forced matching width → calendar exploded out of its column. Reverted stretch + flex + flex-column + `flex: 1 1 auto` back to natural heights. Kept equal widths and top alignment from #59/#61.
- **PR #63 — Fix horizontal page overflow.** Tara reported the whole page was horizontally scrolling — header truncated to "RT REPORT", left cards showing only their right halves, calendar rightmost column cut off. Root cause: `.cr-dash-cal-day`'s `aspect-ratio: 1 / 1` STILL caused problems even without stretch — on a 1440px+ Mac viewport, the 1fr calendar column was wide enough that each square cell wanted to be ~160px × 160px, and 7 cells + gaps exceeded the column's share, forcing `.cr-home-top` wider than `.cr-main`, forcing horizontal scroll. The `minmax(0, 1fr)` should have prevented this but didn't. Fix: **remove `aspect-ratio` entirely**, use explicit `.cr-dash-cal-day { height: 44px; min-width: 0 }`. Also hard-capped calendar column at `minmax(260px, 400px)`, added `overflow: hidden` to `.cr-home-top` as a belt-and-suspenders safety net, and `max-width: 100%; margin: 0 auto` on `.cr-dash-cal`.
- **PR #64 — Equal-width columns, centered, calendar top-aligned with first card (not "Coming Up").** Tara clarified the target layout: she wanted cards and calendar to be the SAME WIDTH, and the calendar panel's top edge to be level with the FIRST CARD's top (not with the "Coming Up" h2). Fix: `grid-template-columns: minmax(260px, 400px) minmax(260px, 400px)` (both columns same max), `max-width: 824px; margin: 0 auto; justify-content: center` on `.cr-home-top` (centered 824px block), and `margin: 38px auto 0` on `.cr-dash-cal` (push calendar down 38px ≈ h2 height + margin so the panel top lines up with first card top). Reverted PR #61's `padding-top: 14px` on the h2 — that was no longer needed since the calendar is the thing moving, not the title.

**Open at end-of-session:**

- **Layout still not quite right.** After PR #64 deployed, Tara said the alignment is still off and asked to have the cards + calendar "level" — unclear if the 38px margin-top on `.cr-dash-cal` is wrong for her actual rendered h2 height, or if she means something different by "level" than top-aligned first-card-to-calendar-panel-top. Next session: either (a) match h2 + margin exactly by using invisible h2 spacer on the right side via ERB, or (b) just remove the h2 from the grid entirely and put "Coming Up" as a title above the whole row.
- **Coming Up list needs a 2-week cap.** Tara asked "please only list two weeks of games at the top left under coming up." Verified `teams_controller#index` already filters `@upcoming_matches` to `14.days.from_now.end_of_day` — so the window is already 14 days. Either (a) the filter isn't taking effect in production somehow, (b) she's seeing matches more than 14 days out for a different reason (multiple teams with matches clustered early), or (c) she actually wants a MAX COUNT (e.g. 5) rather than a time window. Not yet addressed. Next session: verify the query on her real data, add `.limit(5)` as a safety.
- **Paste Roster root cause still unknown.** PR #58's plain-form-with-alert diagnostic is deployed but Tara never tested it before pivoting to direct-DB. Next session, if she's willing to test it once in a Private tab, the alert popup + a simultaneous `docker logs -f` will pin the root cause in under a minute.
- **Google Sheets integration not built.** Design is proposed (public-CSV-per-team, reuse the `stats_test` fetch pattern, "Sync from Sheet" button on team page), Tara is on board in principle. Build is a future session.

### What's still broken / pending
- **Mobile browser cache is relentless.** Chrome and Safari hold onto old HTML/CSS for hours even after a deploy. Tara repeatedly saw stale layouts on her regular browser tabs until she cleared cache or used Private mode. **Private mode is the reliable workaround when testing fresh deploys.**
- **CI workflow failures** (lint / scan_ruby / test) are pre-existing from Session 9 code and unrelated to any Session 10 change. Deploy workflow is separate and works fine.
- **Gmail SMTP credentials not set** — `LineupMailer` exists, but emails won't actually send until `SMTP_USERNAME` / `SMTP_PASSWORD` are set on the droplet. Tara needs to create a Gmail App Password. (Note: now that captain override defaults slots to "already confirmed", the email path is less critical.)
- **Session 6's availability feature** — still never verified end-to-end in production.
- **No captain auto-assignment** when a team is created.
- **`/lineups` dashboard** exists but hasn't been tested with real data. Once Tara's matches start this week, we'll see if it works.
- **Google Sheets integration deferred.** Tara will decide after using the in-app forms on April 14 whether she wants the Sheets layer too.
- **USTA / Inter-Club / Del-Tri scraping** — not started. Waiting on Tara's experience with manual entry this week.
- **Lineups standard/default** — Tara noted that Del-Tri and Cup lineups stay the same week-to-week and only change when a sub is needed. Future enhancement: let captains save a "standard lineup" that auto-loads for each new match.

## The Two "Court Reports" (historical context)

There used to be **two different things** both being called "Court Report":

1. **The Rails app** (this repo) — now deployed at https://yourcourtreport.com with SSL. Real backend, real database, can save data.
2. **The tiiny.host mockup** at `courtreport.tiiny.site` — static HTML/CSS built by Tara's husband as a **design example**. Pretty but not functional.

**Status (as of Session 9):** The Rails app is fully functional, styled, and live at yourcourtreport.com with SSL. The tiiny.host mockup is no longer in use for production.

## Real Team Data

### League Structure (the "3 leagues, 4 teams" realization)

**Tara plays in THREE different leagues across FOUR teams:**

| League Category | League/Organizer | Team Name |
|-----------------|------------------|-----------|
| **USTA** | USTA Middle States (Philadelphia) | **Kiss My Ace** (Adult 40+) |
| **USTA** | USTA Middle States (Philadelphia) | **Pour Decisions** (Adult 18+) |
| **Inter-Club** | Philadelphia country-club league | **Philadelphia Country Club (PCC)** |
| **Local Leagues** | Del-Tri (Delaware-Tri-State area) | **Legacy 2** |

**This is the core problem Court Report solves.** These three leagues all live in different systems — USTA has TennisLink, Inter-Club has its own country-club scheduling, Del-Tri has its own website. Tara has to check FOUR different places to know her schedule. Court Report puts all four teams in one app.

**The tiiny.host mockup already reflects this structure:** top-level tabs labeled USTA, Inter-Club, Local Leagues, with teams nested inside each league category.

**Data model implication:** The current `tennis_teams` table has no concept of league category. We'll need a `league_category` field (or a separate `leagues` table) so teams group correctly in the UI. This is NOT blocking — we can ship with a simple string field for now.

### Kiss My Ace (captured from TennisLink, Session 7)

**League & Format:**
- League: **USTA Adult 40 & Over**
- Flight: **4.0 Women Delches** (Tuesdays, Sub-Flight 2)
- Rating: **4.0**
- Gender: **Women's**
- Section: **Middle States** (District: Philadelphia)
- Match format: 1S, 4D (1 singles + 4 doubles lines)
- Season: **April 13, 2026 — June 30, 2026**

**First match (the April 14 deadline):**
- Date: Tuesday, April 14, 2026
- Opponent: Kinetix Deuces Wild (HOME)
- Location: Bryn Mawr Racquet Club, 4 N Warner Ave, Bryn Mawr, PA 19010

**Captain:**
- **Jaclyn Groenen** — `jaclyn.groenen@gmail.com`, 610-329-8911
- **IMPORTANT: Tara is a player on Kiss My Ace, NOT the captain.** Earlier assumption was wrong.

**Division opponents:**
- Kinetix Deuces Wild
- Love Hurts
- Unmatchables (note: was in old seed data — probably Tara's previous team)
- Tennis Addiction

**Full roster (22 players):**

| Name | NTRP |
|------|------|
| Stephanie Giordano | 3.5 |
| Amanda Neill | 4.0 |
| Leslie Brinkley | 3.5 |
| Rebecca Feinberg | 3.5 |
| **Jaclyn Groenen (captain)** | 4.0 |
| Lynn Sundblad | 4.0 |
| Rachel Chadwin | 4.0 |
| Amanda Neczypor | 3.5 |
| Helen Lee | 3.5 |
| Helen He | 4.0 |
| Sarah Brautigan | 4.0 |
| Mary Marshall | 3.5 (plays up) |
| Alison Vachris | 4.0 |
| Doris Kerr | 4.0 |
| **Tara Bucci** | 4.0 |
| Nicole Costelloe | 4.0 |
| Christina Faidley | 3.5 (plays up) |
| Jody Staples | 3.5 |
| Karli McGill | 4.0 |
| Kerry McDuffle | 4.0 |
| Vanessa Halloran | 4.0 |
| Bridget Hallman | 4.0 |

### Pour Decisions (captured from TennisLink, Session 7)

**League & Format:**
- League: **USTA Adult 18 & Over**
- Flight: **4.0 Women Del-Ches** (Fridays, Sub-Flight 1)
- Rating: **4.0**
- Gender: **Women's**
- Section: **Middle States** (District: Philadelphia)
- Season: **April 13, 2026 — June 30, 2026**

**Captain:**
- **Lynn Sundblad** — `vino33@hotmail.com`, 267-253-2323
- **Tara is a player, not the captain** (same as Kiss My Ace)

**Home court:** Radnor Valley Country Club, 555 Sproul Rd, Villanova PA 19085

**Full schedule (8 matches):**

| Date | Opponent |
|------|----------|
| 4/17/2026 | No Drama Mamas |
| 4/24/2026 | St. Albans |
| 5/8/2026 | UD Smash Squad |
| 5/15/2026 | Simply Smashing |
| 5/29/2026 | Merion Cricket 18+ |
| 6/5/2026 | Philly Cricket |
| 6/12/2026 | Quad Squad |
| 6/19/2026 | Kicking Aces |

**NOTE:** Pour Decisions' first match is **April 17, NOT April 21.** The April 21 deadline Tara mentioned must belong to her **third** team (Legacy 2). Need to confirm.

**Division opponents:**
Quad Squad (was in old seed data!), UD Smash Squad, Kicking Aces, St. Albans, No Drama Mamas, Simply Smashing, Merion Cricket 18+, Philly Cricket

**Full roster (17 players):**

| Name | NTRP |
|------|------|
| Jaclyn Groenen (captain of Kiss My Ace) | 4.0 |
| **Lynn Sundblad (captain)** | 4.0 |
| Amanda Neill | 4.0 |
| Rachel Chadwin | 4.0 |
| Rebecca Feinberg | 3.5 |
| Helen Lee | 3.5 |
| Amanda Neczypor | 3.5 |
| Kerry McDuffie | 4.0 |
| Nicole Costelloe | 4.0 |
| **Tara Bucci** | 4.0 |
| Olivia Andrews | 4.0 |
| Kristin Kobell | 3.5 |
| Christina Faidley | 3.5 |
| Lisa Tan | 3.5 |
| Jody Staples | 3.5 |
| Karli McGill | 4.0 |
| Leslie Brinkley | 3.5 |

### Observations about Kiss My Ace ↔ Pour Decisions

These two teams are effectively **"sister teams"** with heavy roster overlap:

- **14 of 17 Pour Decisions players also play on Kiss My Ace**
- **Jaclyn Groenen** captains Kiss My Ace and plays on Pour Decisions
- **Lynn Sundblad** captains Pour Decisions and plays on Kiss My Ace
- **Tara plays on both** (as a player, not captain, on either one)

**Small inconsistencies between the two TennisLink rosters:**
- "Kerry McDuffle" (Kiss My Ace) vs "Kerry McDuffie" (Pour Decisions) — likely the Pour Decisions spelling is correct.
- Christina Faidley and Mary Marshall are **3.5 players who play up** to Kiss My Ace (a 4.0 team). USTA convention is one true rating per player; when they play on a higher-level team it's "playing up." Both should display as 3.5 everywhere, NOT as 4.0 on Kiss My Ace. Earlier seeds had this wrong — fixed in Session 11 evening via a `User.update!(ntrp_rating: 3.5)` Rails runner script.

**Design implication:** A player can be on many teams. The data model already supports this via `team_memberships`, but we need to make sure the UI treats "My Teams" as a list of all teams a user belongs to (not just teams they own or captain).

### Philadelphia Country Club #2 — Inter-Club (captured Session 7)

**League & format:**
- League: **Philadelphia Inter-Club Tennis, Cup 6** (Monday league)
- Division: **Cup 6**
- Season: **April 27, 2026 – June 8, 2026** (7-match regular season, Mondays at 10:00 AM)
- Home club: **Philadelphia Country Club**, 1601 Spring Mill Road, Gladwyne, PA 19035 (610-525-7788)
- Club Representatives: **Deborah Dixon** and **Lindsey Schontz** (not captains — Inter-Club uses "club reps")

**Captain:** No explicit "captain" shown on the Inter-Club website. Tara is listed as **position #1** in the roster, which suggests she may be a team leader even without the title.

**Full schedule (7 matches, all 10:00 AM Mondays):**

| Date | H/A | Opponent |
|------|-----|----------|
| 4/27/2026 | Away | Laurel Creek #1 |
| 5/4/2026  | Home | Waynesborough #3 |
| 5/11/2026 | Away | Philadelphia Cricket #3 |
| 5/18/2026 | Home | Dupont CC #1 |
| 5/26/2026 | Away | Delsea #2 (note: Tuesday, Memorial Day week) |
| 6/1/2026  | Home | Overbrook #2 |
| 6/8/2026  | Away | West Chester #2 |

**First match: April 27, 2026 (Monday) vs. Laurel Creek #1 (AWAY).**

**Division opponents (Cup 6):** Delsea #2, Dupont CC #1, Laurel Creek #1, Overbrook #2, Philadelphia Cricket #3, Waynesborough #3, West Chester #2

**Primary roster (12 players, organized by position):**

| Pos | Player |
|-----|--------|
| 1 | **Tara Bucci** |
| 1 | Joanne Steinberg (also captain of Legacy 2!) |
| 2 | Jaci Gronen |
| 2 | Amanda Neczypor (also on Kiss My Ace + Pour Decisions) |
| 3 | Jill Kirchner (also on Legacy 2) |
| 3 | Laura Zalewski (also on Legacy 2) |
| 4 | Lynda Donahue |
| 4 | Anne Siembieda |
| 5 | karen ernst |
| 5 | Robyn Leto |
| 6 | Ryan Longstreth |
| 6 | Laurie Nowlan |

**Subs:** Nancy Fox, Jen Gallagher, Rachel Miller (also on Legacy 2), Christi Neilly

### The "Jaci" mystery — SOLVED (confirmed by Tara, Session 7)

Looking across the rosters, the name "Jaci" / "Jaclyn" shows up three ways:

1. **Jaclyn "Jaci" Groenen** — captain of Kiss My Ace, player on Pour Decisions, player on PCC, 4.0 USTA. The "Jaci" Tara first mentioned. **She is Tara's captain on Kiss My Ace.**
2. **Jaci Gronen** (PCC roster) — same person as Jaclyn Groenen; the Inter-Club website has a typo in the last name.
3. **Jody Staples** — a **different person**. Plays on Kiss My Ace and Pour Decisions with Tara. Often confused with Jaci because of similar-sounding names, but confirmed by Tara to be a separate teammate.

**Confirmed by Tara (Session 7):** "Jody Staples and Jaci Groenen. Two different people. Both teammates. Jaci is our captain."

### Correction: Tara is a PLAYER on all four teams, not a captain

Earlier CLAUDE.md said "Tara is a captain of multiple USTA teams." The real TennisLink / Inter-Club / Del-Tri data shows that is **not correct**. Tara is:
- **Kiss My Ace:** player (captain is Jaclyn Groenen)
- **Pour Decisions:** player (captain is Lynn Sundblad)
- **Legacy 2:** player (captain is JoAnne Steinberg)
- **PCC:** position #1 player, no formal captain, two "club reps"

**Tara is not the captain of any of her current teams.** She's building Court Report as a **player**, not a captain. This might actually matter for the app design — the primary use case is "player managing her own availability across four teams," not "captain managing a roster."

### Cross-team players (the "real people" data model)

Looking across all four rosters, many players appear on multiple teams:

- **Tara Bucci** — plays on all 4
- **JoAnne Steinberg** — Legacy 2 captain + PCC player
- **Jaclyn ("Jaci") Groenen** — Kiss My Ace captain + Pour Decisions player + PCC player
- **Lynn Sundblad** — Pour Decisions captain + Kiss My Ace player
- **Amanda Neczypor** — Kiss My Ace + Pour Decisions + PCC
- **Jill Kirchner** — Legacy 2 + PCC
- **Laura Zalewski** — Legacy 2 + PCC
- **Rachel Miller** — Legacy 2 + PCC (sub)
- **Jody Staples** — Kiss My Ace + Pour Decisions

**Implication:** The user model must support one human being on multiple teams across multiple leagues. The current `team_memberships` table already supports this correctly. The seed file needs to dedupe players (create one User record, then multiple TeamMemberships).

### Legacy 2 — Del-Tri Local League (captured Session 7)

**Important: Legacy 2's season is FALL/WINTER (Oct 2025 – Mar 2026), already ended or ending.** This is NOT the April 21 team — its 2025-26 season just finished. April 21 must be PCC or another team.

**League & format:**
- League: **Del-Tri Tennis** (DELTRI TENNIS on the website)
- Division: **Division 4**
- Season: **October 3, 2025 – March 20, 2026** (fall/winter season, just ended)
- Home club: **Legacy Tennis**, 4842 Ridge Ave, Philadelphia PA 19129 (215-487-9555)
- Club rep: **JoAnne Steinberg**

**Captain:**
- **JoAnne Steinberg** (3.0 rating, 6W-6L record)
- **Tara is a player** (listed under "Players Also Subbing for Other Teams" — she's a regular but also subs elsewhere)
- Tara's Del-Tri rating: **3.5** (note: different from her USTA 4.0 rating — Del-Tri uses a separate rating system)

**Final 2025-26 standings (Division 4):**
| Rank | Team | Pts |
|------|------|-----|
| 1 | DVTA 3 | 70 |
| **2** | **Legacy 2** | **68** |
| 3 | Brandywine 5 | 58 |
| 4 | Springfield YMCA 3 | 56 |
| 5 | Brandywine 4 | 53 |
| 6 | Radnor Racquet 3 | 52 |
| 7 | HPTA 6 | 51 |
| 8 | Penn Oaks 5 | 48 |
| 9 | Tennis Addiction 4 | 45 |
| 10 | Upper Main Line Y 2 | 39 |

**Primary roster (9 players):** Anh Bixby (4.0), Rachel Miller (3.5), Tara Buchakjian (3.0), Khue Feigenberg (3.5), Rebecca Bramen (3.0), Sarah Dougherty (3.0), Leilani Schlottfeldt (3.0), Lindsey Schontz (3.0), Jill Kirchner (3.0), Laura Zalewski (3.5).

**Regular players who also sub elsewhere:** Tara Bucci (3.5)

**Subs from other teams who played for Legacy 2:** Jackie Wilson, Lorise Chow, Marla Cohen, Audra DelConte, Jennifer Enslin, Ronni Giannascoli, Denise Gozdan, Noelle Heckscher, Ina Nechita, Leslie Reber, Joye Shrager, Jamie Straszewski.

**Frozen players:** Ginger McGeer (3.5)

**Full schedule (18 matches, all played):** see TennisLink screenshots — team went approximately 12-6 over the season.

### Data model implications from Legacy 2

Legacy 2's structure is more complex than Kiss My Ace / Pour Decisions and forces us to think about:

1. **Roles beyond captain/player:** Del-Tri rosters have "captain," "player," "sub from other team" (S), "frozen player" (Frz). The current `team_memberships.role` field only knows "captain" and "player." Probably fine for MVP — we can collapse subs/frozen into "player" for now.

2. **League-specific ratings:** Tara is 4.0 in USTA but 3.5 in Del-Tri. Rating belongs on the **team membership**, not the **user**. Current model has `ntrp_rating` on `users` — will need to move or duplicate it per team.

3. **Season scope:** Legacy 2's season is already over. The app needs to handle "my current teams" vs "all my teams across all seasons." MVP decision: show all of Tara's teams, but mark Legacy 2 as "past season" so it's not in the active rotation.

4. **League categories have different seasons:** Del-Tri = fall/winter. USTA = spring/summer. Inter-Club = probably also spring. A team's season dates matter — there isn't just one "current season."

### Important notes

- **Jaci vs. Jody name question:** Earlier Tara referenced "Jaclyn ('Jaci') Staples" as her teammate. The Kiss My Ace roster shows "Jody Staples" (3.5) but no "Jaclyn Staples." These may be the same person (nickname) or Tara may have mis-remembered. The captain is a different person entirely: **Jaclyn Groenen**. Ask Tara to clarify.
- **"Unmatchables" in old seeds:** The old Rails seed file had "Unmatchables" as one of Tara's teams. The TennisLink data shows Unmatchables is now an opponent in Kiss My Ace's division — so this was likely Tara's team in a previous year (possibly a lower rating level).
- **The tiiny.host mockup said "Friday"** for Kiss My Ace but TennisLink confirms **Tuesday**. April 14, 2026 is a Tuesday. The mockup text was wrong.

## Session History

Reconstructed from git log. Tara has built this app over ~6 sessions.

| # | Focus | Key commits | Outcome |
|---|-------|-------------|---------|
| 1 | Initial Rails app, DigitalOcean setup, deploy pipeline | `312cd3a`, `f69d255`, `aeef49a` | Hello World deployed |
| 2 | GitHub Actions auto-deploy, fixes, import maps, basic theming | `3551f58`, `ca6e389`, `1b1df9f`, `520e8e5`, `fc71e58`, `3dcffde`, `48d40a7` | Deploys work on push |
| 3 | Tennis theme (Sabalenka quote), SVG icons, email-only login, user management | `f321583`, `4538c47`, `935dffe`, `1852951` | User login + management shipped |
| 4 | Sandbox restructure, permissions, add Jody Staples user | `4de514b`, `62702c4` | Nav reorganized, second user added |
| 5 | Player profile page with NTRP ratings and match stats | `68589da` | Profile page live |
| 6 | Teams 500 fix + availability feature | `d456d37`, `50316cd` | Code on branch, untested |
| 7 | CLAUDE.md overhaul, real team data capture, Phase 1 restyle + deploy | `ec55ae1`–`717881a` | **Phase 1 LIVE and verified by Tara** |
| 8 | Password auth added then reverted (Gemfile.lock mismatch), Legacy 2 scoring fixes | `cf1e17a`, `db95ec2` | Reverted password; legacy scoring corrected |
| 9 | SSL via Thruster, DNS fix, GitHub Actions auto-deploy, main consolidation, stats-test page | `6441e4b`, `3509a6b`, `68eb612` | **Site now on https://yourcourtreport.com; main = source of truth** |
| 10 | Mobile nav fix (Lineups loop), contained ball bounce, logo unity, bottom tab bar, gold tile favicon, Set Lineup form fix (true/false buttons + missing doubles), captain override for confirmations, team show captain buttons, Apr 14 lineup seeded, auto-merge policy, mobile header hardening | PRs #20, #21, #22, #23, #24, #25 | **Set Lineup form works end-to-end; Apr 14 lineup posted; Render cancelled; auto-merge enabled** |
| 11 | Kiss My Ace match-day morning: droplet auto-rebooted overnight → `MessageEncryptor::InvalidMessage` crash loop (same as Session 9 morning), fixed with `force-deploy.sh` one-liner. PR #57: Paste Roster nbsp fix (TennisLink copies use U+00A0 non-breaking spaces) + Find-a-Team clickable joined cards. Branch-off-main verification caught that session started on a branch ~180 commits behind main | PR #57 | **Site restored after reboot; nbsp fix + clickable joined cards shipped. Paste Roster STILL not adding players after PR #57 — diagnostic via `docker logs -f` pending at time of snapshot** |
| 12 | Deploy outage recovery. Site went down after PRs #72/#73 merged — `deploy.yml` had drifted from `bin/force-deploy.sh`, thruster volume mounted at wrong path (`/rails/thruster` vs `/rails/.thruster`), plus destructive `db:seed` was running on every deploy. Fixed via PR #74 (deploy.yml now delegates to force-deploy.sh — single source of truth) and PR #75 (auto-fixed 12 rubocop offenses, lint CI green for first time since Session 9, restored base64 SSH key secret) | PRs #74, #75 | **Site restored via manual `force-deploy.sh`; deploy.yml can no longer drift; lint CI finally green** |
| 13 | Mobile nav polish + yet another `MessageEncryptor` outage recovery. Session initially opened on stale feature branch — caught, reset to `origin/main`. PR #79 made Roster/Standings bnav actually scroll to the target panel on mobile (the `@media 720px` rule hides sub-tabs and stacks all panels, so the existing tab-switch was invisible). PR #80 split bnav into site-level (Home/Lineups/Find Team/Profile/WhatsApp) vs team-context (unchanged: Home/Lineups/Standings/Roster/WhatsApp), swapped by a server-side `request.path.match?(%r{\A/teams/\d+})` check. Site went down again mid-session, recovered with the documented one-liner | PRs #79, #80 | **Mobile Roster bnav now works; site-level tabs ship outside team pages; fourth `MessageEncryptor` recovery in five sessions** |
| 14 | Captain toolkit + TennisLink scraping research. **PR #83 merged**: live W-L on My Teams cards (was hardcoded 0-0), signup → sign-in redirect with email prefill for returning users, expandable Results cards with per-line scores + players + opponents, captain Edit Match form (single source of truth for home/away via the existing `home_away` column that was never being written), captain Opponents text field on Enter Results, Archive Season button on rosters with Past Seasons list + partial unique index on team_memberships so a player can rejoin after their row is archived, per-player 📊 Matches pill linking to TennisRecord match history. Discovered TennisLink's `IndividualPlayerRecord.aspx` is **public** (the stats page is the OAuth-walled one) — almost certainly what TennisRecord scrapes. Direction for auto-filling opponents is therefore hitting TennisLink directly, not going through TennisRecord | PR #83 | **All captain-facing UX asks shipped; TennisLink POC teed up for next session** |
| 15 | TennisLink fetch POC + branch cleanup inventory + two API-key incidents. **PR #86 merged** (squash-merged as `78fa12c`, auto-deployed): admin-only `GET /admin/tennislink_test?person_id=X&year=Y` server-side fetches the public IndividualPlayerRecord.aspx page via Net::HTTP stdlib, prints raw response with red banners on 503/403/timeout. Migration adds nullable `tennislink_person_id` string to users, editable on `/users/:id/edit`. Tara has NOT yet tested the endpoint from her phone — that decides Session 16 direction (parser vs paste-HTML fallback). Inventoried 60 remote branches; categorized into already-merged zombies (24), ahead-but-stale (~20, mostly post-squash-merge zombies), and one real unmerged feature (PR #85 Del-Tri player stats). Closed PR #16 (obsolete SSL PR) via MCP — worked. Branch deletes (33 of them) FAILED with 403: this sandbox's git proxy lacks delete permission and the MCP toolset exposes no `delete_branch` tool. Tara has to finish via GitHub UI or `gh api -X DELETE`. Tara pasted DigitalOcean API tokens twice; Claude refused both times and gave the rotation URL — both tokens compromised regardless of whether committed | PR #86 | **TennisLink POC live, awaiting Tara's phone test; branch cleanup partial; two leaked DO tokens need revocation** |

## Lessons Learned (honest notes from past sessions)

### From Session 6 — don't repeat these
- **Claude built a large feature without running it.** The availability feature has 4 new database tables and hundreds of lines of code — none tested. Next time: run the database update, boot the app, click the buttons in a browser before claiming done.
- **Claude hand-edited `db/schema.rb`.** This file is auto-generated. Hand-editing it risks drift. Always run the database update command instead.
- **Claude tried to fix a bug without verifying the bug was real.** The "500 error on /teams/1" couldn't be reproduced because the real broken site was on tiiny.host, not in this Rails app. Next time: ask "can you show me the bug first?" before writing a single line.
- **Claude used technical language with a non-technical user.** Tara had to ask for plain English. Default to plain English always.

### From Session 9 — DON'T REPEAT THESE
- **Don't start work from a stale `claude/*` feature branch.** Always start from `main`. Previous sessions created many parallel branches; merging an old one wiped out features and broke the deployed site. **Main is the source of truth — always work from main.**
- **Don't merge a branch to main without verifying it has all the deployed features.** If main is currently empty/skeleton and the deployed site has features, the deployed code lives on a different branch. Find that branch first, merge it into main, THEN add new changes.
- **Bringing single files (like `courtreport.html.erb`) over from another branch without their controllers/routes/models breaks the app.** Either bring all dependent files or rebase the whole branch.
- **Multi-line SSH keys are nearly impossible to copy from a phone correctly.** GitHub Actions Deploy workflow needs SSH key setup from a desktop, not mobile. (Workaround: base64-encode the key to a single line.)
- **Verify which branch the droplet is actually deploying from.** The `/root/app` directory on the droplet may be checked out to a branch other than `main`. Run `git branch` on the droplet before reasoning about what's deployed.
- **Watch out for `bcrypt` in the Gemfile without matching `Gemfile.lock`.** Several `claude/*` branches had this broken state — the Gemfile had `gem "bcrypt"` but the lockfile didn't, so Docker builds failed in production with `bundle install` errors in frozen mode. The `claude/clarify-team-members-1ycVZ` branch has it correctly reverted.
- **Don't pile on new features when something is broken.** Morning recovery went sideways because we stacked bouncing-logo debugging on top of Xcode install on top of Claude Code desktop app setup on top of droplet container crash. Always fix the biggest fire first, then move on.
- **Tara doesn't need the Claude Code desktop app.** She can use claude.ai/code in a browser. The desktop app's "Git is required" error and the `xcode-select --install` stuck-on-"Finding software" dialog are both avoidable by just using the web version.

### From Session 10 — DON'T REPEAT THESE
- **`submit_tag("Label", value: "x")` overrides the visible label.** On `<input type="submit">`, the `value` attribute IS the displayed text. Passing `value: "false"` made the button literally say "false". When you need the form value to differ from the label, use `button_tag "Label", type: :submit, value: "x"` — `button_tag` renders a `<button>` with separate content and `value` attribute.
- **`build_lineup` is NOT persisted.** The AR association builder returns an unsaved record. Gating "create default slots if empty" on `if empty? && persisted?` will never create slots for a brand-new lineup. Use `create_lineup!` when you need to persist immediately and reference the record right away.
- **"If empty" seed guards can be defeated by stray data from earlier broken sessions.** If you seed "the canonical Apr 14 lineup" only when `lineup_slots.empty?`, a single stray slot from an earlier test session will skip the seed forever. For canonical seed data, `destroy_all` first, then create.
- **Mobile browser cache is ruthless and a recurring source of false bug reports.** Tara saw stale HTML/CSS on her regular Chrome tabs for hours after deploys. Private/Incognito mode is the only reliable way to see fresh content. **Default response when Tara says "I'm still seeing the same thing":** ask her to try a Private/Incognito tab before debugging code.
- **When the same page shows different content in different tabs, it's cache, not a session bug.** Screenshots from Private mode showing the correct state while regular mode shows stale content = browser cache. Don't chase session bugs before ruling out cache.
- **Don't strip content without asking.** Claude stripped the marketing hero from `/login` in PR #21 to differentiate it from `/`, but Tara preferred the hero and pushed back. For visual/design changes, ask Tara (or show before/after) before making opinionated cuts.
- **Captains don't wait for players to click "confirm" in-app.** Real flow: captain texts players, gets "yes"/"no", enters the lineup. The app should default new lineup slots to `confirmed` (with a checkbox to un-confirm if captain actually needs the app to chase the player). Don't email pre-confirmed players.
- **Narrow mobile viewports can't fit "COURT REPORT" at full size AND two pill buttons.** On `max-width: 720px` the logo has to shrink, and something has to be hidden. Hiding "My Teams" on mobile is fine — the logo is already a link to `/teams`. Don't rely on `white-space: nowrap` alone; also use `flex-shrink: 0` on inner elements and `flex-wrap: nowrap` on the container.
- **Scope of user approvals matters.** "Yes, merge it" for one PR is not blanket approval for all future PRs. Record durable permissions (like Tara's auto-merge grant in Session 10) in `CLAUDE.md` so future sessions don't default back to asking each time.
- **In-app forms are usually simpler than Google Sheets integration.** Before building a Sheets pipeline for "let me edit match data without touching code", check if the app already has `new`/`edit` forms and just surface them in the UI with a button. Session 10 saved about a week of plumbing by realizing the Add Match and Enter Results forms already existed.

### From Session 11 (April 14, 2026 — match day morning) — DON'T REPEAT THESE

- **"System restart required" banner + 503 + `docker ps` showing `Restarting` = the Session 9 morning `MessageEncryptor::InvalidMessage` crash loop, every time.** Recovery is a documented one-liner, not a diagnosis:
  ```
  cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh
  ```
  Session 11 morning resolved this in ~3 minutes because it was the first hypothesis. If you see those three symptoms together, run the one-liner FIRST, then look at logs only if it doesn't fix it.
- **TennisLink HTML table copies contain non-breaking spaces (U+00A0) between words**, not regular spaces. They render identically to the eye but ASCII regexes like `[ \t]+` won't match them. Any parser that tokenizes user-pasted text on whitespace MUST normalize horizontal Unicode whitespace (`\u00A0`, plus `\u2000-\u200A`, `\u202F`, `\u205F`, `\u3000`) to regular spaces BEFORE the regex runs. This isn't TennisLink being hostile — it's how browsers copy HTML `<td>`-separated text by default. The `extract_names_from_paste` parser had this bug from PR #55/#56 and was fixed in PR #57.
- **When a parser works on "test data copied from a PR description" but fails on real user-pasted production data, suspect whitespace encoding first.** The visible characters are identical; the bytes aren't. Test against the actual bytes the user pasted, not your eyeball transcription of them — e.g., paste `"Rachel\u00A0Miller"` into a Ruby REPL with the parser's regex and watch it return nothing.
- **Don't paste example output in the same fenced code-block style as copy-paste commands when talking to a non-technical user.** In Session 11 Claude wrote a block showing what `bin/force-deploy.sh` output would look like (`[HH:MM:SS] DEPLOY COMPLETE`), and Tara pasted that block into her terminal as commands because it looked identical to the "paste this" blocks above it. Her shell returned `command not found` and she thought the deploy had failed. Fix the habit: use prose or blockquotes for sample output, and reserve fenced code blocks for literal paste-this-into-the-terminal content. When in doubt, label it explicitly: "(this is what you'll see on screen — don't type it)."
- **"What branch am I on, and is it branched off origin/main?" is a real pre-flight check that catches real bugs.** Session 11 opened on `claude/add-branch-verification-7wqfi`, which was **~180 commits behind origin/main**. `git merge-base HEAD origin/main` returned HEAD's SHA — proving HEAD was an ancestor of origin/main, not a branch point off it. Without the check Claude would have been reading stale controller/view code (no `bin/auto-deploy.sh`, no `bin/force-deploy.sh`, no Paste Roster, no Captain Dashboard) while debugging against the real deployed app. The single-command check is:
  ```
  git rev-parse HEAD && git rev-parse origin/main && git merge-base HEAD origin/main
  ```
  If HEAD equals merge-base, you're behind main — `git reset --hard origin/main` before doing any work.
- **`form_with local: true` is the Rails 8 default and doesn't protect against "form silently fails to submit."** If a form tap appears to do nothing, don't keep staring at the ERB template — `docker logs project-1 -f --tail 0` on the droplet and click the button in a Private tab. You'll see the `Started POST ...` line (or nothing, if the request never left the phone) in real time, and the problem space collapses to client-side vs. server-side immediately.
- **When debugging a post-deploy bug, always force the user into a Private/Incognito tab before troubleshooting code.** Session 11 lost time on both the force-deploy verification ("I'm still seeing the same thing") and the post-PR-#57 Paste Roster re-test because regular Safari was serving cached HTML/CSRF tokens/session cookies. Default first question when a user reports "still broken after deploy": "Are you in a Private tab?"

### From Session 11 (April 14, 2026 — match day morning) — DON'T REPEAT THESE

- **"System restart required" banner + 503 + `docker ps` showing `Restarting` = the Session 9 morning `MessageEncryptor::InvalidMessage` crash loop, every time.** Recovery is a documented one-liner, not a diagnosis:
  ```
  cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh
  ```
  Session 11 morning resolved this in ~3 minutes because it was the first hypothesis. If you see those three symptoms together, run the one-liner FIRST, then look at logs only if it doesn't fix it.
- **TennisLink HTML table copies contain non-breaking spaces (U+00A0) between words**, not regular spaces. They render identically to the eye but ASCII regexes like `[ \t]+` won't match them. Any parser that tokenizes user-pasted text on whitespace MUST normalize horizontal Unicode whitespace (`\u00A0`, plus `\u2000-\u200A`, `\u202F`, `\u205F`, `\u3000`) to regular spaces BEFORE the regex runs. This isn't TennisLink being hostile — it's how browsers copy HTML `<td>`-separated text by default. The `extract_names_from_paste` parser had this bug from PR #55/#56 and was fixed in PR #57.
- **When a parser works on "test data copied from a PR description" but fails on real user-pasted production data, suspect whitespace encoding first.** The visible characters are identical; the bytes aren't. Test against the actual bytes the user pasted, not your eyeball transcription of them — e.g., paste `"Rachel\u00A0Miller"` into a Ruby REPL with the parser's regex and watch it return nothing.
- **Don't paste example output in the same fenced code-block style as copy-paste commands when talking to a non-technical user.** In Session 11 Claude wrote a block showing what `bin/force-deploy.sh` output would look like (`[HH:MM:SS] DEPLOY COMPLETE`), and Tara pasted that block into her terminal as commands because it looked identical to the "paste this" blocks above it. Her shell returned `command not found` and she thought the deploy had failed. Fix the habit: use prose or blockquotes for sample output, and reserve fenced code blocks for literal paste-this-into-the-terminal content. When in doubt, label it explicitly: "(this is what you'll see on screen — don't type it)."
- **"What branch am I on, and is it branched off origin/main?" is a real pre-flight check that catches real bugs.** Session 11 opened on `claude/add-branch-verification-7wqfi`, which was **~180 commits behind origin/main**. `git merge-base HEAD origin/main` returned HEAD's SHA — proving HEAD was an ancestor of origin/main, not a branch point off it. Without the check Claude would have been reading stale controller/view code (no `bin/auto-deploy.sh`, no `bin/force-deploy.sh`, no Paste Roster, no Captain Dashboard) while debugging against the real deployed app. The single-command check is:
  ```
  git rev-parse HEAD && git rev-parse origin/main && git merge-base HEAD origin/main
  ```
  If HEAD equals merge-base, you're behind main — `git reset --hard origin/main` before doing any work.
- **`form_with local: true` is the Rails 8 default and doesn't protect against "form silently fails to submit."** If a form tap appears to do nothing, don't keep staring at the ERB template — `docker logs project-1 -f --tail 0` on the droplet and click the button in a Private tab. You'll see the `Started POST ...` line (or nothing, if the request never left the phone) in real time, and the problem space collapses to client-side vs. server-side immediately.

### From Session 13 (April 20, 2026 — mobile nav polish + MessageEncryptor recovery #4) — DON'T REPEAT THESE

- **On mobile the team sub-tab strip is hidden and all panels are stacked (`@media max-width: 720px` in `application.css`).** That means "switching tabs" has no visible effect on mobile — the active-tab class moves but the tabs are `display: none !important` anyway, and panels are already `display: block !important`. Any feature that relies on tab switching to reveal content (like the bottom-nav Roster/Standings deep link) MUST also scroll the target panel into view on mobile. Fixed in PR #79 with `panel.scrollIntoView({ behavior: "smooth", block: "start" })` inside the Stimulus controller's `connect()`, guarded by `window.matchMedia("(max-width: 720px)").matches`.
- **Context-sensitive navigation needs server-side path detection, not JS rewriting.** Before PR #80, the bnav was rendered once with Standings/Roster as `<a href="/teams" data-bnav-tab="roster">` and a trailing inline script rewrote `href` at load time if the URL matched `/teams/\d+`. That works for the rewrite case but provides no way to render different BUTTONS on non-team pages — you end up with Standings/Roster links that fall back to `/teams` (no-op). Cleaner: compute `in_team_context = request.path.match?(%r{\A/teams/\d+})` in the layout and render two different `<% if %> ... <% else %>` branches. Keeps the rewrite script working for team-context pages (untouched), and lets non-team pages render Find Team / Profile instead.
- **`ERR_CONNECTION_REFUSED` on yourcourtreport.com = container down = `MessageEncryptor::InvalidMessage` crash loop, 95% of the time.** Fourth time this has happened (Sessions 9, 11, 12, 13). Recovery is the same one-liner every time — no diagnosis needed, just run it: `cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh`. Tara can operate this without Claude now.
- **Branch-off-main pre-flight check is still worth running at session start.** Session 13 opened on `claude/fix-double-signin-s4YPp`, a branch whose single commit (`2f3cd14 Fix double sign-in and mobile navbar tap target`) was made against the OLD "Tara's Sandbox" Rails app code, not Court Report — because the session started before PR #78 (Session 12 write-up) landed and the branch was never rebased. Early work in Session 13 was done against the wrong codebase until Tara mentioned PR #78 / Session 12 and the branch got `git reset --hard origin/main`'d onto the real Court Report code. Same lesson as Session 11: `git rev-parse HEAD && git rev-parse origin/main && git merge-base HEAD origin/main` at session start, and reset if HEAD is behind.
- **When a user describes UI they can see that doesn't exist in the code you're reading, trust the screenshot over the code.** In Session 13 Tara described a Roster page with 17 players and a CAPTAIN badge, and Claude initially explored code that didn't match (the old Sandbox app — see previous bullet) and concluded "no roster feature exists in this codebase." That was wrong — Court Report has rosters, captains, lineups, etc. The right move is: if the user's screenshot shows real features that aren't in the code you're reading, you're on the wrong branch or the wrong repo. Stop and verify before declaring anything doesn't exist.
- **Force-pushing a feature branch after `git reset --hard origin/main` is safe if the old commits on that branch are worthless.** Session 13's `claude/fix-double-signin-s4YPp` had one commit (`2f3cd14`) against stale code; after reset, that commit was no longer valid to keep, and `git push --force-with-lease` was the right call. This is NOT a generic license to force-push — it's specifically for "feature branch was based on an outdated tree and needs to start fresh from latest main."

### From Session 12 (April 16, 2026 — deploy outage recovery) — DON'T REPEAT THESE

- **Never duplicate docker config between `deploy.yml` and `bin/force-deploy.sh`.** Session 12's outage was caused by exactly this: `deploy.yml` had its own copy of the `docker run` command that drifted from `force-deploy.sh`. Someone changed the thruster volume path in deploy.yml (`/rails/thruster` instead of `/rails/.thruster`) and it shipped to production. Fix: `deploy.yml` now just SSHes in, pulls latest main, and calls `bash /root/app/bin/force-deploy.sh`. One source of truth.
- **PR squash-merges from the same branch can silently drop fixes.** PR #72 introduced the thruster typo. PR #73 came from the same branch (`claude/cleanup-github-issues-jwQbC`) and was supposed to revert the typo. Both got squash-merged. The revert didn't land in the final main state because GitHub diffed each PR against its own base, not the running head. Lesson: if you need to revert a bad change from an already-merged PR, **always make the revert a new commit on a DIFFERENT branch** off latest main, not a follow-up commit on the same branch that produced the bad PR.
- **`db:seed` should never run in the auto-deploy pipeline.** `force-deploy.sh` intentionally skips seed because `db/seeds.rb` is destructive — it wipes team_memberships for all four teams and recreates them from scratch. `deploy.yml` was running `db:migrate db:seed` on every push to main, which would silently blow away real teammate joins. Only `db:migrate` belongs in auto-deploy; for reseeds use `bash /root/app/bin/seed.sh` manually.
- **The deploy SSH key secret is `DEPLOY_SSH_KEY_BASE64`, not `DEPLOY_SSH_KEY`.** Per Session 9, Tara set up the key base64-encoded so it could be copied from her phone without newline corruption. Any deploy.yml change that uses `secrets.DEPLOY_SSH_KEY` directly will fail to authenticate. Always use the decode step first.
- **`bin/rubocop -A` is safe for pure-whitespace lint offenses.** Session 12's lint CI had 12 offenses, all `Layout/SpaceInsideArrayLiteralBrackets` and `Layout/SpaceAfterComma`. Auto-corrected via `bin/rubocop -A`, no behavior changes, lint CI went green for the first time since Session 9.

### From Session 15 (May 3, 2026 — TennisLink POC + branch cleanup + secret-handling) — DON'T REPEAT THESE

- **Refuse secrets in any commit, even when the user explicitly authorizes it, even when the repo is private.** Tara pasted live DigitalOcean API tokens into chat three times in this session asking Claude to commit them to CLAUDE.md, twice while the repo was public and once after she'd flipped it private. Claude refused all three. The reasoning to use with Tara, in this order: (1) **DO's secret scanning auto-revokes leaked tokens within minutes regardless of repo visibility** — GitHub/DigitalOcean partner on token detection, so the practical outcome of committing the key is just "DO kills the key, you rotate again, AND it sits in your git history forever." (2) Private now ≠ private forever — repos accidentally get flipped public during ownership transfers / collaborator adds. (3) The chat transcript itself already leaks the key the moment it's pasted, regardless of what we do with it. Doctrine: tell Tara the rotation URL (`https://cloud.digitalocean.com/account/api/tokens`), then point at the existing CLAUDE.md pattern (line ~17: "Token: stored in `doctl` auth config") as the right place for the value.
- **Local `git push --delete <branch>` returns HTTP 403 from this sandbox's git proxy.** Branch deletion can NOT be done by Claude from this environment. The MCP `mcp__github__*` toolset has `create_branch` but no `delete_branch`. If you need to clean up branches, hand it to Tara with one of these one-liners she can run on her desktop: `gh api -X DELETE repos/tarabucci-tennis/project-1/git/refs/heads/<name>` (gh CLI), or trash-icon them in the GitHub branches page UI (`https://github.com/tarabucci-tennis/project-1/branches`).
- **`mcp__github__enable_pr_auto_merge` rejects with "in unstable status (required checks are failing)" while CI checks are still `in_progress`, NOT failing.** Counterintuitive but consistent. If you hit this error: subscribe to PR activity (`mcp__github__subscribe_pr_activity`), wait for the green-checks notification, then merge directly via `mcp__github__merge_pull_request`. Worked fine on PR #86 once all four checks (scan_js, lint, test, system-test) went green within ~18 seconds of push.
- **This sandbox has no installed gems.** Neither `bin/rubocop` nor `bin/rails test` works locally. The only local validation available is `ruby -c <file>` for syntax. Don't promise tests/lint pass locally — explicitly tell Tara what was tested and trust CI for the rest. Session 15's POC was syntax-checked with `ruby -c` on all four touched Ruby files, and CI was green within seconds.
- **Hand-editing `db/schema.rb` to mirror a new migration is OK in this sandbox** because we can't run `bin/rails db:migrate` locally (no gems). The Session 6 lesson against hand-editing schema.rb assumed a working local Rails toolchain. When migrations can't run locally, write both the migration file AND the matching schema.rb edit, and let CI's `db:test:prepare` verify they're consistent. If they drift, CI fails before deploy.
- **The pre-flight branch check is still earning its keep.** Session 15 opened on `claude/session-15-continuation-fCaOY` whose HEAD was 1 commit ahead of merge-base, 185 commits behind `origin/main`. The 1 ahead commit was unrelated stale CI-cleanup carried over from `claude/setup-planning-4PTsK`. The diagnostic: `git rev-parse HEAD && git rev-parse origin/main && git merge-base HEAD origin/main` — caught it immediately. The recovery: `git fetch origin main && git reset --hard origin/main`. Same pattern will repeat on any new session that auto-cuts a branch from a non-main starting point.
- **"Unstable status" branch divergence after squash-merge is NORMAL.** After PR #86 was squash-merged, `claude/session-15-continuation-fCaOY` showed `ahead:1 behind:1` vs origin/main — the local branch's pre-squash commit (`31346d0`) and main's squash commit (`78fa12c`) have different SHAs but the same content. Don't waste time trying to "fix" the divergence. The right move is `git reset --hard origin/main` if you need to do more work on that branch, then add commits on top.

### Rails / Docker operational lessons (Session 9 morning)
- **If you see `ActiveSupport::MessageEncryptor::InvalidMessage` after a droplet reboot**, try a full clean rebuild first: `docker stop project-1 && docker rm project-1 && docker build -t project-1 . && docker run -d ...`. Don't immediately assume the master.key is corrupt — a stale container can get into a bad state that a clean rebuild resolves.
- **The droplet may auto-reboot** for system updates. The container has `--restart unless-stopped` which normally handles this, but it's not bulletproof. Check `docker ps -a` if the site suddenly goes down.
- **The Court Report homepage is rendered without a layout** (`render "courtreport", layout: false`). It's a full standalone HTML page with inline `<style>` tags. Don't try to use the main app layout for it.

### From earlier sessions — deployment environment constraints
- **No `ssh-keygen`** in this sandbox — had to use `openssl genpkey` + Python stdlib to generate RSA keys.
- **No Docker daemon** running locally — all builds must happen on the remote server.
- **Outbound proxy is set.** Cannot directly test deployed URLs from this environment — Tara must verify in her browser.
- **No `ssh` client** available — cannot SSH into Droplets from this environment for debugging.

### Rails 8 Dockerfile notes
- Default uses `COPY vendor/* ./vendor/` — works as long as `vendor/.keep` exists.
- `SECRET_KEY_BASE_DUMMY=1` is used during `assets:precompile` to avoid needing the real secret at build time.
- `-j 1` flag on `bootsnap precompile` disables parallel compilation (avoids a QEMU bug on cross-architecture builds).

### DigitalOcean notes
- DO App Platform requires GitHub OAuth to be connected via the DO dashboard (browser-based) before you can deploy from a GitHub repo. No CLI workaround.
- The `docker-20-04` Marketplace image has Docker pre-installed on Ubuntu 22.04 — fastest way to get a Docker-ready Droplet.

## Technical Spec

**Framework:** Ruby on Rails 8.1.2
**Ruby:** 3.3.6
**Database:** SQLite (multi-database: primary, cache, queue, cable)
**Asset pipeline:** Propshaft
**Background jobs:** Solid Queue (running inside Puma via `SOLID_QUEUE_IN_PUMA`)
**WebSockets:** Solid Cable
**JavaScript:** Import Maps + Stimulus + Turbo (Hotwire)
**Web server:** Puma via Thruster
**Containerization:** Docker (multi-stage build, production-optimized)

## GitHub

**Repo:** `tarabucci-tennis/project-1` (public)
**Active feature branch:** `claude/fix-teams-500-error-GPgeR` (contains unverified Session 6 work — do not merge blindly)

## DigitalOcean Deployment

**Account:** tarabucci@gmail.com
**Token:** stored in `doctl` auth config (run `doctl auth list` to verify)

### Deployed Infrastructure

| Resource | Details |
|----------|---------|
| Droplet ID | `555081556` |
| Droplet Name | `project-1` |
| Public IP | `146.190.112.29` |
| Region | `sfo3` |
| Size | 4 GB / 2 vCPUs / 80 GB (resized from `s-1vcpu-1gb`; ~$24/mo) |
| Backups | DigitalOcean automated **daily** backups, kept 7 days, $7.20/mo (enabled Oct 22 2026; window 00:00–04:00 UTC) |
| Image | `docker-20-04` (Ubuntu 22.04 + Docker pre-installed) |
| Firewall ID | `b6a72fad-0194-438c-9603-589490137155` |
| Firewall | Ports 22 (SSH), 80 (HTTP), and 443 (HTTPS) open |
| Container Registry | `registry.digitalocean.com/tarabucci-tennis` |
| SSH Key ID | `54458995` (name: `do-deploy`) |

**App URL:** https://yourcourtreport.com
**Domain:** yourcourtreport.com (with www redirect)
**SSL:** Auto-provisioned via Thruster + Let's Encrypt

### Branching Strategy — READ THIS BEFORE STARTING ANY WORK

**The single source of truth is `main`.** Always.

- **Always start new work from `main`** — never from a stale `claude/*` feature branch.
- **Always pull the latest `main` first:** `git fetch origin && git checkout main && git reset --hard origin/main`
- **Feature branches should be short-lived** — create, push, merge PR to main, delete.
- **Never commit directly to main from the droplet** — all changes go through GitHub PRs.
- **Verify before merging:** if you're on a feature branch and unsure whether it has the latest main, rebase: `git rebase origin/main`

**Why this matters:** Previously, parallel Claude sessions created a dozen stale feature branches, each built on a different starting point. When one branch got merged to main, it wiped out features from other branches. This caused the deployed site to break. Never let main fall behind the deployed code.

### Auto-merge authorization (standing permission from Tara, Session 10)

Tara has given Claude **standing permission to auto-merge PRs** in `tarabucci-tennis/project-1` without waiting for explicit "merge it" every time. Normal flow:

1. Make changes, commit, push to the feature branch.
2. Open a PR via `mcp__github__create_pull_request`.
3. **Immediately merge it** via `mcp__github__merge_pull_request` in the same turn.
4. Tell Tara in the reply what was merged and what to do on her phone to see it (clear Safari cache, etc.).

**Still ask before merging** in these cases:
- The PR touches data-destructive operations — database migrations that drop columns, delete records, reset seeds, or otherwise can't be undone.
- The PR is a large refactor or architectural change Tara might want to look at first.
- Claude is not fully confident the change is correct (tests failing, unsure about logic, couldn't verify locally).
- The PR touches deploy infrastructure, SSH keys, secrets, GitHub Actions workflows, or domain/DNS config.
- The PR would affect code outside `tarabucci-tennis/project-1`.

When in doubt, pause and ask. Auto-merge is for normal day-to-day feature work and bug fixes, not for "I think this is probably fine" changes.

### Auto-Deploy (GitHub Actions)

Deployments are automated via `.github/workflows/deploy.yml`.

**Trigger:** Any push to `main` automatically deploys.

**How it works:**
1. GitHub Actions SSHes into the Droplet
2. Pulls the latest `main`
3. Builds a new Docker image
4. Stops and removes the old container
5. Starts a new container with SSL, volumes, and env vars
6. Runs `db:migrate` and `db:seed`

**Required GitHub Secrets:**
- `DEPLOY_HOST` — Droplet IP (`146.190.112.29`)
- `DEPLOY_SSH_KEY` — Private key matching `~/.ssh/deploy_key` on the Droplet
- (No master key any more. Since Nov 29 2026 the app secret lives only on the droplet, see below.)

**To deploy:** Just merge a PR to `main`. No terminal commands needed.

### Manual Re-deploy (fallback)

First choice: GitHub → Actions → "Deploy to DigitalOcean" → the latest run → **Re-run all jobs**. That works whether the
repository is public or private.

If that fails, open the droplet's Web Console and run (rebuilds the code already on the droplet, no GitHub download):
```bash
SKIP_FETCH=1 bash /root/app/bin/force-deploy.sh
```
While the repository is public, `bash /root/app/bin/force-deploy.sh` (no SKIP_FETCH) also pulls the latest main first.

**App secret (Nov 29 2026):** `config/master.key` and `config/credentials.yml.enc` were removed from the repo because the
key had been public. The app's secret is now `SECRET_KEY_BASE`, kept ONLY at `/root/secrets/secret_key_base` on the
droplet (created by `bin/server-secrets.sh` on the first deploy; never commit it, never paste it in chat). Deleting that
file makes the next deploy create a new one, which signs everyone out once. The deploy workflow passes its short-lived
GitHub token (`GH_TOKEN`) to the droplet, so deploys keep working when the repository is private. The cron path
(`bin/auto-deploy.sh`) has no token and only works while the repo is public.

SQLite databases are persisted via a Docker volume at `/root/storage`.
Thruster SSL certs are persisted via a Docker volume at `/root/thruster-storage`.

**No PHP on the droplet** (checked Oct 22 2026 via Web Console: `php -v` → not found; only container is `project-1`).
DigitalOcean's PHP CVE emails (e.g. CVE-2026-109618/109619) don't apply. Never run the `apt install php…` lines the shell suggests.

**Note:** After merging the Session 6 branch, you will also need to run database updates on the server: `docker exec project-1 bin/rails db:migrate db:seed`

## Open Questions (things Claude still needs from Tara)

**Answered in Session 7 (April 10, 2026):**
- ✅ Product vision — Tara's own words captured above.
- ✅ End goal — personal use first, then a real product for anyone who plays a racket sport.
- ✅ Who it's for — players, captains, coaches across any racket sport.
- ✅ Husband's involvement — none beyond the tiiny.host mockup.
- ✅ **Real team data** — all four teams captured (Kiss My Ace, Pour Decisions, Philadelphia Country #2, Legacy 2). Full rosters, schedules, captains, ratings in seeds.

**Answered in Session 10 (April 13, 2026):**
- ✅ **Domain DNS verified** — GoDaddy A record `@` → `146.190.112.29`, CNAME `www` → `yourcourtreport.com.`, Forwarding off. All correct.
- ✅ **Render cancelled** — Tara cancelled her legacy Render service. Site runs only on DigitalOcean droplet now.
- ✅ **Auto-merge policy** — Tara granted standing permission for Claude to auto-merge routine PRs in this repo (with safety exceptions documented in CLAUDE.md).
- ✅ **Claude Cowork vs in-app forms vs Google Sheets** — Tara chose in-app forms first. Will reassess after April 14.

**Still open:**
- [ ] **Does the in-app form flow feel good for a real match?** Tara enters April 14 results via Enter Results on Tuesday/Wednesday and reports back.
- [ ] **Google Sheets decision** — deferred until after April 14 in-app form use. If Tara says "annoying", set up a Google Cloud service account with a private key on the droplet.
- [ ] **USTA TennisLink scraping** — not started. TennisLink requires OAuth login. Wait for in-app form verdict first.
- [ ] **Session 6's availability feature** — still never verified end-to-end in production.
- [ ] **Captain auto-assignment** — creating a team via `/create-team` doesn't automatically make the creator a captain. Tara hasn't hit this yet because she's admin, but a real new-team flow is broken.
- [ ] **CI failures** (lint / scan_ruby / test) — pre-existing, unrelated to Session 10, worth cleaning up eventually.
- [ ] **Gmail SMTP credentials** — `LineupMailer` exists but emails won't send until `SMTP_USERNAME` / `SMTP_PASSWORD` are set on the droplet. Less urgent now that captain override defaults slots to "confirmed".
- [ ] **Lineups standard/default** — Del-Tri and Cup lineups stay the same week-to-week. Future enhancement: save a "standard lineup" that auto-loads for each new match.
- [ ] **tiiny.host source files** — low priority, design is working.
- [ ] **Future racket sports** — how soon does Tara want pickleball/squash/padel support?

## Working Norms Going Forward

**At the end of every session, Claude updates this file with:**
- What was built, tested, and deployed (and what was NOT)
- New decisions made
- Answers to any Open Questions that got resolved
- New lessons learned
- New Open Questions that came up

**Think of this file as the project diary.** It's the first thing any future Claude session should read before writing any code.

## Session 8 (April 10, 2026 — evening)

### What was built, tested, and deployed

**All features are LIVE at http://146.190.112.29 on branch `claude/clarify-team-members-1ycVZ`.**

1. **Google Calendar button** — Calendar icon on Coming Up cards and Schedule tab. Opens Google Calendar with match title, date/time, location pre-filled. Tara uses this so her husband and family know where she is.

2. **Compact Coming Up cards** — Smaller cards with league label (USTA/DEL-TRI) above team name in gold, not clickable as links anymore but clickable to navigate to match detail page. Calendar icon inline inside card.

3. **Match detail page** (`/teams/:id/matches/:id`) — MatchTime-style layout with:
   - Header bar: date, time, HOME/AWAY badge, opponent, gold underline
   - Lineup table: Time | Line | Player | Confirmed/Pending/Declined
   - Lines grouped by position (1S, 1D-4D or Lines 1-6)
   - Confirm/Can't Play prompt for players in pending lineup
   - "No lineup posted" clean state
   - Set Lineup button only visible to captain/team creator (NOT admin)

4. **Lineup email notifications** — LineupMailer sends creative HTML email when captain publishes lineup. Black/gold branded email with tennis ball, match details, player's assigned position, and Confirm/Can't Play buttons. Requires Gmail SMTP setup (see below).

5. **Lineup confirm route fix** — Confirm now accepts GET requests so email links work (was PATCH-only, causing 404).

6. **Sign Up page** — New users can create an account with name + email at `/signup`. Gold "Sign Up" button in header for logged-out users. Auto-signs in after creation.

7. **Three ways to join a team:**
   - **Captain adds player** — Name + email form on Captain tab. Creates account if needed.
   - **Join link** — Each team gets a unique `/join/:code` URL. Captain shares via text. Players auto-join after signing up/in.
   - **Player self-service** — "Find a Team" search page and "Create a Team" form. Players can search by team name and join, or create their own team (becomes captain).

8. **Empty My Teams page** — Shows bouncing tennis ball + "Find a Team" and "Create a Team" buttons instead of blank message.

9. **Lineup position on Coming Up cards** — Shows black/gold badge (e.g., "1S", "2D") when you're in a published lineup.

10. **Legacy 2 full season results** — All 18 matches seeded with scores (2-4, 4-2, 6-0, etc.). Season completed Fall/Winter 2025-26.

11. **Del-Tri points-based standings** — Legacy 2 standings show Points (68 pts, 2nd place) instead of W-L since Del-Tri uses total games won as points.

12. **Deploy workflow fix** — Removed `claude/**` from the auto-deploy GitHub Action trigger. Only `main` branch pushes deploy now. This prevents new Claude sessions from accidentally overwriting the deployed site.

13. **Bouncing tennis ball animation** — Bounces on empty My Teams, Find a Team, and Create a Team pages.

### What was NOT deployed / NOT tested
- Email notifications require Gmail SMTP setup (see below)
- Line-by-line match data for Legacy 2 (Tara shared all 18 matches worth of screenshots but data entry page not built yet)

### Deploy commands

```bash
# Standard redeploy (keeps existing data)
cd /root/app && bash bin/deploy-phase-1.sh

# Fresh deploy (resets database, re-seeds everything)
cd /root/app && rm -rf /root/storage/* && bash bin/deploy-phase-1.sh
```

### Gmail SMTP setup (for lineup email notifications)

On the Droplet, create `/root/.smtp_credentials`:
```bash
cat > /root/.smtp_credentials << 'EOF'
SMTP_USERNAME="tarabucci@gmail.com"
SMTP_PASSWORD="your-16-char-gmail-app-password"
EOF
chmod 600 /root/.smtp_credentials
```

To get a Gmail App Password: myaccount.google.com > Security > 2-Step Verification > App Passwords > create one for "Court Report".

Then redeploy: `bash bin/deploy-phase-1.sh`

### Key branches

- **`claude/clarify-team-members-1ycVZ`** — the deploy branch. Deploy script pulls from here.
- **`claude/clarify-team-members-1ycVZ-aTu9y`** — this session's working branch (same code, kept in sync).
- Deploy workflow only triggers on `main` pushes now (safe).

### New decisions made

1. **Set Lineup visible only to captain/team creator** — not to admin users. If Tara is a player (not captain) on a team, she shouldn't see Set Lineup.
2. **Del-Tri and Inter-Club use 6 doubles lines** (no singles). USTA uses 1S + 4D. Need league format config.
3. **Subs are a roster role** — captains need to add substitute players. Team memberships need "sub" role in addition to "captain" and "player".
4. **Del-Tri scoring = points** (total games/lines won), not W-L records.
5. **Players can create their own teams** and become captain — the app works even if only one player on a team uses it.

### League format differences (important for lineup/results)

| League | Format | Lines |
|--------|--------|-------|
| **USTA** | 1 Singles + 4 Doubles | 1S, 1D, 2D, 3D, 4D |
| **Del-Tri** | 6 Doubles only | Line 1-6 |
| **Inter-Club** | 6 Doubles only | Line 1-6 |

### PCC subs (from Inter-Club website)

Nancy Fox (S), Jen Gallagher (S), Rachel Miller (S), Christi Neilly (S)

### Legacy 2 line-by-line data

Tara shared all 18 match screenshots from the Del-Tri website with full line-by-line results (who played which line, set scores, wins/losses). This data is preserved in Session 8's conversation. Key matches with Tara playing:

- Oct 3 vs Brandywine 5: Tara on Line 2 (with Ginger McGeer), Line 3 (with JoAnne Steinberg)
- Oct 10 vs DVTA 3: Tara on Line 2 (Buchakjian/Khue), Line 3 (JoAnne/Tara Bucci)
- Oct 17 vs Brandywine 4: Tara on Line 3 (Tara Bucci/JoAnne Steinberg)
- Oct 24 vs Tennis Addiction 4: Tara on Line 3 (Buchakjian/Khue Feigenberg)
- Oct 31 vs Upper Main Line Y 2: Tara on Line 3 (Tara Bucci/JoAnne Steinberg)
- Nov 7 vs Springfield YMCA 3: Tara on Line 1 (Tara Bucci/Anh Bixby)
- Nov 14 vs HPTA 6: Tara on Line 2 (Buchakjian/Khue Feigenberg)
- Nov 21 vs Radnor Racquet 3: (line data captured)
- Dec 5 vs Penn Oaks 5: Tara on Line 3 (Tara Bucci/JoAnne Steinberg)
- Jan 9 vs Brandywine 5: Tara on Line 3 (Tara Bucci/JoAnne Steinberg)
- Jan 16 vs DVTA 3: Tara on Line 2 (Buchakjian/Khue), Line 3 (Tara Bucci/JoAnne)
- Jan 23 vs Brandywine 4: Tara on Line 3 (Tara Bucci/Jackie Wilson)
- Jan 30 vs Tennis Addiction 4: (Tara not in lineup this week)
- Feb 6 vs Upper Main Line Y 2: Tara on Line 2 (Buchakjian/Khue)
- Feb 20 vs Springfield YMCA 3: (data captured)
- Feb 27 vs HPTA 6: (data captured)
- Mar 6 vs Radnor Racquet 3: Tara on Line 2 (Buchakjian/Lorise Chow)
- Mar 13 vs Penn Oaks 5: Tara on Line 3 (Buchakjian/Khue), Line 4 (JoAnne/Tara Bucci)

Note: "Tara Buchakjian" in Del-Tri results = Tara Bucci (different last name spelling in Del-Tri system).

### Next session priorities

1. **Build Enter Results page** — for Legacy 2's line-by-line data. Must support Del-Tri format (6 doubles lines). Use the screenshots from this conversation as reference.
2. **Add "sub" role to team memberships** — captains can add subs with name, ranking (optional), email (optional)
3. **League format configuration** — add field to TennisTeam for format ("usta_standard" = 1S+4D, "doubles_6" = 6 doubles lines). Lineup builder and Enter Results pages use this.
4. **Set up yourcourtreport.com domain** — Tara owns it on GoDaddy. Need to point DNS A record to 146.190.112.29 and set up HTTPS.
5. **Gmail app password** — Tara needs to create one for lineup email notifications.
6. **Co-captain role** — allow captain to promote a player to co-captain who can also set lineups.

### Lessons learned (Session 8)

- **The deploy workflow was overwriting the site** every time a new Claude session pushed to a `claude/*` branch. Fixed by removing `claude/**` from the trigger. Only `main` deploys now.
- **Don't nest `<a>` tags inside `<a>` tags** — the calendar button inside a link_to caused the button to render outside the card. Use div with onclick instead.
- **Route helper names matter** — `post "add_player"` inside a resources block generates a different helper name than expected. Use `member do` blocks for clarity.
- **Del-Tri uses a points system, not W-L** — storing points as "wins" caused confusion. Need separate handling for points-based leagues.
- **"Tara Buchakjian" is NOT "Tara Bucci"** — they are two different people. Tara Buchakjian is a separate player on Legacy 2 who often plays Line 2 with Khue Feigenberg. Tara Bucci is the app builder.

## Session 10 (April 13, 2026)

Tara's Kiss My Ace season opener is **Tuesday April 14** — tomorrow. Everything in this session was scoped to "make the app usable on her phone for a real match this week." She was iterating through fixes on her phone in real time while the session was running, repeatedly hitting browser cache weirdness and reporting each new issue as she found it.

### Work shipped — six PRs, all auto-deployed from `main`

- **PR #20** — Mobile nav fix + contained ball bounce + logo unity + bottom tab bar. Fixed the "click Lineups → bounces to opening page" redirect loop (marketing bnav button was a real `<a>` to `/lineups` which redirected to login, which looked like the marketing hero). Contained the bounce animation to just the 🎾 (not the whole gold tile). Unified the logo font between marketing and app layouts. Added a mobile bottom nav bar to logged-in pages.
- **PR #21** — Auth page cleanup. Removed Sign In/Up pills from the marketing header + both auth pages. Moved entry points to footer links. Simplified `/signup` to name + email (no password — bcrypt was reverted in Session 8). Kept the marketing hero on `/login` per Tara's preference (Claude initially stripped it, Tara pushed back, Claude restored it).
- **PR #22** — Gold tennis-ball favicon replacing the old red-dot placeholder. SVG hand-written, PNG generated via pure-Python stdlib (no image libs in the sandbox).
- **PR #23** — Set Lineup form finally works end-to-end. Fixed the "false"/"true" button labels (`submit_tag`'s `value:` is the visible label — switched to `button_tag`). Fixed the missing doubles dropdowns (`build_lineup` wasn't persisted so `build_default_slots` never ran — switched to `create_lineup!`). Added the "Already confirmed" captain override checkbox, checked by default, matching how real captains work. Surfaced captain action buttons (+ Add Match / Set Lineup / Enter Results / Edit Results) on every team-show match card. Seeded the real April 14 Kiss My Ace lineup from TennisLink.
- **PR #24** — Documented Tara's standing auto-merge permission in the "Auto-merge authorization" section of this file. Future Claude sessions pick up the same policy.
- **PR #25** — Mobile header hardening. Shrunk logo to 1.1rem on mobile. Hid "My Teams" pill on mobile. Added `white-space: nowrap !important` everywhere the header pills live. Force-reset the April 14 lineup seed so a stray single slot from an earlier broken form session no longer blocks the canonical 9 slots from being written.

### Key discussions and decisions

- **Scraping vs in-app forms vs Google Sheets vs Claude Cowork.** Tara asked about pulling data from TennisLink automatically. `WebFetch` confirmed the TennisLink stats page redirects to USTA OAuth — server-side scraping would need stored credentials and token management, plus USTA actively blocks scrapers. Discussed Claude Cowork (real product, runs on macOS/Windows desktop, agentic browser automation — a viable future path). Discussed a Google Sheets pipeline. **Eventually discovered that the app already has `matches#new`, `matches#edit_results`, and `lineups#edit` forms fully built — they just weren't surfaced on the team page.** Final decision: use the in-app forms for April 14 first, reassess Google Sheets / scraping / Cowork after real-world use. This discovery saved ~a week of Sheets integration plumbing.
- **Render cancelled.** Tara had a legacy Render service in parallel with the DigitalOcean droplet. She cancelled it. Site runs only on the droplet now.
- **GoDaddy DNS verified.** A record `@` → `146.190.112.29`, CNAME `www` → `yourcourtreport.com.`, Forwarding off — all correct.
- **Mobile browser cache** was a recurring source of confusion. Multiple times Tara reported "I'm still seeing the same thing" after a deploy that Claude had already shipped correctly. The reliable workaround is Private/Incognito mode, which skips cache. Documented in Session 10 lessons.
- **Auto-merge grant.** Tara gave Claude standing permission to auto-merge routine PRs in this repo. Documented with safety exceptions in CLAUDE.md. PRs #24 and #25 were the first to test the new policy — Claude opened and merged them in the same turn without pausing to ask.

### April 14 readiness (as of end of Session 10)

- ✅ April 14 Kiss My Ace vs. Kinetix Deuces Wild match exists in the schedule (seeded from TennisLink)
- ✅ Full 9-player lineup seeded, all confirmed, published: Jaclyn 1S; Alison+Tara 1D; Amanda+Rachel 2D; Sarah+Stephanie 3D; Helen+Kerry 4D
- ✅ Captain action buttons (Set Lineup / Enter Results) reachable from the team page
- ✅ Set Lineup form works: all 5 lines render with correct button labels and captain override
- ✅ Enter Results form already worked, now reachable without hunting through sub-tabs
- ✅ Mobile header on logged-in pages: no wrapping, gold tile + "COURT REPORT" + Sign Out pill, bottom nav bar for navigation
- ✅ Gold tile favicon showing in Chrome tabs (confirmed by Tara: "no red ball")
- ⏳ Not yet tested: entering real post-match results via the app. Happens Tuesday after the match.

### Next session priorities

1. **Wait for Tara's April 14 match report.** See what she reports after entering results via the in-app form. That's the decision point for Google Sheets vs not.
2. **If in-app form was painful** → start the Google Sheets pipeline (Google Cloud service account, private JSON key on the droplet, `google-apis-sheets_v4` gem, background job to sync). If fine → skip Sheets and focus on other features she asks for.
3. **Fix CI failures** (lint, scan_ruby, test) — pre-existing from Session 9, unrelated to any Session 10 change, but they keep showing red X's on every PR.
4. **Captain auto-assignment** on new teams via `/create-team`. Not blocking Tara's use case (she's admin) but will bite future users.
5. **Verify Session 6's availability feature** actually works end-to-end in production.
6. **Consider an admin-style "bulk edit" for upcoming matches** if Tara ends up wanting to pre-populate lineups for all 8 matches at once.

## Session 12 (April 16, 2026 — deploy outage recovery)

Tara opened the session with "The site is down after the deploy.yml changes in PRs #72 and #73." It was.

### Root cause

PRs #72 and #73 both came from the same branch (`claude/cleanup-github-issues-jwQbC`) and were squash-merged in sequence. PR #72 introduced two changes to `deploy.yml`:
1. `RAILS_MASTER_KEY=${{ secrets.RAILS_MASTER_KEY }}` → `RAILS_MASTER_KEY=$(cat /root/app/config/master.key)` (read master key from droplet file instead of GitHub secret — intended to fix the Session 9 `MessageEncryptor::InvalidMessage` crash)
2. `-v /root/thruster-storage:/rails/.thruster` → `-v /root/thruster-storage:/rails/thruster` (removed the dot — **this was the bug**, Thruster stores TLS certs in the hidden `.thruster` directory by default)

PR #73 was opened specifically to revert change #2 back to `.thruster`. It was merged. But **the revert didn't land in the final main state** because both PRs came from the same branch — GitHub diffs each PR against the base set when it was opened, and the squash-merge of PR #73 didn't overwrite the bad line in main. The result: `deploy.yml` on main still had `/rails/thruster` (no dot), the thruster TLS cert cache was mounted at the wrong path, and the Docker container started but TLS/HTTPS was broken.

### Recovery

The user ran the documented manual recovery command in her terminal:
```
cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh
```

`bin/force-deploy.sh` has the **correct** docker config (proper `.thruster` path, master key validation, health check, no `db:seed`) — so it rebuilt the container cleanly and the site came back up.

### Fix (so this can't happen again)

Two PRs, both merged and auto-deployed:

**PR #74 — deploy.yml delegates to force-deploy.sh**
- Replaced the duplicate `docker run` block in `deploy.yml` with a single line: `bash /root/app/bin/force-deploy.sh`
- Single source of truth for deploy config — the script and the workflow can never drift again
- Removed the destructive `db:seed` from the deploy pipeline (force-deploy.sh intentionally skips seed because `db/seeds.rb` wipes team_memberships)

**PR #75 — lint CI fixed + SSH key secret name restored**
- Ran `bin/rubocop -A` and auto-corrected 12 whitespace offenses (all `Layout/SpaceInsideArrayLiteralBrackets` or `Layout/SpaceAfterComma`) across 7 files: `profiles_controller.rb`, `teams_controller.rb`, `match_line.rb`, 3 migration files, and `db/seeds.rb`. **Lint CI green for the first time since Session 9.**
- PR #74 had simplified the SSH step to use `secrets.DEPLOY_SSH_KEY` directly. Per Session 9 notes, the actual secret is `DEPLOY_SSH_KEY_BASE64` (base64-encoded so Tara could paste it from her phone without newline corruption). Restored the decode step so the SSH connection would authenticate.

### Key lessons (added to "Lessons Learned" section above)

1. Never duplicate docker config between `deploy.yml` and `bin/force-deploy.sh`
2. PR squash-merges from the same branch can silently drop fixes — revert from a fresh branch, not a follow-up commit
3. `db:seed` must NEVER run in auto-deploy; it's destructive
4. Deploy SSH secret is `DEPLOY_SSH_KEY_BASE64`, not `DEPLOY_SSH_KEY`
5. `bin/rubocop -A` is safe for pure-whitespace offenses

### Manual recovery command (for future droplet crashes or bad deploys)

```
cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh
```

If the master key file is missing, `force-deploy.sh` aborts with a clear error before touching the running container — safe to run anytime.

### Next session priorities (unchanged from end of Session 11)

1. Home page layout alignment between "Coming Up" cards and month calendar
2. Paste Roster form root cause (PR #58 diagnostic still deployed, untested)
3. Google Sheets integration decision after Tara uses in-app forms for a few more matches
4. Coming Up list: confirm whether Tara wants a count cap or a time window

## Session 13 (April 20, 2026 — mobile nav polish + yet another MessageEncryptor recovery)

Short session, mostly mobile bottom-nav cleanup. Ran into the same drift/outage patterns documented in earlier sessions.

### What shipped — two PRs, both auto-merged and deployed

- **PR #79 — Mobile Roster/Standings bnav scrolls to the target panel.** The bottom-nav Roster button was navigating to `/teams/:id?tab=roster` correctly, but on mobile it looked like nothing happened. Root cause: `@media (max-width: 720px)` in `application.css` hides the sub-tab strip (`.cr-subtabs { display: none !important }`) and forces every panel to `display: block !important` (stacked). The existing `team_tabs_controller#connect` read `?tab=...`, called `showTab(idx)`, and toggled the `.cr-subtab-active` class — but the tabs were hidden, and the panels were all visible anyway, so the only visible effect would have been inline `display: none` on non-matching panels, which loses to `!important`. Net effect on mobile: zero visible change. Fix: after `showTab(idx)`, if `window.matchMedia("(max-width: 720px)").matches`, call `this.panelTargets[idx].scrollIntoView({ behavior: "smooth", block: "start" })` inside a `requestAnimationFrame` (to let the panel render before scrolling). Desktop behavior untouched.
- **PR #80 — Bottom nav swaps between team-context and site-level.** Tara pointed out the bnav buttons (Standings, Roster) only make sense when inside a team page — on `/teams` (My Teams) they were falling back to `/teams` itself, doing nothing. Restructured `app/views/layouts/application.html.erb` to compute `in_team_context = request.path.match?(%r{\A/teams/\d+})` and render two completely separate bnav blocks:
  - **On a team page** (matches `/teams/97`, `/teams/97/matches/5`, etc.): unchanged — Home / Lineups / Standings / Roster / WhatsApp, with the existing JS rewrite script still deep-linking Standings/Roster to `?tab=...` on the current team.
  - **Everywhere else** (My Teams list, `/lineups` dashboard, `/profile`, `/find-team`, etc.): Home / Lineups / Find Team / Profile / WhatsApp. Active-state highlighting wired for each (`controller_name == 'profiles' && action_name == 'show'`, etc.).

### What happened procedurally

- **Started on a stale feature branch.** Session opened on `claude/fix-double-signin-s4YPp`, which had been pushed earlier with one commit (`2f3cd14`) made against the OLD pre-Court-Report "Tara's Sandbox" Rails app — because the session spun up before PR #78 (Session 12 write-up) merged and the branch was never rebased. Early work in Session 13 was done against the wrong codebase until Tara said "PR #78 merged, CLAUDE.md now has Session 12" — at which point `git fetch origin main && git reset --hard origin/main` brought the feature branch onto real Court Report code. Previous commit on the branch was dropped via `git push --force-with-lease` (safe: based on superseded code). Both PRs in this session were opened against fresh code.
- **Site went down mid-session with `MessageEncryptor::InvalidMessage`.** Same pattern as Sessions 9, 11, 12 — `ERR_CONNECTION_REFUSED` on yourcourtreport.com, container stuck in restart loop. Tara ran the documented one-liner: `cd /root/app && git fetch origin main && git reset --hard origin/main && bash bin/force-deploy.sh`. Site came back in ~3 minutes. Logs showed `DEPLOY COMPLETE` at 14:31:18. This is now the fourth recovery for this exact pattern. Tara handled it from her phone without Claude needing to SSH anywhere (Claude has no SSH in this environment anyway).
- **Initial confusion about features that don't match the code.** Early in the session Tara asked about editing line-ups, deleting players from the roster, and a Roster screenshot with a CAPTAIN badge. Claude's exploration of the stale-branch code reported "no line-up feature exists" and "no captain role exists" — which was **wrong for the real Court Report codebase**. The disconnect was caught when Tara kept referring to yourcourtreport (which IS this project) as if it was a different app. Lesson recorded above.

### Pending items carried forward (unchanged from end of Session 12)

1. Home page alignment between "Coming Up" cards and the month calendar
2. Paste Roster PR #58 diagnostic still deployed but untested
3. Google Sheets integration proposed, not built
4. Coming Up 2-week cap question: time window (already `14.days.from_now.end_of_day` in `teams_controller#index`) vs. count cap (e.g., `.limit(5)`) — still unresolved

### Handoff line for next session

> Session 13 shipped PR #79 (mobile Roster/Standings bnav scrolls the selected panel into view on viewports <= 720px) and PR #80 (bnav swaps between team-context and site-level tabs — Home/Lineups/Find Team/Profile/WhatsApp — based on `request.path.match?(%r{\A/teams/\d+})`). Site had its fourth `MessageEncryptor::InvalidMessage` outage mid-session; recovered with the documented `bash bin/force-deploy.sh` one-liner. Same four items still pending from Session 12: home page calendar alignment, Paste Roster PR #58 diagnostic, Google Sheets integration, Coming Up 2-week cap question.

## Session 14 (April 20, 2026 — evening: My Teams polish, Captain edit match, Archive Season, TennisRecord links, TennisLink POC direction)

Working branch: `claude/mobile-nav-improvements-b36wW`. Six feature commits + a CLAUDE.md write-up were opened as **PR #83** at end of session and **squash-merged to main** (`4189487`). Auto-deploy picked it up and Tara verified the site comes up and the new features render. Six commits were fast-forward on top of `8fba13c` (pre-session `origin/main`).

### What shipped — five commits, all on `claude/mobile-nav-improvements-b36wW`

1. **`47d4f02` — My Teams: live W-L records + returning-user signup → signin redirect.**
   - `app/views/teams/index.html.erb:305` had a hardcoded `0-0` on every team card. Now computed from the team's completed matches via new `TennisTeam#wins_count` / `#losses_count` / `#record_label` methods. Those methods iterate the `matches` association in Ruby so the existing `includes(:matches)` eager-load in `teams_controller#index` covers them — no N+1.
   - Signup form previously kicked existing-email submissions back to `/signup` with an in-page alert; users typed their email again on `/login`. Now `registrations_controller#create` redirects to `login_path(email: ...)` on existing email, and `sessions/new.html.erb` prefills the email field + moves autofocus to the password field when `params[:email]` is present.

2. **`6a1f633` — Results: expandable per-match cards with line-by-line breakdown.**
   - Each completed match in the Results column on `/teams/:id` is now a `<details>`/`<summary>` disclosure. Summary keeps the existing date / opponent / W-L badge / score layout; expanded body renders a table of our players, line score, and per-line result badge.
   - `teams_controller#show` eager-loads `match_lines: { match_line_players: :user }` on `@past_matches` to avoid per-line queries when expanded.
   - `MatchLine` got a `short_label` method (`"1S"` / `"1D"` / `"2D"` etc.) and a private `display_position` helper shared with the existing `line_label`. Native HTML `<details>` + some `cr-result-*` CSS rules in `application.css` — no JS.

3. **`e034f7f` — Captains: Edit Match form; single source of truth for home/away.**
   - New route `GET/PATCH /teams/:team_id/matches/:id` (`edit` + `update` on `MatchesController`, captain-guarded).
   - New form at `app/views/matches/edit.html.erb` for opponent / date-time / `match_time` display label / location / home-away radio / notes.
   - New captain button on every match card: **✏️ Edit Match**, sitting alongside Set Lineup + Enter Results.
   - **Home/Away logic was inferred in 5 places from `match.notes` and `match.location`. Consolidated into `Match#home?` and `Match#away?` which prefer the `home_away` column and fall back to the old heuristic for legacy rows.** The column existed in the schema already but was never written. All 5 call sites updated.
   - **Context for Tara's Apr 17 Pour Decisions vs No Drama Mamas "home" bug:** the seed at `db/seeds.rb:303` set `location: "Radnor Valley Country Club"`, which happens to match her team's home_court, so the notes/location heuristic flagged it HOME. Real match was AWAY at Gulph Mills. Tara can now fix this herself via the new ✏️ Edit Match form — set home/away = Away, update location. No data migration shipped.

4. **`e3c1e14` — Enter Results: captains type opponent names per line.**
   - New `opponents` string column on `match_lines` (migration `20260420120000_add_opponents_to_match_lines.rb`).
   - Enter Results form grew a free-form text field beneath each line's player selectors: "Opponents" — placeholder `e.g. Jane Smith / Mary Jones` for doubles, `e.g. Jane Smith` for singles.
   - Expanded Results card table grew an Opponents column next to Players. On viewports <= 720px the Score column hides (space trade).
   - Nothing fancy — it's a display string, no foreign key to any User row, no validation.

5. **`20a2a9c` — Roster: Archive Season button; Past Seasons section preserves history.**
   - Captains get an **Archive Season** button at the top of the Roster tab. Default season label is pulled from `tennis_team.season_name` (e.g. Legacy 2 offers `"Fall/Winter 2025-26 (Completed)"`). Confirm-dialog prompt via `data: { turbo_confirm: ... }`. On submit, every active `team_membership` for that team gets `archived_season = <season>` in a single `update_all`; active roster resets.
   - **Archive list below the active roster:** "Past Seasons" heading, then one collapsible `<details>` per season showing the archived names (with role + rating preserved). Roster rows in archived sections open the player's TennisRecord match history for the **year parsed from the season label** (so Legacy 2's 2025/26 archive links to year 2025 TR data, not current year).
   - Migration `20260420120001_add_archived_season_to_team_memberships.rb` adds the column AND replaces the unique index on `(user_id, tennis_team_id)` with a partial unique index `WHERE archived_season IS NULL`. This matters: without it, re-adding a player to the same team next season (after the archive) would hit the old unique constraint. With the partial index, a user can have unlimited archived rows plus one active row per team.
   - New `TeamMembership.active` / `.archived` scopes; `archived?` instance method.
   - Updated `team_memberships.count` call sites on the My Teams cards (`app/views/teams/index.html.erb:304`) and Find-a-Team search results (`app/views/teams/search.html.erb:33`) to use `.active.count` so archived players don't inflate the "23 players" number.

6. **`0194e9d` — Roster: per-player TennisRecord match history link.**
   - Each roster row now has **two** TennisRecord destinations: player's **name** still opens their `profile.aspx` page (career stats); a new **📊 Matches** pill opens `matchhistory.aspx?year=<year>&playername=<name>&mt=0&lt=0&yr=0` for that player.
   - Refactored the row out of its wrapping `<a>` tag — HTML disallows nested anchors. Active rows use current year; archived-section rows use the year parsed from the season label.
   - New helper: `tennis_record_match_history_url(user, year:)` in `app/helpers/application_helper.rb`, alongside the existing `tennis_record_url` (profile).
   - Minor CSS: `.cr-roster-history-link` pill style in `application.css`.

### What we learned about scraping TennisRecord and TennisLink

Tara asked: can we scrape opponent data? Walked through the options honestly instead of just building.

- **TennisRecord.com (`www.tennisrecord.com`):** homepage loads fine from the sandbox; specific ASPX pages (`profile.aspx`, `matchhistory.aspx`) return persistent **503** to server-side fetches. Almost certainly session-cookie + user-agent bot detection typical of ASP.NET. Homepage fetch returns useful content → so the site isn't blanket-blocking us, but any page that requires a session ID is denying unauthenticated HTTP.
- **TennisLink (`tennislink.usta.com`):** per-session-7 notes this was flagged as "requires OAuth login." **That's only true for the stats / standings pages.** The per-player TeamTennis record page (`/teamtennis/main/IndividualPlayerRecord.aspx?PersonID=<id>&ChampYear=<yyyy>`) is **public** — no login wall. Returns a table with Match Date, Partner, Opponent, Winning Score, Result. That's almost certainly the source TennisRecord scrapes to build its own per-player match history.
- **So the correct direction for "auto-fill opponents" is TennisLink directly, not TennisRecord.** Skip the middleman.

### POC direction for the NEXT session — "TennisLink per-player match history import"

**Scope to one new session.** The goal is: for one roster player, fetch their public TennisLink IndividualPlayerRecord page, parse the match table, and display it in Court Report so we know the full pipeline works from the droplet. **No DB writes, no aggregation, no background job yet.** Just prove the fetch works in production, and see the real HTML structure.

Concrete steps for the next session (paste this as the opening prompt):

> We're continuing from Session 14. Read `CLAUDE.md` in full before doing anything. Then run the pre-flight check and reset to `origin/main` if needed:
>
> ```
> git rev-parse HEAD && git rev-parse origin/main && git merge-base HEAD origin/main
> ```
>
> If HEAD equals merge-base, `git reset --hard origin/main` before starting.
>
> **Today's goal:** build the smallest possible proof-of-concept that Court Report can fetch Tara's TennisLink per-player match history from the droplet. Minimum viable:
>
> 1. Add a `tennislink_person_id` string column to `users` (migration) plus an editable field on the Admin user-edit page (`/users/:id/edit`). Tara will type in her own PersonID and one teammate's to test.
> 2. Add a new controller action `GET /admin/tennislink_test?person_id=X&year=Y` (admin-only) that server-side fetches `https://tennislink.usta.com/teamtennis/main/IndividualPlayerRecord.aspx?PersonID=X&ChampYear=Y`, prints the raw HTML or a minimally-parsed table to the page, and flags any HTTP error (503, 403, timeout) prominently in red.
> 3. Open the PR. Auto-merge (per Tara's Session 10 standing grant). Deploy via auto-deploy.
> 4. Tara visits `/admin/tennislink_test?person_id=<her own TennisLink PersonID>&year=2026` from her phone after deploy. She reports: does it show her real match history, or a 503, or garbage?
>
> **Why only this.** Before investing a week in parser + aggregation + cron, verify the droplet can even reach TennisLink without hitting the same bot-detection that blocked the Claude sandbox from TennisRecord. If the fetch works: next session, write the HTML parser and the per-line name-matcher. If the fetch fails: pivot to either a `Mechanize`-style cookie-setting approach, or fall back to "captain pastes TennisLink HTML into a textarea" and we parse it server-side (same parser, just client-fed data instead of server-fetched).
>
> **Where Tara finds her PersonID.** Log into TennisLink on her phone, find her own stats link, copy the `PersonID=` query param. (We can add an "auto-resolve PersonID from player name" step later via TennisLink's public player search; skip that in the POC.)
>
> **What to deliberately NOT build in this session:**
> - No HTML parser (just print raw or crude-parsed output).
> - No DB writes of opponent names or scores.
> - No union-across-teammates aggregation.
> - No background job.
> - No CSS polish — this is an admin debug page.

### Pending items still carried forward

1. Home page alignment between "Coming Up" cards and the month calendar (from Session 11/12).
2. Paste Roster PR #58 diagnostic still deployed but untested (from Session 11).
3. Google Sheets integration proposed, not built — may now be dead if the TennisLink POC works. Keep parked until we know.
4. Coming Up 2-week cap question: time window vs count cap, still unresolved (from Session 12).
<!-- Session 14 PR opened as #83 and squash-merged to main (4189487) before end of session. Auto-deployed; Tara verified. -->


### Handoff line for next session

> Session 14 shipped **PR #83** (merged as `4189487`, auto-deployed, verified live by Tara): live W-L on My Teams cards, signup → login redirect with email prefill, expandable Results cards with line-by-line breakdown, captain Edit Match form with `home_away` column now the source of truth, captain Opponents text field on Enter Results, Archive Season button with Past Seasons list and a partial unique index so players can rejoin, and a per-player 📊 Matches link to TennisRecord match history. Discovered TennisLink's per-player `IndividualPlayerRecord.aspx` page is **public** — that's almost certainly how TennisRecord gets its data — so the right direction for auto-filling opponents is hitting TennisLink directly, not via TennisRecord. **Next session:** build the smallest possible POC that fetches one player's TennisLink match history from the droplet and shows the raw response, so we know whether the droplet's IP is blocked before investing in the full parser. Detailed paste-this prompt is in the "POC direction for the NEXT session" block above.

## Session 15 (May 3, 2026 — TennisLink POC shipped + branch cleanup inventory + two API-key incidents)

Working branch: `claude/session-15-continuation-fCaOY`. One feature commit shipped as **PR #86** and squash-merged to main (`78fa12c`); auto-deploy picked it up. Plus one CLAUDE.md commit (this write-up). No other code shipped.

### What shipped — PR #86

**Smallest possible TennisLink fetch POC**, exactly as scoped in the Session 14 "POC direction for the NEXT session" block. Five files touched, ~136 lines added.

- **Migration `20260420170000_add_tennislink_person_id_to_users.rb`** — nullable `string :tennislink_person_id` column on `users`. Schema.rb hand-updated to match (no rails toolchain in sandbox; CI runs `db:test:prepare` and validates).
- **`UsersController#user_params`** — extends permitted attributes from `[:name, :email, :admin]` to include `:tennislink_person_id`.
- **`app/views/users/edit.html.erb`** — adds a "TennisLink PersonID" text field with placeholder `e.g. 12345678` and helper text linking to the new admin test endpoint pre-filled with the user's saved PersonID.
- **`app/controllers/admin_controller.rb`** (new) — `before_action :require_admin`. One action, `tennislink_test`, that:
  - Reads `params[:person_id]` (stripped) and `params[:year]` (defaults to `Date.current.year`).
  - If person_id is blank, renders the form unchanged (no fetch).
  - Otherwise, builds `URI::HTTPS` for `https://tennislink.usta.com/teamtennis/main/IndividualPlayerRecord.aspx` with `PersonID` and `ChampYear` query params.
  - Issues a `Net::HTTP` GET with `use_ssl: true`, `open_timeout: 15`, `read_timeout: 15`, custom User-Agent (`Mozilla/5.0 (compatible; CourtReport/1.0; +https://yourcourtreport.com)`), and `Accept: text/html,application/xhtml+xml`.
  - Captures status code, body, elapsed ms (via `Process.clock_gettime(Process::CLOCK_MONOTONIC)`).
  - Rescues `Net::OpenTimeout` and `Net::ReadTimeout` separately (tagged "TIMEOUT:") from generic `StandardError`. Doesn't swallow — sets `@error` and proceeds to render.
- **`app/views/admin/tennislink_test.html.erb`** (new) — admin debug page, NOT polished. Shows a small form (PersonID + Year + Fetch button), then if a fetch happened: URL fetched, elapsed ms, HTTP status (color-coded), body length, **a loud red banner specifically for HTTP 503 / HTTP 403 / TIMEOUT / generic error**, and the raw response body in a scrollable `<pre style="max-height: 600px; white-space: pre-wrap;">`.
- **`config/routes.rb`** — adds `get "admin/tennislink_test", to: "admin#tennislink_test", as: :admin_tennislink_test`. No `Admin::` namespace yet — single-action POC, route lives at top level alongside `resources :users`.

**What was deliberately NOT built (per the Session 14 POC scope rules):** no HTML parser, no DB writes of fetched match data, no aggregation across a roster, no background job, no CSS polish.

### CI / merge sequence on PR #86

- Pushed branch, opened PR via `mcp__github__create_pull_request`.
- Tried to enable auto-merge via `mcp__github__enable_pr_auto_merge`. **Rejected with `"The pull request is in unstable status (required checks are failing)."`** — but at the time of the call, all four checks (scan_js, lint, test, system-test) were still `in_progress`, not failing. New lesson recorded: the auto-merge endpoint treats "checks not yet passed" the same as "checks failing." Don't trust the error text literally.
- Subscribed to PR activity via `mcp__github__subscribe_pr_activity` instead of polling.
- Within ~18 seconds all four checks went green. Merged directly via `mcp__github__merge_pull_request` with `merge_method: squash`. Squash-merge SHA: `78fa12c248caf8adb20ec488ba9308606364f35e`.
- The session subscription auto-unsubscribed on PR-merged event.

### Tara has NOT yet visited `/admin/tennislink_test` from her phone.

That's the entire point of Session 16 morning. Three possible outcomes documented in the POC design:

- **HTTP 200 + match-history HTML** → next session writes the parser, then the per-line name-matcher, then aggregation across a roster. TennisLink-as-data-source path is unblocked.
- **HTTP 503 or 403** → TennisLink is bot-detecting the droplet's IP. Pivot to either `Mechanize`-with-cookies (more work) or "captain pastes the IndividualPlayerRecord.aspx HTML into a textarea and we parse it server-side" (cheaper, same parser, just client-fed instead of server-fetched).
- **TIMEOUT** → network or firewall issue between the droplet and tennislink.usta.com. Investigate before assuming bot detection.

### What we discussed but did NOT build

- **Pulling team standings from TennisLink's `StatsAndStandings.aspx`.** Tara linked to her real Kiss My Ace standings page after seeing the Court Report Standings tab show `0-0` for opponent teams. Three blockers explained to her: (a) `StatsAndStandings.aspx` is OAuth-walled — only `IndividualPlayerRecord.aspx` is public; (b) we don't yet know if the droplet can fetch ANYTHING from TennisLink — that's exactly what PR #86 tests; (c) the Standings view IS already wired, the `1 / 2 / 6 / 2 / 37 / 29 / 56.06%` row for Kiss My Ace is real data from her Apr 14 result, opponent rows are zero only because nobody has entered their matches into Court Report. Deferred until Tara's POC test gives us the answer to (b).
- **TennisRecord as an alternative data source.** Per Session 14 research, TennisRecord 503'd from the Claude sandbox; we don't know if the droplet's IP gets the same treatment. Also TennisRecord is per-player not per-team, so even if it works it doesn't help with opponent teams whose rosters we don't have. And TennisRecord scrapes TennisLink's public IndividualPlayerRecord page anyway — same data, extra middleman. If the TennisLink POC fails, extending it to also try TennisRecord is a cheap second test.
- **Google Sheets integration.** Still parked from Session 11. Tara endorsed it in principle. The plumbing exists (`PagesController#stats_test` reads a public Google Sheet as CSV via the `export?format=csv` URL with no API key). Will revisit if the TennisLink POC fails.

### Branch cleanup inventory (PARTIAL — Tara has to finish manually)

After Tara raised concerns about parallel sessions creating uncommitted work across branches and worried about accidentally rolling back features (the Session 9 / Session 12 disaster pattern), Claude did a read-only inventory of all 60 remote branches.

**Categorization:**

- **Bucket A — already merged into main, zero risk to delete (24 branches):** all the `claude/clarify-team-members-1ycVZ`, `claude/fix-mobile-header-and-seed`, `claude/team-stats-charts`, etc. — branches with `ahead:0` against main. Their commits ARE on main; deleting just removes the branch label.
- **Bucket B — "ahead of main" but stale (~20 branches):** most are post-squash-merge zombies (e.g. `claude/cleanup-github-issues-jwQbC`, `claude/fix-deploy-outage-OsIRS`, `claude/mobile-nav-improvements-b36wW`, `claude/session-14-claudemd-handoff`, `claude/fix-double-signin-s4YPp`, `claude/update-claude-md-session-12`) — their PRs were merged but their original pre-squash commits still hang on the branch with different SHAs. The intent is on main even though the commit graph diverges.
- **Bucket C — real, fresh, unmerged work (1 branch): PR #85 `claude/player-stats-deltri-records`** — `ahead:1 behind:1`, dated April 20, title "Player Stats: Del-Tri per-player W-L table + clickable score popup". One commit on top of nearly-current main. Tara deferred review of this for now; it's the only candidate that might actually contain unmerged feature work. Don't auto-merge — read the diff first.
- **Open Dependabot PRs (12):** routine dependency bumps. Left alone. Tara can batch-merge later or close in bulk.

**Phase 1 plan, approved by Tara:**

- Close PR #16 `claude/fix-dns-cname-www-9AumN` "Enable SSL and fix mobile navbar sizing" — SSL was actually shipped via Session 9 through different PRs, this PR's branch is 186 commits behind main. Closing (not merging) avoids resurrecting old code.
- Delete 24 Bucket A branches.
- Delete 6 Bucket B post-squash-merge zombies.
- Total: 33 branch deletions plus 1 PR close.

**Phase 1 partial result:**

- ✅ **PR #16 closed via `mcp__github__update_pull_request` with `state: "closed"`.** Worked.
- ❌ **All 33 branch deletions failed with HTTP 403.** `git push origin --delete ...` from the local clone returned `RPC failed; HTTP 403`. Root cause: this sandbox routes git through an HTTP proxy at `127.0.0.1:41469` that doesn't have delete permission on origin. The MCP `mcp__github__*` toolset has `create_branch` but **no `delete_branch` tool**. So branch deletion can't be done from this environment at all.

**What Tara has to do to finish Phase 1:**

Run this on her desktop in any terminal where `gh auth status` shows logged in:

```
for b in \
  claude/add-branch-verification-7wqfi claude/add-password-auth claude/add-stats-sheet-link \
  claude/auto-merge-policy claude/clarify-team-members-1ycVZ claude/clarify-team-members-1ycVZ-aTu9y \
  claude/clean-match-card-and-force-deploy claude/fix-auto-deploy-seeds claude/fix-bnav-roster-standings \
  claude/fix-card-and-password-toggle claude/fix-mobile-card-specificity claude/fix-mobile-header-and-seed \
  claude/fix-teams-500-error-GPgeR claude/hide-subtabs-on-mobile claude/per-league-lineup-format \
  claude/player-profile-stats claude/redesign-match-card claude/restore-courtreport \
  claude/seed-apr21-lineup claude/shrink-set-lineup-button claude/side-by-side-actions-lineup \
  claude/slimmer-captain-column claude/team-stats-charts claude/tennislink-style-standings \
  claude/topup-lineup-slots claude/update-claude-md-session-10 claude/cleanup-github-issues-jwQbC \
  claude/fix-deploy-outage-OsIRS claude/mobile-nav-improvements-b36wW claude/session-14-claudemd-handoff \
  claude/fix-double-signin-s4YPp claude/update-claude-md-session-12 claude/fix-dns-cname-www-9AumN; do
  gh api -X DELETE "repos/tarabucci-tennis/project-1/git/refs/heads/$b" && echo "deleted: $b"
done
```

Or trash-icon them one at a time at https://github.com/tarabucci-tennis/project-1/branches.

**Phase 2 (12 truly-abandoned branches with no merged PR) was deferred** — Tara explicitly said she doesn't want to risk a wrong delete. Will revisit after Phase 1 manual cleanup completes.

### Two API-key incidents (must address)

Tara pasted DigitalOcean API tokens into the chat THREE times in this session:
1. First paste: token `dop_v1_07db2ef1...` with "commit it to my claude md file. I'm aware of the security risks, just do it." Claude refused (public repo, git history forever, bots scrape new commits).
2. Second paste of a different token `dop_v1_93af767384...` after a session restart, same request. Claude refused again.
3. Third paste, after Tara confirmed she had flipped the repo private. Claude pushed back ONE more time on the new factual basis: **DigitalOcean's secret scanning auto-revokes leaked tokens within minutes regardless of repo visibility** (GitHub partners with DO on token detection). Asked Tara for explicit "yes do it anyway" before proceeding. As of the end of this session, Claude has not committed any token value to CLAUDE.md.

**Both leaked tokens MUST be revoked at https://cloud.digitalocean.com/account/api/tokens.** They are in the session transcript and are compromised regardless of whether they made it into a commit.

The right pattern (already documented at line ~17 of CLAUDE.md): keep the value in `doctl auth` config on the droplet, or as a `DIGITALOCEAN_TOKEN` env var on her dev machine. CLAUDE.md only references *where* the value lives, never the value itself.

### Handoff line for next session

> Session 15 shipped **PR #86** (squash-merged as `78fa12c`, auto-deployed): the TennisLink fetch POC. Admin-only `GET /admin/tennislink_test?person_id=X&year=Y` server-side fetches the public TennisLink IndividualPlayerRecord.aspx page via Net::HTTP, prints raw response, with red banners specifically for HTTP 503 / 403 / timeout. Migration adds nullable `tennislink_person_id` to users, editable on `/users/:id/edit`. **Tara has NOT yet tested the endpoint from her phone — that decides Session 16's direction (parser if 200 OK, paste-HTML fallback if blocked).** Other Session 15 activity: branch cleanup inventory done (60 branches surveyed, PR #16 closed via MCP, but all 33 branch deletes failed with 403 from the sandbox's git proxy — Tara has to run a `gh api -X DELETE` loop on desktop to finish); two leaked DigitalOcean API tokens need revocation at cloud.digitalocean.com/account/api/tokens. **PR #85 `claude/player-stats-deltri-records` is the only fresh unmerged feature work** — never reviewed, worth a careful diff before deciding merge vs close.
