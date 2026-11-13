const { get, all, run } = require('../config/database');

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
    return res.status(200).json({ entries });
  } catch (error) {
    next(error);
  }
};

const getEntryById = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const entryId = req.params.id;

    const entry = await get(
      'SELECT * FROM journal_entries WHERE id = ? AND user_id = ?',
      [entryId, currentUserId]
    );

    if (!entry) {
      return res.status(404).json({ error: 'Journal entry not found or unauthorized.' });
    }

    return res.status(200).json({ entry });
  } catch (error) {
    next(error);
  }
};

const createEntry = async (req, res, next) => {
  try {
    const currentUserId = req.user.id;
    const { title, content, mood, is_draft, is_private, entry_date } = req.body;

    if (!title || !content) {
      return res.status(400).json({ error: 'Title and content are required for a journal entry.' });
    }

    const eDate = entry_date ? new Date(entry_date).toISOString() : new Date().toISOString();
    const draftVal = is_draft === true || is_draft === 1 || is_draft === '1' ? 1 : 0;
    const privVal = is_private === false || is_private === 0 || is_private === '0' ? 0 : 1;

    const result = await run(
      `INSERT INTO journal_entries (user_id, title, content, mood, is_draft, is_private, entry_date)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [currentUserId, title.trim(), content.trim(), mood || 'Reflective', draftVal, privVal, eDate]
    );

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [result.lastID]);
    return res.status(201).json({ message: 'Journal entry preserved in privacy.', entry });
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

    const { title, content, mood, is_draft, is_private, entry_date } = req.body;

    const updatedTitle = title !== undefined ? title.trim() : existing.title;
    const updatedContent = content !== undefined ? content.trim() : existing.content;
    const updatedMood = mood !== undefined ? mood : existing.mood;
    const updatedDraft = is_draft !== undefined ? (is_draft ? 1 : 0) : existing.is_draft;
    const updatedPriv = is_private !== undefined ? (is_private ? 1 : 0) : existing.is_private;
    const updatedDate = entry_date !== undefined ? new Date(entry_date).toISOString() : existing.entry_date;

    await run(
      `UPDATE journal_entries
       SET title = ?, content = ?, mood = ?, is_draft = ?, is_private = ?, entry_date = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ? AND user_id = ?`,
      [updatedTitle, updatedContent, updatedMood, updatedDraft, updatedPriv, updatedDate, entryId, currentUserId]
    );

    const entry = await get('SELECT * FROM journal_entries WHERE id = ?', [entryId]);
    return res.status(200).json({ message: 'Journal entry updated.', entry });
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
    return res.status(200).json({ message: 'Journal entry burned from archive.' });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getEntries,
  getEntryById,
  createEntry,
  updateEntry,
  deleteEntry,
};
