import { Router, Response } from 'express';
import { PrismaClient } from '@prisma/client';
import { authMiddleware, requireRole, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { aiService } from '../services/aiService';
import { cacheService } from '../services/cacheService';
import { realTimeBus } from '../services/eventBus';

const router = Router();
const prisma = new PrismaClient();

// Get Categories
router.get('/categories', async (req, res, next) => {
  try {
    const categories = await prisma.category.findMany();
    res.json(categories);
  } catch (error) {
    next(error);
  }
});

// Get Venues
router.get('/venues', async (req, res, next) => {
  try {
    const venues = await prisma.venue.findMany();
    res.json(venues);
  } catch (error) {
    next(error);
  }
});

// Get list of events with advanced filtering
router.get('/', async (req, res, next) => {
  try {
    const { keyword, category, location, date, minPrice, maxPrice, sortBy } = req.query;

    const whereClause: any = {};

    if (keyword) {
      whereClause.OR = [
        { title: { contains: String(keyword) } },
        { description: { contains: String(keyword) } }
      ];
    }

    if (category) {
      whereClause.categoryId = String(category);
    }

    if (location) {
      whereClause.venue = {
        OR: [
          { name: { contains: String(location) } },
          { address: { contains: String(location) } }
        ]
      };
    }

    if (date) {
      // Simple date starts-with checking for SQLite strings
      whereClause.date = { contains: String(date) };
    }

    if (minPrice || maxPrice) {
      whereClause.price = {};
      if (minPrice) whereClause.price.gte = parseFloat(String(minPrice));
      if (maxPrice) whereClause.price.lte = parseFloat(String(maxPrice));
    }

    let orderByClause: any = { createdAt: 'desc' };
    if (sortBy === 'price_asc') {
      orderByClause = { price: 'asc' };
    } else if (sortBy === 'price_desc') {
      orderByClause = { price: 'desc' };
    } else if (sortBy === 'date') {
      orderByClause = { date: 'asc' };
    }

    const events = await prisma.event.findMany({
      where: whereClause,
      include: {
        venue: true,
        category: true
      },
      orderBy: orderByClause
    });

    res.json(events);
  } catch (error) {
    next(error);
  }
});

// Get single event details with seat layout and reviews
router.get('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const event = await prisma.event.findUnique({
      where: { id },
      include: {
        venue: true,
        category: true,
        seatLayouts: true,
        bookings: true,
        reviews: {
          include: {
            user: {
              select: { name: true }
            }
          },
          orderBy: { createdAt: 'desc' }
        }
      }
    });

    if (!event) {
      return res.status(404).json({ message: 'Event not found' });
    }

    res.json(event);
  } catch (error) {
    next(error);
  }
});

// SSE Stream for Real-time Seat Status Updates
router.get('/:id/seat-status-stream', async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id: eventId } = req.params;

    // Verify Event Exists
    const eventExists = await prisma.event.findUnique({ where: { id: eventId } });
    if (!eventExists) {
      return res.status(404).json({ message: 'Event not found' });
    }

    // Set headers for Server-Sent Events (SSE)
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');
    res.flushHeaders(); // Establish the connection immediately

    // Send seat data function
    const sendSeatStatus = async () => {
      try {
        // 1. Get all confirmed bookings for this event
        const bookings = await prisma.booking.findMany({
          where: { eventId, status: 'CONFIRMED' },
          select: { seats: true }
        });

        const bookedSeats: string[] = [];
        for (const b of bookings) {
          if (b.seats) {
            bookedSeats.push(...b.seats.split(',').map(s => s.trim()));
          }
        }

        // 2. Get active seat holds from cacheService
        const heldSeats = cacheService.getHeldSeatsForEvent(eventId);

        // 3. Write data to stream
        res.write(`data: ${JSON.stringify({ bookedSeats, heldSeats })}\n\n`);
      } catch (err) {
        console.error('Error fetching real-time seat status:', err);
      }
    };

    // Send initial status immediately
    await sendSeatStatus();

    // Setup listener on the Event Bus
    const updateListener = async () => {
      await sendSeatStatus();
    };

    realTimeBus.on(`update:${eventId}`, updateListener);

    // If client closes connection, remove listener
    req.on('close', () => {
      realTimeBus.removeListener(`update:${eventId}`, updateListener);
    });
  } catch (error) {
    next(error);
  }
});

// AI Description Generator Helper
router.post('/ai-description', authMiddleware, requireRole(['ORGANIZER', 'ADMIN']), async (req, res, next) => {
  try {
    const { title, category } = req.body;
    if (!title || !category) {
      return res.status(400).json({ message: 'Title and category name are required' });
    }

    const desc = await aiService.generateEventDescription(title, category);
    res.json({ description: desc });
  } catch (error) {
    next(error);
  }
});

// Create a new Event (Organizer / Admin)
router.post('/', authMiddleware, requireRole(['ORGANIZER', 'ADMIN']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const {
      title,
      description,
      coverImage,
      galleryUrls,
      price,
      date,
      time,
      duration,
      ageRestriction,
      languages,
      facilities,
      venueId,
      categoryId,
      ticketTypes
    } = req.body;

    if (!title || !description || !price || !date || !time || !venueId || !categoryId) {
      return res.status(400).json({ message: 'Required fields are missing' });
    }

    const newEvent = await prisma.event.create({
      data: {
        title,
        description,
        coverImage: coverImage || 'https://images.unsplash.com/photo-1501281668745-f7f57925c3b4?auto=format&fit=crop&q=80&w=1200',
        galleryUrls: galleryUrls ? JSON.stringify(galleryUrls) : '[]',
        price: parseFloat(price),
        date,
        time,
        duration: duration || '2h 00m',
        ageRestriction: ageRestriction || 'All Ages',
        languages: languages || 'English',
        facilities: facilities || 'Restrooms, Parking',
        venueId,
        categoryId,
        organizerId: req.user!.id,
        ticketTypes: ticketTypes ? JSON.stringify(ticketTypes) : JSON.stringify([
          { name: 'Regular', priceMultiplier: 1.0, description: 'Standard Entry' }
        ])
      }
    });

    // Generate matching SeatLayout
    await prisma.seatLayout.create({
      data: {
        eventId: newEvent.id,
        rows: 8,
        cols: 10,
        vipRows: 'A',
        premiumRows: 'B,C',
        goldRows: 'D,E,F',
        silverRows: 'G,H',
        blockedSeats: ''
      }
    });

    res.status(201).json(newEvent);
  } catch (error) {
    next(error);
  }
});

// Add Review to Event
router.post('/:id/reviews', authMiddleware, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id: eventId } = req.params;
    const { rating, comment } = req.body;

    if (!rating || !comment) {
      return res.status(400).json({ message: 'Rating and comment are required' });
    }

    const newReview = await prisma.review.create({
      data: {
        eventId,
        userId: req.user!.id,
        rating: parseInt(rating),
        comment
      },
      include: {
        user: { select: { name: true } }
      }
    });

    res.status(201).json(newReview);
  } catch (error) {
    next(error);
  }
});

export default router;
