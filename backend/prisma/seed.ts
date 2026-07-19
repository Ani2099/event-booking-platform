import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('Cleaning database...');
  await prisma.booking.deleteMany();
  await prisma.review.deleteMany();
  await prisma.hold.deleteMany();
  await prisma.seatLayout.deleteMany();
  await prisma.event.deleteMany();
  await prisma.venue.deleteMany();
  await prisma.category.deleteMany();
  await prisma.coupon.deleteMany();
  await prisma.user.deleteMany();

  console.log('Seeding database...');

  // 1. Create Users
  const salt = bcrypt.genSaltSync(10);
  const passwordHash = bcrypt.hashSync('password123', salt);

  const admin = await prisma.user.upsert({
    where: { email: 'admin@epicpass.com' },
    update: {},
    create: {
      email: 'admin@epicpass.com',
      passwordHash,
      name: 'Super Admin',
      role: 'ADMIN',
      loyaltyPoints: 1200
    }
  });

  const organizer = await prisma.user.upsert({
    where: { email: 'organizer@liveevents.com' },
    update: {},
    create: {
      email: 'organizer@liveevents.com',
      passwordHash,
      name: 'Live Events Org',
      role: 'ORGANIZER',
      loyaltyPoints: 500
    }
  });

  const regularUser = await prisma.user.upsert({
    where: { email: 'user@gmail.com' },
    update: {},
    create: {
      email: 'user@gmail.com',
      passwordHash,
      name: 'John Doe',
      role: 'USER',
      loyaltyPoints: 200
    }
  });

  console.log('Users seeded:', { admin: admin.email, organizer: organizer.email, user: regularUser.email });

  // 2. Create Categories
  const categoriesData = [
    { name: 'Concerts', icon: 'Music' },
    { name: 'Sports', icon: 'Trophy' },
    { name: 'Comedy', icon: 'Laugh' },
    { name: 'Movies', icon: 'Film' },
    { name: 'Workshops', icon: 'BookOpen' },
    { name: 'Conferences', icon: 'Presentation' },
    { name: 'Festivals', icon: 'Sparkles' }
  ];

  const categoriesMap: Record<string, any> = {};
  for (const cat of categoriesData) {
    const created = await prisma.category.upsert({
      where: { name: cat.name },
      update: {},
      create: cat
    });
    categoriesMap[cat.name] = created;
  }
  console.log('Categories seeded.');

  // 3. Create Venues
  const venuesData = [
    { name: 'Chinnaswamy Cricket Stadium', address: 'Mahatma Gandhi Rd, Bangalore, KA 560001', latitude: 12.9784, longitude: 77.5994, capacity: 40000 },
    { name: 'Nesco Exhibition Center', address: 'Western Express Hwy, Goregaon, Mumbai, MH 400063', latitude: 19.1518, longitude: 72.8569, capacity: 15000 },
    { name: 'PVR IMAX Koramangala', address: 'Forum Mall, Hosur Rd, Bangalore, KA 560095', latitude: 12.9347, longitude: 77.6113, capacity: 450 },
    { name: 'That Comedy Club', address: 'Koramangala 5th Block, Bangalore, KA 560095', latitude: 12.9343, longitude: 77.6180, capacity: 250 },
    { name: 'Indira Gandhi Arena', address: 'Indraprastha Estate, New Delhi, DL 110002', latitude: 28.6298, longitude: 77.2514, capacity: 14000 }
  ];

  const venues: any[] = [];
  for (const ven of venuesData) {
    const created = await prisma.venue.create({
      data: ven
    });
    venues.push(created);
  }
  console.log('Venues seeded.');

  // 4. Create Events
  const ticketTypesMock = JSON.stringify([
    { name: 'VIP', priceMultiplier: 2.0, description: 'Premium front row experience, complimentary refreshments, and priority lounge access' },
    { name: 'Premium', priceMultiplier: 1.5, description: 'Excellent view seats, fast-track entry passes' },
    { name: 'Regular', priceMultiplier: 1.0, description: 'Standard admission seating' },
    { name: 'Student', priceMultiplier: 0.8, description: 'Requires valid student ID card on entry verification' }
  ]);

  const eventsData = [
    {
      title: 'Neon Horizon World Tour: Retro Synthwave Live',
      description: 'Step into the 80s grid with Neon Horizon! Experience an audio-visual masterpiece featuring state-of-the-art laser shows, classic synthesizers, and massive bass drops.',
      coverImage: 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([
        'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&q=80&w=600',
        'https://images.unsplash.com/photo-1501386761578-eac5c94b800a?auto=format&fit=crop&q=80&w=600'
      ]),
      price: 1999.00,
      date: '2026-09-12',
      time: '20:00',
      duration: '3h 00m',
      ageRestriction: '18+',
      languages: 'English',
      facilities: 'Parking, Food Court, First Aid, Beverages',
      categoryId: categoriesMap['Concerts'].id,
      venueId: venues[1].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'T20 Cricket Bash: Bangalore vs Mumbai',
      description: 'The ultimate rivalry resumes! Watch the superstars of Indian cricket clash live at the historic Chinnaswamy Stadium under the lights.',
      coverImage: 'https://images.unsplash.com/photo-1531415074968-036ba1b575da?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([
        'https://images.unsplash.com/photo-1508098682722-e99c43a406b2?auto=format&fit=crop&q=80&w=600'
      ]),
      price: 1200.00,
      date: '2026-10-05',
      time: '19:30',
      duration: '4h 00m',
      ageRestriction: 'All Ages',
      languages: 'English, Hindi',
      facilities: 'Premium Parking, Fast Food Counters, Wheelchair Ramps',
      categoryId: categoriesMap['Sports'].id,
      venueId: venues[0].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'Koramangala Stand-up Showcase',
      description: 'Get ready for a night of non-stop laughter. 5 award-winning comics take the stage at That Comedy Club to discuss dating, tech, and the absurdities of city life.',
      coverImage: 'https://images.unsplash.com/photo-1585699324551-f6c309eed262?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([]),
      price: 499.00,
      date: '2026-08-20',
      time: '21:00',
      duration: '2h 00m',
      ageRestriction: '18+',
      languages: 'English, Hindi',
      facilities: 'Snacks, Drinks Stall, AC, Lounge',
      categoryId: categoriesMap['Comedy'].id,
      venueId: venues[3].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'NextGen AI & Cloud Conference 2026',
      description: 'Join developers, startup founders, and global tech leaders for the premier developer conference in Bangalore.',
      coverImage: 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([
        'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&q=80&w=600'
      ]),
      price: 4999.00,
      date: '2026-11-15',
      time: '09:00',
      duration: '8h 00m',
      ageRestriction: 'All Ages',
      languages: 'English',
      facilities: 'Lunch Buffet, Free Wi-Fi, Charging Booths, Parking',
      categoryId: categoriesMap['Conferences'].id,
      venueId: venues[4].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'A.R. Rahman Live: Sufi & Classical Symphony',
      description: 'Experience an enchanting musical night with the legend A.R. Rahman performing his greatest Sufi and classical hits live with a 50-piece symphony orchestra.',
      coverImage: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([]),
      price: 3499.00,
      date: '2026-12-18',
      time: '18:00',
      duration: '3h 30m',
      ageRestriction: 'All Ages',
      languages: 'Hindi, Tamil',
      facilities: 'VIP Parking, Food stalls, Washrooms, Medical Aid',
      categoryId: categoriesMap['Concerts'].id,
      venueId: venues[1].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'Pro Kabaddi League Final Match',
      description: 'Catch the thrilling finale of the Pro Kabaddi League as the top two raiding and defending teams lock horns for the prestigious trophy.',
      coverImage: 'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([]),
      price: 750.00,
      date: '2026-09-28',
      time: '19:00',
      duration: '2h 15m',
      ageRestriction: 'All Ages',
      languages: 'Hindi, English',
      facilities: 'Food Outlets, Locker Room, Parking',
      categoryId: categoriesMap['Sports'].id,
      venueId: venues[4].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'Indian Food & Craft Beer Festival',
      description: 'Taste the best cuisines and freshly brewed craft beers from top microbreweries across India. Live DJ and acoustic music throughout the weekend.',
      coverImage: 'https://images.unsplash.com/photo-1555244162-803834f70033?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([]),
      price: 600.00,
      date: '2026-10-24',
      time: '12:00',
      duration: '10h 00m',
      ageRestriction: '21+',
      languages: 'English, Hindi',
      facilities: 'Outdoor Seating, Security, Parking, Restrooms',
      categoryId: categoriesMap['Festivals'].id,
      venueId: venues[1].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    },
    {
      title: 'Photography Masterclass: Capturing Urban Landscapes',
      description: 'Learn the advanced concepts of manual camera control, composition, and night urban photography from national award-winning visual artists.',
      coverImage: 'https://images.unsplash.com/photo-1452780212940-6f5c0d14d848?auto=format&fit=crop&q=80&w=1200',
      galleryUrls: JSON.stringify([]),
      price: 1500.00,
      date: '2026-09-05',
      time: '15:00',
      duration: '4h 00m',
      ageRestriction: 'All Ages',
      languages: 'English',
      facilities: 'Reference materials, snacks, Wi-Fi',
      categoryId: categoriesMap['Workshops'].id,
      venueId: venues[4].id,
      organizerId: organizer.id,
      ticketTypes: ticketTypesMock
    }
  ];

  for (const evt of eventsData) {
    const createdEvent = await prisma.event.create({
      data: evt
    });

    // Create a SeatLayout for this event
    await prisma.seatLayout.create({
      data: {
        eventId: createdEvent.id,
        rows: 10,
        cols: 12,
        vipRows: 'A,B',
        premiumRows: 'C,D,E',
        goldRows: 'F,G,H',
        silverRows: 'I,J',
        blockedSeats: 'A-5,B-6,C-1,C-12' // Simulate pre-blocked columns/aisles
      }
    });
  }

  // 5. Create Coupons
  await prisma.coupon.createMany({
    data: [
      { code: 'WELCOME50', discountType: 'PERCENT', discountValue: 50, minOrderValue: 50, maxDiscount: 100, expiresAt: new Date('2027-12-31') },
      { code: 'SUPERDISCOUNT', discountType: 'PERCENT', discountValue: 20, minOrderValue: 10, maxDiscount: 50, expiresAt: new Date('2027-12-31') },
      { code: 'FLAT25', discountType: 'FIXED', discountValue: 25, minOrderValue: 100, maxDiscount: 25, expiresAt: new Date('2027-12-31') }
    ]
  });

  console.log('Coupons seeded.');
  console.log('Seeding completed successfully!');
}

main()
  .catch((e) => {
    console.error('Error during seeding:', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
