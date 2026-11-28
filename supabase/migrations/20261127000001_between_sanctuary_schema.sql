-- ==============================================================================
-- BETWEEN US - PRODUCTION SUPABASE DATABASE SCHEMA & RLS POLICIES
-- A quiet place for loud thoughts: Private Diary & Intimate Memory Sharing
-- ==============================================================================

-- 1. EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ==============================================================================
-- 2. CORE TABLES
-- ==============================================================================

-- PROFILES TABLE
-- Mirrors auth.users with public profile metadata, custom display names, and avatars
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username TEXT UNIQUE NOT NULL,
    display_name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    bio TEXT,
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    CONSTRAINT username_length CHECK (char_length(username) >= 3 AND char_length(username) <= 30),
    CONSTRAINT username_format CHECK (username ~* '^[a-zA-Z0-9_]+$')
);

-- FRIENDSHIPS TABLE
-- Bidirectional friendship links between accepted companions
CREATE TABLE IF NOT EXISTS public.friendships (
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    friend_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    PRIMARY KEY (user_id, friend_id),
    CONSTRAINT different_users CHECK (user_id <> friend_id)
);

-- FRIEND REQUESTS TABLE
-- Manages friend requests lifecycle: pending -> accepted | rejected | cancelled
CREATE TABLE IF NOT EXISTS public.friend_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    receiver_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT DEFAULT 'pending' NOT NULL CHECK (status IN ('pending', 'accepted', 'rejected', 'cancelled')),
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    CONSTRAINT unique_active_request UNIQUE (sender_id, receiver_id),
    CONSTRAINT no_self_request CHECK (sender_id <> receiver_id)
);

-- DIARY ENTRIES TABLE (Private by default)
-- Long-form personal thoughts and reflections
CREATE TABLE IF NOT EXISTS public.diary_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL DEFAULT 'Reflection',
    content TEXT NOT NULL,
    mood TEXT DEFAULT 'Reflective',
    is_draft BOOLEAN DEFAULT FALSE NOT NULL,
    is_private BOOLEAN DEFAULT TRUE NOT NULL,
    sharing_type TEXT DEFAULT 'private' NOT NULL CHECK (sharing_type IN ('private', 'friends', 'selected')),
    image_url TEXT,
    entry_date TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL
);

-- ENTRY SHARES TABLE
-- Granular permissions for entries shared with specifically selected friends
CREATE TABLE IF NOT EXISTS public.entry_shares (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entry_id UUID NOT NULL REFERENCES public.diary_entries(id) ON DELETE CASCADE,
    shared_with_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    CONSTRAINT unique_entry_share UNIQUE (entry_id, shared_with_user_id)
);

-- MEMORIES TABLE
-- Visual milestones and photographic moments captured over time
CREATE TABLE IF NOT EXISTS public.memories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    memory_date TIMESTAMPTZ NOT NULL,
    location TEXT,
    visibility TEXT DEFAULT 'private' NOT NULL CHECK (visibility IN ('private', 'friends')),
    tags TEXT[] DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL
);

-- MEMORY MEDIA TABLE
-- Multi-photo and video attachments for memories
CREATE TABLE IF NOT EXISTS public.memory_media (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    memory_id UUID NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    url TEXT NOT NULL,
    media_type TEXT DEFAULT 'image' NOT NULL CHECK (media_type IN ('image', 'video')),
    caption TEXT,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL
);

-- ENTRY COMMENTS TABLE
-- Gentle reflections and responses left by companions on shared moments
CREATE TABLE IF NOT EXISTS public.entry_comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    memory_id UUID NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL
);

-- ENTRY REACTIONS TABLE
-- Minimal emotion signals (heart, warm, calm, hug)
CREATE TABLE IF NOT EXISTS public.entry_reactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    memory_id UUID NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reaction_type TEXT NOT NULL CHECK (reaction_type IN ('heart', 'warmth', 'calm', 'sparkle', 'hug')),
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL,
    CONSTRAINT unique_user_memory_reaction UNIQUE (memory_id, user_id)
);

