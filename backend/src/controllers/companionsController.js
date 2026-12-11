const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

const getCompanions = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const companions = await all(
      `SELECT c.id, c.user_id, c.companion_id, c.created_at,
       u.id AS user_pk, u.username, u.email, u.display_name, u.bio, u.avatar_url,
       (SELECT COUNT(*) FROM memories m WHERE m.user_id = u.id AND m.visibility IN ('companions', 'shared')) AS shared_memory_count
       FROM companions c
       JOIN users u ON c.companion_id = u.id
       WHERE c.user_id = ?
       ORDER BY c.created_at DESC`,
      [currentUserId]
    );

    const formatted = await Promise.all(companions.map(async (row) => ({
      id: row.id,
      user_id: row.user_id,
      companion_id: row.companion_id,
      created_at: row.created_at,
      user: {
        id: row.companion_id,
        username: row.username,
        email: row.email,
        display_name: row.display_name,
        bio: row.bio,
        avatar_url: await storage.resolveUrl(row.avatar_url),
        memory_count: row.shared_memory_count,
      },
    })));

    return res.status(200).json({ companions: formatted });
  } catch (error) {
    next(error);
  }
};

const getRequests = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const requests = await all(
      `SELECT cr.*,
       su.username AS sender_username, su.display_name AS sender_display_name, su.avatar_url AS sender_avatar_url,
       ru.username AS receiver_username, ru.display_name AS receiver_display_name, ru.avatar_url AS receiver_avatar_url
       FROM companion_requests cr
       JOIN users su ON cr.sender_id = su.id
       JOIN users ru ON cr.receiver_id = ru.id
       WHERE (cr.receiver_id = ? OR cr.sender_id = ?) AND cr.status = 'pending'
       ORDER BY cr.created_at DESC`,
      [currentUserId, currentUserId]
    );

    const formatted = await Promise.all(requests.map(async (row) => ({
      id: row.id,
      sender_id: row.sender_id,
      receiver_id: row.receiver_id,
      status: row.status,
      created_at: row.created_at,
      sender: {
        id: row.sender_id,
        username: row.sender_username,
        display_name: row.sender_display_name,
        avatar_url: await storage.resolveUrl(row.sender_avatar_url),
      },
      receiver: {
        id: row.receiver_id,
        username: row.receiver_username,
        display_name: row.receiver_display_name,
        avatar_url: await storage.resolveUrl(row.receiver_avatar_url),
      },
    })));

    return res.status(200).json({ requests: formatted });
  } catch (error) {
    next(error);
  }
};

const sendRequest = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { username } = req.body;

    if (!username) {
      return res.status(400).json({ error: 'Target companion username is required.' });
    }

    const cleanUsername = username.trim().toLowerCase();
    const targetUser = await get('SELECT id, display_name FROM users WHERE username = ?', [cleanUsername]);

    if (!targetUser) {
      return res.status(404).json({ error: `No sanctuary user found with username @${cleanUsername}.` });
    }

    if (targetUser.id === currentUserId) {
      return res.status(400).json({ error: 'You cannot add yourself as a companion.' });
    }

    // Check if already companions
    const alreadyCompanion = await get(
      'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
      [currentUserId, targetUser.id]
    );
    if (alreadyCompanion) {
      return res.status(400).json({ error: 'You are already companions with this user.' });
    }

    // Check existing request
    const existingReq = await get(
      'SELECT id, status FROM companion_requests WHERE (sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      [currentUserId, targetUser.id, targetUser.id, currentUserId]
    );

    if (existingReq) {
      if (existingReq.status === 'pending') {
        return res.status(400).json({ error: 'A pending companion request already exists between you.' });
      }
    }

    const result = await run(
      `INSERT INTO companion_requests (sender_id, receiver_id, status)
       VALUES (?, ?, 'pending')
       ON CONFLICT(sender_id, receiver_id) DO UPDATE SET status = 'pending', updated_at = CURRENT_TIMESTAMP`,
      [currentUserId, targetUser.id]
    );

    // Notify receiver
    await run(
      `INSERT INTO notifications (user_id, type, title, message, reference_id)
       VALUES (?, 'companion_request', 'Companion Invitation', ?, ?)`,
      [targetUser.id, `@${req.user.username} invited you to become companions.`, result.lastID]
    );

    return res.status(201).json({ message: 'Companion invitation dispatched.' });
  } catch (error) {
    next(error);
  }
};

