import { Server, Socket } from 'socket.io';

class SocketService {
  private io: Server | null = null;

  initialize(io: Server) {
    this.io = io;

    io.on('connection', (socket: Socket) => {
      console.log(`[Socket.io] New connection established: ${socket.id}`);

      // Client joins a room specific to the event they are viewing
      socket.on('join_event', (eventId: string) => {
        socket.join(eventId);
        console.log(`[Socket.io] Client ${socket.id} joined event channel: ${eventId}`);
      });

      // Client leaves the room
      socket.on('leave_event', (eventId: string) => {
        socket.leave(eventId);
        console.log(`[Socket.io] Client ${socket.id} left event channel: ${eventId}`);
      });

      socket.on('disconnect', () => {
        console.log(`[Socket.io] Connection terminated: ${socket.id}`);
      });
    });
  }

  // Broadcasters for real-time seat locks
  emitSeatLocked(eventId: string, userId: string, seatIds: string[]) {
    if (this.io) {
      this.io.to(eventId).emit('seat_locked', { eventId, userId, seatIds });
      console.log(`[Socket.io] Broadcast seat_locked: event ${eventId} | seats ${seatIds.join(', ')}`);
    }
  }

  emitSeatReleased(eventId: string, userId: string, seatIds: string[]) {
    if (this.io) {
      this.io.to(eventId).emit('seat_released', { eventId, userId, seatIds });
      console.log(`[Socket.io] Broadcast seat_released: event ${eventId} | seats ${seatIds.join(', ')}`);
    }
  }

  emitSeatBooked(eventId: string, userId: string, seatIds: string[]) {
    if (this.io) {
      this.io.to(eventId).emit('seat_booked', { eventId, userId, seatIds });
      console.log(`[Socket.io] Broadcast seat_booked: event ${eventId} | seats ${seatIds.join(', ')}`);
    }
  }
}

export const socketService = new SocketService();
