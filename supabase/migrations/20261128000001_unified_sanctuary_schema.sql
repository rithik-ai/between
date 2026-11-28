-- ==============================================================================
-- BETWEEN US - UNIFIED PRODUCTION POSTGRESQL SCHEMA FOR SUPABASE
-- Digital Diary & Private Memory-Sharing Platform
-- Fixes UUID vs BIGINT type mismatch (ERROR 42804) & creates all 15 tables
-- ==============================================================================

-- 1. SAFE RESOLUTION OF LEGACY CONFLICTING UUID TABLES
-- If the legacy empty UUID-based tables exist, drop them safely to allow BIGINT schema.
DO $$
DECLARE
    r_count integer;
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'memories' AND column_name = 'id' AND data_type = 'uuid'
    ) THEN
        SELECT count(*) INTO r_count FROM public.memories;
        IF r_count = 0 THEN
            RAISE NOTICE 'Resolving ERROR 42804: Cleaning up empty legacy UUID tables...';
            DROP TABLE IF EXISTS public.memory_media CASCADE;
            DROP TABLE IF EXISTS public.entry_reactions CASCADE;
            DROP TABLE IF EXISTS public.entry_comments CASCADE;
            DROP TABLE IF EXISTS public.entry_shares CASCADE;
            DROP TABLE IF EXISTS public.diary_entries CASCADE;
            DROP TABLE IF EXISTS public.memories CASCADE;
            DROP TABLE IF EXISTS public.friend_requests CASCADE;
            DROP TABLE IF EXISTS public.friendships CASCADE;
            DROP TABLE IF EXISTS public.profiles CASCADE;
            DROP TABLE IF EXISTS public.notifications CASCADE;
        END IF;
    END IF;
END $$;

-- 2. HELPER FUNCTIONS FOR COMPATIBILITY (date() function support)
CREATE OR REPLACE FUNCTION date(timestamptz) RETURNS date AS $$
    SELECT ($1 AT TIME ZONE 'UTC')::date;
$$ LANGUAGE SQL IMMUTABLE;

CREATE OR REPLACE FUNCTION date(text) RETURNS date AS $$
    SELECT $1::date;
$$ LANGUAGE SQL IMMUTABLE;

-- 3. APPLICATION TABLES (15 TABLES WITH MATCHING BIGINT / BIGSERIAL KEYS)

