const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

const getUserProfile = async (req, res, next) => {
  try {
    const userId = req.params.id;
    const user = await get(
      `SELECT id, username, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = ? AND visibility IN ('companions', 'shared')) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = ?) AS companion_count
       FROM users WHERE id = ?`,
      [userId, userId, userId]
    );

    if (!user) {
      return res.status(404).json({ error: 'Sanctuary user not found.' });
    }

    user.avatar_url = await storage.resolveUrl(user.avatar_url);
    return res.status(200).json({ user });
  } catch (error) {
    next(error);
  }
};

const updateMyProfile = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { display_name, bio } = req.body;

    let avatarUrl = req.user.avatar_url;

    // Handle avatar upload
    if (req.file) {
      if (avatarUrl) {
        await storage.deleteFile(avatarUrl);
      }
      const saved = await storage.saveFile(req.file, 'avatars');
      avatarUrl = saved.url;
    }

    const updatedDisplayName = display_name !== undefined ? display_name.trim() : req.user.display_name;
    const updatedBio = bio !== undefined ? bio.trim() : req.user.bio;

    await run(
      `UPDATE users
       SET display_name = ?, bio = ?, avatar_url = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ?`,
      [updatedDisplayName, updatedBio, avatarUrl, currentUserId]
    );

    const user = await get(
      `SELECT id, username, email, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = ?) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = ?) AS companion_count
       FROM users WHERE id = ?`,
      [currentUserId, currentUserId, currentUserId]
    );

    if (user) {
      user.avatar_url = await storage.resolveUrl(user.avatar_url);
    }
    return res.status(200).json({ message: 'Profile updated.', user });
  } catch (error) {
    next(error);
  }
};

const deleteMyAccount = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;

    // Delete avatar
    if (req.user.avatar_url) {
      await storage.deleteFile(req.user.avatar_url);
    }

    // Delete media files owned by user
    const mediaItems = await all('SELECT url FROM media WHERE user_id = ?', [currentUserId]);
    for (const m of mediaItems) {
      await storage.deleteFile(m.url);
    }

    // Cascade delete user
    await run('DELETE FROM users WHERE id = ?', [currentUserId]);

    return res.status(200).json({ message: 'Sanctuary account and all personal archives permanently deleted.' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getUserProfile,
  updateMyProfile,
  deleteMyAccount,
};
