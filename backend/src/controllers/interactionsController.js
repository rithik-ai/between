const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

const getComments = async (req, res, next) => {
  try {
    const memoryId = req.params.id;
    const comments = await all(
      `SELECT c.*, u.display_name, u.username, u.avatar_url
       FROM comments c
       JOIN users u ON c.user_id = u.id
       WHERE c.memory_id = ?
       ORDER BY c.created_at ASC`,
      [memoryId]
    );

    const resolvedComments = await Promise.all(
      comments.map(async (c) => ({ ...c, avatar_url: await storage.resolveUrl(c.avatar_url) }))
    );

    return res.status(200).json({ comments: resolvedComments });
  } catch (error) {
    next(error);
  }
};

const addComment = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const memoryId = req.params.id;
    const { content } = req.body;

    if (!content || content.trim().length === 0) {
      return res.status(400).json({ error: 'Comment content cannot be empty.' });
    }

    const memory = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    if (!memory) {
      return res.status(404).json({ error: 'Memory archive entry not found.' });
    }

    // Authorization: owner or companion
    if (memory.user_id !== currentUserId) {
      if (memory.visibility === 'private') {
        return res.status(403).json({ error: 'Private memory cannot receive comments.' });
      }
      const isCompanion = await get('SELECT id FROM companions WHERE user_id = ? AND companion_id = ?', [currentUserId, memory.user_id]);
      if (!isCompanion) {
        return res.status(403).json({ error: 'Must be a companion to comment.' });
      }
    }

    const result = await run(
      'INSERT INTO comments (memory_id, user_id, content) VALUES (?, ?, ?)',
      [memoryId, currentUserId, content.trim()]
    );

    const comment = await get(
      `SELECT c.*, u.display_name, u.username, u.avatar_url
       FROM comments c
       JOIN users u ON c.user_id = u.id
       WHERE c.id = ?`,
      [result.lastID]
    );

    if (comment) {
      comment.avatar_url = await storage.resolveUrl(comment.avatar_url);
    }

    // Notify memory owner if different user
    if (memory.user_id !== currentUserId) {
      await run(
        `INSERT INTO notifications (user_id, type, title, message, reference_id)
         VALUES (?, 'new_comment', 'New Comment', ?, ?)`,
        [memory.user_id, `@${req.user.username} commented on your memory: "${memory.title}"`, memoryId]
      );
    }

    return res.status(201).json({ message: 'Comment shared.', comment });
  } catch (error) {
    next(error);
  }
};

const deleteComment = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { id: memoryId, commentId } = req.params;

    const comment = await get('SELECT * FROM comments WHERE id = ? AND memory_id = ?', [commentId, memoryId]);
    if (!comment) {
      return res.status(404).json({ error: 'Comment not found.' });
    }

    const memory = await get('SELECT user_id FROM memories WHERE id = ?', [memoryId]);

    // Either the author of the comment or the keeper of the memory can delete
    if (comment.user_id !== currentUserId && memory.user_id !== currentUserId) {
      return res.status(403).json({ error: 'You are not authorized to delete this comment.' });
    }

    await run('DELETE FROM comments WHERE id = ?', [commentId]);
    return res.status(200).json({ message: 'Comment removed.' });
  } catch (error) {
    next(error);
  }
};

const toggleReaction = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const memoryId = req.params.id;
    const { reaction_type } = req.body;

    const type = reaction_type || 'heart';

    const memory = await get('SELECT * FROM memories WHERE id = ?', [memoryId]);
    if (!memory) {
      return res.status(404).json({ error: 'Memory not found.' });
    }

    // Check authorization
    if (memory.user_id !== currentUserId && memory.visibility === 'private') {
      return res.status(403).json({ error: 'Unauthorized.' });
    }

    const existingReaction = await get(
      'SELECT id, reaction_type FROM reactions WHERE memory_id = ? AND user_id = ?',
      [memoryId, currentUserId]
    );

    if (existingReaction) {
      if (existingReaction.reaction_type === type) {
        // Toggle off
        await run('DELETE FROM reactions WHERE id = ?', [existingReaction.id]);
        return res.status(200).json({ reaction: null, status: 'removed' });
      } else {
        // Update reaction
        await run('UPDATE reactions SET reaction_type = ? WHERE id = ?', [type, existingReaction.id]);
        return res.status(200).json({ reaction: type, status: 'updated' });
      }
    } else {
      // Add reaction
      await run('INSERT INTO reactions (memory_id, user_id, reaction_type) VALUES (?, ?, ?)', [memoryId, currentUserId, type]);

      // Notify memory owner
      if (memory.user_id !== currentUserId) {
        await run(
          `INSERT INTO notifications (user_id, type, title, message, reference_id)
           VALUES (?, 'new_reaction', 'New Reaction', ?, ?)`,
          [memory.user_id, `@${req.user.username} reacted to your memory: "${memory.title}"`, memoryId]
        );
      }

      return res.status(201).json({ reaction: type, status: 'added' });
    }
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getComments,
  addComment,
  deleteComment,
  toggleReaction,
};
