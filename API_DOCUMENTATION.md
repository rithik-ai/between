# Between Us — REST API Documentation

Tagline: *A quiet place for loud thoughts.*

## Base URL
- **Local/Host**: `http://localhost:4000/api`
- **Android Emulator**: `http://10.0.2.2:4000/api`

---

## 1. Authentication (`/api/auth`)

### `POST /api/auth/register`
Creates a new sanctuary account.
- **Headers**: `Content-Type: application/json`
- **Body**:
  ```json
  {
    "display_name": "Elena Rostova",
    "username": "elena_r",
    "email": "elena@example.com",
    "password": "SecurePassword123"
  }
  ```
- **Response** (`201 Created`):
  ```json
  {
    "message": "Sanctuary created successfully.",
    "user": {
      "id": 1,
      "username": "elena_r",
      "email": "elena@example.com",
      "display_name": "Elena Rostova",
      "bio": null,
      "avatar_url": null,
      "created_at": "2026-11-13T09:00:00.000Z",
      "memory_count": 0,
      "companion_count": 0
    },
    "token": "eyJhbGciOi..."
  }
  ```

### `POST /api/auth/login`
Authenticates existing sanctuary credentials.
- **Body**:
  ```json
  {
    "email": "elena@example.com",
    "password": "SecurePassword123"
  }
  ```
- **Response** (`200 OK`): Returns `{ message, user, token }`.

### `GET /api/auth/me`
Retrieves the authenticated user's profile and active statistics.
- **Headers**: `Authorization: Bearer <token>`
- **Response** (`200 OK`): `{ "user": { ... } }`.

### `POST /api/auth/logout`
Concludes the authenticated session.
- **Headers**: `Authorization: Bearer <token>`
- **Response** (`200 OK`): `{ "message": "Session concluded." }`.

---

## 2. Memories (`/api/memories`)

All memory endpoints require `Authorization: Bearer <token>`.

### `GET /api/memories`
Fetches memories accessible to the user (their own + companion memories shared with circle).
- **Query Parameters**:
  - `search`: Filter by keyword in title, story, or location.
  - `tag`: Filter by specific tag.
  - `visibility`: `'private'` or `'companions'`.
  - `sort`: `'desc'` (default) or `'asc'`.
- **Response** (`200 OK`):
  ```json
  {
    "memories": [
      {
        "id": 1,
        "user_id": 1,
        "title": "Autumn Rain in Kyoto",
        "description": "Leaves glistening on the stone steps of the temple shrine.",
        "memory_date": "2026-11-13T09:00:00.000Z",
        "location": "Kyoto, Japan",
        "visibility": "companions",
        "tags": "travel,autumn,quietude",
        "media": [
          { "id": 1, "url": "/uploads/media/...", "media_type": "image" }
        ],
        "author_display_name": "Elena Rostova",
        "author_username": "elena_r",
        "comments_count": 2,
        "reactions_count": 4,
        "user_reaction": "heart"
      }
    ]
  }
  ```

### `POST /api/memories`
Preserves a new memory. Accepts multipart/form-data for attaching photos and videos.
- **Content-Type**: `multipart/form-data`
- **Fields**:
  - `title`: string (required)
  - `description`: string (required)
  - `memory_date`: ISO8601 string
  - `location`: string (optional)
  - `visibility`: `'private'` or `'companions'`
  - `tags`: comma-separated string
  - `media`: up to 10 image/video files

### `GET /api/memories/:id`
Retrieves memory details, media gallery, and comments with permission verification.

### `PUT /api/memories/:id`
Updates memory metadata (owner only).

### `DELETE /api/memories/:id`
Deletes memory and removes stored media files (owner only).

---

## 3. Personal Journal (`/api/journal`)

**Strictly Private by Default.** Other users cannot read, list, or query journal entries.

### `GET /api/journal`
Lists private journal entries for authenticated user.
- **Query Parameters**:
  - `search`: string
  - `mood`: `'Reflective'`, `'Calm'`, `'Grateful'`, `'Happy'`, `'Excited'`, `'Anxious'`, `'Sad'`
  - `is_draft`: `1` or `0`
  - `date`: `YYYY-MM-DD`

### `POST /api/journal`
Preserves a new journal entry.
- **Body**:
  ```json
  {
    "title": "Midnight Reverie",
    "content": "Finding calm in the stillness...",
    "mood": "Calm",
    "is_draft": false,
    "is_private": true,
    "entry_date": "2026-11-13T09:00:00.000Z"
  }
  ```

### `GET /api/journal/:id`
Retrieves single journal entry (strictly verified against `user_id`).

### `PUT /api/journal/:id`
Updates title, content, mood, draft state.

### `DELETE /api/journal/:id`
Permanently deletes journal entry.

---

## 4. Companions (`/api/companions`)

### `GET /api/companions`
Lists active companions in circle.

### `GET /api/companions/requests`
Lists pending companion invitations (incoming and outgoing).

### `POST /api/companions/requests`
Sends companion invitation by username (`{ "username": "julian_v" }`).

### `POST /api/companions/requests/:id/accept`
Accepts invitation and forms mutual companion relationship.

### `POST /api/companions/requests/:id/reject`
Declines companion invitation.

### `DELETE /api/companions/:id`
Removes a companion from circle.

### `GET /api/companions/search?q=<query>`
Searches for users by username or display name.

### `GET /api/companions/:id/memories`
Lists memories shared by companion.

---

## 5. Interactions (`/api/memories/:id/...`)

### `GET /api/memories/:id/comments`
Retrieves chronological comments for a memory.

### `POST /api/memories/:id/comments`
Posts a comment on a memory (author or companion only).
- **Body**: `{ "content": "A beautiful fragment of time." }`

### `DELETE /api/memories/:id/comments/:commentId`
Deletes comment (author of comment or owner of memory).

### `POST /api/memories/:id/reactions`
Toggles or updates reaction on memory (`{ "reaction_type": "heart" | "warmth" | "resonance" }`).

---

## 6. Echoes & Notifications (`/api/notifications`)

### `GET /api/notifications`
Retrieves latest notifications for companion requests, comments, reactions, and shared memories.

### `PUT /api/notifications/:id/read`
Marks single notification as read.

### `POST /api/notifications/read-all`
Marks all notifications as read.

### `DELETE /api/notifications`
Clears notification history.

---

## 7. Profile (`/api/users`)

### `GET /api/users/me`
Retrieves own profile with memory count and companion count.

### `PUT /api/users/me`
Updates display name, bio, or avatar file (`multipart/form-data`).

### `DELETE /api/users/me`
Permanently erases user account and all personal archives.
