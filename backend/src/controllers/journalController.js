const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

const ALLOWED_REACTION_EMOJIS = ['😂', '❤️', '😭', '🥲', '👏'];

async function attachJournalReactions(entries, currentUserId) {
  if (!entries || entries.length === 0) return entries;
  await Promise.all(
    entries.map(async (entry) => {
      const [countsRows, myRow, resolvedImage, resolvedAvatar] = await Promise.all([
        all(
          'SELECT reaction_type, COUNT(*) AS count FROM journal_reactions WHERE entry_id = ? GROUP BY reaction_type',
          [entry.id]
        ),
        get(
          'SELECT reaction_type FROM journal_reactions WHERE entry_id = ? AND user_id = ?',
          [entry.id, currentUserId]
        ),
        storage.resolveUrl(entry.image_url),
        storage.resolveUrl(entry.author_avatar_url),
      ]);
      const reactionCounts = {};
      for (const row of countsRows) {
        reactionCounts[row.reaction_type] = Number(row.count) || 0;
      }
      entry.reaction_counts = reactionCounts;
      entry.user_reaction = myRow ? myRow.reaction_type : null;
      if (resolvedImage !== null) entry.image_url = resolvedImage;
      if (resolvedAvatar !== null) entry.author_avatar_url = resolvedAvatar;
    })
  );
  return entries;
}

const getEntries = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { search, mood, is_draft, date } = req.query;

    let sql = 'SELECT * FROM journal_entries WHERE user_id = ?';
    const params = [currentUserId];

    if (mood) {
      sql += ' AND mood = ?';
      params.push(mood);
    }

    if (is_draft !== undefined) {
      sql += ' AND is_draft = ?';
      params.push(is_draft === '1' || is_draft === 'true' ? 1 : 0);
    }

    if (date) {
      sql += ' AND date(entry_date) = date(?)';
      params.push(date);
    }

    if (search) {
      sql += ' AND (title LIKE ? OR content LIKE ?)';
      params.push(`%${search}%`, `%${search}%`);
    }

    sql += ' ORDER BY entry_date DESC';

    const entries = await all(sql, params);

    // Attach shared_with IDs if any
    for (const entry of entries) {
      const shares = await all(
        `SELECT js.shared_with_user_id, u.username, u.display_name, u.avatar_url
         FROM journal_shares js
         JOIN users u ON js.shared_with_user_id = u.id
         WHERE js.entry_id = ?`,
        [entry.id]
      );
      entry.shared_with = shares;
    }

    await attachJournalReactions(entries, currentUserId);
    return res.status(200).json({ entries });
  } catch (error) {
    next(error);
  }
};

const getSharedWithMe = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    // Ephemeral 24-hour cutoff: shared thoughts automatically expire after 24 hours
    const cutoffDate = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();

    // A user can see thoughts/journal entries from others if:
    // 1. Author shared specifically with this user (in journal_shares)
    // OR
    // 2. Author set sharing_type = 'friends' AND currentUserId is an accepted companion of author
    // OR
    // 3. Current user shared the thought with friends or selected companions
    // AND the thought was shared within the last 24 hours
    const sql = `
      SELECT DISTINCT j.*,
             u.id AS author_id,
             u.username AS author_username,
             u.display_name AS author_display_name,
             u.avatar_url AS author_avatar_url
      FROM journal_entries j
      JOIN users u ON j.user_id = u.id
      LEFT JOIN journal_shares js ON j.id = js.entry_id
      WHERE j.is_draft = 0
        AND j.created_at >= ?
        AND (
          (js.shared_with_user_id = ?)
          OR
          (j.sharing_type = 'friends' AND (
            j.user_id IN (SELECT companion_id FROM companions WHERE user_id = ?)
            OR
            j.user_id IN (SELECT user_id FROM companions WHERE companion_id = ?)
          ))
          OR
          (j.user_id = ? AND j.sharing_type IN ('friends', 'selected'))
        )
      ORDER BY j.entry_date DESC
    `;

    const entries = await all(sql, [cutoffDate, currentUserId, currentUserId, currentUserId, currentUserId]);
    await attachJournalReactions(entries, currentUserId);
    return res.status(200).json({ entries });
  } catch (error) {
    next(error);
  }
};

