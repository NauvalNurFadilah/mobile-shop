const express = require('express');
const serviceController = require('../controllers/serviceController');
const { optionalAuth } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/', optionalAuth, serviceController.listServices);
router.get('/clothing-items', serviceController.listClothingItems);

module.exports = router;
