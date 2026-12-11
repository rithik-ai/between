const bcrypt = require('bcryptjs');
const { get, run } = require('../config/database');
const storage = require('../config/storage');
const { generateToken } = require('../utils/jwt');

const register = async (req, res, next) => {
  try {
    const { display_name, username, email, password } = req.body;

    if (!display_name || !username || !email || !password) {
      return res.status(400).json({ error: 'All fields (display name, username, email, password) are required.' });
    }

    const cleanUsername = username.trim().toLowerCase();
    const cleanEmail = email.trim().toLowerCase();

    // Check for duplicate username or email in a SINGLE query
    const existing = await get(
      'SELECT id, username, email FROM users WHERE username = ? OR email = ? LIMIT 1',
      [cleanUsername, cleanEmail]
    );
    if (existing) {
      if (existing.username === cleanUsername) {
        return res.status(400).json({ error: 'This username is already claimed in the archive.' });
      }
      return res.status(400).json({ error: 'An archive is already registered with this email address.' });
    }

    // Hash password with bcrypt (10 rounds is fast and secure)
    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(password, salt);

    const result = await run(
      `INSERT INTO users (username, email, password_hash, display_name)
       VALUES (?, ?, ?, ?)`,
      [cleanUsername, cleanEmail, passwordHash, display_name.trim()]
    );

    const userId = result.lastID;
    const user = {
      id: userId,
      username: cleanUsername,
      email: cleanEmail,
      display_name: display_name.trim(),
      bio: null,
      avatar_url: null,
      created_at: new Date().toISOString(),
      memory_count: 0,
      companion_count: 0,
    };

    const token = generateToken({ userId: user.id });

    return res.status(201).json({
      message: 'Sanctuary created successfully.',
      user,
      token,
    });
  } catch (error) {
    next(error);
  }
};

const login = async (req, res, next) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required.' });
    }

    const cleanEmail = email.trim().toLowerCase();
    const user = await get(
      `SELECT id, username, email, password_hash, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = users.id) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = users.id) AS companion_count
       FROM users WHERE email = ?`,
      [cleanEmail]
    );

    if (!user) {
      return res.status(401).json({ error: 'Invalid email or password credentials.' });
    }

    const isMatch = await bcrypt.compare(password, user.password_hash);
    if (!isMatch) {
      return res.status(401).json({ error: 'Invalid email or password credentials.' });
    }

    delete user.password_hash;
    user.avatar_url = await storage.resolveUrl(user.avatar_url);
    const token = generateToken({ userId: user.id });

    return res.status(200).json({
      message: 'Sanctuary unlocked.',
      user,
      token,
    });
  } catch (error) {
    next(error);
  }
};

const getMe = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const user = await get(
      `SELECT id, username, email, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = ?) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = ?) AS companion_count
       FROM users WHERE id = ?`,
      [userId, userId, userId]
    );

    if (user) {
      user.avatar_url = await storage.resolveUrl(user.avatar_url);
    }
    return res.status(200).json({ user });
  } catch (error) {
    next(error);
  }
};

const forgotPassword = async (req, res, next) => {
  try {
    const { email } = req.body;
    if (!email) {
      return res.status(400).json({ error: 'Email is required for password recovery.' });
    }
    const cleanEmail = email.trim().toLowerCase();
    const user = await get('SELECT id, email, display_name FROM users WHERE email = ?', [cleanEmail]);

    return res.status(200).json({
      message: 'If an archive is associated with this email, recovery instructions have been dispatched.',
    });
  } catch (error) {
    next(error);
  }
};

const resetPassword = async (req, res, next) => {
  try {
    const { email, new_password } = req.body;
    if (!email || !new_password) {
      return res.status(400).json({ error: 'Email and new password are required.' });
    }
    if (new_password.length < 6) {
      return res.status(400).json({ error: 'Password must be at least 6 characters long.' });
    }

    const cleanEmail = email.trim().toLowerCase();
    const user = await get('SELECT id FROM users WHERE email = ?', [cleanEmail]);
    if (!user) {
      return res.status(404).json({ error: 'No sanctuary found for this email address.' });
    }

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(new_password, salt);

    await run('UPDATE users SET password_hash = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [passwordHash, user.id]);

    return res.status(200).json({ message: 'Sanctuary password updated successfully. You may now log in.' });
  } catch (error) {
    next(error);
  }
};

const logout = async (req, res) => {
  return res.status(200).json({ message: 'Session concluded.' });
};

module.exports = {
  register,
  login,
  getMe,
  forgotPassword,
  resetPassword,
  logout,
};