const getEntryById = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;

    // Check if owner
    let entry = await get(
      `SELECT j.*, u.username AS author_username, u.display_name AS author_display_name, u.avatar_url AS author_avatar_url
       FROM journal_entries j
       JOIN users u ON j.user_id = u.id
       WHERE j.id = ?`,
      [entryId]
    );

    if (!entry) {
      return res.status(404).json({ error: 'Journal entry not found.' });
    }

    const isOwner = entry.user_id === currentUserId;
    if (!isOwner) {
      // Check if shared specifically
      const isSharedSpecifically = await get(
        'SELECT id FROM journal_shares WHERE entry_id = ? AND shared_with_user_id = ?',
        [entryId, currentUserId]
      );

      // Check if shared with friends
      const isCompanion = await get(
        'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
        [currentUserId, entry.user_id]
      );

      const canView = isSharedSpecifically || (entry.sharing_type === 'friends' && isCompanion);

      if (!canView || entry.is_draft === 1) {
        return res.status(403).json({ error: 'This diary reflection is private and not shared with you.' });
      }

      // Check 24-hour expiration for shared thoughts
      const isExpired = new Date(entry.created_at).getTime() < Date.now() - 24 * 60 * 60 * 1000;
      if (isExpired) {
        return res.status(404).json({ error: 'This shared thought has expired after 24 hours.' });
      }
    }

    const shares = await all(
      `SELECT js.shared_with_user_id, u.username, u.display_name, u.avatar_url
       FROM journal_shares js
       JOIN users u ON js.shared_with_user_id = u.id
       WHERE js.entry_id = ?`,
      [entryId]
    );
    entry.shared_with = shares;
    await attachJournalReactions([entry], currentUserId);

    return res.status(200).json({ entry });
  } catch (error) {
    next(error);
  }
};

