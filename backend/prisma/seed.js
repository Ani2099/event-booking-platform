"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __awaiter = (this && this.__awaiter) || function (thisArg, _arguments, P, generator) {
    function adopt(value) { return value instanceof P ? value : new P(function (resolve) { resolve(value); }); }
    return new (P || (P = Promise))(function (resolve, reject) {
        function fulfilled(value) { try { step(generator.next(value)); } catch (e) { reject(e); } }
        function rejected(value) { try { step(generator["throw"](value)); } catch (e) { reject(e); } }
        function step(result) { result.done ? resolve(result.value) : adopt(result.value).then(fulfilled, rejected); }
        step((generator = generator.apply(thisArg, _arguments || [])).next());
    });
};
var __generator = (this && this.__generator) || function (thisArg, body) {
    var _ = { label: 0, sent: function() { if (t[0] & 1) throw t[1]; return t[1]; }, trys: [], ops: [] }, f, y, t, g = Object.create((typeof Iterator === "function" ? Iterator : Object).prototype);
    return g.next = verb(0), g["throw"] = verb(1), g["return"] = verb(2), typeof Symbol === "function" && (g[Symbol.iterator] = function() { return this; }), g;
    function verb(n) { return function (v) { return step([n, v]); }; }
    function step(op) {
        if (f) throw new TypeError("Generator is already executing.");
        while (g && (g = 0, op[0] && (_ = 0)), _) try {
            if (f = 1, y && (t = op[0] & 2 ? y["return"] : op[0] ? y["throw"] || ((t = y["return"]) && t.call(y), 0) : y.next) && !(t = t.call(y, op[1])).done) return t;
            if (y = 0, t) op = [op[0] & 2, t.value];
            switch (op[0]) {
                case 0: case 1: t = op; break;
                case 4: _.label++; return { value: op[1], done: false };
                case 5: _.label++; y = op[1]; op = [0]; continue;
                case 7: op = _.ops.pop(); _.trys.pop(); continue;
                default:
                    if (!(t = _.trys, t = t.length > 0 && t[t.length - 1]) && (op[0] === 6 || op[0] === 2)) { _ = 0; continue; }
                    if (op[0] === 3 && (!t || (op[1] > t[0] && op[1] < t[3]))) { _.label = op[1]; break; }
                    if (op[0] === 6 && _.label < t[1]) { _.label = t[1]; t = op; break; }
                    if (t && _.label < t[2]) { _.label = t[2]; _.ops.push(op); break; }
                    if (t[2]) _.ops.pop();
                    _.trys.pop(); continue;
            }
            op = body.call(thisArg, _);
        } catch (e) { op = [6, e]; y = 0; } finally { f = t = 0; }
        if (op[0] & 5) throw op[1]; return { value: op[0] ? op[1] : void 0, done: true };
    }
};
Object.defineProperty(exports, "__esModule", { value: true });
var client_1 = require("@prisma/client");
var bcrypt = __importStar(require("bcryptjs"));
var prisma = new client_1.PrismaClient();
function main() {
    return __awaiter(this, void 0, void 0, function () {
        var salt, passwordHash, admin, organizer, regularUser, categoriesData, categoriesMap, _i, categoriesData_1, cat, created, venuesData, venues, _a, venuesData_1, ven, created, ticketTypesMock, eventsData, _b, eventsData_1, evt, createdEvent;
        return __generator(this, function (_c) {
            switch (_c.label) {
                case 0:
                    console.log('Seeding database...');
                    salt = bcrypt.genSaltSync(10);
                    passwordHash = bcrypt.hashSync('password123', salt);
                    return [4 /*yield*/, prisma.user.upsert({
                            where: { email: 'admin@epicpass.com' },
                            update: {},
                            create: {
                                email: 'admin@epicpass.com',
                                passwordHash: passwordHash,
                                name: 'Super Admin',
                                role: 'ADMIN',
                                loyaltyPoints: 1200
                            }
                        })];
                case 1:
                    admin = _c.sent();
                    return [4 /*yield*/, prisma.user.upsert({
                            where: { email: 'organizer@liveevents.com' },
                            update: {},
                            create: {
                                email: 'organizer@liveevents.com',
                                passwordHash: passwordHash,
                                name: 'Live Events Org',
                                role: 'ORGANIZER',
                                loyaltyPoints: 500
                            }
                        })];
                case 2:
                    organizer = _c.sent();
                    return [4 /*yield*/, prisma.user.upsert({
                            where: { email: 'user@gmail.com' },
                            update: {},
                            create: {
                                email: 'user@gmail.com',
                                passwordHash: passwordHash,
                                name: 'John Doe',
                                role: 'USER',
                                loyaltyPoints: 200
                            }
                        })];
                case 3:
                    regularUser = _c.sent();
                    console.log('Users seeded:', { admin: admin.email, organizer: organizer.email, user: regularUser.email });
                    categoriesData = [
                        { name: 'Concerts', icon: 'Music' },
                        { name: 'Sports', icon: 'Trophy' },
                        { name: 'Comedy', icon: 'Laugh' },
                        { name: 'Movies', icon: 'Film' },
                        { name: 'Workshops', icon: 'BookOpen' },
                        { name: 'Conferences', icon: 'Presentation' },
                        { name: 'Festivals', icon: 'Sparkles' }
                    ];
                    categoriesMap = {};
                    _i = 0, categoriesData_1 = categoriesData;
                    _c.label = 4;
                case 4:
                    if (!(_i < categoriesData_1.length)) return [3 /*break*/, 7];
                    cat = categoriesData_1[_i];
                    return [4 /*yield*/, prisma.category.upsert({
                            where: { name: cat.name },
                            update: {},
                            create: cat
                        })];
                case 5:
                    created = _c.sent();
                    categoriesMap[cat.name] = created;
                    _c.label = 6;
                case 6:
                    _i++;
                    return [3 /*break*/, 4];
                case 7:
                    console.log('Categories seeded.');
                    venuesData = [
                        { name: 'Madison Square Arena', address: '4 Penn Plaza, New York, NY 10001', latitude: 40.7505, longitude: -73.9934, capacity: 20000 },
                        { name: 'Grand Royal Opera House', address: 'Covent Garden, London WC2E 9DD', latitude: 51.5129, longitude: -0.1223, capacity: 2200 },
                        { name: 'Cineplex Screen 1 IMAX', address: 'Yonge-Dundas Square, Toronto, ON M5B 2R8', latitude: 43.6561, longitude: -79.3802, capacity: 450 },
                        { name: 'The Comedy Cellar', address: '117 MacDougal St, New York, NY 10012', latitude: 40.7302, longitude: -74.0007, capacity: 300 },
                        { name: 'TechHub Innovation Center', address: '100 Pinewood Ave, San Francisco, CA 94103', latitude: 37.7749, longitude: -122.4194, capacity: 1200 }
                    ];
                    venues = [];
                    _a = 0, venuesData_1 = venuesData;
                    _c.label = 8;
                case 8:
                    if (!(_a < venuesData_1.length)) return [3 /*break*/, 11];
                    ven = venuesData_1[_a];
                    return [4 /*yield*/, prisma.venue.create({
                            data: ven
                        })];
                case 9:
                    created = _c.sent();
                    venues.push(created);
                    _c.label = 10;
                case 10:
                    _a++;
                    return [3 /*break*/, 8];
                case 11:
                    console.log('Venues seeded.');
                    ticketTypesMock = JSON.stringify([
                        { name: 'VIP', priceMultiplier: 2.0, description: 'Front row seats, welcome drink, and artist meet & greet' },
                        { name: 'Premium', priceMultiplier: 1.5, description: 'Elevated view seats, quick entry passes' },
                        { name: 'Regular', priceMultiplier: 1.0, description: 'Standard admission seating' },
                        { name: 'Student', priceMultiplier: 0.8, description: 'Requires valid student ID card on entry' }
                    ]);
                    eventsData = [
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
                    _b = 0, eventsData_1 = eventsData;
                    _c.label = 12;
                case 12:
                    if (!(_b < eventsData_1.length)) return [3 /*break*/, 16];
                    evt = eventsData_1[_b];
                    return [4 /*yield*/, prisma.event.create({
                            data: evt
                        })];
                case 13:
                    createdEvent = _c.sent();
                    // Create a SeatLayout for this event
                    return [4 /*yield*/, prisma.seatLayout.create({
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
                        })];
                case 14:
                    // Create a SeatLayout for this event
                    _c.sent();
                    _c.label = 15;
                case 15:
                    _b++;
                    return [3 /*break*/, 12];
                case 16: 
                // 5. Create Coupons
                return [4 /*yield*/, prisma.coupon.createMany({
                        data: [
                            { code: 'WELCOME50', discountType: 'PERCENT', discountValue: 50, minOrderValue: 50, maxDiscount: 100, expiresAt: new Date('2027-12-31') },
                            { code: 'SUPERDISCOUNT', discountType: 'PERCENT', discountValue: 20, minOrderValue: 10, maxDiscount: 50, expiresAt: new Date('2027-12-31') },
                            { code: 'FLAT25', discountType: 'FIXED', discountValue: 25, minOrderValue: 100, maxDiscount: 25, expiresAt: new Date('2027-12-31') }
                        ]
                    })];
                case 17:
                    // 5. Create Coupons
                    _c.sent();
                    console.log('Coupons seeded.');
                    console.log('Seeding completed successfully!');
                    return [2 /*return*/];
            }
        });
    });
}
main()
    .catch(function (e) {
    console.error('Error during seeding:', e);
    process.exit(1);
})
    .finally(function () { return __awaiter(void 0, void 0, void 0, function () {
    return __generator(this, function (_a) {
        switch (_a.label) {
            case 0: return [4 /*yield*/, prisma.$disconnect()];
            case 1:
                _a.sent();
                return [2 /*return*/];
        }
    });
}); });
