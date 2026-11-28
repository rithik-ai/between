# Between Us — Production Deployment & Cloud Architecture Guide

Between is a private digital diary and intimate memory-sharing sanctuary. This guide details how to deploy the entire production stack across Supabase, Vercel, and Android.

---

## Architecture Overview

```
                                      ┌─────────────────────────────────────┐
                                      │       Vercel (Landing Page)         │
                                      │   Next.js 14 Editorial Website      │
                                      └──────────────────┬──────────────────┘
                                                         │
                                                         ▼
┌─────────────────────────┐          ┌──────────────────────────────────────┐
│   Android App / Web     │ ◄──────► │    Backend Sanctuary / Supabase      │
│  Flutter (Cross-plat)   │          │  - PostgreSQL with Row-Level Security│
│  Package:               │          │  - Supabase Auth                     │
│  com.betweenus.between_us          │  - Cloud Storage (Private Buckets)   │
└─────────────────────────┘          └──────────────────────────────────────┘
```

---

## 1. Cloud Database & Storage Setup (Supabase)

### Step 1.1: Create a Supabase Project
1. Log into [database.new](https://database.new) and create a project named `between-sanctuary`.
2. Note your **Project URL**, **Anon Key**, and **Service Role Key** under **Project Settings -> API**.

### Step 1.2: Execute Database Migrations
1. Open the **SQL Editor** in the Supabase Dashboard.
2. Paste and run the migration file located at:
   [`supabase/migrations/20261127000001_between_sanctuary_schema.sql`](file:///Users/rithikts/Desktop/between/supabase/migrations/20261127000001_between_sanctuary_schema.sql)
3. This creates:
   - `profiles`, `friendships`, `friend_requests`
   - `diary_entries`, `entry_shares`
   - `memories`, `memory_media`, `entry_comments`, `entry_reactions`, `notifications`
   - Automated triggers for profile creation and bidirectional companion acceptance
   - Full **Row Level Security (RLS)** policies ensuring unauthorized users cannot read private diary entries.
   - Storage buckets (`avatars`, `diary_media`, `memories`) with strict folder-level access policies.

### Step 1.3: Migrate Existing Local Data (Optional)
If migrating from local SQLite to Supabase:
```bash
SUPABASE_URL="https://your-project.supabase.co" \
SUPABASE_SERVICE_ROLE_KEY="ey..." \
node backend/scripts/migrate_to_supabase.js
```

---

## 2. Public Landing Website Deployment (Vercel)

The landing website is in [`landing/`](file:///Users/rithikts/Desktop/between/landing/).

### Deploy via Vercel CLI
```bash
cd landing
npm install
npx vercel --prod
```

### Deploy via GitHub
1. Push this repository to GitHub.
2. In [Vercel Dashboard](https://vercel.com/new), import the repository.
3. Set **Root Directory** to `landing`.
4. Configure Environment Variables:
   - `NEXT_PUBLIC_APP_URL`: URL of the Flutter Web App or Android download link.
5. Click **Deploy**.

---

## 3. Backend Sanctuary Deployment (Railway / Render / Fly.io)

### Configuration Variables (`.env`)
```ini
PORT=4000
NODE_ENV=production
JWT_SECRET=your_super_secret_64_character_key_here
JWT_EXPIRES_IN=30d
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=ey...
```

### Deploy on Railway or Render
- **Build Command**: `npm install`
- **Start Command**: `npm start`
- **Health Check Endpoint**: `/api/health`

---

## 4. Android APK Release Build & Verification

### App Identity
- **Application ID**: `com.betweenus.between_us`
- **Minimum SDK**: 24 (Android 7.0+)
- **Target SDK**: 34
- **Java**: JDK 17 (Temurin-17)

### Build Commands
```bash
# Clean previous artifacts
export JAVA_HOME=~/.jdks/temurin-17/Contents/Home
~/flutter/bin/flutter clean
~/flutter/bin/flutter pub get

# Compile split-per-abi release APKs
~/flutter/bin/flutter build apk --release --split-per-abi
```

### Output Files
- ARM64 (Modern phones):
  `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- ARMv7 (Older phones):
  `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`
- x86_64 (Emulators/Chromebooks):
  `build/app/outputs/flutter-apk/app-x86_64-release.apk`

### Install on Device via ADB
```bash
~/Library/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## 5. Security & Privacy Guarantees

1. **No Plain-Text Passwords**: Passwords hashed with bcrypt (cost factor 12).
2. **Row Level Security (RLS)**: Enforced in PostgreSQL at the database engine level. Even if a malicious request attempts to fetch another user's private thought by ID, PostgreSQL returns 0 rows.
3. **No Algorithmic Feeds**: Feed algorithms, reels, follower counts, and vanity rankings are omitted by design.
4. **Storage Access**: Media files in `diary_media` and `memories` are protected—only the author and permitted companions can access the file stream.