const createEntry = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { title, content, mood, is_draft, is_private, sharing_type, shared_with_ids, entry_date } = req.body;

    if (!content || !content.trim()) {
      return res.status(400).json({ error: 'Content is required for a diary thought.' });
    }

    let imageUrl = req.body.image_url || null;
    if (req.file) {
      const saved = await storage.saveFile(req.file, 'media');
      imageUrl = saved.url;
    }

    const finalTitle = title && title.trim() ? title.trim() : 'Reflection';
    const eDate = entry_date ? new Date(entry_date).toISOString() : new Date().toISOString();
    const draftVal = is_draft === true || is_draft === 1 || is_draft === '1' ? 1 : 0;
    
    // Normalize sharing type: 'private', 'friends', 'selected'
    let sType = sharing_type || 'private';
    if (!['private', 'friends', 'selected'].includes(sType)) {
      sType = is_private === false || is_private === 0 || is_private === '0' ? 'friends' : 'private';
    }
    const privVal = sType === 'private' ? 1 : 0;

    let parsedSharedWithIds = shared_with_ids;
    if (typeof shared_with_ids === 'string') {
      try {
        parsedSharedWithIds = JSON.parse(shared_with_ids);
      } catch (_) {
        parsedSharedWithIds = shared_with_ids.split(',').map(s => parseInt(s.trim(), 10));
      }
    }

    const result = await run(
      `INSERT INTO journal_entries (user_id, title, content, mood, is_draft, is_private, sharing_type, image_url, entry_date)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [currentUserId, finalTitle, content.trim(), mood || 'Reflective', draftVal, privVal, sType, imageUrl, eDate]
    );

    const entryId = result.lastID;

    // Handle selected friends sharing
    if (sType === 'selected' && Array.isArray(parsedSharedWithIds) && parsedSharedWithIds.length > 0) {
      for (const targetId of parsedSharedWithIds) {
        const friendId = parseInt(targetId, 10);
        if (!isNaN(friendId) && friendId !== currentUserId) {
          await run(
            `INSERT OR IGNORE INTO journal_shares (entry_id, shared_with_user_id) VALUES (?, ?)`,
            [entryId, friendId]
          );

          // Create notification for friend
          const author = await get('SELECT display_name FROM users WHERE id = ?', [currentUserId]);
          await run(
            `INSERT INTO notifications (user_id, type, title, message, reference_id)
             VALUES (?, 'thought_shared', 'Thought Shared With You', ? || ' quietly shared a diary reflection with you.', ?)`,
            [friendId, author?.display_name || 'A friend', entryId]
          );
        }
      }
    } else if (sType === 'friends') {
      // Notify companions of friend-shared thought
      const companions = await all('SELECT companion_id FROM companions WHERE user_id = ?', [currentUserId]);
      const author = await get('SELECT display_name FROM users WHERE id = ?', [currentUserId]);
      for (const comp of companions) {
        await run(
          `INSERT INTO notifications (user_id, type, title, message, reference_id)
           VALUES (?, 'thought_shared', 'New Shared Thought', ? || ' shared a reflection with their circle.', ?)`,
          [comp.companion_id, author?.display_name || 'A friend', entryId]
        );
      }
    }

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [entryId]);
    return res.status(201).json({ message: 'Journal thought saved successfully.', entry });
  } catch (error) {
    next(error);
  }
};

const updateEntry = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;

    const existing = await get('SELECT * FROM journal_entries WHERE id = ? AND user_id = ?', [entryId, currentUserId]);
    if (!existing) {
      return res.status(404).json({ error: 'Journal entry not found or unauthorized.' });
    }

    const { title, content, mood, is_draft, is_private, sharing_type, shared_with_ids, entry_date } = req.body;

    const updatedTitle = title !== undefined ? title.trim() : existing.title;
    const updatedContent = content !== undefined ? content.trim() : existing.content;
    const updatedMood = mood !== undefined ? mood : existing.mood;
    const updatedDraft = is_draft !== undefined ? (is_draft ? 1 : 0) : existing.is_draft;
    
    let sType = sharing_type !== undefined ? sharing_type : existing.sharing_type;
    if (!['private', 'friends', 'selected'].includes(sType)) {
      sType = is_private === false || is_private === 0 || is_private === '0' ? 'friends' : 'private';
    }
    const updatedPriv = sType === 'private' ? 1 : 0;
    const updatedDate = entry_date !== undefined ? new Date(entry_date).toISOString() : existing.entry_date;

    let imageUrl = existing.image_url;
    if (req.file) {
      const saved = await storage.saveFile(req.file, 'media');
      imageUrl = saved.url;
    } else if (req.body.image_url !== undefined) {
      imageUrl = req.body.image_url || null;
    }

    await run(
      `UPDATE journal_entries
       SET title = ?, content = ?, mood = ?, is_draft = ?, is_private = ?, sharing_type = ?, image_url = ?, entry_date = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ? AND user_id = ?`,
      [updatedTitle, updatedContent, updatedMood, updatedDraft, updatedPriv, sType, imageUrl, updatedDate, entryId, currentUserId]
    );

    if (sType === 'selected' && Array.isArray(shared_with_ids)) {
      await run('DELETE FROM journal_shares WHERE entry_id = ?', [entryId]);
      for (const targetId of shared_with_ids) {
        const friendId = parseInt(targetId, 10);
        if (!isNaN(friendId) && friendId !== currentUserId) {
          await run(
            `INSERT OR IGNORE INTO journal_shares (entry_id, shared_with_user_id) VALUES (?, ?)`,
            [entryId, friendId]
          );
        }
      }
    } else if (sType !== 'selected') {
      await run('DELETE FROM journal_shares WHERE entry_id = ?', [entryId]);
    }

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [entryId]);
    return res.status(200).json({ message: 'Journal thought updated.', entry });
  } catch (error) {
    next(error);
  }
};

const shareEntry = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;
    const { sharing_type, shared_with_ids } = req.body;

    const existing = await get('SELECT * FROM journal_entries WHERE id = ? AND user_id = ?', [entryId, currentUserId]);
    if (!existing) {
      return res.status(404).json({ error: 'Journal entry not found or unauthorized.' });
    }

    const sType = ['private', 'friends', 'selected'].includes(sharing_type) ? sharing_type : 'friends';
    const privVal = sType === 'private' ? 1 : 0;

    await run(
      `UPDATE journal_entries SET sharing_type = ?, is_private = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?`,
      [sType, privVal, entryId]
    );

    await run('DELETE FROM journal_shares WHERE entry_id = ?', [entryId]);

    if (sType === 'selected' && Array.isArray(shared_with_ids)) {
      for (const targetId of shared_with_ids) {
        const friendId = parseInt(targetId, 10);
        if (!isNaN(friendId)) {
          await run(
            `INSERT OR IGNORE INTO journal_shares (entry_id, shared_with_user_id) VALUES (?, ?)`,
            [entryId, friendId]
          );
        }
      }
    }

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [entryId]);
    return res.status(200).json({ message: 'Thought sharing preferences updated.', entry });
  } catch (error) {
    next(error);
  }
};

const deleteEntry = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;

    const existing = await get('SELECT * FROM journal_entries WHERE id = ? AND user_id = ?', [entryId, currentUserId]);
    if (!existing) {
      return res.status(404).json({ error: 'Journal entry not found or unauthorized.' });
    }

    await run('DELETE FROM journal_entries WHERE id = ? AND user_id = ?', [entryId, currentUserId]);
    return res.status(200).json({ message: 'Journal entry erased from archive.' });
  } catch (error) {
    next(error);
  }
};

const toggleJournalReaction = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;
    const { reaction_type } = req.body;

    const emoji = (reaction_type || '❤️').trim();
    if (!ALLOWED_REACTION_EMOJIS.includes(emoji)) {
      return res.status(400).json({ error: 'Invalid reaction emoji.' });
    }

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [entryId]);
    if (!entry) {
      return res.status(404).json({ error: 'Journal entry not found.' });
    }

    const existing = await get(
      'SELECT id, reaction_type FROM journal_reactions WHERE entry_id = ? AND user_id = ?',
      [entryId, currentUserId]
    );

    let status = 'added';
    let currentReaction = emoji;

    if (existing) {
      if (existing.reaction_type === emoji) {
        await run('DELETE FROM journal_reactions WHERE id = ?', [existing.id]);
        status = 'removed';
        currentReaction = null;
      } else {
        await run('UPDATE journal_reactions SET reaction_type = ? WHERE id = ?', [emoji, existing.id]);
        status = 'updated';
      }
    } else {
      await run(
        'INSERT INTO journal_reactions (entry_id, user_id, reaction_type) VALUES (?, ?, ?)',
        [entryId, currentUserId, emoji]
      );

      if (entry.user_id !== currentUserId) {
        const actor = await get('SELECT display_name FROM users WHERE id = ?', [currentUserId]);
        await run(
          `INSERT INTO notifications (user_id, type, title, message, reference_id)
           VALUES (?, 'new_reaction', 'Thought Reaction', ?, ?)`,
          [entry.user_id, `${actor ? actor.display_name : 'Someone'} reacted ${emoji} to your thought`, entryId]
        );
      }
    }

    const countsRows = await all(
      'SELECT reaction_type, COUNT(*) AS count FROM journal_reactions WHERE entry_id = ? GROUP BY reaction_type',
      [entryId]
    );
    const reaction_counts = {};
    for (const row of countsRows) {
      reaction_counts[row.reaction_type] = Number(row.count) || 0;
    }

    return res.status(status === 'added' ? 201 : 200).json({
      reaction: currentReaction,
      status,
      reaction_counts,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getEntries,
  getSharedWithMe,
  getEntryById,
  createEntry,
  updateEntry,
  shareEntry,
  deleteEntry,
  toggleJournalReaction,
};
