import express from 'express';
import cors from 'cors';
import * as dotenv from 'dotenv';
import authRoutes from './routes/auth';
import eventRoutes from './routes/events';
import bookingRoutes from './routes/bookings';
import dashboardRoutes from './routes/dashboard';
import adminRoutes from './routes/admin';
import uploadRoutes from './routes/upload';
import seatRoutes from './routes/seats';
import paymentRoutes from './routes/payment';
import addonsRoutes from './routes/addons';
import { errorMiddleware } from './middlewares/errorMiddleware';
import { rateLimitMiddleware } from './middlewares/rateLimitMiddleware';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

// Middlewares
app.use(cors());
app.use(express.json());
app.use(rateLimitMiddleware);

// Health Check
app.get('/api/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date(), message: 'Event Booking API is running smoothly' });
});

// Bind API Routes
app.use('/api/auth', authRoutes);
app.use('/api/events', eventRoutes);
app.use('/api/bookings', bookingRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/upload', uploadRoutes);
app.use('/api/seat', seatRoutes);
app.use('/api/payment', paymentRoutes);
app.use('/api/addons', addonsRoutes);

app.use('/admin', adminRoutes);
app.use('/upload', uploadRoutes);
app.use('/dashboard', dashboardRoutes);
app.use('/seat', seatRoutes);
app.use('/payment', paymentRoutes);
app.use('/addons', addonsRoutes);

import { createServer } from 'http';
import { Server } from 'socket.io';
import { socketService } from './services/socketService';

// Error Handling Middleware
app.use(errorMiddleware);

const server = createServer(app);
const io = new Server(server, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE']
  }
});

socketService.initialize(io);

import { startScheduler } from './services/scheduler';
startScheduler();

// Start Server
server.listen(PORT, () => {
  console.log(`===============================================`);
  console.log(`  SERVER RUNNING ON PORT: http://localhost:${PORT}`);
  console.log(`===============================================`);
});

export default app;
