import { Router } from 'express';
import multer from 'multer';
import { v2 as cloudinary } from 'cloudinary';

const router = Router();

// Configure Multer storage
const storage = multer.memoryStorage();
const upload = multer({ storage });

// Configure Cloudinary API
const useCloudinary = !!(
  process.env.CLOUDINARY_CLOUD_NAME &&
  process.env.CLOUDINARY_API_KEY &&
  process.env.CLOUDINARY_API_SECRET
);

if (useCloudinary) {
  cloudinary.config({
    cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
    api_key: process.env.CLOUDINARY_API_KEY,
    api_secret: process.env.CLOUDINARY_API_SECRET,
  });
  console.log('[Cloudinary] Configured successfully.');
} else {
  console.log('[Cloudinary] Cloud credentials not found. Running upload in mock fallback mode.');
}

// POST /upload (Handles multipart file uploads)
router.post('/', upload.single('image'), async (req: any, res: any, next) => {
  try {
    if (!req.file) {
      return res.json({
        url: 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&q=80&w=1200'
      });
    }

    if (!useCloudinary) {
      return res.json({
        url: 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&q=80&w=1200'
      });
    }

    const uploadStream = cloudinary.uploader.upload_stream(
      { folder: 'event-platform' },
      (error, result) => {
        if (error || !result) {
          console.error('[Cloudinary] Stream upload failed:', error);
          return res.status(500).json({ message: 'Cloudinary stream upload failed.' });
        }
        res.json({ url: result.secure_url });
      }
    );

    uploadStream.end(req.file.buffer);
  } catch (error) {
    next(error);
  }
});

export default router;
