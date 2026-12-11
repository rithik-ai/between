const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

const getMemories = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { search, tag, visibility, sort } = req.query;

    const sortOrder = sort === 'asc' ? 'ASC' : 'DESC';

    // Query memories: either owned by user, OR owned by an accepted companion where visibility != 'private'
    let sql = `
      SELECT m.*, u.display_name AS author_display_name, u.username AS author_username, u.avatar_url AS author_avatar_url,
      (SELECT COUNT(*) FROM comments c WHERE c.memory_id = m.id) AS comments_count,
      (SELECT COUNT(*) FROM reactions r WHERE r.memory_id = m.id) AS reactions_count,
      (SELECT reaction_type FROM reactions r WHERE r.memory_id = m.id AND r.user_id = ?) AS user_reaction
      FROM memories m
      JOIN users u ON m.user_id = u.id
      WHERE (
        m.user_id = ?
        OR (
          m.visibility IN ('companions', 'shared')
          AND m.user_id IN (
            SELECT companion_id FROM companions WHERE user_id = ?
          )
        )
      )
    `;

    const params = [currentUserId, currentUserId, currentUserId];

    if (visibility) {
      sql += ` AND m.visibility = ?`;
      params.push(visibility);
    }

    if (tag) {
      sql += ` AND m.tags LIKE ?`;
      params.push(`%${tag}%`);
    }

    if (search) {
      sql += ` AND (m.title LIKE ? OR m.description LIKE ? OR m.location LIKE ?)`;
      params.push(`%${search}%`, `%${search}%`, `%${search}%`);
    }

    sql += ` ORDER BY m.memory_date ${sortOrder}`;

    const rows = await all(sql, params);

    // Attach media items to each memory with resolved/signed URLs
    await Promise.all(
      rows.map(async (mem) => {
        const media = await all('SELECT id, url, media_type, caption FROM media WHERE memory_id = ?', [mem.id]);
        mem.media = await Promise.all(
          media.map(async (item) => ({ ...item, url: await storage.resolveUrl(item.url) }))
        );
        mem.author_avatar_url = await storage.resolveUrl(mem.author_avatar_url);
      })
    );

    return res.status(200).json({ memories: rows });
  } catch (error) {
    next(error);
  }
};

const getMemoryById = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const memoryId = req.params.id;

    const memory = await get(
      `SELECT m.*, u.display_name AS author_display_name, u.username AS author_username, u.avatar_url AS author_avatar_url,
       (SELECT COUNT(*) FROM comments c WHERE c.memory_id = m.id) AS comments_count,
       (SELECT COUNT(*) FROM reactions r WHERE r.memory_id = m.id) AS reactions_count,
       (SELECT reaction_type FROM reactions r WHERE r.memory_id = m.id AND r.user_id = ?) AS user_reaction
       FROM memories m
       JOIN users u ON m.user_id = u.id
       WHERE m.id = ?`,
      [currentUserId, memoryId]
    );

    if (!memory) {
      return res.status(404).json({ error: 'Memory archive entry not found.' });
    }

    // Check authorization: must be owner, or companion if visibility allows
    if (memory.user_id !== currentUserId) {
      if (memory.visibility === 'private') {
        return res.status(403).json({ error: 'This memory is strictly private to its keeper.' });
      }

      // Check if current user is companion
      const isCompanion = await get(
        'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
        [currentUserId, memory.user_id]
      );

      if (!isCompanion) {
        return res.status(403).json({ error: 'You are not in the circle of trust for this memory.' });
      }
    }

    const media = await all('SELECT id, url, media_type, caption FROM media WHERE memory_id = ?', [memory.id]);
    memory.media = await Promise.all(
      media.map(async (item) => ({ ...item, url: await storage.resolveUrl(item.url) }))
    );
    memory.author_avatar_url = await storage.resolveUrl(memory.author_avatar_url);

    return res.status(200).json({ memory });
  } catch (error) {
    next(error);
  }
};