-- NOTIFICATIONS TABLE
-- Activity and invitations
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    type TEXT NOT NULL CHECK (type IN ('friend_request', 'friend_accepted', 'thought_shared', 'memory_reaction', 'memory_comment')),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    reference_id TEXT,
    is_read BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::TEXT, NOW()) NOT NULL
);

-- ==============================================================================
-- 3. INDEXES FOR HIGH-PERFORMANCE CLOUD RETRIEVAL
-- ==============================================================================

CREATE INDEX IF NOT EXISTS idx_profiles_username ON public.profiles(username);
CREATE INDEX IF NOT EXISTS idx_friendships_user_id ON public.friendships(user_id);
CREATE INDEX IF NOT EXISTS idx_friendships_friend_id ON public.friendships(friend_id);
CREATE INDEX IF NOT EXISTS idx_friend_requests_receiver ON public.friend_requests(receiver_id, status);
CREATE INDEX IF NOT EXISTS idx_friend_requests_sender ON public.friend_requests(sender_id, status);

CREATE INDEX IF NOT EXISTS idx_diary_entries_user_date ON public.diary_entries(user_id, entry_date DESC);
CREATE INDEX IF NOT EXISTS idx_diary_entries_sharing ON public.diary_entries(sharing_type, is_draft);
CREATE INDEX IF NOT EXISTS idx_entry_shares_user ON public.entry_shares(shared_with_user_id);
CREATE INDEX IF NOT EXISTS idx_entry_shares_entry ON public.entry_shares(entry_id);

CREATE INDEX IF NOT EXISTS idx_memories_user_date ON public.memories(user_id, memory_date DESC);
CREATE INDEX IF NOT EXISTS idx_memories_visibility ON public.memories(visibility);
CREATE INDEX IF NOT EXISTS idx_memory_media_memory ON public.memory_media(memory_id);

CREATE INDEX IF NOT EXISTS idx_notifications_user_read ON public.notifications(user_id, is_read, created_at DESC);

-- ==============================================================================
-- 4. ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friend_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diary_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.entry_shares ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.memories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.memory_media ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.entry_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.entry_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- PROFILES POLICIES
CREATE POLICY "Public profiles are readable by authenticated users"
    ON public.profiles FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY "Users can update their own profile"
    ON public.profiles FOR UPDATE
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- FRIENDSHIPS POLICIES
CREATE POLICY "Users can view their friendships"
    ON public.friendships FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id OR auth.uid() = friend_id);

CREATE POLICY "Users can delete their friendships"
    ON public.friendships FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id OR auth.uid() = friend_id);

-- FRIEND REQUESTS POLICIES
CREATE POLICY "Users can view requests they sent or received"
    ON public.friend_requests FOR SELECT
    TO authenticated
    USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

CREATE POLICY "Users can send friend requests"
    ON public.friend_requests FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Users can update status of requests they received or sent"
    ON public.friend_requests FOR UPDATE
    TO authenticated
    USING (auth.uid() = receiver_id OR auth.uid() = sender_id)
    WITH CHECK (auth.uid() = receiver_id OR auth.uid() = sender_id);

-- DIARY ENTRIES POLICIES (STRICT PRIVACY ENFORCEMENT)
-- A user can only see an entry if:
-- 1. They are the author
-- 2. It is not a draft AND:
--    a. Sharing type is 'friends' and author is an accepted friend
--    b. It was shared specifically with them via entry_shares
CREATE POLICY "Users can read own diary entries or legitimately shared ones"
    ON public.diary_entries FOR SELECT
    TO authenticated
    USING (
        auth.uid() = user_id
        OR
        (
            is_draft = FALSE
            AND (
                (
                    sharing_type = 'friends'
                    AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid())
                )
                OR
                id IN (SELECT entry_id FROM public.entry_shares WHERE shared_with_user_id = auth.uid())
            )
        )
    );

CREATE POLICY "Users can insert their own diary entries"
    ON public.diary_entries FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own diary entries"
    ON public.diary_entries FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own diary entries"
    ON public.diary_entries FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- ENTRY SHARES POLICIES
CREATE POLICY "Authors and recipients can view entry share records"
    ON public.entry_shares FOR SELECT
    TO authenticated
    USING (
        shared_with_user_id = auth.uid()
        OR
        entry_id IN (SELECT id FROM public.diary_entries WHERE user_id = auth.uid())
    );

