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
    return true;
  }

  generateCalendarInvite(title: string, date: string, time: string, venue: string): string {
    // Return a mock .ics content format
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
