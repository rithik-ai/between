const env = require('./env');

const isPostgres = Boolean(env.DATABASE_URL && env.DATABASE_URL.trim() !== '');

let db = null;
let pool = null;

if (isPostgres) {
  const { Pool, types } = require('pg');
  // Parse PostgreSQL BIGINT (OID 20) as JavaScript numbers
  types.setTypeParser(20, (val) => (val === null ? null : parseInt(val, 10)));

  pool = new Pool({
    connectionString: env.DATABASE_URL,
    ssl: env.DATABASE_URL.includes('localhost') || env.DATABASE_URL.includes('127.0.0.1')
      ? false
      : { rejectUnauthorized: false },
    max: 10,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 5000,
    keepAlive: true,
  });

  pool.on('error', (err) => {
    console.error('Unexpected error on idle PostgreSQL client:', err);
  });

  console.log('Using PostgreSQL database connection from DATABASE_URL.');
} else {
  const sqlite3 = require('sqlite3').verbose();
  const fs = require('fs');
  const path = require('path');

  const dbDir = path.dirname(env.DATABASE_FILE);
  if (!fs.existsSync(dbDir)) {
    fs.mkdirSync(dbDir, { recursive: true });
  }

  db = new sqlite3.Database(env.DATABASE_FILE, (err) => {
    if (err) {
      console.error('Failed to connect to SQLite database:', err.message);
    } else {
      console.log('Connected to SQLite sanctuary database at:', env.DATABASE_FILE);
    }
  });

  db.run('PRAGMA foreign_keys = ON');
}

/**
 * Converts SQLite-style queries (? placeholders, INSERT OR IGNORE) into PostgreSQL-compatible SQL.
 */
function toPgSql(sql, isInsert = false) {
  let pgSql = sql;

  // 1. Convert "INSERT OR IGNORE INTO" -> "INSERT INTO ... ON CONFLICT DO NOTHING"
  if (/INSERT\s+OR\s+IGNORE\s+INTO/i.test(pgSql)) {
    pgSql = pgSql.replace(/INSERT\s+OR\s+IGNORE\s+INTO/i, 'INSERT INTO');
    if (!/ON\s+CONFLICT/i.test(pgSql)) {
      pgSql += ' ON CONFLICT DO NOTHING';
    }
  }

  // 2. Automatically append RETURNING id for INSERT statements if not present
  if (isInsert && /^\s*INSERT\s+INTO/i.test(pgSql) && !/RETURNING/i.test(pgSql)) {
    pgSql += ' RETURNING id';
  }

  // 3. Convert '?' placeholders to '$1', '$2', ... outside of string literals
  let paramIndex = 1;
  let inString = false;
  let result = '';
  for (let i = 0; i < pgSql.length; i++) {
    const char = pgSql[i];
    if (char === "'") {
      if (inString && pgSql[i + 1] === "'") {
        result += "''";
        i++;
        continue;
      }
      inString = !inString;
      result += char;
    } else if (char === '?' && !inString) {
      result += '$' + paramIndex++;
    } else {
      result += char;
    }
  }

  return result;
}

/**
 * Promisified DB helpers compatible with both SQLite and PostgreSQL
 */
const run = async (sql, params = []) => {
  if (isPostgres) {
    const pgSql = toPgSql(sql, true);
    const res = await pool.query(pgSql, params);
    const lastID = res.rows && res.rows[0] && res.rows[0].id !== undefined ? res.rows[0].id : null;
    return { lastID, changes: res.rowCount };
  }

  return new Promise((resolve, reject) => {
    db.run(sql, params, function (err) {
      if (err) reject(err);
      else resolve({ lastID: this.lastID, changes: this.changes });
    });
  });
};

const get = async (sql, params = []) => {
  if (isPostgres) {
    const pgSql = toPgSql(sql, false);
    const res = await pool.query(pgSql, params);
    return res.rows[0] || null;
  }

  return new Promise((resolve, reject) => {
    db.get(sql, params, (err, row) => {
      if (err) reject(err);
      else resolve(row);
    });
  });
};

const all = async (sql, params = []) => {
  if (isPostgres) {
    const pgSql = toPgSql(sql, false);
    const res = await pool.query(pgSql, params);
    return res.rows || [];
  }

  return new Promise((resolve, reject) => {
    db.all(sql, params, (err, rows) => {
      if (err) reject(err);
      else resolve(rows || []);
    });
  });
};

