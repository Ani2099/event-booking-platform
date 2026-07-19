import { Router } from 'express';

const router = Router();

// GET /addons/transport (Uber/Ola/Rapido estimates)
router.get('/transport', (req, res) => {
  const venueId = req.query.venueId as string;
  res.json({
    eta: 4, // in minutes
    rides: [
      { provider: 'Uber Go', type: 'Cab', fare: 12.50, eta: 3, deepLink: 'https://m.uber.com/ul/?action=setPickup' },
      { provider: 'Ola Prime', type: 'Cab', fare: 14.20, eta: 5, deepLink: 'https://olacabs.com/book' },
      { provider: 'Rapido Bike', type: 'Bike Taxi', fare: 6.80, eta: 2, deepLink: 'https://rapido.bike' }
    ]
  });
});

// GET /addons/restaurants (Nearby dining recommendations)
router.get('/restaurants', (req, res) => {
  const venueId = req.query.venueId as string;
  res.json([
    {
      name: 'Farzi Cafe - Modern Indian',
      rating: 4.6,
      distance: '150m',
      time: '2 mins walk',
      avgCost: 35.00,
      cuisine: 'Modern Fusion'
    },
    {
      name: 'Nando\'s Flame Grilled Chicken',
      rating: 4.3,
      distance: '300m',
      time: '4 mins walk',
      avgCost: 24.00,
      cuisine: 'Portuguese'
    }
  ]);
});

// GET /addons/parking (Nearby parking availability)
router.get('/parking', (req, res) => {
  const venueId = req.query.venueId as string;
  res.json({
    name: 'Ambience Basement P2',
    capacity: 250,
    available: 84,
    distance: '80m',
    pricePerHour: 5.00,
    supportedReservation: true
  });
});

export default router;
