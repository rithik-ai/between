const express = require('express');
const router = express.Router();
const companionsController = require('../controllers/companionsController');
const authMiddleware = require('../middleware/auth');

router.use(authMiddleware);

router.get('/', companionsController.getCompanions);
router.get('/requests', companionsController.getRequests);
router.post('/requests', companionsController.sendRequest);
router.post('/requests/:id/accept', companionsController.acceptRequest);
router.post('/requests/:id/reject', companionsController.rejectRequest);
router.delete('/requests/:id', companionsController.cancelRequest);
router.delete('/:id', companionsController.removeCompanion);

router.get('/search', companionsController.searchUsers);
router.get('/:id/memories', companionsController.getSharedMemories);
router.get('/:id/circle', companionsController.getUserCircle);

module.exports = router;
