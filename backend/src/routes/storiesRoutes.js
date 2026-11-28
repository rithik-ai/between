const express = require('express');
const router = express.Router();
const storiesController = require('../controllers/storiesController');
const authMiddleware = require('../middleware/auth');
const upload = require('../middleware/upload');

router.use(authMiddleware);

router.get('/', storiesController.getFriendsStories);
router.post('/', upload.single('image'), storiesController.createStory);
router.post('/:id/view', storiesController.markViewed);
router.delete('/:id', storiesController.deleteStory);

module.exports = router;
