# Granthalaya (working name)

A free Android library app for books on Indian spiritual traditions and Ayurveda,
in Hindi, Sanskrit and English. No ads, no sign-in needed to read.

There are two parts, built from the same code:

| Part | Who uses it | Start file |
|------|-------------|------------|
| **Reader app** (Android) | Everyone | `lib/main.dart` |
| **Admin website** (browser on a laptop) | Manish + editors | `lib/main_admin.dart` |

## Status: Phase 1 (placeholder books)

- 18 sample books, all opening the same sample PDF (`assets/sample/`).
- Admin changes are saved **only in the browser you use**. They do not reach phones yet.
- Admin sign-in is a demo (passwords shown on the sign-in page). **Do not share the admin site publicly in Phase 1.**

Phase 2 connects real storage: Supabase (catalogue, sign-in, roles) and Cloudflare R2 (book files).
Only `lib/data/book_repository.dart` and `lib/admin/admin_state.dart` change; the screens stay the same.

## Reader app features
- Home: continue reading, categories, recently added, languages
- Browse by category, language, author; filter by language
- Search in Devanagari or English letters (gita = geeta = गीता)
- PDF reader: remembers your page, bookmarks, page slider, go-to-page, night mode, pinch zoom
- My Books: reading history and bookmarks (stored on the phone)
- English / हिंदी menus, light / dark theme
- Opened books are cached on the phone, capped at 500 MB

## Admin website features
- Sign in; roles: **Super-admin** (everything) and **Editor** (add, edit, hide, remove books)
- Books: search and filter, add or edit, hide from readers, remove (with confirmation)
- Add book: choose a PDF and it makes the cover from page 1 and counts the pages automatically
- Titles and authors in both English letters and देवनागरी; one main category plus English tags
- Categories (super-admin): add, rename, remove empty ones
- Team (super-admin): add or remove editors

## Getting the builds
Every push to `main` runs **Actions → Build**. Open the latest run and download:
- `granthalaya-android-apk`: install on an Android phone (allow "install unknown apps")
- `granthalaya-admin-website`: the admin site files

## For developers
```
flutter pub get
flutter run -t lib/main.dart                    # reader app
flutter run -d chrome -t lib/main_admin.dart    # admin website
flutter test
```
Errors found during the build are logged in `docs/ERRORS.md`.
