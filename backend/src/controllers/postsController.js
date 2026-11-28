const { get, all, run } = require('../config/database');
const storage = require('../config/storage');

// GET /api/posts — friend feed
const getFeed = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const page = parseInt(req.query.page) || 1;
    const limit = 20;
    const offset = (page - 1) * limit;

    // Posts from accepted friends + own posts
    const posts = await all(
      `SELECT p.*,
        u.username, u.display_name, u.avatar_url,
        (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS likes_count,
        (SELECT COUNT(*) FROM post_comments pc WHERE pc.post_id = p.id) AS comments_count,
        (SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS is_liked
       FROM posts p
       JOIN users u ON p.user_id = u.id
       WHERE p.user_id = ?
          OR p.user_id IN (
            SELECT companion_id FROM companions WHERE user_id = ?
          )
       ORDER BY p.created_at DESC
       LIMIT ? OFFSET ?`,
      [userId, userId, userId, limit, offset]
    );

    return res.json({ posts, page, hasMore: posts.length === limit });
  } catch (err) {
    next(err);
  }
};

// GET /api/posts/:id
const getPost = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const postId = req.params.id;

    const post = await get(
      `SELECT p.*, u.username, u.display_name, u.avatar_url,
        (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS likes_count,
        (SELECT COUNT(*) FROM post_comments pc WHERE pc.post_id = p.id) AS comments_count,
        (SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS is_liked
       FROM posts p JOIN users u ON p.user_id = u.id
       WHERE p.id = ?`,
      [userId, postId]
    );

    if (!post) return res.status(404).json({ error: 'Post not found.' });

    // Auth check: must be own post or friend
    if (post.user_id !== userId) {
      const isFriend = await get(
        'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
        [userId, post.user_id]
      );
      if (!isFriend) return res.status(403).json({ error: 'Not authorized to view this post.' });
    }

    return res.json({ post });
  } catch (err) {
    next(err);
  }
};

// GET /api/posts/user/:userId — profile posts
const getUserPosts = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const targetUserId = parseInt(req.params.userId);

    if (currentUserId !== targetUserId) {
      const isFriend = await get(
        'SELECT id FROM companions WHERE user_id = ? AND companion_id = ?',
        [currentUserId, targetUserId]
      );
      if (!isFriend) return res.status(403).json({ error: 'Not authorized.' });
    }

    const posts = await all(
      `SELECT p.*, u.username, u.display_name, u.avatar_url,
        (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS likes_count,
        (SELECT COUNT(*) FROM post_comments pc WHERE pc.post_id = p.id) AS comments_count,
        (SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS is_liked
       FROM posts p JOIN users u ON p.user_id = u.id
       WHERE p.user_id = ?
       ORDER BY p.created_at DESC`,
      [currentUserId, targetUserId]
    );

    return res.json({ posts });
  } catch (err) {
    next(err);
  }
};

// POST /api/posts
const createPost = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const { caption } = req.body;
    let imageUrl = null;

    if (req.file) {
      const saved = await storage.saveFile(req.file, 'media');
      imageUrl = saved.url;
    }

    if (!caption && !imageUrl) {
      return res.status(400).json({ error: 'Post must have a caption or image.' });
    }

    const result = await run(
      `INSERT INTO posts (user_id, caption, image_url) VALUES (?, ?, ?)`,
      [userId, caption || null, imageUrl]
    );

    const post = await get(
      `SELECT p.*, u.username, u.display_name, u.avatar_url,
        0 AS likes_count, 0 AS comments_count, 0 AS is_liked
       FROM posts p JOIN users u ON p.user_id = u.id WHERE p.id = ?`,
      [result.lastID]
    );

    return res.status(201).json({ post });
  } catch (err) {
    next(err);
  }
};