CREATE POLICY "Authors can grant entry shares"
    ON public.entry_shares FOR INSERT
    TO authenticated
    WITH CHECK (
        entry_id IN (SELECT id FROM public.diary_entries WHERE user_id = auth.uid())
    );

CREATE POLICY "Authors can revoke entry shares"
    ON public.entry_shares FOR DELETE
    TO authenticated
    USING (
        entry_id IN (SELECT id FROM public.diary_entries WHERE user_id = auth.uid())
    );

-- MEMORIES POLICIES
CREATE POLICY "Users can view own memories or memories shared with friends"
    ON public.memories FOR SELECT
    TO authenticated
    USING (
        auth.uid() = user_id
        OR
        (
            visibility = 'friends'
            AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid())
        )
    );

CREATE POLICY "Users can create their own memories"
    ON public.memories FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own memories"
    ON public.memories FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own memories"
    ON public.memories FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- MEMORY MEDIA POLICIES
CREATE POLICY "Users can view media of accessible memories"
    ON public.memory_media FOR SELECT
    TO authenticated
    USING (
        memory_id IN (
            SELECT id FROM public.memories
            WHERE user_id = auth.uid()
            OR (visibility = 'friends' AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
        )
    );

CREATE POLICY "Users can insert media to their own memories"
    ON public.memory_media FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete media of their own memories"
    ON public.memory_media FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- ENTRY COMMENTS POLICIES
CREATE POLICY "Users can view comments on accessible memories"
    ON public.entry_comments FOR SELECT
    TO authenticated
    USING (
        memory_id IN (
            SELECT id FROM public.memories
            WHERE user_id = auth.uid()
            OR (visibility = 'friends' AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
        )
    );

CREATE POLICY "Users can leave comments on accessible memories"
    ON public.entry_comments FOR INSERT
    TO authenticated
    WITH CHECK (
        auth.uid() = user_id
        AND memory_id IN (
            SELECT id FROM public.memories
            WHERE user_id = auth.uid()
            OR (visibility = 'friends' AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
        )
    );

CREATE POLICY "Commenters and memory authors can delete comments"
    ON public.entry_comments FOR DELETE
    TO authenticated
    USING (
        auth.uid() = user_id
        OR memory_id IN (SELECT id FROM public.memories WHERE user_id = auth.uid())
    );

-- ENTRY REACTIONS POLICIES
CREATE POLICY "Users can view reactions on accessible memories"
    ON public.entry_reactions FOR SELECT
    TO authenticated
    USING (
        memory_id IN (
            SELECT id FROM public.memories
            WHERE user_id = auth.uid()
            OR (visibility = 'friends' AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
        )
    );

CREATE POLICY "Users can add reaction to accessible memories"
    ON public.entry_reactions FOR INSERT
    TO authenticated
    WITH CHECK (
        auth.uid() = user_id
        AND memory_id IN (
            SELECT id FROM public.memories
            WHERE user_id = auth.uid()
            OR (visibility = 'friends' AND user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
        )
    );

CREATE POLICY "Users can remove their own reactions"
    ON public.entry_reactions FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- NOTIFICATIONS POLICIES
CREATE POLICY "Users can view only their own notifications"
    ON public.notifications FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE POLICY "Users can update read status on their own notifications"
    ON public.notifications FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ==============================================================================
-- 5. TRIGGERS AND FUNCTIONS
-- ==============================================================================

-- Automatically create a profile when a new user signs up in Supabase Auth
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    clean_username TEXT;
    base_name TEXT;
BEGIN
    base_name := COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1));
    clean_username := LOWER(REGEXP_REPLACE(base_name, '[^a-zA-Z0-9_]', '', 'g'));
    IF length(clean_username) < 3 THEN
        clean_username := clean_username || '_' || SUBSTRING(NEW.id::TEXT FROM 1 FOR 6);
    END IF;

    -- Guarantee uniqueness
    WHILE EXISTS (SELECT 1 FROM public.profiles WHERE username = clean_username) LOOP
        clean_username := clean_username || '_' || FLOOR(RANDOM() * 900 + 100)::TEXT;
    END LOOP;

    INSERT INTO public.profiles (id, email, username, display_name, avatar_url)
    VALUES (
        NEW.id,
        NEW.email,
        clean_username,
        base_name,
        NEW.raw_user_meta_data->>'avatar_url'
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Automatically establish bidirectional friendship upon request acceptance
CREATE OR REPLACE FUNCTION public.handle_friend_request_accepted()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'accepted' AND (OLD.status IS DISTINCT FROM 'accepted') THEN
        INSERT INTO public.friendships (user_id, friend_id)
        VALUES (NEW.sender_id, NEW.receiver_id)
        ON CONFLICT DO NOTHING;

        INSERT INTO public.friendships (user_id, friend_id)
        VALUES (NEW.receiver_id, NEW.sender_id)
        ON CONFLICT DO NOTHING;

        -- Create notification for sender
        INSERT INTO public.notifications (user_id, type, title, message, reference_id)
        SELECT
            NEW.sender_id,
            'friend_accepted',
            'Friend Request Accepted',
            display_name || ' accepted your circle invitation.',
            NEW.id::TEXT
        FROM public.profiles
        WHERE id = NEW.receiver_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_friend_request_status_change ON public.friend_requests;
CREATE TRIGGER on_friend_request_status_change
    AFTER UPDATE OF status ON public.friend_requests
    FOR EACH ROW EXECUTE FUNCTION public.handle_friend_request_accepted();

-- ==============================================================================
-- 6. SUPABASE STORAGE BUCKETS CONFIGURATION
-- ==============================================================================

-- Create buckets for avatars, diary_media, memories
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('diary_media', 'diary_media', false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('memories', 'memories', false)
ON CONFLICT (id) DO NOTHING;

-- STORAGE POLICIES: AVATARS (Public Read, Owner Upload/Delete)
CREATE POLICY "Public Avatars Access"
    ON storage.objects FOR SELECT
    USING (bucket_id = 'avatars');

CREATE POLICY "Users can upload their own avatar"
    ON storage.objects FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'avatars'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );

CREATE POLICY "Users can update or delete their own avatar"
    ON storage.objects FOR DELETE
    TO authenticated
    USING (
        bucket_id = 'avatars'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );

-- STORAGE POLICIES: DIARY MEDIA (Protected File Access)
CREATE POLICY "Owners and shared friends can read diary media"
    ON storage.objects FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'diary_media'
        AND (
            (storage.foldername(name))[1] = auth.uid()::TEXT
            OR
            EXISTS (
                SELECT 1 FROM public.diary_entries d
                WHERE d.image_url LIKE '%' || name || '%'
                AND (
                    (d.sharing_type = 'friends' AND d.user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid()))
                    OR
                    d.id IN (SELECT entry_id FROM public.entry_shares WHERE shared_with_user_id = auth.uid())
                )
            )
        )
    );

CREATE POLICY "Users can upload diary attachments to their own folder"
    ON storage.objects FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'diary_media'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );

CREATE POLICY "Users can delete their own diary attachments"
    ON storage.objects FOR DELETE
    TO authenticated
    USING (
        bucket_id = 'diary_media'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );

-- STORAGE POLICIES: MEMORIES MEDIA
CREATE POLICY "Owners and companions can view memory media"
    ON storage.objects FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'memories'
        AND (
            (storage.foldername(name))[1] = auth.uid()::TEXT
            OR
            EXISTS (
                SELECT 1 FROM public.memories m
                JOIN public.memory_media mm ON m.id = mm.memory_id
                WHERE mm.url LIKE '%' || name || '%'
                AND m.visibility = 'friends'
                AND m.user_id IN (SELECT friend_id FROM public.friendships WHERE user_id = auth.uid())
            )
        )
    );

CREATE POLICY "Users can upload memory media to their own folder"
    ON storage.objects FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'memories'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );

CREATE POLICY "Users can delete their own memory media"
    ON storage.objects FOR DELETE
    TO authenticated
    USING (
        bucket_id = 'memories'
        AND (storage.foldername(name))[1] = auth.uid()::TEXT
    );
