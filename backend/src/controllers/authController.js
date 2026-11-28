const bcrypt = require('bcryptjs');
const { get, run } = require('../config/database');
const { generateToken } = require('../utils/jwt');

const register = async (req, res, next) => {
  try {
    const { display_name, username, email, password } = req.body;

    if (!display_name || !username || !email || !password) {
      return res.status(400).json({ error: 'All fields (display name, username, email, password) are required.' });
    }

    const cleanUsername = username.trim().toLowerCase();
    const cleanEmail = email.trim().toLowerCase();

    // Check for duplicate username
    const existingUsername = await get('SELECT id FROM users WHERE username = ?', [cleanUsername]);
    if (existingUsername) {
      return res.status(400).json({ error: 'This username is already claimed in the archive.' });
    }

    // Check for duplicate email
    const existingEmail = await get('SELECT id FROM users WHERE email = ?', [cleanEmail]);
    if (existingEmail) {
      return res.status(400).json({ error: 'An archive is already registered with this email address.' });
    }

    // Hash password with bcrypt
    const salt = await bcrypt.genSalt(12);
    const passwordHash = await bcrypt.hash(password, salt);

    const result = await run(
      `INSERT INTO users (username, email, password_hash, display_name)
       VALUES (?, ?, ?, ?)`,
      [cleanUsername, cleanEmail, passwordHash, display_name.trim()]
    );

    const userId = result.lastID;
    const user = await get(
      `SELECT id, username, email, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = ?) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = ?) AS companion_count
       FROM users WHERE id = ?`,
      [userId, userId, userId]
    );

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
    const userWithHash = await get('SELECT * FROM users WHERE email = ?', [cleanEmail]);

    if (!userWithHash) {
      return res.status(401).json({ error: 'Invalid email or password credentials.' });
    }

    const isMatch = await bcrypt.compare(password, userWithHash.password_hash);
    if (!isMatch) {
      return res.status(401).json({ error: 'Invalid email or password credentials.' });
    }

    const userId = userWithHash.id;
    const user = await get(
      `SELECT id, username, email, display_name, bio, avatar_url, created_at,
       (SELECT COUNT(*) FROM memories WHERE user_id = ?) AS memory_count,
       (SELECT COUNT(*) FROM companions WHERE user_id = ?) AS companion_count
       FROM users WHERE id = ?`,
      [userId, userId, userId]
    );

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

    const salt = await bcrypt.genSalt(12);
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
