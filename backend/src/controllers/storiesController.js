const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

// GET /api/stories — stories from friends (not expired)
const getFriendsStories = async (req, res, next) => {
  try {
    const userId = req.user.id;

    // Get active stories from friends + own
    const stories = await all(
      `SELECT s.*, u.username, u.display_name, u.avatar_url,
        (SELECT 1 FROM story_views sv WHERE sv.story_id = s.id AND sv.viewer_id = ?) AS is_viewed
       FROM stories s
       JOIN users u ON s.user_id = u.id
       WHERE (s.user_id = ? OR s.user_id IN (
           SELECT companion_id FROM companions WHERE user_id = ?
         ))
         AND s.expires_at > CURRENT_TIMESTAMP
       ORDER BY s.created_at DESC`,
      [userId, userId, userId]
    );

    // Group by user
    const grouped = {};
    for (const story of stories) {
      const uid = story.user_id;
      if (!grouped[uid]) {
        grouped[uid] = {
          user: {
            id: uid,
            username: story.username,
            display_name: story.display_name,
            avatar_url: story.avatar_url,
          },
          stories: [],
          has_unseen: false,
        };
      }
      grouped[uid].stories.push(story);
      if (!story.is_viewed) grouped[uid].has_unseen = true;
    }

    const result = Object.values(grouped);
    return res.json({ story_groups: result });
  } catch (err) {
    next(err);
  }
};

// POST /api/stories
const createStory = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const { caption } = req.body;

    if (!req.file) {
      return res.status(400).json({ error: 'Story image is required.' });
    }

    const saved = await storage.saveFile(req.file, 'media');

    // Expires in 24 hours
    const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString();

    const result = await run(
      `INSERT INTO stories (user_id, image_url, caption, expires_at) VALUES (?, ?, ?, ?)`,
      [userId, saved.url, caption || null, expiresAt]
    );

    const story = await get(
      `SELECT s.*, u.username, u.display_name, u.avatar_url
       FROM stories s JOIN users u ON s.user_id = u.id WHERE s.id = ?`,
      [result.lastID]
    );

    return res.status(201).json({ story });
  } catch (err) {
    next(err);
  }
};

// POST /api/stories/:id/view
const markViewed = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const storyId = req.params.id;

    await run(
      `INSERT OR IGNORE INTO story_views (story_id, viewer_id) VALUES (?, ?)`,
      [storyId, userId]
    );

    return res.json({ message: 'Story marked as viewed.' });
  } catch (err) {
    next(err);
  }
};

// DELETE /api/stories/:id
const deleteStory = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const storyId = req.params.id;

    const story = await get('SELECT * FROM stories WHERE id = ?', [storyId]);
    if (!story) return res.status(404).json({ error: 'Story not found.' });
    if (story.user_id !== userId) return res.status(403).json({ error: 'Not authorized.' });

    await storage.deleteFile(story.image_url);
    await run('DELETE FROM stories WHERE id = ?', [storyId]);

    return res.json({ message: 'Story deleted.' });
  } catch (err) {
    next(err);
  }
};

module.exports = { getFriendsStories, createStory, markViewed, deleteStory };
