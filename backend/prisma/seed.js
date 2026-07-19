"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const client_1 = require("@prisma/client");
const bcrypt = require("bcryptjs");
const prisma = new client_1.PrismaClient();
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
    const categoriesMap = {};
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
        { name: 'Madison Square Arena', address: '4 Penn Plaza, New York, NY 10001', latitude: 40.7505, longitude: -73.9934, capacity: 20000 },
        { name: 'Grand Royal Opera House', address: 'Covent Garden, London WC2E 9DD', latitude: 51.5129, longitude: -0.1223, capacity: 2200 },
        { name: 'Cineplex Screen 1 IMAX', address: 'Yonge-Dundas Square, Toronto, ON M5B 2R8', latitude: 43.6561, longitude: -79.3802, capacity: 450 },
        { name: 'The Comedy Cellar', address: '117 MacDougal St, New York, NY 10012', latitude: 40.7302, longitude: -74.0007, capacity: 300 },
        { name: 'TechHub Innovation Center', address: '100 Pinewood Ave, San Francisco, CA 94103', latitude: 37.7749, longitude: -122.4194, capacity: 1200 }
    ];
    const venues = [];
    for (const ven of venuesData) {
        const created = await prisma.venue.create({
            data: ven
        });
        venues.push(created);
    }
    console.log('Venues seeded.');
    // 4. Create Events
    const ticketTypesMock = JSON.stringify([
        { name: 'VIP', priceMultiplier: 2.0, description: 'Front row seats, welcome drink, and artist meet & greet' },
        { name: 'Premium', priceMultiplier: 1.5, description: 'Elevated view seats, quick entry passes' },
        { name: 'Regular', priceMultiplier: 1.0, description: 'Standard admission seating' },
        { name: 'Student', priceMultiplier: 0.8, description: 'Requires valid student ID card on entry' }
    ]);
    const eventsData = [
        {
            title: 'Neon Horizon World Tour: Retro Synthwave Live',
            description: 'Step into the 80s grid with Neon Horizon! Experience an audio-visual masterpiece featuring state-of-the-art laser shows, classic synthesizers, and massive bass drops. Fully immersive environment, retro snacks available, and cosplay encouraged.',
            coverImage: 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&q=80&w=1200',
            galleryUrls: JSON.stringify([
                'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&q=80&w=600',
                'https://images.unsplash.com/photo-1501386761578-eac5c94b800a?auto=format&fit=crop&q=80&w=600'
            ]),
            price: 80.0,
            date: '2026-09-12',
            time: '20:00',
            duration: '3h 00m',
            ageRestriction: '18+',
            languages: 'English',
            facilities: 'Parking, Alcohol Stall, Food Court, First Aid',
            categoryId: categoriesMap['Concerts'].id,
            venueId: venues[0].id,
            organizerId: organizer.id,
            ticketTypes: ticketTypesMock
        },
        {
            title: 'Ultimate Championship Showdown: Global Heavyweights',
            description: 'Witness history in the making as the top title contenders face off in the ring for the ultimate heavyweight belt. Under-card matches start early, full arena audio-system, VIP suites open.',
            coverImage: 'https://images.unsplash.com/photo-1517649763962-0c623066013b?auto=format&fit=crop&q=80&w=1200',
            galleryUrls: JSON.stringify([
                'https://images.unsplash.com/photo-1508098682722-e99c43a406b2?auto=format&fit=crop&q=80&w=600'
            ]),
            price: 120.0,
            date: '2026-10-05',
            time: '18:30',
            duration: '4h 15m',
            ageRestriction: '12+',
            languages: 'English, Spanish',
            facilities: 'Premium Parking, Food Counters, Wheelchair Ramps',
            categoryId: categoriesMap['Sports'].id,
            venueId: venues[0].id,
            organizerId: organizer.id,
            ticketTypes: ticketTypesMock
        },
        {
            title: 'Midnight Whispers: A Stand-up Comedy Special',
            description: 'Get ready for a night of non-stop laughter. 5 award-winning comics take the stage at the legendary Comedy Cellar to discuss dating, tech, and the absurdities of life in the 21st century.',
            coverImage: 'https://images.unsplash.com/photo-1585699324551-f6c309eed262?auto=format&fit=crop&q=80&w=1200',
            galleryUrls: JSON.stringify([]),
            price: 35.0,
            date: '2026-08-20',
            time: '21:00',
            duration: '2h 00m',
            ageRestriction: '18+',
            languages: 'English',
            facilities: 'Snacks, Drinks Stall, Wheelchair Accessible',
            categoryId: categoriesMap['Comedy'].id,
            venueId: venues[3].id,
            organizerId: organizer.id,
            ticketTypes: ticketTypesMock
        },
        {
            title: 'NextGen AI & Cloud Conference 2026',
            description: 'Join developers, startup founders, and global tech leaders for the premier developer conference. Keynotes cover Generative AI models, Serverless edge scaling, and next-generation PostgreSQL databases.',
            coverImage: 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&q=80&w=1200',
            galleryUrls: JSON.stringify([
                'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&q=80&w=600'
            ]),
            price: 199.0,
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