const initSchema = async () => {
  if (isPostgres) {
    console.log('Verifying PostgreSQL schema & compatibility functions...');
    // Compatibility helper functions for date()
    await pool.query(`
      CREATE OR REPLACE FUNCTION date(timestamptz) RETURNS date AS $$
        SELECT ($1 AT TIME ZONE 'UTC')::date;
      $$ LANGUAGE SQL IMMUTABLE;

      CREATE OR REPLACE FUNCTION date(text) RETURNS date AS $$
        SELECT $1::date;
      $$ LANGUAGE SQL IMMUTABLE;
    `);

    // All 15 Application Tables
    await pool.query(`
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

      CREATE TABLE IF NOT EXISTS public.media (
        id BIGSERIAL PRIMARY KEY,
        memory_id BIGINT REFERENCES public.memories(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        url TEXT NOT NULL,
        media_type TEXT DEFAULT 'image',
        caption TEXT,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS public.journal_entries (
        id BIGSERIAL PRIMARY KEY,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        mood TEXT DEFAULT 'Reflective',
        is_draft INTEGER DEFAULT 0,
        is_private INTEGER DEFAULT 1,
        sharing_type TEXT DEFAULT 'private',
        image_url TEXT,
        entry_date TIMESTAMPTZ NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS public.journal_shares (
        id BIGSERIAL PRIMARY KEY,
        entry_id BIGINT NOT NULL REFERENCES public.journal_entries(id) ON DELETE CASCADE,
        shared_with_user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(entry_id, shared_with_user_id)
      );

      CREATE TABLE IF NOT EXISTS public.companions (
        id BIGSERIAL PRIMARY KEY,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        companion_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(user_id, companion_id)
      );

      CREATE TABLE IF NOT EXISTS public.companion_requests (
        id BIGSERIAL PRIMARY KEY,
        sender_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        receiver_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        status TEXT DEFAULT 'pending',
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(sender_id, receiver_id)
      );

      CREATE TABLE IF NOT EXISTS public.comments (
        id BIGSERIAL PRIMARY KEY,
        memory_id BIGINT NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        content TEXT NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS public.reactions (
        id BIGSERIAL PRIMARY KEY,
        memory_id BIGINT NOT NULL REFERENCES public.memories(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        reaction_type TEXT NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(memory_id, user_id)
      );

      CREATE TABLE IF NOT EXISTS public.journal_reactions (
        id BIGSERIAL PRIMARY KEY,
        entry_id BIGINT NOT NULL REFERENCES public.journal_entries(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        reaction_type TEXT NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(entry_id, user_id)
      );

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

      CREATE TABLE IF NOT EXISTS public.post_likes (
        id BIGSERIAL PRIMARY KEY,
        post_id BIGINT NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(post_id, user_id)
      );

      CREATE TABLE IF NOT EXISTS public.post_comments (
        id BIGSERIAL PRIMARY KEY,
        post_id BIGINT NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        content TEXT NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS public.stories (
        id BIGSERIAL PRIMARY KEY,
        user_id BIGINT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
        image_url TEXT NOT NULL,
        caption TEXT,
        expires_at TIMESTAMPTZ NOT NULL,
        created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS public.story_views (
        id BIGSERIAL PRIMARY KEY,
        story_id BIGINT NOT NULL REFERENCES stories(id) ON DELETE CASCADE,
        viewer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        viewed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(story_id, viewer_id)
      );
    `);

    // Performance Indexes
    await pool.query(`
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
    `);

    console.log('PostgreSQL database sanctuary tables and indexes verified.');
    return;
  }

  // SQLite Schema initialization
  await run(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT UNIQUE NOT NULL,
      email TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      display_name TEXT NOT NULL,
      bio TEXT,
      avatar_url TEXT,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS memories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      memory_date DATETIME NOT NULL,
      location TEXT,
      visibility TEXT DEFAULT 'private',
      tags TEXT,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS media (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      memory_id INTEGER REFERENCES memories(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      url TEXT NOT NULL,
      media_type TEXT DEFAULT 'image',
      caption TEXT,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS journal_entries (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      content TEXT NOT NULL,
      mood TEXT DEFAULT 'Reflective',
      is_draft INTEGER DEFAULT 0,
      is_private INTEGER DEFAULT 1,
      sharing_type TEXT DEFAULT 'private',
      image_url TEXT,
      entry_date DATETIME NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  try {
    await run(`ALTER TABLE journal_entries ADD COLUMN sharing_type TEXT DEFAULT 'private'`);
  } catch (err) {}
  try {
    await run(`ALTER TABLE journal_entries ADD COLUMN image_url TEXT`);
  } catch (err) {}

  await run(`
    CREATE TABLE IF NOT EXISTS journal_shares (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      entry_id INTEGER NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
      shared_with_user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(entry_id, shared_with_user_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS companions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      companion_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(user_id, companion_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS companion_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sender_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      receiver_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      status TEXT DEFAULT 'pending',
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(sender_id, receiver_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS comments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      memory_id INTEGER NOT NULL REFERENCES memories(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      content TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS reactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      memory_id INTEGER NOT NULL REFERENCES memories(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      reaction_type TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(memory_id, user_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS journal_reactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      entry_id INTEGER NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      reaction_type TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(entry_id, user_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS notifications (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      type TEXT NOT NULL,
      title TEXT NOT NULL,
      message TEXT NOT NULL,
      reference_id INTEGER,
      is_read INTEGER DEFAULT 0,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS posts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      caption TEXT,
      image_url TEXT,
      likes_count INTEGER DEFAULT 0,
      comments_count INTEGER DEFAULT 0,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS post_likes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      post_id INTEGER NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(post_id, user_id)
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS post_comments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      post_id INTEGER NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      content TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS stories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      image_url TEXT NOT NULL,
      caption TEXT,
      expires_at DATETIME NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS story_views (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      story_id INTEGER NOT NULL REFERENCES stories(id) ON DELETE CASCADE,
      viewer_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      viewed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(story_id, viewer_id)
    )
  `);

  await run(`CREATE INDEX IF NOT EXISTS idx_requests_sender ON companion_requests(sender_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_users_username ON users(username)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_memories_user_id ON memories(user_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_memories_date ON memories(memory_date)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_journal_user_id ON journal_entries(user_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_journal_date ON journal_entries(entry_date)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_companions_user ON companions(user_id, companion_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_comments_memory ON comments(memory_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_reactions_memory ON reactions(memory_id)`);
  await run(`CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id, is_read)`);

  console.log('SQLite database sanctuary tables and indexes verified.');
};

module.exports = {
  db: isPostgres ? pool : db,
  pool,
  isPostgres,
  toPgSql,
  run,
  get,
  all,
  initSchema,
};
