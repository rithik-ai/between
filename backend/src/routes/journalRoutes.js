const express = require('express');
const router = express.Router();
const journalController = require('../controllers/journalController');
const authMiddleware = require('../middleware/auth');

const upload = require('../middleware/upload');

router.use(authMiddleware);

router.get('/', journalController.getEntries);
router.get('/shared', journalController.getSharedWithMe);
router.post('/', upload.single('image'), journalController.createEntry);
router.get('/:id', journalController.getEntryById);
router.put('/:id', upload.single('image'), journalController.updateEntry);
router.delete('/:id', journalController.deleteEntry);
router.post('/:id/share', journalController.shareEntry);
router.post('/:id/reactions', journalController.toggleJournalReaction);

module.exports = router;
