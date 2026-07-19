import { Router, Response } from 'express';
import * as bcrypt from 'bcryptjs';
import * as jwt from 'jsonwebtoken';
import { authMiddleware, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { prisma } from '../services/db';

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'super_secret_event_booking_key_2026';

// Helper to generate access and refresh tokens
function generateTokens(user: { id: string; email: string; role: string }) {
  const accessToken = jwt.sign(
    { id: user.id, email: user.email, role: user.role },
    JWT_SECRET,
    { expiresIn: '15m' } // 15 Minutes Access Token
  );
  
  const refreshToken = jwt.sign(
    { id: user.id, email: user.email, role: user.role, type: 'refresh' },
    JWT_SECRET,
    { expiresIn: '7d' } // 7 Days Refresh Token
  );

  return { token: accessToken, refreshToken };
}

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
        loyaltyPoints: 100
      }
    });

    const tokens = generateTokens(user);

    res.status(201).json({
      ...tokens,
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

    const tokens = generateTokens(user);

    res.json({
      ...tokens,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Refresh Token Exchange
router.post('/refresh', async (req, res, next) => {
  try {
    const { refreshToken } = req.body;
    if (!refreshToken) {
      return res.status(400).json({ message: 'Refresh token is required' });
    }

    const decoded = jwt.verify(refreshToken, JWT_SECRET) as any;
    if (!decoded.id || decoded.type !== 'refresh') {
      return res.status(401).json({ message: 'Invalid token type' });
    }

    const user = await prisma.user.findUnique({ where: { id: decoded.id } });
    if (!user) {
      return res.status(401).json({ message: 'User not found' });
    }

    const tokens = generateTokens(user);

    res.json(tokens);
  } catch (error) {
    res.status(401).json({ message: 'Refresh token expired or invalid' });
  }
});

// Password Reset Simulation
router.post('/reset-password', async (req, res, next) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Email and new password are required' });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      return res.status(404).json({ message: 'No user registered with this email address.' });
    }

    const salt = bcrypt.genSaltSync(10);
    const passwordHash = bcrypt.hashSync(password, salt);

    await prisma.user.update({
      where: { email },
      data: { passwordHash }
    });

    res.json({ message: 'Password reset successful!' });
  } catch (error) {
    next(error);
  }
});

// Email Verification Simulation
router.post('/verify-email', async (req, res) => {
  const { email } = req.body;
  if (!email) return res.status(400).json({ message: 'Email is required' });
  console.log(`[Verification] Sent mock verification email to ${email}`);
  res.json({ message: 'Verification link sent to email!' });
});

// Social Login
router.post('/social-login', async (req, res, next) => {
  try {
    const { email, name } = req.body;

    if (!email || !name) {
      return res.status(400).json({ message: 'Missing email or name' });
    }

    let user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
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

    const tokens = generateTokens(user);

    res.json({
      ...tokens,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// OTP Send Simulation
router.post('/otp-send', async (req, res) => {
  const { phone } = req.body;
  if (!phone) {
    return res.status(400).json({ message: 'Phone number is required' });
  }
  console.log(`[OTP Services] Sent verification code 123456 to ${phone}`);
  res.json({ message: 'OTP sent successfully (Code: 123456)' });
});

// OTP Verify Simulation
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

    const tokens = generateTokens(user);

    res.json({
      ...tokens,
      user: { id: user.id, email: user.email, name: user.name, role: user.role, loyaltyPoints: user.loyaltyPoints }
    });
  } catch (error) {
    next(error);
  }
});

// Get Current User Profile (Mapped to /me and /profile)
router.get(['/me', '/profile'], authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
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
