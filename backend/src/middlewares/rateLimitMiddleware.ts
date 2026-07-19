import { Request, Response, NextFunction } from 'express';
import { cacheService } from '../services/cacheService';

export function rateLimitMiddleware(req: Request, res: Response, next: NextFunction) {
  const ip = req.ip || req.socket.remoteAddress || 'unknown-ip';
  
  // Enforce limit of 100 requests per 60 seconds
  const isLimited = cacheService.isRateLimited(ip, 100, 60000);
  
  if (isLimited) {
    return res.status(429).json({
      message: 'Too many requests from this client. Please throttle your connections and try again.'
    });
  }
  
  next();
}
