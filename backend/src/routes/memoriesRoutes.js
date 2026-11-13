const express = require('express');
const router = express.Router();
const memoriesController = require('../controllers/memoriesController');
const interactionsController = require('../controllers/interactionsController');
const authMiddleware = require('../middleware/auth');
const upload = require('../middleware/upload');

router.use(authMiddleware);

// Memories CRUD
router.get('/', memoriesController.getMemories);
router.post('/', upload.array('media', 10), memoriesController.createMemory);
router.get('/:id', memoriesController.getMemoryById);
router.put('/:id', memoriesController.updateMemory);
router.delete('/:id', memoriesController.deleteMemory);

// Comments
router.get('/:id/comments', interactionsController.getComments);
router.post('/:id/comments', interactionsController.addComment);
router.delete('/:id/comments/:commentId', interactionsController.deleteComment);

// Reactions
router.post('/:id/reactions', interactionsController.toggleReaction);

module.exports = router;
