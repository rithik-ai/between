const { get, all, run } = require('../config/database');

const getNotifications = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const notifications = await all(
      'SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 50',
      [currentUserId]
    );

    return res.status(200).json({ notifications });
  } catch (error) {
    next(error);
  }
};

const markAsRead = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const notifId = req.params.id;

    await run('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?', [notifId, currentUserId]);
    return res.status(200).json({ message: 'Notification marked as read.' });
  } catch (error) {
    next(error);
  }
};

const markAllAsRead = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    await run('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [currentUserId]);
    return res.status(200).json({ message: 'All notifications marked as read.' });
  } catch (error) {
    next(error);
  }
};

const clearAll = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    await run('DELETE FROM notifications WHERE user_id = ?', [currentUserId]);
    return res.status(200).json({ message: 'All echoes cleared.' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getNotifications,
  markAsRead,
  markAllAsRead,
  clearAll,
};
