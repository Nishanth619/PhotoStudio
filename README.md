<div align="center">
  <h1>📸 PhotoStudio</h1>
  <p><strong>End-to-End CRM & Gallery Delivery Platform for Professional Photographers</strong></p>
  
  <p>
    <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Riverpod-1A202C?style=for-the-badge&logo=dart&logoColor=white" alt="Riverpod" />
    <img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Cloudflare-F38020?style=for-the-badge&logo=cloudflare&logoColor=white" alt="Cloudflare" />
  </p>
</div>

---

## 🚀 Overview

**PhotoStudio** is a robust, production-ready Flutter application engineered for professional photography businesses. It streamlines the entire post-shoot workflow, allowing photographers to securely deliver high-resolution galleries, generate custom PDF quotations, and manage client selections with zero friction.

### 🌟 High-Impact Engineering
*   **Architected a zero-egress enterprise storage pipeline** by bypassing traditional BaaS limits, streaming massive high-resolution RAW/JPEG photo batches directly to **Backblaze B2** via Dart isolates, and serving them globally through a heavily cached **Cloudflare Worker** edge network.
*   **Engineered a resilient offline-first upload queue** utilizing **Hive** and **Android WorkManager**, ensuring that background photo uploads, hash verifications, and compressions continue flawlessly without blocking the main UI thread, even if the application is terminated.
*   **Implemented a comprehensive B2B workflow engine** featuring secure, PIN-protected client galleries with dynamic watermark overlays, and a dynamic PDF quotation generation system that integrates custom branding and tiered pricing logic directly on the device.

---

## ✨ Key Features

* **📦 Massive Uploads & Background Processing:** Offloads heavy image hashing and compression to Dart isolates. Uploads run reliably in the background via WorkManager.
* **🔐 Secure Client Galleries:** Clients access their photos via deep links secured by PINs. Unpaid or restricted galleries are protected by a dynamic watermark overlay.
* **📂 Interactive Selection Flow:** Clients can navigate through event tabs (e.g., *Haldi, Wedding, Reception*), favorite photos, and download approved selections as ZIP archives.
* **🎶 Signature Digital Albums:** Immersive digital album delivery featuring automated slideshows with integrated background music playback.
* **📄 Dynamic Quotation Engine:** Built-in pricing tiers allowing photographers to generate and share branded, customized PDF quotations instantly.
* **🔔 Multi-Channel Notifications:** Automated alerts sent to clients via **WhatsApp** (Meta Cloud API), **Email** (Resend API), and **Push Notifications** (Firebase Cloud Messaging).

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| **Frontend** | Flutter (Android-first), Material 3 |
| **State Management** | Riverpod 2.x (StateNotifier & Code Generation) |
| **Navigation** | GoRouter (Deep linking enabled) |
| **Core Backend** | Supabase (PostgreSQL, RLS, Auth, Edge Functions) |
| **Media Storage Pipeline** | Backblaze B2 Native API + Cloudflare Worker CDN |
| **Local Storage / Caching** | Hive (Offline DB), Flutter Secure Storage, CachedNetworkImage |
| **Background Execution** | Android WorkManager |
| **Media Handling** | Just Audio, Photo View, Image Compress |

---

## 🏗 Project Architecture

```
lib/
├── main.dart                    # Entry point & Initializations
├── app.dart                     # MaterialApp + GoRouter routing logic
├── core/
│   ├── constants/               # Colors, text styles, strings, app constants
│   ├── theme/                   # AppTheme (Material 3)
│   ├── services/                # Supabase, B2, Cloudflare, Notification services
│   ├── errors/                  # Typed exceptions
│   └── utils/                   # Validators, formatters, isolate hashing
├── features/
│   ├── auth/                    # Login, Register, Profile, Providers
│   ├── projects/                # Project CRUD, Folder management
│   ├── photo_upload/            # Background Upload flow, Photo grid
│   ├── photo_selection/         # Share, Selection results, ZIP generation
│   ├── signature_album/         # Album creation, Slideshow, Music
│   ├── quotation/               # Template Designer, PDF generation
│   └── client_view/             # PIN screen, Client gallery UI
├── shared/
│   └── widgets/                 # Reusable UI (AppButton, WatermarkedImage, etc.)
supabase/
├── migrations/                  # Full DB schema with Row Level Security
└── functions/                   # Edge functions (WhatsApp + Email integrations)
```

---

## ⚙️ Quick Start

### 1. Supabase Setup
1. Create a new project at [supabase.com](https://supabase.com)
2. Go to **SQL Editor** → New Query, and run `supabase/migrations/20240101000000_initial_schema.sql`
3. Go to **Storage** → Create `logos` (Public) and `music` (Private) buckets.
4. Deploy the edge functions:
   ```bash
   supabase functions deploy send-notification
   supabase functions deploy generate-share-link
   ```
5. Set your function secrets in the Supabase Dashboard: `WHATSAPP_ACCESS_TOKEN`, `RESEND_API_KEY`, etc.

### 2. Flutter Setup
```bash
# Clone the repository
git clone https://github.com/Nishanth619/PhotoStudio.git
cd photo_workflow_app

# Set up your environment variables
cp .env.example .env
# Edit .env with your Supabase URL, Anon Key, and Backblaze B2 credentials

# Install dependencies and run code generation
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

---

> **Note:** This project adheres to strict repository patterns, robust state handling, and ensures zero hardcoded API keys by relying heavily on environment variables and edge functions.
