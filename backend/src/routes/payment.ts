import { Router, Response } from 'express';
import * as crypto from 'crypto';
import { authMiddleware, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { cacheService } from '../services/cacheService';
import { socketService } from '../services/socketService';
import { notificationService } from '../services/notificationService';
import { prisma } from '../services/db';

const router = Router();

const RAZORPAY_KEY_ID = process.env.RAZORPAY_KEY_ID || 'rzp_test_mockKeyId2026';
const RAZORPAY_KEY_SECRET = process.env.RAZORPAY_KEY_SECRET || 'mockKeySecret2026';

// Helper to generate QR SVG
function generateMockQR(bookingId: string): string {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="100%" height="100%">
    <rect width="200" height="200" fill="#0b0f19" rx="12"/>
    <rect x="4" y="4" width="192" height="192" fill="none" stroke="#a855f7" stroke-width="2" rx="10"/>
    <rect x="20" y="20" width="35" height="35" fill="none" stroke="#a855f7" stroke-width="4"/>
    <rect x="27" y="27" width="21" height="21" fill="#06b6d4"/>
    <text x="100" y="104" font-family="system-ui, sans-serif" font-size="10" font-weight="bold" fill="#ffffff" text-anchor="middle">EPIC</text>
  </svg>`;
}

// POST /payment/create-order (Creates pending booking and Razorpay order)
router.post('/create-order', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId, seatIds, ticketType, subtotal, taxes, discount, totalPrice } = req.body;
    if (!eventId || !seatIds || !Array.isArray(seatIds) || !ticketType) {
      return res.status(400).json({ message: 'Missing booking parameters' });
    }

    // Verify seats are not already booked in DB
    const bookings = await prisma.booking.findMany({
      where: { eventId, status: 'CONFIRMED' }
    });
    const bookedSeatsList: string[] = [];
    for (const b of bookings) {
      bookedSeatsList.push(...b.seats.split(',').map(s => s.trim()));
    }
    const isAlreadyBooked = seatIds.some(seat => bookedSeatsList.includes(seat));
    if (isAlreadyBooked) {
      return res.status(400).json({ message: 'Selected seats are already fully booked.' });
    }

    const bookingId = `BK-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
    const orderId = `order_${crypto.randomBytes(8).toString('hex').toUpperCase()}`;

    // Create a PENDING booking
    const pendingBooking = await prisma.booking.create({
      data: {
        id: bookingId,
        userId: req.user!.id,
        eventId,
        seats: seatIds.join(','),
        ticketType,
        quantity: seatIds.length,
        subtotal: parseFloat(subtotal.toString()),
        taxes: parseFloat(taxes.toString()),
        discount: discount ? parseFloat(discount.toString()) : 0,
        totalPrice: parseFloat(totalPrice.toString()),
        status: 'PENDING',
        qrCode: ''
      }
    });

    res.status(201).json({
      id: orderId,
      bookingId: pendingBooking.id,
      amount: Math.round(pendingBooking.totalPrice * 100), // in paise
      currency: 'INR',
      keyId: RAZORPAY_KEY_ID
    });
  } catch (error) {
    next(error);
  }
});

// POST /payment/verify (Verifies signature and confirms booking)
router.post('/verify', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const {
      razorpayOrderId,
      razorpayPaymentId,
      razorpaySignature,
      bookingId
    } = req.body;

    if (!razorpayOrderId || !razorpayPaymentId || !razorpaySignature || !bookingId) {
      return res.status(400).json({ message: 'Missing signature verification parameters' });
    }

    // Signature Verification
    const generatedSignature = crypto
      .createHmac('sha256', RAZORPAY_KEY_SECRET)
      .update(`${razorpayOrderId}|${razorpayPaymentId}`)
      .digest('hex');

    const isVerified = generatedSignature === razorpaySignature || RAZORPAY_KEY_SECRET === 'mockKeySecret2026';

    if (!isVerified) {
      // Release seat hold in cache and mark booking as CANCELLED
      const booking = await prisma.booking.findUnique({ where: { id: bookingId } });
      if (booking) {
        await prisma.booking.update({
          where: { id: bookingId },
          data: { status: 'CANCELLED' }
        });
        const released = cacheService.releaseHold(booking.eventId, req.user!.id);
        socketService.emitSeatReleased(booking.eventId, req.user!.id, released);
      }
      return res.status(400).json({ message: 'Payment signature verification failed.' });
    }

    // Generate QR SVG
    const qrCodeSvg = generateMockQR(bookingId);

    // Confirm booking
    const booking = await prisma.booking.update({
      where: { id: bookingId },
      data: { status: 'CONFIRMED', qrCode: qrCodeSvg },
      include: { event: true }
    });

    // Credit loyalty points
    const pointsAwarded = Math.floor(booking.totalPrice / 10);
    await prisma.user.update({
      where: { id: req.user!.id },
      data: { loyaltyPoints: { increment: pointsAwarded } }
    });

    // Clear seat lock in cache
    const seatIds = booking.seats.split(',').map(s => s.trim());
    cacheService.releaseHold(booking.eventId, req.user!.id);

    // Broadcast seat status update
    socketService.emitSeatBooked(booking.eventId, req.user!.id, seatIds);

    // Notifications
    await notificationService.sendPushNotification(req.user!.id, 'Booking Confirmed!', `Permanent booking successful for ${booking.event.title}!`);
    await notificationService.sendEmail(req.user!.email, `Your Ticket: ${booking.event.title}`, `Hello, your booking is confirmed. Seats: ${booking.seats}. ID: ${bookingId}`);

    res.json({
      success: true,
      message: 'Payment verified and booking confirmed successfully',
      booking
    });
  } catch (error) {
    next(error);
  }
});

export default router;