-- 1. Users Table
CREATE TABLE IF NOT EXISTS public.users (
    id BIGSERIAL PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    display_name TEXT NOT NULL,
    bio TEXT,
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 2. Memories Table
CREATE TABLE IF NOT EXISTS public.memories (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    memory_date TIMESTAMPTZ NOT NULL,
    location TEXT,
    visibility TEXT DEFAULT 'private',
    tags TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 3. Media Table
CREATE TABLE IF NOT EXISTS public.media (
    id BIGSERIAL PRIMARY KEY,
    memory_id BIGINT REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    url TEXT NOT NULL,
    media_type TEXT DEFAULT 'image',
    caption TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 4. Journal Entries Table (Private by default)
CREATE TABLE IF NOT EXISTS public.journal_entries (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    mood TEXT DEFAULT 'Reflective',
    is_draft INTEGER DEFAULT 0,
    is_private INTEGER DEFAULT 1,
    sharing_type TEXT DEFAULT 'private', -- 'private', 'friends', 'selected'
    image_url TEXT,
    entry_date TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 5. Journal Shares Table
CREATE TABLE IF NOT EXISTS public.journal_shares (
    id BIGSERIAL PRIMARY KEY,
    entry_id BIGINT NOT NULL REFERENCES public.journal_entries(id) ON DELETE CASCADE,
    shared_with_user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(entry_id, shared_with_user_id)
);

-- 6. Companions Table
CREATE TABLE IF NOT EXISTS public.companions (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    companion_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, companion_id)
);

-- 7. Companion Requests Table
CREATE TABLE IF NOT EXISTS public.companion_requests (
    id BIGSERIAL PRIMARY KEY,
    sender_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    receiver_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(sender_id, receiver_id)
);

-- 8. Comments Table
CREATE TABLE IF NOT EXISTS public.comments (
    id BIGSERIAL PRIMARY KEY,
    memory_id BIGINT NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 9. Reactions Table
CREATE TABLE IF NOT EXISTS public.reactions (
    id BIGSERIAL PRIMARY KEY,
    memory_id BIGINT NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    reaction_type TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(memory_id, user_id)
);

-- 10. Notifications Table
CREATE TABLE IF NOT EXISTS public.notifications (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    type TEXT NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    reference_id BIGINT,
    is_read INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 11. Posts Table
CREATE TABLE IF NOT EXISTS public.posts (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    caption TEXT,
    image_url TEXT,
    likes_count INTEGER DEFAULT 0,
    comments_count INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 12. Post Likes Table
CREATE TABLE IF NOT EXISTS public.post_likes (
    id BIGSERIAL PRIMARY KEY,
    post_id BIGINT NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(post_id, user_id)
);

-- 13. Post Comments Table
CREATE TABLE IF NOT EXISTS public.post_comments (
    id BIGSERIAL PRIMARY KEY,
    post_id BIGINT NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 14. Stories Table
CREATE TABLE IF NOT EXISTS public.stories (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    image_url TEXT NOT NULL,
    caption TEXT,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 15. Story Views Table
CREATE TABLE IF NOT EXISTS public.story_views (
    id BIGSERIAL PRIMARY KEY,
    story_id BIGINT NOT NULL REFERENCES public.stories(id) ON DELETE CASCADE,
    viewer_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    viewed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(story_id, viewer_id)
);

-- 4. PERFORMANCE INDEXES
CREATE INDEX IF NOT EXISTS idx_users_username ON public.users(username);
CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_memories_user_id ON public.memories(user_id);
CREATE INDEX IF NOT EXISTS idx_memories_date ON public.memories(memory_date);
CREATE INDEX IF NOT EXISTS idx_media_memory_id ON public.media(memory_id);
CREATE INDEX IF NOT EXISTS idx_media_user_id ON public.media(user_id);
CREATE INDEX IF NOT EXISTS idx_journal_user_id ON public.journal_entries(user_id);
CREATE INDEX IF NOT EXISTS idx_journal_date ON public.journal_entries(entry_date);
CREATE INDEX IF NOT EXISTS idx_journal_shares_entry ON public.journal_shares(entry_id);
CREATE INDEX IF NOT EXISTS idx_journal_shares_user ON public.journal_shares(shared_with_user_id);
CREATE INDEX IF NOT EXISTS idx_companions_user ON public.companions(user_id, companion_id);
CREATE INDEX IF NOT EXISTS idx_companion_requests_sender ON public.companion_requests(sender_id);
CREATE INDEX IF NOT EXISTS idx_companion_requests_receiver ON public.companion_requests(receiver_id);
CREATE INDEX IF NOT EXISTS idx_comments_memory ON public.comments(memory_id);
CREATE INDEX IF NOT EXISTS idx_reactions_memory ON public.reactions(memory_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_posts_user ON public.posts(user_id);
CREATE INDEX IF NOT EXISTS idx_stories_user ON public.stories(user_id);
CREATE INDEX IF NOT EXISTS idx_stories_expires ON public.stories(expires_at);

-- 5. SUPABASE STORAGE BUCKETS (avatars & diary_media)
INSERT INTO storage.buckets (id, name, public)
VALUES ('diary_media', 'diary_media', true), ('avatars', 'avatars', true)
ON CONFLICT (id) DO UPDATE SET public = true;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Public Access for diary_media and avatars'
    ) THEN
        CREATE POLICY "Public Access for diary_media and avatars"
        ON storage.objects FOR SELECT
        USING (bucket_id IN ('diary_media', 'avatars'));
    END IF;
END $$;
