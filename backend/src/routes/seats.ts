import { Router, Response } from 'express';
import { authMiddleware, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { cacheService } from '../services/cacheService';
import { socketService } from '../services/socketService';
import { notificationService } from '../services/notificationService';
import { prisma } from '../services/db';

const router = Router();

// Helper to generate a premium SVG matrix representing a Ticket QR/Barcode
function generateMockQR(bookingId: string): string {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="100%" height="100%">
    <rect width="200" height="200" fill="#0b0f19" rx="12"/>
    <rect x="4" y="4" width="192" height="192" fill="none" stroke="#a855f7" stroke-width="2" rx="10"/>
    <rect x="20" y="20" width="35" height="35" fill="none" stroke="#a855f7" stroke-width="4"/>
    <rect x="27" y="27" width="21" height="21" fill="#06b6d4"/>
    <text x="100" y="104" font-family="system-ui, sans-serif" font-size="10" font-weight="bold" fill="#ffffff" text-anchor="middle">EPIC</text>
  </svg>`;
}

// POST /seat/lock (Locks seats for 8 minutes)
router.post('/lock', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId, seatIds } = req.body;
    if (!eventId || !seatIds || !Array.isArray(seatIds)) {
      return res.status(400).json({ message: 'eventId and seatIds array are required' });
    }

    // Check if seats are already booked in DB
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

    // Hold seats for 8 minutes (8 * 60 * 1000 ms)
    const success = cacheService.holdSeats(eventId, seatIds, req.user!.id, 8 * 60 * 1000);
    if (!success) {
      return res.status(400).json({ message: 'Selected seats are temporarily held by another user.' });
    }

    // Broadcast lock status
    socketService.emitSeatLocked(eventId, req.user!.id, seatIds);

    res.json({ message: 'Seats locked successfully for 8 minutes', eventId, seatIds });
  } catch (error) {
    next(error);
  }
});

// POST /seat/release (Releases locked seats)
router.post('/release', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { eventId } = req.body;
    if (!eventId) {
      return res.status(400).json({ message: 'eventId is required' });
    }

    // Release and retrieve seats
    const releasedSeats = cacheService.releaseHold(eventId, req.user!.id);

    if (releasedSeats.length > 0) {
      // Broadcast release status
      socketService.emitSeatReleased(eventId, req.user!.id, releasedSeats);
    }

    res.json({ message: 'Seats released successfully', eventId, releasedSeats });
  } catch (error) {
    next(error);
  }
});

// POST /seat/book (Finalizes booking after payment success)
router.post('/book', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const {
      eventId,
      seatIds,
      ticketType,
      subtotal,
      taxes,
      discount,
      totalPrice,
      paymentMethod
    } = req.body;

    if (!eventId || !seatIds || !Array.isArray(seatIds) || !ticketType) {
      return res.status(400).json({ message: 'Missing booking parameters' });
    }

    const event = await prisma.event.findUnique({ where: { id: eventId } });
    if (!event) return res.status(404).json({ message: 'Event not found' });

    const bookingId = `BK-${Math.random().toString(36).substring(2, 8).toUpperCase()}`;
    const qrCodeSvg = generateMockQR(bookingId);

    const calculatedSubtotal = subtotal !== undefined ? parseFloat(subtotal.toString()) : event.price * seatIds.length;
    const calculatedTaxes = taxes !== undefined ? parseFloat(taxes.toString()) : calculatedSubtotal * 0.18;
    const calculatedTotal = totalPrice !== undefined ? parseFloat(totalPrice.toString()) : (calculatedSubtotal + calculatedTaxes - (discount || 0));

    // Save permanent booking
    const booking = await prisma.booking.create({
      data: {
        id: bookingId,
        userId: req.user!.id,
        eventId,
        seats: seatIds.join(','),
        ticketType,
        quantity: seatIds.length,
        subtotal: calculatedSubtotal,
        taxes: calculatedTaxes,
        discount: discount ? parseFloat(discount.toString()) : 0,
        totalPrice: calculatedTotal,
        status: 'CONFIRMED',
        qrCode: qrCodeSvg
      }
    });

    // Award loyalty points
    const pointsAwarded = Math.floor(calculatedTotal / 10);
    await prisma.user.update({
      where: { id: req.user!.id },
      data: { loyaltyPoints: { increment: pointsAwarded } }
    });

    // Clear seat lock in cache
    cacheService.releaseHold(eventId, req.user!.id);

    // Broadcast booking update
    socketService.emitSeatBooked(eventId, req.user!.id, seatIds);

    // Send push notification & email
    await notificationService.sendPushNotification(req.user!.id, 'Booking Confirmed!', `You successfully booked seats for ${event.title}.`);
    await notificationService.sendEmail(req.user!.email, `Your Ticket: ${event.title}`, `Booking confirmed! Seats: ${seatIds.join(', ')}`);

    res.status(201).json({ message: 'Booking confirmed', booking });
  } catch (error) {
    next(error);
  }
});

// GET /seat/status (Gets current locked/booked seat lists)
router.get('/status', async (req, res, next) => {
  try {
    const eventId = req.query.eventId as string;
    if (!eventId) {
      return res.status(400).json({ message: 'eventId query parameter is required' });
    }

    // 1. Booked seats from DB
    const confirmedBookings = await prisma.booking.findMany({
      where: { eventId, status: 'CONFIRMED' }
    });
    const bookedSeats: string[] = [];
    for (const b of confirmedBookings) {
      if (b.seats) {
        bookedSeats.push(...b.seats.split(',').map(s => s.trim()));
      }
    }

    // 2. Active seat holds from cache
    const heldSeats = cacheService.getHeldSeatsForEvent(eventId);

    res.json({ bookedSeats, heldSeats });
  } catch (error) {
    next(error);
  }
});

export default router;
