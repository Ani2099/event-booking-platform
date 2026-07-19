'use client';

import { useState, useEffect } from 'react';
import { bookingAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import { useRouter } from 'next/navigation';
import { Armchair, Calendar, MapPin, XCircle, ArrowRightLeft, QrCode, Download, ShieldCheck, Mail } from 'lucide-react';
import styles from '@/styles/components/Bookings.module.css';

export default function Bookings() {
  const router = useRouter();
  const { user } = useAuth();

  const [bookings, setBookings] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  // Transfer state
  const [transferTargetId, setTransferTargetId] = useState<string | null>(null);
  const [recipientEmail, setRecipientEmail] = useState('');
  const [transferring, setTransferring] = useState(false);

  // View QR state
  const [activeQrCode, setActiveQrCode] = useState<string | null>(null);
  const [activeQrTitle, setActiveQrTitle] = useState('');

  const fetchBookings = async () => {
    try {
      const data = await bookingAPI.getMine();
      setBookings(data);
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (!user) {
      router.push('/login');
      return;
    }
    fetchBookings();
  }, [user]);

  // Cancel Booking
  const handleCancelBooking = async (bookingId: string) => {
    if (!confirm('Are you sure you want to cancel this ticket booking? A full refund will be processed.')) {
      return;
    }
    try {
      const res = await bookingAPI.cancel(bookingId);
      alert(res.message);
      fetchBookings();
    } catch (err: any) {
      alert(err.message || 'Cancellation failed');
    }
  };

  // Transfer Booking
  const handleTransferSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!transferTargetId || !recipientEmail) return;
    setTransferring(true);
    try {
      const res = await bookingAPI.transfer(transferTargetId, recipientEmail);
      alert(res.message);
      setTransferTargetId(null);
      setRecipientEmail('');
      fetchBookings();
    } catch (err: any) {
      alert(err.message || 'Transfer failed');
    } finally {
      setTransferring(false);
    }
  };

  // Download ICS Calendar Invite Mock
  const handleDownloadCalendar = (booking: any) => {
    const title = booking.event.title;
    const date = booking.event.date;
    const time = booking.event.time;
    const venue = booking.event.venue.name;

    const icsContent = `BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
SUMMARY:${title}
DTSTART:${date.replace(/-/g, '')}T${time.replace(/:/g, '')}00
LOCATION:${venue}
DESCRIPTION:EpicPass Ticket Confirmed. Seats: ${booking.seats}
END:VEVENT
END:VCALENDAR`;

    const blob = new Blob([icsContent], { type: 'text/calendar;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.setAttribute('download', `event_invite_${booking.id}.ics`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  if (loading) {
    return <div className="container" style={{ padding: '40px' }}><div className="skeleton" style={{ height: '300px' }}></div></div>;
  }

  return (
    <div className="container">
      <div className={styles.header}>
        <h1>My Booked Passes</h1>
        <p>Manage your upcoming tickets, receipts, and coordinates</p>
      </div>

      {bookings.length === 0 ? (
        <div className={`${styles.emptyState} glass-panel animate-slide-up`}>
          <Armchair size={48} className={styles.emptyIcon} />
          <h3>No Bookings Yet</h3>
          <p>You haven't purchased any event passes yet. Browse upcoming shows on our home page.</p>
          <button onClick={() => router.push('/')} className="btn-primary">Explore Events</button>
        </div>
      ) : (
        <div className={styles.bookingsList}>
          {bookings.map((booking) => {
            const isCancelled = booking.status === 'CANCELLED';
            return (
              <div key={booking.id} className={`${styles.bookingCard} glass-panel`}>
                <div className={styles.cardHeader}>
                  <div className={styles.eventInfo}>
                    <span className={`${styles.statusBadge} ${isCancelled ? styles.statusCancelled : styles.statusConfirmed}`}>
                      {booking.status}
                    </span>
                    <h2>{booking.event.title}</h2>
                    <div className={styles.metaRow}>
                      <Calendar size={14} />
                      <span>{booking.event.date} at {booking.event.time}</span>
                    </div>
                    <div className={styles.metaRow}>
                      <MapPin size={14} />
                      <span>{booking.event.venue.name}</span>
                    </div>
                  </div>
                  
                  <div className={styles.priceSection}>
                    <span>Paid Total</span>
                    <h3>${booking.totalPrice.toFixed(2)}</h3>
                  </div>
                </div>

                <div className={styles.cardBody}>
                  <div className={styles.ticketDetails}>
                    <p>Seats: <strong>{booking.seats}</strong></p>
                    <p>Class: <strong>{booking.ticketType}</strong></p>
                    <p>Quantity: <strong>{booking.quantity}</strong></p>
                    <p>Booking ID: <strong>{booking.id}</strong></p>
                  </div>

                  {/* Actions buttons */}
                  <div className={styles.actions}>
                    {!isCancelled && (
                      <>
                        <button
                          onClick={() => {
                            setActiveQrCode(booking.qrCode);
                            setActiveQrTitle(booking.event.title);
                          }}
                          className={styles.actionBtn}
                        >
                          <QrCode size={16} />
                          <span>View QR Code</span>
                        </button>

                        <button
                          onClick={() => setTransferTargetId(booking.id)}
                          className={styles.actionBtn}
                        >
                          <ArrowRightLeft size={16} />
                          <span>Transfer Passes</span>
                        </button>

                        <button
                          onClick={() => handleDownloadCalendar(booking)}
                          className={styles.actionBtn}
                        >
                          <Download size={16} />
                          <span>Add to Calendar</span>
                        </button>

                        <button
                          onClick={() => handleCancelBooking(booking.id)}
                          className={`${styles.actionBtn} ${styles.dangerBtn}`}
                        >
                          <XCircle size={16} />
                          <span>Cancel Booking</span>
                        </button>
                      </>
                    )}
                    {isCancelled && (
                      <div className={styles.cancelledReceipt}>
                        <ShieldCheck size={16} />
                        <span>Ticket Cancelled. Refund of ${booking.totalPrice.toFixed(2)} has been credited.</span>
                      </div>
                    )}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* VIEW QR MODAL OVERLAY */}
      {activeQrCode && (
        <div className={styles.modalBackdrop}>
          <div className={`${styles.qrCard} glass-panel animate-slide-up`}>
            <h2>Event Access QR Ticket</h2>
            <p className={styles.qrMeta}>{activeQrTitle}</p>
            
            <div
              className={styles.qrBox}
              dangerouslySetInnerHTML={{ __html: activeQrCode }}
            />
            <p className={styles.qrInstruction}>Present this ticket QR code at the gates check-in counter for scanning verification.</p>
            
            <button onClick={() => setActiveQrCode(null)} className="btn-secondary" style={{ width: '100%', justifyContent: 'center' }}>
              Close Ticket
            </button>
          </div>
        </div>
      )}

      {/* TRANSFER TICKET MODAL OVERLAY */}
      {transferTargetId && (
        <div className={styles.modalBackdrop}>
          <form onSubmit={handleTransferSubmit} className={`${styles.transferForm} glass-panel animate-slide-up`}>
            <h2>Transfer Ticket Passes</h2>
            <p className={styles.transferMeta}>Send your tickets to another registered user account email.</p>
            
            <div className={styles.inputGroup}>
              <label>Recipient Registered Email</label>
              <div className={styles.inputWrapper}>
                <Mail size={16} className={styles.inputIcon} />
                <input
                  type="email"
                  required
                  placeholder="friend@example.com"
                  value={recipientEmail}
                  onChange={(e) => setRecipientEmail(e.target.value)}
                  className="glass-input"
                />
              </div>
            </div>

            <div className={styles.transferActions}>
              <button type="submit" disabled={transferring} className="btn-primary" style={{ width: '100%', justifyContent: 'center' }}>
                {transferring ? 'Processing Transfer...' : 'Complete Transfer'}
              </button>
              <button type="button" onClick={() => setTransferTargetId(null)} className="btn-secondary" style={{ width: '100%', justifyContent: 'center' }}>
                Go Back
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
