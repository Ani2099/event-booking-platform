import cron from 'node-cron';
import { notificationService } from './notificationService';
import { prisma } from './db';

export function startScheduler() {
  console.log('[Scheduler] Cron event reminder scheduler initialized.');

  // Check every 10 minutes for events starting in approximately 2 hours
  cron.schedule('*/10 * * * *', async () => {
    console.log('[Scheduler] Scanning upcoming events for 2-hour reminders...');
    try {
      const now = new Date();
      const twoHoursLater = new Date(now.getTime() + 2 * 60 * 60 * 1000);
      
      const targetDate = twoHoursLater.toISOString().split('T')[0];
      
      const hours = twoHoursLater.getHours().toString().padStart(2, '0');
      const minutes = twoHoursLater.getMinutes();
      
      // Look at a 10-minute window corresponding to current cron intervals
      const targetTimeStart = `${hours}:${(Math.floor(minutes / 10) * 10).toString().padStart(2, '0')}`;
      const targetTimeEnd = `${hours}:${(Math.floor(minutes / 10) * 10 + 9).toString().padStart(2, '0')}`;

      console.log(`[Scheduler] Scanning window: ${targetDate} between ${targetTimeStart} and ${targetTimeEnd}`);

      const upcomingEvents = await prisma.event.findMany({
        where: {
          date: targetDate,
          time: {
            gte: targetTimeStart,
            lte: targetTimeEnd
          }
        },
        include: {
          bookings: {
            where: { status: 'CONFIRMED' },
            select: { userId: true }
          }
        }
      });

      for (const event of upcomingEvents) {
        console.log(`[Scheduler] Event "${event.title}" starts in 2 hours. Sending notifications to ${event.bookings.length} buyers...`);
        for (const booking of event.bookings) {
          await notificationService.sendPushNotification(
            booking.userId,
            'Upcoming Event Reminder!',
            `"${event.title}" is starting in 2 hours at ${event.time}. Bring your ticket QR code!`
          );
        }
      }
    } catch (error) {
      console.error('[Scheduler] Error running upcoming event check:', error);
    }
  });
}