const createMemory = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { title, description, memory_date, location, visibility, tags } = req.body;

    if (!title || !description) {
      return res.status(400).json({ error: 'Memory title and story description are required.' });
    }

    const mDate = memory_date ? new Date(memory_date).toISOString() : new Date().toISOString();
    const vis = visibility || 'private';

    const result = await run(
      `INSERT INTO memories (user_id, title, description, memory_date, location, visibility, tags)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [currentUserId, title.trim(), description.trim(), mDate, location ? location.trim() : null, vis, tags || '']
    );

    const memoryId = result.lastID;

    // Handle any uploaded files
    const mediaList = [];
    if (req.files && req.files.length > 0) {
      for (const file of req.files) {
        const saved = await storage.saveFile(file, 'media');
        const mediaResult = await run(
          `INSERT INTO media (memory_id, user_id, url, media_type)
           VALUES (?, ?, ?, ?)`,
          [memoryId, currentUserId, saved.url, saved.mediaType]
        );
        mediaList.push({
          id: mediaResult.lastID,
          url: saved.resolvedUrl || saved.url,
          media_type: saved.mediaType,
        });
      }
    }

    // If visibility is companions/shared, notify companions
    if (vis === 'companions' || vis === 'shared') {
      const companions = await all('SELECT companion_id FROM companions WHERE user_id = ?', [currentUserId]);
      for (const c of companions) {
        await run(
          `INSERT INTO notifications (user_id, type, title, message, reference_id)
           VALUES (?, 'memory_shared', 'Shared Memory Preserved', ?, ?)`,
          [c.companion_id, `${req.user.display_name} recorded a memory: "${title}"`, memoryId]
        );
      }
    }

    const memory = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    memory.media = mediaList;
    memory.comments_count = 0;
    memory.reactions_count = 0;

    return res.status(201).json({ message: 'Memory preserved.', memory });
  } catch (error) {
    next(error);
  }
};

const updateMemory = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const memoryId = req.params.id;

    const existing = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    if (!existing) {
      return res.status(404).json({ error: 'Memory entry not found.' });
    }

    if (existing.user_id !== currentUserId) {
      return res.status(403).json({ error: 'Only the memory keeper can modify this entry.' });
    }

    const { title, description, memory_date, location, visibility, tags } = req.body;

    const updatedTitle = title !== undefined ? title.trim() : existing.title;
    const updatedDesc = description !== undefined ? description.trim() : existing.description;
    const updatedDate = memory_date !== undefined ? new Date(memory_date).toISOString() : existing.memory_date;
    const updatedLoc = location !== undefined ? location.trim() : existing.location;
    const updatedVis = visibility !== undefined ? visibility : existing.visibility;
    const updatedTags = tags !== undefined ? tags : existing.tags;

    await run(
      `UPDATE memories
       SET title = ?, description = ?, memory_date = ?, location = ?, visibility = ?, tags = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ?`,
      [updatedTitle, updatedDesc, updatedDate, updatedLoc, updatedVis, updatedTags, memoryId]
    );

    const memory = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    memory.media = await all('SELECT id, url, media_type, caption FROM media WHERE memory_id = ?', [memoryId]);

    return res.status(200).json({ message: 'Memory updated.', memory });
  } catch (error) {
    next(error);
  }
};

const deleteMemory = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const memoryId = req.params.id;

    const existing = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    if (!existing) {
      return res.status(404).json({ error: 'Memory not found.' });
    }

    if (existing.user_id !== currentUserId) {
      return res.status(403).json({ error: 'Only the keeper can delete this memory.' });
    }

    // Delete media files from storage
    const mediaItems = await all('SELECT url FROM media WHERE memory_id = ?', [memoryId]);
    for (const item of mediaItems) {
      await storage.deleteFile(item.url);
    }

    await run('DELETE FROM memories WHERE id = ?', [memoryId]);

    return res.status(200).json({ message: 'Memory archive entry deleted.' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getMemories,
  getMemoryById,
  createMemory,
  updateMemory,
  deleteMemory,
};