// DELETE /api/posts/:id
const deletePost = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const postId = req.params.id;

    const post = await get('SELECT * FROM posts WHERE id = ?', [postId]);
    if (!post) return res.status(404).json({ error: 'Post not found.' });
    if (post.user_id !== userId) return res.status(403).json({ error: 'Not authorized.' });

    if (post.image_url) await storage.deleteFile(post.image_url);
    await run('DELETE FROM posts WHERE id = ?', [postId]);

    return res.json({ message: 'Post deleted.' });
  } catch (err) {
    next(err);
  }
};

// POST /api/posts/:id/like
const toggleLike = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const postId = req.params.id;

    const post = await get('SELECT * FROM posts WHERE id = ?', [postId]);
    if (!post) return res.status(404).json({ error: 'Post not found.' });

    const existing = await get(
      'SELECT id FROM post_likes WHERE post_id = ? AND user_id = ?',
      [postId, userId]
    );

    if (existing) {
      await run('DELETE FROM post_likes WHERE post_id = ? AND user_id = ?', [postId, userId]);

      const count = await get('SELECT COUNT(*) AS cnt FROM post_likes WHERE post_id = ?', [postId]);
      return res.json({ liked: false, likes_count: count.cnt });
    } else {
      await run('INSERT INTO post_likes (post_id, user_id) VALUES (?, ?)', [postId, userId]);

      // Notify post owner if someone else liked
      if (post.user_id !== userId) {
        await run(
          `INSERT INTO notifications (user_id, type, title, message, reference_id)
           VALUES (?, 'post_liked', 'New Like', ?, ?)`,
          [post.user_id, `@${req.user.username} liked your post.`, postId]
        );
      }

      const count = await get('SELECT COUNT(*) AS cnt FROM post_likes WHERE post_id = ?', [postId]);
      return res.json({ liked: true, likes_count: count.cnt });
    }
  } catch (err) {
    next(err);
  }
};

// GET /api/posts/:id/comments
const getComments = async (req, res, next) => {
  try {
    const postId = req.params.id;
    const comments = await all(
      `SELECT pc.*, u.username, u.display_name, u.avatar_url
       FROM post_comments pc JOIN users u ON pc.user_id = u.id
       WHERE pc.post_id = ?
       ORDER BY pc.created_at ASC`,
      [postId]
    );
    return res.json({ comments });
  } catch (err) {
    next(err);
  }
};

// POST /api/posts/:id/comments
const addComment = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const postId = req.params.id;
    const { content } = req.body;

    if (!content || !content.trim()) {
      return res.status(400).json({ error: 'Comment content is required.' });
    }

    const post = await get('SELECT * FROM posts WHERE id = ?', [postId]);
    if (!post) return res.status(404).json({ error: 'Post not found.' });

    const result = await run(
      'INSERT INTO post_comments (post_id, user_id, content) VALUES (?, ?, ?)',
      [postId, userId, content.trim()]
    );

    if (post.user_id !== userId) {
      await run(
        `INSERT INTO notifications (user_id, type, title, message, reference_id)
         VALUES (?, 'post_comment', 'New Comment', ?, ?)`,
        [post.user_id, `@${req.user.username} commented on your post.`, postId]
      );
    }

    const comment = await get(
      `SELECT pc.*, u.username, u.display_name, u.avatar_url
       FROM post_comments pc JOIN users u ON pc.user_id = u.id WHERE pc.id = ?`,
      [result.lastID]
    );

    return res.status(201).json({ comment });
  } catch (err) {
    next(err);
  }
};

// DELETE /api/posts/:id/comments/:commentId
const deleteComment = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const { commentId } = req.params;

    const comment = await get('SELECT * FROM post_comments WHERE id = ?', [commentId]);
    if (!comment) return res.status(404).json({ error: 'Comment not found.' });
    if (comment.user_id !== userId) return res.status(403).json({ error: 'Not authorized.' });

    await run('DELETE FROM post_comments WHERE id = ?', [commentId]);
    return res.json({ message: 'Comment deleted.' });
  } catch (err) {
    next(err);
  }
};

module.exports = {
  getFeed,
  getPost,
  getUserPosts,
  createPost,
  deletePost,
  toggleLike,
  getComments,
  addComment,
  deleteComment,
};
