const express = require('express');
const locationController = require('../controllers/locationController');
const { authenticate } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/business', locationController.getBusinessLocation);

router.use(authenticate);
router.get('/address', locationController.getUserAddresses);
router.post('/address', locationController.addAddress);
router.delete('/address/:id', locationController.deleteAddress);
router.post('/pickup', locationController.confirmPickupLocation);

module.exports = router;
