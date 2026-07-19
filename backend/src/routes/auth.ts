import { Router, Response } from 'express';
import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import * as jwt from 'jsonwebtoken';
import { authMiddleware, AuthenticatedRequest } from '../middlewares/authMiddleware';

const router = Router();
const prisma = new PrismaClient();
const JWT_SECRET = process.env.JWT_SECRET || 'super_secret_event_booking_key_2026';

// Sign Up
router.post(['/signup', '/register'], async (req, res, next) => {
  try {
    const { email, password, name, role } = req.body;

    if (!email || !password || !name) {
      return res.status(400).json({ message: 'Missing email, password, or name' });
    }

    const existingUser = await prisma.user.findUnique({ where: { email } });
    if (existingUser) {
      return res.status(400).json({ message: 'User already exists with this email' });
    }

    const salt = bcrypt.genSaltSync(10);
    const passwordHash = bcrypt.hashSync(password, salt);

    const user = await prisma.user.create({
      data: {
        email,
        passwordHash,
        name,
        role: role || 'USER',
        loyaltyPoints: 100 // Welcome reward points
      }
    });

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, JWT_SECRET, { expiresIn: '7d' });

    res.status(201).json({
      token,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Login
router.post('/login', async (req, res, next) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ message: 'Missing email or password' });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const isMatch = bcrypt.compareSync(password, user.passwordHash);
    if (!isMatch) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Social Login Mock (Google/Apple)
router.post('/social-login', async (req, res, next) => {
  try {
    const { email, name, provider, providerId } = req.body;

    if (!email || !name) {
      return res.status(400).json({ message: 'Missing email or name' });
    }

    let user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      // Create user with dummy password
      const dummyPassword = Math.random().toString(36) + 'socialAuth2026';
      const salt = bcrypt.genSaltSync(10);
      const passwordHash = bcrypt.hashSync(dummyPassword, salt);

      user = await prisma.user.create({
        data: {
          email,
          passwordHash,
          name,
          role: 'USER',
          loyaltyPoints: 100
        }
      });
    }

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Phone OTP simulation
router.post('/otp-send', async (req, res) => {
  const { phone } = req.body;
  if (!phone) {
    return res.status(400).json({ message: 'Phone number is required' });
  }
  // Mock sending OTP 123456
  console.log(`[OTP Services] Sent verification code 123456 to ${phone}`);
  res.json({ message: 'OTP sent successfully (Code: 123456)' });
});

router.post('/otp-verify', async (req, res, next) => {
  try {
    const { phone, code } = req.body;
    if (!phone || !code) {
      return res.status(400).json({ message: 'Phone and code are required' });
    }

    if (code !== '123456') {
      return res.status(400).json({ message: 'Invalid verification code' });
    }

    const email = `phone_${phone.replace(/\D/g, '')}@otpauth.com`;
    let user = await prisma.user.findUnique({ where: { email } });

    if (!user) {
      const dummyPassword = Math.random().toString(36) + 'otpAuth2026';
      const salt = bcrypt.genSaltSync(10);
      const passwordHash = bcrypt.hashSync(dummyPassword, salt);

      user = await prisma.user.create({
        data: {
          email,
          passwordHash,
          name: `User ${phone.slice(-4)}`,
          role: 'USER',
          loyaltyPoints: 100
        }
      });
    }

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Get Current User Profile
router.get('/me', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    if (!req.user) return res.status(401).json({ message: 'Unauthorized' });
    const user = await prisma.user.findUnique({
      where: { id: req.user.id },
      select: { id: true, email: true, name: true, role: true, loyaltyPoints: true }
    });
    res.json(user);
  } catch (error) {
    next(error);
  }
});

export default router;
