import { initializeApp, cert } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';

let isFirebaseInitialized = false;

try {
  const serviceAccountVar = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (serviceAccountVar) {
    const serviceAccount = JSON.parse(serviceAccountVar);
    initializeApp({
      credential: cert(serviceAccount)
    });
    isFirebaseInitialized = true;
    console.log('[Firebase Admin] Initialized with environment variables.');
  } else {
    const fs = require('fs');
    const path = require('path');
    const keyPath = path.join(__dirname, '../../serviceAccountKey.json');
    if (fs.existsSync(keyPath)) {
      const serviceAccount = require(keyPath);
      initializeApp({
        credential: cert(serviceAccount)
      });
      isFirebaseInitialized = true;
      console.log('[Firebase Admin] Initialized with local serviceAccountKey.json.');
    } else {
      console.log('[Firebase Admin] Warning: serviceAccountKey.json or FIREBASE_SERVICE_ACCOUNT not configured. Running in mock console notification mode.');
    }
  }
} catch (error) {
  console.error('[Firebase Admin] Initialization failed:', error);
}

class NotificationService {
  async sendEmail(to: string, subject: string, htmlContent: string): Promise<boolean> {
    console.log(`[Email Service] Sending to: ${to}`);
    console.log(`[Email Service] Subject: ${subject}`);
    console.log(`[Email Service] Content Snippet: ${htmlContent.substring(0, 100)}...`);
    return true;
  }

  async sendSMS(phoneNumber: string, message: string): Promise<boolean> {
    console.log(`[SMS Service] To: ${phoneNumber} | Message: ${message}`);
    return true;
  }

  async sendWhatsApp(phoneNumber: string, templateName: string, parameters: string[]): Promise<boolean> {
    console.log(`[WhatsApp Service] To: ${phoneNumber} | Template: ${templateName} | Params:`, parameters);
    return true;
  }

  async sendPushNotification(userId: string, title: string, body: string): Promise<boolean> {
    console.log(`[Push Notification (FCM)] To User: ${userId} | ${title}: ${body}`);
    
    if (isFirebaseInitialized) {
      try {
        const message = {
          notification: {
            title,
            body
          },
          topic: `user-${userId}`
        };

        const response = await getMessaging().send(message);
        console.log('[Firebase Admin] Successfully sent FCM message:', response);
        return true;
      } catch (error) {
        console.error('[Firebase Admin] Failed to send FCM message:', error);
        return false;
      }
    }
    return true;
  }

  generateCalendarInvite(title: string, date: string, time: string, venue: string): string {
    return `BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
SUMMARY:${title}
DTSTART:${date.replace(/-/g, '')}T${time.replace(/:/g, '')}00
LOCATION:${venue}
DESCRIPTION:Your ticketing booking has been confirmed. See you there!
END:VEVENT
END:VCALENDAR`;
  }
}

export const notificationService = new NotificationService();