const acceptRequest = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const requestId = req.params.id;

    const request = await get(
      'SELECT * FROM companion_requests WHERE id = ? AND receiver_id = ? AND status = \'pending\'',
      [requestId, currentUserId]
    );

    if (!request) {
      return res.status(404).json({ error: 'Companion request not found or not addressed to you.' });
    }

    // Update request status
    await run('UPDATE companion_requests SET status = \'accepted\', updated_at = CURRENT_TIMESTAMP WHERE id = ?', [requestId]);

    // Mark the companion request notification as read so the badge clears
    await run(
      "UPDATE notifications SET is_read = 1 WHERE user_id = ? AND type IN ('companion_request', 'friend_request') AND reference_id = ?",
      [currentUserId, requestId]
    );

    // Establish bidirectional companionship
    await run(
      `INSERT INTO companions (user_id, companion_id) VALUES (?, ?)
       ON CONFLICT(user_id, companion_id) DO NOTHING`,
      [request.sender_id, request.receiver_id]
    );

    await run(
      `INSERT INTO companions (user_id, companion_id) VALUES (?, ?)
       ON CONFLICT(user_id, companion_id) DO NOTHING`,
      [request.receiver_id, request.sender_id]
    );

    // Notify sender that request was accepted
    await run(
      `INSERT INTO notifications (user_id, type, title, message, reference_id)
       VALUES (?, 'request_accepted', 'Companion Request Accepted', ?, ?)`,
      [request.sender_id, `@${req.user.username} accepted your companion invitation.`, currentUserId]
    );

    return res.status(200).json({ message: 'Companion request accepted. Circle formed.' });
  } catch (error) {
    next(error);
  }
};

const rejectRequest = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const requestId = req.params.id;

    const request = await get(
      'SELECT * FROM companion_requests WHERE id = ? AND receiver_id = ? AND status = \'pending\'',
      [requestId, currentUserId]
    );

    if (!request) {
      return res.status(404).json({ error: 'Request not found.' });
    }

    await run('UPDATE companion_requests SET status = \'rejected\', updated_at = CURRENT_TIMESTAMP WHERE id = ?', [requestId]);

    // Mark the companion request notification as read
    await run(
      "UPDATE notifications SET is_read = 1 WHERE user_id = ? AND type IN ('companion_request', 'friend_request') AND reference_id = ?",
      [currentUserId, requestId]
    );

    return res.status(200).json({ message: 'Companion request declined.' });
  } catch (error) {
    next(error);
  }
};

const removeCompanion = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const companionId = req.params.id;

    await run(
      'DELETE FROM companions WHERE (user_id = ? AND companion_id = ?) OR (user_id = ? AND companion_id = ?)',
      [currentUserId, companionId, companionId, currentUserId]
    );

    return res.status(200).json({ message: 'Companion removed from your circle.' });
  } catch (error) {
    next(error);
  }
};

const searchUsers = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const query = req.query.q;

    if (!query || query.trim().length === 0) {
      return res.status(200).json({ users: [] });
    }

    const cleanQuery = query.trim().toLowerCase();
    const users = await all(
      `SELECT id, username, display_name, bio, avatar_url, created_at
       FROM users
       WHERE (username LIKE ? OR display_name LIKE ?) AND id != ?
       LIMIT 20`,
      [`%${cleanQuery}%`, `%${cleanQuery}%`, currentUserId]
    );

    const resolvedUsers = await Promise.all(
      users.map(async (u) => ({ ...u, avatar_url: await storage.resolveUrl(u.avatar_url) }))
    );

    return res.status(200).json({ users: resolvedUsers });
  } catch (error) {
    next(error);
  }
};

