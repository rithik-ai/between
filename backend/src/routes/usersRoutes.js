const express = require('express');
const router = express.Router();
const usersController = require('../controllers/usersController');
const authMiddleware = require('../middleware/auth');
const upload = require('../middleware/upload');

router.use(authMiddleware);

router.get('/me', (req, res, next) => {
  req.params.id = req.user.id;
  usersController.getUserProfile(req, res, next);
});
router.post('/me', upload.single('avatar'), usersController.updateMyProfile);
router.put('/me', upload.single('avatar'), usersController.updateMyProfile);
router.delete('/me', usersController.deleteMyAccount);
router.get('/:id', usersController.getUserProfile);

module.exports = router;
