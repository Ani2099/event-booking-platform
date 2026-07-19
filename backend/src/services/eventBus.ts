import { EventEmitter } from 'events';

class EventBus extends EventEmitter {}

export const realTimeBus = new EventBus();
// Increase listener limit just in case there are many concurrent visitors to an event
realTimeBus.setMaxListeners(100);
