import { Router, Response } from 'express';
import * as bcrypt from 'bcryptjs';
import * as jwt from 'jsonwebtoken';
import { authMiddleware, requireRole, AuthenticatedRequest } from '../middlewares/authMiddleware';
import { prisma } from '../services/db';

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'super_secret_event_booking_key_2026';

// Admin Login
router.post('/login', async (req, res, next) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Email and password are required' });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const isMatch = bcrypt.compareSync(password, user.passwordHash);
    if (!isMatch) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    if (user.role !== 'ADMIN' && user.role !== 'ORGANIZER') {
      return res.status(403).json({ message: 'Access denied: Insufficient permissions' });
    }

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      user: { id: user.id, email: user.email, name: user.name, role: user.role }
    });
  } catch (error) {
    next(error);
  }
});

// GET /admin/events (Paginated, Searchable, Sorted list)
router.get('/events', authMiddleware, requireRole(['ADMIN', 'ORGANIZER']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const page = parseInt(req.query.page as string) || 1;
    const limit = parseInt(req.query.limit as string) || 10;
    const sortBy = (req.query.sortBy as string) || 'createdAt';
    const sortOrder = (req.query.sortOrder as string) || 'desc';
    const search = (req.query.search as string) || '';

    const skip = (page - 1) * limit;

    const whereClause: any = {};
    if (search) {
      whereClause.OR = [
        { title: { contains: search } },
        { description: { contains: search } }
      ];
    }

    // Organizers can only see their own events
    if (req.user!.role === 'ORGANIZER') {
      whereClause.organizerId = req.user!.id;
    }

    const [events, total] = await prisma.$transaction([
      prisma.event.findMany({
        where: whereClause,
        include: {
          venue: true,
          category: true,
          seatLayouts: true
        },
        orderBy: {
          [sortBy]: sortOrder
        },
        skip,
        take: limit
      }),
      prisma.event.count({ where: whereClause })
    ]);

    res.json({
      events,
      total,
      pages: Math.ceil(total / limit),
      currentPage: page
    });
  } catch (error) {
    next(error);
  }
});

// POST /admin/events (Create Event)
router.post('/events', authMiddleware, requireRole(['ADMIN', 'ORGANIZER']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const {
      title,
      description,
      price,
      date,
      time,
      coverImage,
      galleryUrls,
      venueId,
      categoryId,
      duration,
      ageRestriction,
      languages,
      facilities,
      ticketTypes,
      rows,
      cols
    } = req.body;

    if (!title || !description || price === undefined || !date || !time || !venueId || !categoryId) {
      return res.status(400).json({ message: 'Missing required event fields' });
    }

    const organizerId = req.user!.id;

    const newEvent = await prisma.event.create({
      data: {
        title,
        description,
        coverImage: coverImage || 'https://images.unsplash.com/photo-1501281668745-f7f57925c3b4?auto=format&fit=crop&q=80&w=1200',
        galleryUrls: galleryUrls ? JSON.stringify(galleryUrls) : '[]',
        price: parseFloat(price.toString()),
        date,
        time,
        duration: duration || '2h 00m',
        ageRestriction: ageRestriction || 'All Ages',
        languages: languages || 'English',
        facilities: facilities || 'Restrooms, Parking',
        venueId,
        categoryId,
        organizerId,
        ticketTypes: ticketTypes ? JSON.stringify(ticketTypes) : JSON.stringify([
          { name: 'Regular', priceMultiplier: 1.0, description: 'Standard Entry' }
        ])
      }
    });

    // Create corresponding SeatLayout
    await prisma.seatLayout.create({
      data: {
        eventId: newEvent.id,
        rows: parseInt((rows || 10).toString()),
        cols: parseInt((cols || 12).toString()),
        vipRows: 'A,B',
        premiumRows: 'C,D,E',
        goldRows: 'F,G,H',
        silverRows: 'I,J',
        blockedSeats: ''
      }
    });

    res.status(201).json(newEvent);
  } catch (error) {
    next(error);
  }
});

// PUT /admin/events/:id (Edit Event)
router.put('/events/:id', authMiddleware, requireRole(['ADMIN', 'ORGANIZER']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id } = req.params;
    const event = await prisma.event.findUnique({ where: { id } });
    if (!event) {
      return res.status(404).json({ message: 'Event not found' });
    }

    // Check ownership for Organizers
    if (req.user!.role === 'ORGANIZER' && event.organizerId !== req.user!.id) {
      return res.status(403).json({ message: 'Access denied: You do not own this event' });
    }

    const {
      title,
      description,
      price,
      date,
      time,
      coverImage,
      galleryUrls,
      venueId,
      categoryId,
      duration,
      ageRestriction,
      languages,
      facilities,
      ticketTypes,
      rows,
      cols
    } = req.body;

    const updatedEvent = await prisma.event.update({
      where: { id },
      data: {
        title: title !== undefined ? title : event.title,
        description: description !== undefined ? description : event.description,
        coverImage: coverImage !== undefined ? coverImage : event.coverImage,
        galleryUrls: galleryUrls !== undefined ? JSON.stringify(galleryUrls) : event.galleryUrls,
        price: price !== undefined ? parseFloat(price.toString()) : event.price,
        date: date !== undefined ? date : event.date,
        time: time !== undefined ? time : event.time,
        duration: duration !== undefined ? duration : event.duration,
        ageRestriction: ageRestriction !== undefined ? ageRestriction : event.ageRestriction,
        languages: languages !== undefined ? languages : event.languages,
        facilities: facilities !== undefined ? facilities : event.facilities,
        venueId: venueId !== undefined ? venueId : event.venueId,
        categoryId: categoryId !== undefined ? categoryId : event.categoryId,
        ticketTypes: ticketTypes !== undefined ? JSON.stringify(ticketTypes) : event.ticketTypes
      }
    });

    if (rows !== undefined || cols !== undefined) {
      const layout = await prisma.seatLayout.findUnique({ where: { eventId: id } });
      if (layout) {
        await prisma.seatLayout.update({
          where: { id: layout.id },
          data: {
            rows: rows !== undefined ? parseInt(rows.toString()) : layout.rows,
            cols: cols !== undefined ? parseInt(cols.toString()) : layout.cols
          }
        });
      }
    }

    res.json(updatedEvent);
  } catch (error) {
    next(error);
  }
});

// DELETE /admin/events/:id (Delete Event)
router.delete('/events/:id', authMiddleware, requireRole(['ADMIN', 'ORGANIZER']), async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { id } = req.params;
    const event = await prisma.event.findUnique({ where: { id } });
    if (!event) {
      return res.status(404).json({ message: 'Event not found' });
    }

    // Check ownership for Organizers
    if (req.user!.role === 'ORGANIZER' && event.organizerId !== req.user!.id) {
      return res.status(403).json({ message: 'Access denied: You do not own this event' });
    }

    await prisma.event.delete({ where: { id } });
    res.json({ message: 'Event deleted successfully' });
  } catch (error) {
    next(error);
  }
});

export default router;
