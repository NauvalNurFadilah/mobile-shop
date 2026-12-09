const fs = require('fs');
const path = require('path');
const multer = require('multer');
const { v4: uuidv4 } = require('uuid');
const { ALLOWED_IMAGE_MIMES } = require('../utils/validators');

const UPLOAD_ROOT = path.resolve(__dirname, '../../uploads');
const SUBDIRS = ['profiles', 'covers', 'community', 'comments', 'payment-proofs', 'payment-qr', 'services', 'orders'];

SUBDIRS.forEach((dir) => {
  const fullPath = path.join(UPLOAD_ROOT, dir);
  if (!fs.existsSync(fullPath)) {
    fs.mkdirSync(fullPath, { recursive: true });
  }
});

const createUploader = (subdir, maxSizeMb = 5) => {
  if (!SUBDIRS.includes(subdir)) {
    throw new Error(`Invalid upload directory: ${subdir}`);
  }

  const storage = multer.diskStorage({
    destination: (_req, _file, cb) => {
      const dest = path.join(UPLOAD_ROOT, subdir);
      if (!fs.existsSync(dest)) {
        fs.mkdirSync(dest, { recursive: true });
      }
      cb(null, dest);
    },
    filename: (_req, file, cb) => {
      const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
      const safeExt = ['.png', '.jpg', '.jpeg', '.webp'].includes(ext) ? ext : '.jpg';
      cb(null, `${uuidv4()}${safeExt}`);
    },
  });

  const fileFilter = (_req, file, cb) => {
    if (ALLOWED_IMAGE_MIMES.includes(file.mimetype)) {
      cb(null, true);
    } else {
      const err = new Error('Only PNG, JPG, JPEG, and WebP image files are allowed.');
      err.statusCode = 400;
      cb(err, false);
    }
  };

  return multer({
    storage,
    fileFilter,
    limits: {
      fileSize: maxSizeMb * 1024 * 1024,
    },
  });
};

const toPublicUploadPath = (subdir, filename) => {
  if (!filename) return null;
  return `/uploads/${subdir}/${filename}`;
};

const removeUploadFile = (publicPath) => {
  if (!publicPath || typeof publicPath !== 'string') return;
  const cleaned = publicPath.replace(/^\/+uploads\//, '');
  const resolved = path.resolve(UPLOAD_ROOT, cleaned);
  if (resolved.startsWith(UPLOAD_ROOT) && fs.existsSync(resolved)) {
    try {
      fs.unlinkSync(resolved);
    } catch (_) {
      // Ignore cleanup errors
    }
  }
};

module.exports = {
  UPLOAD_ROOT,
  createUploader,
  toPublicUploadPath,
  removeUploadFile,
};
