const express = require('express');
const router = express.Router();
const postsController = require('../controllers/postsController');
const authMiddleware = require('../middleware/auth');
const upload = require('../middleware/upload');

router.use(authMiddleware);

router.get('/feed', postsController.getFeed);
router.get('/user/:userId', postsController.getUserPosts);
router.get('/:id', postsController.getPost);
router.post('/', upload.single('image'), postsController.createPost);
router.delete('/:id', postsController.deletePost);
router.post('/:id/like', postsController.toggleLike);
router.get('/:id/comments', postsController.getComments);
router.post('/:id/comments', postsController.addComment);
router.delete('/:id/comments/:commentId', postsController.deleteComment);

module.exports = router;
