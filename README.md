# Between Us

> **A quiet place for loud thoughts.**

Between Us is a private digital sanctuary where people can preserve their thoughts, personal journals, photos, videos, stories, and meaningful memories — shared only with those they hold closest.

---

## 1. Product Vision

Between Us is designed as an antidote to performative, noisy social media. It combines:
- **A Private Journal**: Personal, chronological reflections with mood tracking and private-by-default architecture.
- **An Archival Memory Vault**: Preserving moments with rich typography, location tagging, media attachments, and unique archival reference codes (`[MEM-042] • 13 NOV 2026`).
- **Companions Circle**: A deliberate, permission-gated space for meaningful connections without algorithmic feeds, follower counts, or vanity metrics.
- **Subtle Social Dialogue**: Gentle reactions (Heart, Warmth, Resonance) and quiet conversations on shared memories.

---

## 2. Technology Stack

### Mobile Application
- **Framework**: Flutter 3.47+ / Dart 3.13+
- **Platform Focus**: Android-First mobile development with cross-platform architecture (iOS, macOS, Web).
- **Design System**: Custom Material 3 Dark Archival theme applying **Unslop** craft principles:
  - Primary Background: `#080A0F`
  - Secondary Surface: `#0D111A`
  - Raised Surface: `#161C2A`
  - Subtle Hairline Border: `rgba(255, 255, 255, 0.07)`
  - Primary Accent: Amber (`#F59E0B`)
  - Secondary Accent: Warm Amber (`#D97706`)
  - Success: Emerald (`#10B981`)
- **Typography**:
  - Editorial Headlines: Newsreader (Serif)
  - Interface & Body: Plus Jakarta Sans
  - Archival Tags & Timestamps: JetBrains Mono
- **State Management**: Flutter Riverpod
- **Routing**: GoRouter with auth-redirect guards and bottom navigation shell.

### Backend & Storage
- **Runtime**: Node.js v24+
- **Server Framework**: Express.js REST API
- **Database**: SQLite with indexed relational schema, cascading relationships, and repository abstraction prepared for PostgreSQL.
- **Security & Auth**:
  - bcrypt password hashing with 12 salt rounds
  - JSON Web Tokens (JWT) with bearer authorization
  - SQL parameterized queries preventing injection
  - Server-side authorization checks for all companion and privacy access.
- **Media Storage**: Clean storage abstraction storing uploaded photos/videos with static asset serving and readiness for Supabase Object Storage.

---

## 3. Project Architecture

```
between/
├── lib/                               # Mobile Application (Flutter)
│   ├── main.dart                      # App entry point
│   ├── app.dart                       # Root BetweenUsApp with theme & router
│   ├── core/
│   │   ├── config/                    # Environment & platform-aware URLs
│   │   ├── constants/                 # Storage keys & mood definitions
│   │   ├── errors/                    # App exceptions & error mapper
│   │   ├── network/                   # ApiClient with token interceptors
│   │   ├── routing/                   # GoRouter configuration & guards
│   │   ├── theme/                     # Dark Archival tokens & typography
│   │   └── widgets/                   # AppButton, AppCard, AppTextField, Badges, Nav
│   ├── features/
│   │   ├── authentication/            # Welcome, Login, Register, Profile Setup
│   │   ├── home/                      # Daily Reflection, Quick Actions, Feed
│   │   ├── memories/                  # Memory Timeline, Creator, Detail & Reactions
│   │   ├── journal/                   # Private Journal, Moods, Calendar Navigation
│   │   ├── companions/                # Companions Circle, Requests, User Search
│   │   ├── notifications/             # Echoes & Activity feed
│   │   ├── profile/                   # Sanctuary profile, statistics, philosophy
│   │   └── settings/                  # Privacy controls, sign out, account erasure
│   └── shared/
│       └── models/                    # User, Memory, Journal, Companion, Interaction
│
├── backend/                           # REST API Server (Node.js + Express)
│   ├── src/
│   │   ├── config/                    # SQLite database, env, storage abstraction
│   │   ├── controllers/               # Auth, Memories, Journal, Companions, Users
│   │   ├── middleware/                # Auth verification, Multer upload, Errors
│   │   ├── routes/                    # API route definitions
│   │   ├── utils/                     # JWT helpers, token validation
│   │   ├── app.js                     # Express app setup & CORS
│   │   └── server.js                  # Server bootstrap & DB schema initialization
│   ├── uploads/                       # Media & avatar disk storage
│   └── test/                          # Node.js native test suite
│
├── android/                           # Android native configuration
├── test/                              # Flutter unit & widget tests
└── API_DOCUMENTATION.md               # Complete REST API specification
```

---

## 4. Getting Started

### Prerequisites
- Flutter SDK (3.47+) & Dart SDK (3.13+)
- Node.js (v18+) & npm
- Android SDK 34+ / Android Studio Emulator

### Starting the Backend Server
```bash
cd backend
npm install
npm start
```
The server will initialize SQLite database tables and start listening on `http://localhost:4000`.

### Running Backend Tests
```bash
cd backend
npm test
```
Executes all 21 automated integration and security tests verifying authentication, privacy boundaries, memory access, companion workflows, and comments.

### Running Mobile Tests & Analyzer
```bash
flutter analyze
flutter test
```

### Running the Mobile Application
For Android:
```bash
flutter run -d <emulator-or-device-id>
```
*Note: On Android emulators, network requests automatically map to host loopback `10.0.2.2:4000` via `AppConfig.apiBaseUrl`.*

---

## 5. Security & Privacy Philosophy

1. **Private by Default**: Personal journal entries are never visible to other users or companions.
2. **Circle of Trust**: Memories with `companions` visibility are restricted exclusively to accepted mutual companions.
3. **No Algorithmic Manipulation**: Content is ordered chronologically by time. No engagement loops or ads.
4. **Data Sovereignty**: Complete account and data deletion endpoint completely removes user memories, journal entries, and companion links from the database and disk.