const getSharedMemories = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const companionId = req.params.id;

    // Check if companions
    const isCompanion = await get(
      'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
      [currentUserId, companionId]
    );

    if (!isCompanion) {
      return res.status(403).json({ error: 'You are not companions with this user.' });
    }

    const memories = await all(
      `SELECT m.*, u.display_name AS author_display_name, u.username AS author_username, u.avatar_url AS author_avatar_url,
       (SELECT COUNT(*) FROM comments c WHERE c.memory_id = m.id) AS comments_count,
       (SELECT COUNT(*) FROM reactions r WHERE r.memory_id = m.id) AS reactions_count
       FROM memories m
       JOIN users u ON m.user_id = u.id
       WHERE m.user_id = ? AND m.visibility IN ('companions', 'shared')
       ORDER BY m.memory_date DESC`,
      [companionId]
    );

    await Promise.all(
      memories.map(async (mem) => {
        const media = await all('SELECT id, url, media_type, caption FROM media WHERE memory_id = ?', [mem.id]);
        mem.media = await Promise.all(
          media.map(async (item) => ({ ...item, url: await storage.resolveUrl(item.url) }))
        );
        mem.author_avatar_url = await storage.resolveUrl(mem.author_avatar_url);
      })
    );

    return res.status(200).json({ memories });
  } catch (error) {
    next(error);
  }
};

const cancelRequest = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const requestId = req.params.id;

    const request = await get(
      'SELECT * FROM companion_requests WHERE id = ? AND sender_id = ? AND status = \'pending\'',
      [requestId, currentUserId]
    );

    if (!request) {
      return res.status(404).json({ error: 'Sent request not found.' });
    }

    await run('DELETE FROM companion_requests WHERE id = ?', [requestId]);
    return res.status(200).json({ message: 'Request cancelled.' });
  } catch (error) {
    next(error);
  }
};

const getUserCircle = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const targetUserId = Number(req.params.id);

    if (targetUserId !== currentUserId) {
      const isCompanion = await get(
        'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
        [currentUserId, targetUserId]
      );
      if (!isCompanion) {
        return res.status(403).json({ error: 'Connect with this user first to view their circle.' });
      }
    }

    const rows = await all(
      `SELECT u.id, u.username, u.display_name, u.bio, u.avatar_url, u.created_at
       FROM companions c
       JOIN users u ON c.companion_id = u.id
       WHERE c.user_id = ?
       ORDER BY u.display_name ASC`,
      [targetUserId]
    );

    const myCompanions = await all(
      'SELECT companion_id FROM companions WHERE user_id = ?',
      [currentUserId]
    );
    const myFriendIds = new Set(myCompanions.map((r) => Number(r.companion_id)));

    const pendingReqs = await all(
      `SELECT sender_id, receiver_id FROM companion_requests
       WHERE status = 'pending' AND (sender_id = ? OR receiver_id = ?)`,
      [currentUserId, currentUserId]
    );
    const sentToIds = new Set(
      pendingReqs.filter((r) => Number(r.sender_id) === currentUserId).map((r) => Number(r.receiver_id))
    );
    const receivedFromIds = new Set(
      pendingReqs.filter((r) => Number(r.receiver_id) === currentUserId).map((r) => Number(r.sender_id))
    );

    const circle = await Promise.all(
      rows.map(async (u) => {
        const uid = Number(u.id);
        let relationship_status = 'none';
        if (uid === currentUserId) {
          relationship_status = 'self';
        } else if (myFriendIds.has(uid)) {
          relationship_status = 'friend';
        } else if (sentToIds.has(uid)) {
          relationship_status = 'request_sent';
        } else if (receivedFromIds.has(uid)) {
          relationship_status = 'request_received';
        }

        return {
          ...u,
          avatar_url: await storage.resolveUrl(u.avatar_url),
          relationship_status,
        };
      })
    );

    return res.status(200).json({ circle });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  cancelRequest,
  getCompanions,
  getRequests,
  sendRequest,
  acceptRequest,
  rejectRequest,
  removeCompanion,
  searchUsers,
  getSharedMemories,
  getUserCircle,
};
