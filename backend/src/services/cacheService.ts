import { realTimeBus } from './eventBus';

// Simulating Redis cache locally for holding seats (with a 10-minute expiry)

interface SeatHold {
  eventId: string;
  seatIds: string[]; // e.g. ["A-1", "A-2"]
  userId: string;
  expiresAt: number; // timestamp
}

class CacheService {
  private seatHolds: Map<string, SeatHold> = new Map();
  private rateLimits: Map<string, { count: number; expiresAt: number }> = new Map();

  constructor() {
    // Periodically clean up expired holds
    setInterval(() => this.cleanupHolds(), 30000);
  }

  // Get active holds for an event
  getHeldSeatsForEvent(eventId: string): string[] {
    const now = Date.now();
    const held: string[] = [];

    for (const hold of this.seatHolds.values()) {
      if (hold.eventId === eventId && hold.expiresAt > now) {
        held.push(...hold.seatIds);
      }
    }
    return held;
  }

  // Hold seats for 10 minutes
  holdSeats(eventId: string, seatIds: string[], userId: string, durationMs = 10 * 60 * 1000): boolean {
    const now = Date.now();
    const activeHolds = this.getHeldSeatsForEvent(eventId);

    // Check if any requested seats are already held
    const alreadyHeld = seatIds.some(seatId => activeHolds.includes(seatId));
    if (alreadyHeld) {
      return false; // Conflict!
    }

    const holdId = `${eventId}:${userId}`;
    this.seatHolds.set(holdId, {
      eventId,
      seatIds,
      userId,
      expiresAt: now + durationMs
    });

    realTimeBus.emit(`update:${eventId}`);

    return true;
  }

  // Release held seats manually
  releaseHold(eventId: string, userId: string): string[] {
    const holdId = `${eventId}:${userId}`;
    const hold = this.seatHolds.get(holdId);
    if (hold) {
      const seats = hold.seatIds;
      this.seatHolds.delete(holdId);
      realTimeBus.emit(`update:${eventId}`);
      return seats;
    }
    return [];
  }

  // Check rate limit (simulating rate limiter)
  isRateLimited(ip: string, limit = 60, windowMs = 60000): boolean {
    const now = Date.now();
    const entry = this.rateLimits.get(ip);

    if (!entry || entry.expiresAt < now) {
      this.rateLimits.set(ip, { count: 1, expiresAt: now + windowMs });
      return false;
    }

    entry.count += 1;
    if (entry.count > limit) {
      return true;
    }
    return false;
  }

  private cleanupHolds() {
    const now = Date.now();
    const updatedEvents = new Set<string>();
    for (const [key, value] of this.seatHolds.entries()) {
      if (value.expiresAt <= now) {
        updatedEvents.add(value.eventId);
        this.seatHolds.delete(key);
      }
    }
    for (const eventId of updatedEvents) {
      realTimeBus.emit(`update:${eventId}`);
    }
  }
}

export const cacheService = new CacheService();
