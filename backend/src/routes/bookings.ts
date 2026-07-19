import { Router, Response } from 'express';
import { PrismaClient } from '@prisma/client';
import { authMiddleware, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { cacheService } from '../services/cacheService';
import { paymentService } from '../services/paymentService';
import { aiService } from '../services/aiService';
import { notificationService } from '../services/notificationService';
import { realTimeBus } from '../services/eventBus';

const router = Router();
const prisma = new PrismaClient();

// Helper to generate a premium SVG matrix representing a Ticket QR/Barcode
function generateMockQR(bookingId: string, eventTitle: string, seats: string): string {
  // We'll generate an SVG string containing a styling matrix + code pattern
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="100%" height="100%">
    <rect width="200" height="200" fill="#0b0f19" rx="12"/>
    <!-- Border Glow -->
    <rect x="4" y="4" width="192" height="192" fill="none" stroke="url(#qrGlow)" stroke-width="2" rx="10"/>
    
    <!-- QR Finder patterns -->
    <rect x="20" y="20" width="35" height="35" fill="none" stroke="#a855f7" stroke-width="4"/>
    <rect x="27" y="27" width="21" height="21" fill="#06b6d4"/>
    <rect x="32" y="32" width="11" height="11" fill="#ffffff"/>

    <rect x="145" y="20" width="35" height="35" fill="none" stroke="#a855f7" stroke-width="4"/>
    <rect x="152" y="152" width="21" height="21" fill="#06b6d4"/>
    <rect x="157" y="157" width="11" height="11" fill="#ffffff"/>

    <rect x="20" y="145" width="35" height="35" fill="none" stroke="#a855f7" stroke-width="4"/>
    <rect x="27" y="152" width="21" height="21" fill="#06b6d4"/>
    <rect x="32" y="157" width="11" height="11" fill="#ffffff"/>

    <!-- Simulated matrix dots -->
    <g fill="#e2e8f0" opacity="0.85">
      <circle cx="80" cy="30" r="3"/>
      <circle cx="95" cy="30" r="3"/>
      <circle cx="110" cy="30" r="3"/>
      <circle cx="125" cy="30" r="3"/>
      
      <circle cx="70" cy="45" r="3"/>
      <circle cx="85" cy="45" r="3"/>
      <circle cx="100" cy="45" r="3"/>
      <circle cx="115" cy="45" r="3"/>
      <circle cx="130" cy="45" r="3"/>

      <circle cx="70" cy="60" r="3"/>
      <circle cx="85" cy="60" r="3"/>
      <circle cx="100" cy="60" r="3"/>
      <circle cx="115" cy="60" r="3"/>
      <circle cx="130" cy="60" r="3"/>
      <circle cx="145" cy="60" r="3"/>

      <circle cx="30" cy="80" r="3"/>
      <circle cx="45" cy="80" r="3"/>
      <circle cx="60" cy="80" r="3"/>
      <circle cx="75" cy="80" r="3"/>
      <circle cx="90" cy="80" r="3"/>
      <circle cx="105" cy="80" r="3"/>
      <circle cx="120" cy="80" r="3"/>
      <circle cx="135" cy="80" r="3"/>
      <circle cx="150" cy="80" r="3"/>
      <circle cx="165" cy="80" r="3"/>

      <circle cx="30" cy="95" r="3"/>
      <circle cx="55" cy="95" r="3"/>
      <circle cx="80" cy="95" r="3"/>
      <circle cx="105" cy="95" r="3"/>
      <circle cx="130" cy="95" r="3"/>
      <circle cx="155" cy="95" r="3"/>

      <circle cx="30" cy="110" r="3"/>
      <circle cx="45" cy="110" r="3"/>
      <circle cx="60" cy="110" r="3"/>
      <circle cx="75" cy="110" r="3"/>
      <circle cx="90" cy="110" r="3"/>
      <circle cx="105" cy="110" r="3"/>
      <circle cx="120" cy="110" r="3"/>
      <circle cx="135" cy="110" r="3"/>
      <circle cx="150" cy="110" r="3"/>
      <circle cx="165" cy="110" r="3"/>

      <circle cx="70" cy="125" r="3"/>
      <circle cx="85" cy="125" r="3"/>
      <circle cx="100" cy="125" r="3"/>
      <circle cx="115" cy="125" r="3"/>
      <circle cx="130" cy="125" r="3"/>

      <circle cx="70" cy="140" r="3"/>
      <circle cx="85" cy="140" r="3"/>
      <circle cx="100" cy="140" r="3"/>
      <circle cx="115" cy="140" r="3"/>
      <circle cx="130" cy="140" r="3"/>
    </g>

    <!-- Center Logo / Icon backdrop -->
    <rect x="85" y="85" width="30" height="30" rx="6" fill="#1e1b4b" stroke="#06b6d4" stroke-width="2"/>
    <text x="100" y="104" font-family="system-ui, sans-serif" font-size="10" font-weight="bold" fill="#ffffff" text-anchor="middle">EPIC</text>

    <!-- Definitions -->
    <defs>
      <linearGradient id="qrGlow" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#a855f7"/>
        <stop offset="100%" stop-color="#06b6d4"/>
      </linearGradient>
    </defs>
  </svg>`;
}

// Get user's bookings list
router.get('/', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const bookings = await prisma.booking.findMany({
      where: { userId: req.user!.id },
      include: {
        event: {
          include: { venue: true }
        }
      },
      orderBy: { createdAt: 'desc' }
    });
    res.json(bookings);
  } catch (error) {
    next(error);
  }
});

// Hold Seats
router.post('/hold', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId, seatIds } = req.body;
    if (!eventId || !seatIds || !Array.isArray(seatIds)) {
      return res.status(400).json({ message: 'EventId and seatIds array are required' });
    }

    // 1. Verify seats are not already booked in DB
    const bookedSeatsList: string[] = [];
    const confirmedBookings = await prisma.booking.findMany({
      where: { eventId, status: 'CONFIRMED' }
    });
    for (const b of confirmedBookings) {
      bookedSeatsList.push(...b.seats.split(','));
    }

    const overlap = seatIds.some(seat => bookedSeatsList.includes(seat));
    if (overlap) {
      return res.status(400).json({ message: 'Some selected seats are already fully booked.' });
    }

    // 2. Try lock in cache
    const success = cacheService.holdSeats(eventId, seatIds, req.user!.id);
    if (!success) {
      return res.status(400).json({ message: 'Selected seats are currently held by another user. Try again later.' });
    }

    res.json({ message: 'Seats locked successfully for 10 minutes.', seatIds });
  } catch (error) {
    next(error);
  }
});

// Release Hold Manually
router.post('/release', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId } = req.body;
    if (!eventId) {
      return res.status(400).json({ message: 'EventId is required' });
    }
    cacheService.releaseHold(eventId, req.user!.id);
    res.json({ message: 'Seats released successfully.' });
  } catch (error) {
    next(error);
  }
});

// Verify Coupon
router.post('/verify-coupon', async (req, res, next) => {
  try {
    const { code, amount } = req.body;
    if (!code) return res.status(400).json({ message: 'Coupon code required' });

    const coupon = await prisma.coupon.findUnique({ where: { code } });
    if (!coupon || !coupon.isActive || coupon.expiresAt < new Date()) {
      return res.status(400).json({ message: 'Invalid or expired coupon code' });
    }

    if (amount && amount < coupon.minOrderValue) {
      return res.status(400).json({ message: `Min purchase value must be $${coupon.minOrderValue}` });
    }

    res.json(coupon);
  } catch (error) {
    next(error);
  }
});

// Checkout Booking
router.post('/checkout', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId, seatIds, ticketTypeName, couponCode, paymentMethod } = req.body;

    if (!eventId || !seatIds || !Array.isArray(seatIds) || !ticketTypeName || !paymentMethod) {
      return res.status(400).json({ message: 'Missing checkout configuration parameters' });
    }

    // Find Event
    const event = await prisma.event.findUnique({ where: { id: eventId }, include: { venue: true } });
    if (!event) return res.status(404).json({ message: 'Event not found' });

    // Parse ticket multiplier
    const ticketTypesList = JSON.parse(event.ticketTypes);
    const selectedType = ticketTypesList.find((t: any) => t.name === ticketTypeName);
    const multiplier = selectedType ? selectedType.priceMultiplier : 1.0;

    const baseTicketPrice = event.price * multiplier;
    const quantity = seatIds.length;
    const subtotal = baseTicketPrice * quantity;

    // Apply Coupon
    let discount = 0;
    if (couponCode) {
      const coupon = await prisma.coupon.findUnique({ where: { code: couponCode } });
      if (coupon && coupon.isActive && coupon.expiresAt >= new Date() && subtotal >= coupon.minOrderValue) {
        if (coupon.discountType === 'PERCENT') {
          discount = (subtotal * coupon.discountValue) / 100;
          if (discount > coupon.maxDiscount) discount = coupon.maxDiscount;
        } else {
          discount = coupon.discountValue;
        }
      }
    }

    // Tax and fees
    const taxes = parseFloat((subtotal * 0.18).toFixed(2)); // 18% GST/Tax
    const totalPrice = parseFloat((subtotal - discount + taxes).toFixed(2));

    // Fraud check (AI Service)
    const clientIp = req.ip || req.socket.remoteAddress || '127.0.0.1';
    const fraudVerdict = aiService.detectFraud({
      userId: req.user!.id,
      amount: totalPrice,
      quantity,
      ip: clientIp
    });

    if (fraudVerdict.isFlagged) {
      console.log(`[AI FRAUD DETECTED] Blocked checkout for user ${req.user!.id}: ${fraudVerdict.reason}`);
      return res.status(400).json({
        message: 'Security Alert: This transaction was flagged as high-risk. Please contact customer support.',
        code: 'FRAUD_WARNING'
      });
    }

    // Process Payment
    const payment = await paymentService.processPayment(totalPrice, paymentMethod);
    if (!payment.success) {
      return res.status(402).json({ message: 'Payment gateway rejected transaction.' });
    }

    const bookingId = `BK-${Math.random().toString(36).substring(2, 8).toUpperCase()}`;
    const qrCodeSvg = generateMockQR(bookingId, event.title, seatIds.join(','));

    // Save to database
    const booking = await prisma.booking.create({
      data: {
        id: bookingId,
        userId: req.user!.id,
        eventId,
        seats: seatIds.join(','),
        ticketType: ticketTypeName,
        quantity,
        subtotal,
        taxes,
        discount,
        totalPrice,
        status: 'CONFIRMED',
        qrCode: qrCodeSvg
      }
    });

    // Credit loyalty points to user
    const pointsAwarded = Math.floor(totalPrice / 10);
    await prisma.user.update({
      where: { id: req.user!.id },
      data: { loyaltyPoints: { increment: pointsAwarded } }
    });

    // Clear seat hold in cache
    cacheService.releaseHold(eventId, req.user!.id);

    // Trigger Multi-channel notifications
    await notificationService.sendPushNotification(req.user!.id, 'Booking Confirmed!', `You successfully booked ${quantity} seat(s) for ${event.title}.`);
    await notificationService.sendEmail(req.user!.email, `Your Ticket Receipt: ${event.title}`, `Hello, your booking for ${event.title} is confirmed. Seats: ${seatIds.join(', ')}.`);
    await notificationService.sendSMS('9876543210', `Your ticket for ${event.title} is booked! ID: ${bookingId}`);

    res.status(201).json({
      message: 'Booking completed successfully!',
      booking: {
        ...booking,
        event: {
          title: event.title,
          date: event.date,
          time: event.time,
          venue: event.venue
        }
      }
    });
  } catch (error) {
    next(error);
  }
});

// Cancel Ticket
router.post('/:id/cancel', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id } = req.params;
    const booking = await prisma.booking.findUnique({
      where: { id },
      include: { event: true }
    });

    if (!booking || booking.userId !== req.user!.id) {
      return res.status(404).json({ message: 'Booking not found' });
    }

    if (booking.status === 'CANCELLED') {
      return res.status(400).json({ message: 'Ticket is already cancelled.' });
    }

    // Refund process
    await paymentService.refundPayment(`txn_mock_for_${booking.id}`);

    // Update status
    await prisma.booking.update({
      where: { id },
      data: { status: 'CANCELLED' }
    });

    realTimeBus.emit(`update:${booking.eventId}`);

    // Alert user
    await notificationService.sendPushNotification(req.user!.id, 'Ticket Cancelled', `Refund initiated for ${booking.event.title}.`);

    res.json({ message: 'Ticket cancelled and refund initiated successfully.' });
  } catch (error) {
    next(error);
  }
});

// Transfer Ticket to a different user
router.post('/:id/transfer', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id } = req.params;
    const { recipientEmail } = req.body;

    if (!recipientEmail) {
      return res.status(400).json({ message: 'Recipient email is required' });
    }

    const booking = await prisma.booking.findUnique({
      where: { id },
      include: { event: true }
    });

    if (!booking || booking.userId !== req.user!.id) {
      return res.status(404).json({ message: 'Booking not found' });
    }

    const recipient = await prisma.user.findUnique({ where: { email: recipientEmail } });
    if (!recipient) {
      return res.status(400).json({ message: 'Recipient is not registered on this platform.' });
    }

    // Modify Booking Ownership
    await prisma.booking.update({
      where: { id },
      data: { userId: recipient.id }
    });

    // Notify both users
    await notificationService.sendPushNotification(req.user!.id, 'Ticket Transferred', `You successfully sent your ticket for ${booking.event.title} to ${recipientEmail}.`);
    await notificationService.sendPushNotification(recipient.id, 'Ticket Received!', `You received a ticket transfer for ${booking.event.title} from ${req.user!.email}.`);

    res.json({ message: `Ticket successfully transferred to ${recipient.name}.` });
  } catch (error) {
    next(error);
  }
});

export default router;
