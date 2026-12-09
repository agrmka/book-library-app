# Error log

Every problem found while building, what caused it, and the fix.

| # | Date | Where | What went wrong | Cause | Fix |
|---|------|-------|-----------------|-------|-----|
| 1 | 2026-12-08 | Setup | Could not create the GitHub repository from Claude | Claude's GitHub access can work inside existing repos but cannot create new ones | Manish creates the empty repo on github.com; Claude pushes the code |
| 2 | 2026-12-08 | Reader | Every book showed "Could not open this book" | The sample PDF was not registered as an app asset in `pubspec.yaml` | Added `assets/sample/` to `pubspec.yaml` |
| 3 | 2026-12-08 | Reader | PDF pages were invisible; page slider filled the screen | The bottom page bar had no fixed height, so it took all the space | Gave the bar a fixed height (56) |
| 4 | 2026-12-08 | Search | Tapping the Search tab didn't put the cursor in the search box | Focus was only requested from the home search bar | Search tab now also focuses the box |
| 5 | 2026-12-08 | Admin | "Choose PDF" failed with "PdfrxEntryFunctions.instance is not initialized" | The PDF engine was not started before reading the picked file | Start the PDF engine at admin start-up and before reading |
| 6 | 2026-12-08 | Search | "tulsidas" did not find तुलसीदास | Devanagari spelling keeps a short "a" ("tulasidas") that Hindi speakers drop | Search ignores the short "a" vowel on both sides |
| 7 | 2026-12-08 | Setup (R2) | Card refused when activating Cloudflare R2 | Unknown yet; often Indian cards block international/online or recurring payments | Pending: enable international + online use in bank app, try a Visa/Mastercard credit card or PayPal; fallback Supabase Storage (1 GB) |
| 8 | 2026-12-09 | Phone | New app version would not install over the old one | Each GitHub build signed the app with a new random key; Android refuses updates signed by a different key | Fixed signing key stored as GitHub secrets; build number now goes up each build. One last uninstall needed after the switch |
| 9 | 2026-12-09 | Admin upload | Save failed: 403 "Not an admin" although Manish is super-admin | Project was created with automatic API grants off; the upload helper (service role) had no permission to read the admin list | Run supabase/002_service_role_grants.sql |

## Device checks

| Date | Device | Result |
|------|--------|--------|
| 2026-12-08 | Manish's Android phone (test build 2) | Installed from GitHub Releases and opens. No errors reported. |
