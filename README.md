# PhotoStudio — Photography Workflow App

A Flutter Android app for professional photographers to manage their entire post-shoot workflow — from photo upload to branded album delivery.

---

## Quick Start

### 1. Supabase Setup
1. Create a new project at [supabase.com](https://supabase.com)
2. Go to **SQL Editor** → New Query
3. Paste and run `supabase/migrations/20240101000000_initial_schema.sql`
4. Go to **Storage** → Create 3 buckets:
   - `photos` (Private)
   - `logos` (Public)
   - `music` (Private)
5. Deploy edge functions:
   ```bash
   supabase functions deploy send-notification
   supabase functions deploy generate-share-link
   ```
6. Set edge function secrets in Supabase Dashboard → Edge Functions → Secrets:
   - `WHATSAPP_ACCESS_TOKEN`
   - `WHATSAPP_PHONE_NUMBER_ID`
   - `RESEND_API_KEY`

### 2. Flutter Setup
```bash
# Clone / open the project
cd photo_workflow_app

# Copy and fill in your credentials
cp .env.example .env
# Edit .env with your Supabase URL and anon key

# Install dependencies
flutter pub get

# Run code generation (freezed / riverpod)
flutter pub run build_runner build --delete-conflicting-outputs

# Run on Android
flutter run
```

### 3. Environment Variables (`.env`)
```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
WHATSAPP_PHONE_NUMBER_ID=your-meta-phone-id
RESEND_API_KEY=your-resend-key
APP_DOMAIN=yourdomain.com
```

---

## Project Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # MaterialApp + GoRouter
├── core/
│   ├── constants/               # Colors, text styles, strings, app constants
│   ├── theme/                   # AppTheme (Material 3)
│   ├── services/                # Supabase, Storage, Notification services
│   ├── errors/                  # Typed exceptions
│   └── utils/                   # Validators, formatters
├── features/
│   ├── auth/                    # Login, Register, Profile, Providers
│   ├── projects/                # Project CRUD, Folder management
│   ├── photo_upload/            # Upload flow, Photo grid, Bulk delete
│   ├── photo_selection/         # Share, Selection results
│   ├── signature_album/         # Album creation, Slideshow
│   └── client_view/             # PIN screen, Client gallery
├── shared/
│   └── widgets/                 # AppButton, AppTextField, PhotoGrid, EmptyState
supabase/
├── migrations/                  # Full DB schema with RLS
└── functions/                   # Edge functions (WhatsApp + Email notifications)
```

---

## Build Phases

| Phase | Weeks | What's Built |
|-------|-------|-------------|
| 1 | 1–3 | Foundation: auth, theme, routing, profile |
| 2 | 4–6 | Projects CRUD + photo upload |
| 3 | 7–10 | Client selection flow (core feature) |
| 4 | 11–14 | Signature album + slideshow |
| 5 | 15–18 | Polish, background uploads, Play Store |

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter (Android-first) |
| State | Riverpod 2.x (StateNotifier) |
| Navigation | GoRouter (deep links) |
| Backend | Supabase (auth, DB, storage, edge functions) |
| Notifications | Meta WhatsApp Cloud API + Resend |
| Background | WorkManager |
| Cache | CachedNetworkImage + Hive |

---

## Coding Standards

- All Supabase calls go through repository layer — never call Supabase directly from UI
- Every screen handles 3 states: loading / data / error
- All strings in `app_strings.dart` — no hardcoded strings in widgets
- Never store sensitive data in SharedPreferences — use Flutter Secure Storage
- All API keys live in Supabase Edge Functions — never in Flutter app code
- Run `flutter analyze` with zero warnings before each commit

---

## FCM Push Notifications Setup (Phase 5)

1. Go to [Firebase Console](https://console.firebase.google.com) → Add project
2. Add Android app with package name `com.photostudio.app`
3. Download `google-services.json` → place in `android/app/`
4. Add to `android/build.gradle` (project level):
   ```gradle
   classpath 'com.google.gms:google-services:4.4.0'
   ```
5. Add to `android/app/build.gradle` (app level):
   ```gradle
   apply plugin: 'com.google.gms.google-services'
   ```
6. Set edge function secret in Supabase:
   - `FCM_SERVER_KEY` → from Firebase Console → Project Settings → Cloud Messaging → Server key

## Missing Items Checklist

All 9 originally-missing items are now implemented:

- [x] WorkManager background upload queue (`background_upload_service.dart`)
- [x] Folder tabs in client gallery (`client_gallery_screen.dart`)
- [x] Duplicate album / separate gallery link per family (`project_detail_screen.dart`)
- [x] Logo upload in photographer profile (`profile_screen.dart`)
- [x] Background music upload + playback in album (`album_screen.dart`)
- [x] Offline mode with Hive cache (`offline_cache_service.dart` + `project_provider.dart`)
- [x] Watermark overlay when download disabled (`watermarked_image.dart`)
- [x] ZIP download of selected photos (`selection_results_screen.dart`)
- [x] FCM push notifications (`fcm_service.dart` + edge function)
