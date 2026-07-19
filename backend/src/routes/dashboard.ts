import { Router, Response } from 'express';
import { PrismaClient } from '@prisma/client';
import { authMiddleware, requireRole, AuthenticatedRequest } from '../middlewares/authMiddleware';

const router = Router();
const prisma = new PrismaClient();

// Organizer metrics
router.get('/organizer', authMiddleware, requireRole(['ORGANIZER', 'ADMIN']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const organizerId = req.user!.id;

    // Get all events owned by organizer
    const events = await prisma.event.findMany({
      where: { organizerId }
    });

    const eventIds = events.map(e => e.id);

    // Sum bookings statistics
    const bookings = await prisma.booking.findMany({
      where: {
        eventId: { in: eventIds },
        status: 'CONFIRMED'
      },
      include: {
        event: { select: { title: true } }
      }
    });

    const totalTicketsSold = bookings.reduce((sum, b) => sum + b.quantity, 0);
    const totalRevenue = bookings.reduce((sum, b) => sum + b.totalPrice, 0);

    // Create a breakdown by event
    const eventSalesBreakdown = events.map(event => {
      const sales = bookings.filter(b => b.eventId === event.id);
      const ticketsCount = sales.reduce((sum, s) => sum + s.quantity, 0);
      const revenue = sales.reduce((sum, s) => sum + s.totalPrice, 0);
      return {
        eventId: event.id,
        title: event.title,
        date: event.date,
        ticketsCount,
        revenue
      };
    });

    res.json({
      metrics: {
        eventsCount: events.length,
        totalTicketsSold,
        totalRevenue
      },
      eventSalesBreakdown,
      recentTransactions: bookings.slice(0, 10)
    });
  } catch (error) {
    next(error);
  }
});

// Admin metrics
router.get('/admin', authMiddleware, requireRole(['ADMIN']), async (req, res, next) => {
  try {
    const totalUsers = await prisma.user.count({ where: { role: 'USER' } });
    const totalOrganizers = await prisma.user.count({ where: { role: 'ORGANIZER' } });
    const totalEvents = await prisma.event.count();
    const confirmedBookings = await prisma.booking.findMany({
      where: { status: 'CONFIRMED' }
    });

    const totalRevenue = confirmedBookings.reduce((sum, b) => sum + b.totalPrice, 0);
    const totalTicketsSold = confirmedBookings.reduce((sum, b) => sum + b.quantity, 0);

    // Generate mock fraud flags based on high cost transactions
    const flaggedTransactions = confirmedBookings
      .filter(b => b.totalPrice > 1200)
      .map(b => ({
        id: b.id,
        userId: b.userId,
        eventId: b.eventId,
        amount: b.totalPrice,
        reason: 'Large ticket transaction size flagged for review',
        severity: 'MEDIUM'
      }));

    res.json({
      metrics: {
        users: totalUsers,
        organizers: totalOrganizers,
        events: totalEvents,
        ticketsSold: totalTicketsSold,
        revenue: totalRevenue
      },
      flaggedTransactions
    });
  } catch (error) {
    next(error);
  }
});

// QR Scanner Simulation check-in
router.post('/organizer/scan', authMiddleware, requireRole(['ORGANIZER', 'ADMIN']), async (req, res, next) => {
  try {
    const { bookingId } = req.body;
    if (!bookingId) {
      return res.status(400).json({ message: 'Booking ID is required' });
    }

    const booking = await prisma.booking.findUnique({
      where: { id: bookingId },
      include: { event: true }
    });

    if (!booking) {
      return res.status(404).json({ message: 'Ticket not found.' });
    }

    if (booking.status === 'CANCELLED') {
      return res.status(400).json({ message: 'Ticket has been cancelled and refunded.' });
    }

    // Success response: Check in completed!
    res.json({
      success: true,
      message: 'Ticket scan verified successfully! Access GRANTED.',
      details: {
        bookingId: booking.id,
        eventTitle: booking.event.title,
        seats: booking.seats,
        ticketType: booking.ticketType,
        quantity: booking.quantity
      }
    });
  } catch (error) {
    next(error);
  }
});

export default router;
