'use client';

import { useState, useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { eventAPI, bookingAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import Link from 'next/link';
import { ArrowLeft, Clock, Armchair, BadgePercent, Coins, CheckCircle, CreditCard, Sparkles } from 'lucide-react';
import styles from '@/styles/components/SeatBooking.module.css';

export default function SeatBooking() {
  const { id: eventId } = useParams();
  const router = useRouter();
  const { user } = useAuth();

  const [event, setEvent] = useState<any>(null);
  const [layout, setLayout] = useState<any>(null);
  const [loading, setLoading] = useState(true);

  // Booking states
  const [selectedSeats, setSelectedSeats] = useState<string[]>([]);
  const [ticketType, setTicketType] = useState('Regular');
  const [bookedSeats, setBookedSeats] = useState<string[]>([]);

  // Timer states
  const [timeLeft, setTimeLeft] = useState(600); // 10 minutes in seconds
  const [timerActive, setTimerActive] = useState(false);

  // Coupon / Promo
  const [couponCode, setCouponCode] = useState('');
  const [appliedCoupon, setAppliedCoupon] = useState<any>(null);
  const [couponError, setCouponError] = useState('');

  // Payment checkout modal
  const [showCheckout, setShowCheckout] = useState(false);
  const [paymentMethod, setPaymentMethod] = useState('Credit Card');
  const [processingPayment, setProcessingPayment] = useState(false);
  const [bookingConfirmed, setBookingConfirmed] = useState<any>(null);

  const fetchEventData = async () => {
    try {
      const data = await eventAPI.getOne(String(eventId));
      setEvent(data);
      if (data.seatLayouts && data.seatLayouts.length > 0) {
        setLayout(data.seatLayouts[0]);
      }
      
      // Calculate booked seats from previous bookings list
      const bookingsList = data.bookings || [];
      const confirmedBookings = bookingsList.filter((b: any) => b.status === 'CONFIRMED');
      const booked: string[] = [];
      confirmedBookings.forEach((b: any) => {
        booked.push(...b.seats.split(','));
      });
      setBookedSeats(booked);
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (eventId) fetchEventData();
  }, [eventId]);

  // Handle Seat Hold Timer
  useEffect(() => {
    if (!timerActive || timeLeft <= 0) {
      if (timeLeft === 0) {
        alert('Seat hold time expired. Please re-select your seats.');
        setSelectedSeats([]);
        setTimerActive(false);
      }
      return;
    }

    const interval = setInterval(() => {
      setTimeLeft((prev) => prev - 1);
    }, 1000);

    return () => clearInterval(interval);
  }, [timerActive, timeLeft]);

  const toggleSeat = async (seatId: string, seatCategory: string) => {
    if (!user) {
      router.push('/login');
      return;
    }

    if (bookedSeats.includes(seatId)) return; // Already booked

    // Check if adding first seat to start hold timer
    if (selectedSeats.length === 0) {
      try {
        await bookingAPI.holdSeats(event.id, [seatId]);
        setSelectedSeats([seatId]);
        setTicketType(seatCategory);
        setTimeLeft(600);
        setTimerActive(true);
      } catch (err: any) {
        alert(err.message || 'Seat is currently held by another user.');
      }
    } else {
      // Toggle
      if (selectedSeats.includes(seatId)) {
        const next = selectedSeats.filter((s) => s !== seatId);
        setSelectedSeats(next);
        if (next.length === 0) {
          setTimerActive(false);
        }
      } else {
        // Enforce same category for simplicity
        if (seatCategory !== ticketType) {
          alert(`You can only select seats within the same pricing category (${ticketType}).`);
          return;
        }
        setSelectedSeats([...selectedSeats, seatId]);
      }
    }
  };

  // Best seat recommendations algorithm
  const handleAutoRecommend = () => {
    if (!layout || !event) return;
    const count = 2; // Recommend 2 best seats
    const bestRow = 'C'; // Try to recommend row C (Premium row center)
    const midColStart = Math.floor(layout.cols / 2) - 1;

    const recommended: string[] = [];
    for (let i = 0; i < count; i++) {
      const col = midColStart + i;
      const seat = `${bestRow}-${col}`;
      if (!bookedSeats.includes(seat)) {
        recommended.push(seat);
      }
    }

    if (recommended.length === count) {
      setSelectedSeats(recommended);
      setTicketType('Premium');
      setTimeLeft(600);
      setTimerActive(true);
    } else {
      alert('Could not find adjacent premium center seats. Please select manually.');
    }
  };

  // Calculate pricing values
  const getTicketMultiplier = () => {
    if (!event) return 1.0;
    const list = JSON.parse(event.ticketTypes);
    const matched = list.find((t: any) => t.name === ticketType);
    return matched ? matched.priceMultiplier : 1.0;
  };

  const basePrice = event ? event.price * getTicketMultiplier() : 0;
  const subtotal = basePrice * selectedSeats.length;
  
  let discount = 0;
  if (appliedCoupon) {
    if (appliedCoupon.discountType === 'PERCENT') {
      discount = (subtotal * appliedCoupon.discountValue) / 100;
      if (discount > appliedCoupon.maxDiscount) discount = appliedCoupon.maxDiscount;
    } else {
      discount = appliedCoupon.discountValue;
    }
  }

  const taxes = parseFloat((subtotal * 0.18).toFixed(2)); // 18% GST
  const grandTotal = parseFloat((subtotal - discount + taxes).toFixed(2));

  // Apply Coupon Code
  const handleApplyCoupon = async (e: React.FormEvent) => {
    e.preventDefault();
    setCouponError('');
    try {
      const coupon = await bookingAPI.verifyCoupon(couponCode, subtotal);
      setAppliedCoupon(coupon);
      setCouponError('');
    } catch (err: any) {
      setCouponError(err.message || 'Coupon not valid');
      setAppliedCoupon(null);
    }
  };

  // Process checkout payment finalization
  const handleCheckoutSubmit = async () => {
    setProcessingPayment(true);
    try {
      const result = await bookingAPI.checkout({
        eventId: event.id,
        seatIds: selectedSeats,
        ticketTypeName: ticketType,
        couponCode: appliedCoupon?.code,
        paymentMethod
      });
      setBookingConfirmed(result.booking);
    } catch (err: any) {
      alert(err.message || 'Checkout failed');
    } finally {
      setProcessingPayment(false);
    }
  };

  if (loading) {
    return <div className="container" style={{ padding: '60px 0' }}><div className="skeleton" style={{ height: '400px' }}></div></div>;
  }

  // Helper format for timer MM:SS
  const formatTime = (secs: number) => {
    const m = Math.floor(secs / 60);
    const s = secs % 60;
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  };

  // Generate seating grid matrix elements
  const rowsList = Array.from({ length: layout?.rows || 8 }, (_, i) => String.fromCharCode(65 + i)); // A, B, C...
  const colsList = Array.from({ length: layout?.cols || 10 }, (_, i) => i + 1);

  // Detect seat categories
  const getSeatCategory = (row: string) => {
    if (layout.vipRows.split(',').includes(row)) return 'VIP';
    if (layout.premiumRows.split(',').includes(row)) return 'Premium';
    if (layout.goldRows.split(',').includes(row)) return 'Gold';
    return 'Silver';
  };

  return (
    <div className="container">
      {/* Header Info */}
      <div className={styles.bookingHeader}>
        <Link href={`/events/${event.id}`} className={styles.backBtn}>
          <ArrowLeft size={16} />
          <span>Back to Details</span>
        </Link>
        <div className={styles.headerInfo}>
          <h1>Select Seating Passes</h1>
          <p>{event.title} • <strong>{event.venue?.name}</strong></p>
        </div>
      </div>

      {/* Timer Bar */}
      {timerActive && (
        <div className={`${styles.timerAlert} glass-panel pulse-glow`}>
          <Clock size={16} className={styles.timerIcon} />
          <span>Seats are locked for: <strong>{formatTime(timeLeft)}</strong></span>
        </div>
      )}

      {/* Main Seat Booking Panel */}
      <div className={styles.bookingContent}>
        {/* Left Side: Seating Canvas */}
        <div className={`${styles.canvasPanel} glass-panel`}>
          <div className={styles.screenIndicator}>
            <div className={styles.screenCurve}></div>
            <p>STAGE / SCREEN THIS WAY</p>
          </div>

          {/* Seat Layout Grid */}
          <div className={styles.seatsContainer}>
            {rowsList.map((row) => (
              <div key={row} className={styles.rowWrapper}>
                <span className={styles.rowLabel}>{row}</span>
                <div className={styles.seatsRow}>
                  {colsList.map((col) => {
                    const seatId = `${row}-${col}`;
                    const isBooked = bookedSeats.includes(seatId);
                    const isSelected = selectedSeats.includes(seatId);
                    const seatCategory = getSeatCategory(row);
                    const isBlocked = layout.blockedSeats.split(',').includes(seatId);

                    if (isBlocked) {
                      return <div key={col} className={styles.seatGap}></div>; // Aisle divider gap
                    }

                    // Determine visual color class
                    let colorClass = styles.seatAvailable;
                    if (isBooked) colorClass = styles.seatBooked;
                    else if (isSelected) colorClass = styles.seatSelected;
                    else if (seatCategory === 'VIP') colorClass = styles.seatVip;
                    else if (seatCategory === 'Premium') colorClass = styles.seatPremium;
                    else if (seatCategory === 'Gold') colorClass = styles.seatGold;
                    else if (seatCategory === 'Silver') colorClass = styles.seatSilver;

                    return (
                      <button
                        key={col}
                        onClick={() => toggleSeat(seatId, seatCategory)}
                        disabled={isBooked}
                        className={`${styles.seatButton} ${colorClass}`}
                        title={`Seat ${seatId} (${seatCategory})`}
                      >
                        {col}
                      </button>
                    );
                  })}
                </div>
                <span className={styles.rowLabel}>{row}</span>
              </div>
            ))}
          </div>

          {/* Legend and helpers */}
          <div className={styles.legendRow}>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatVip}`}></div><span>VIP</span></div>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatPremium}`}></div><span>Premium</span></div>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatGold}`}></div><span>Gold</span></div>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatSilver}`}></div><span>Silver</span></div>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatBooked}`}></div><span>Booked</span></div>
            <div className={styles.legendItem}><div className={`${styles.dot} ${styles.seatSelected}`}></div><span>Selected</span></div>
          </div>

          {/* Smart AI Seat recommendation button */}
          <div className={styles.recomRow}>
            <button onClick={handleAutoRecommend} className={styles.autoRecommendBtn}>
              <Armchair size={15} />
              <span>Recommend Best Seats (2 Premium)</span>
            </button>
          </div>
        </div>

        {/* Right Side: Price Details & Coupon Drawer */}
        <div className={`${styles.paymentSummaryCard} glass-panel`}>
          <h2>Pricing Breakdown</h2>
          
          <div className={styles.summaryDetails}>
            {selectedSeats.length === 0 ? (
              <div className={styles.emptyPrompt}>
                <Armchair size={36} />
                <p>Click on any seat row in the grid to select your passes and lock prices.</p>
              </div>
            ) : (
              <>
                <div className={styles.billLine}>
                  <span>Passes ({selectedSeats.length})</span>
                  <span>{selectedSeats.join(', ')}</span>
                </div>
                <div className={styles.billLine}>
                  <span>Category Class</span>
                  <strong>{ticketType} Admission</strong>
                </div>
                <div className={styles.billLine}>
                  <span>Subtotal</span>
                  <span>${subtotal.toFixed(2)}</span>
                </div>
                
                {/* Coupon Form */}
                <form onSubmit={handleApplyCoupon} className={styles.couponForm}>
                  <div className={styles.couponInputWrapper}>
                    <BadgePercent size={16} className={styles.couponIcon} />
                    <input
                      type="text"
                      placeholder="Promo Code (WELCOME50)"
                      value={couponCode}
                      onChange={(e) => setCouponCode(e.target.value.toUpperCase())}
                      className="glass-input"
                    />
                  </div>
                  <button type="submit" className="btn-secondary" style={{ padding: '8px 12px', borderRadius: '8px' }}>
                    Apply
                  </button>
                </form>

                {couponError && <p className={styles.couponErrorText}>{couponError}</p>}
                {appliedCoupon && (
                  <div className={styles.couponAppliedRow}>
                    <span>Promo Applied: <strong>{appliedCoupon.code}</strong></span>
                    <span>-${discount.toFixed(2)}</span>
                  </div>
                )}

                <div className={styles.billLine}>
                  <span>GST Taxes (18%)</span>
                  <span>${taxes.toFixed(2)}</span>
                </div>

                <div className={`${styles.billLine} ${styles.totalLine}`}>
                  <span>Grand Total</span>
                  <span>${grandTotal.toFixed(2)}</span>
                </div>

                <button
                  onClick={() => setShowCheckout(true)}
                  className="btn-primary"
                  style={{ width: '100%', justifyContent: 'center', marginTop: '16px' }}
                >
                  Confirm & Buy Passes
                </button>
              </>
            )}
          </div>
        </div>
      </div>

      {/* 4. MOCK PAYMENT MODAL POPUP */}
      {showCheckout && !bookingConfirmed && (
        <div className={styles.modalBackdrop}>
          <div className={`${styles.modalCard} glass-panel animate-slide-up`}>
            <h2>Finalize checkout</h2>
            <p className={styles.modalMeta}>Event: {event.title} | Seats: {selectedSeats.join(', ')}</p>
            
            <div className={styles.modalGrand}>
              <span>Total Payable</span>
              <strong>${grandTotal.toFixed(2)}</strong>
            </div>

            <div className={styles.paymentSelectSection}>
              <label>Select Payment Option</label>
              <div className={styles.paymentMethodsGrid}>
                {['Credit Card', 'Stripe', 'PayPal', 'UPI', 'Apple Pay'].map((method) => (
                  <button
                    key={method}
                    type="button"
                    className={`${styles.methodBtn} ${paymentMethod === method ? styles.activeMethod : ''}`}
                    onClick={() => setPaymentMethod(method)}
                  >
                    <CreditCard size={16} />
                    <span>{method}</span>
                  </button>
                ))}
              </div>
            </div>

            <div className={styles.modalActions}>
              <button
                disabled={processingPayment}
                onClick={handleCheckoutSubmit}
                className="btn-primary"
                style={{ width: '100%', justifyContent: 'center' }}
              >
                {processingPayment ? 'Authorizing Payment...' : `Pay $${grandTotal.toFixed(2)}`}
              </button>
              <button
                disabled={processingPayment}
                onClick={() => setShowCheckout(false)}
                className="btn-secondary"
                style={{ width: '100%', justifyContent: 'center' }}
              >
                Go Back
              </button>
            </div>
          </div>
        </div>
      )}

      {/* 5. SUCCESS CONFIRMATION MODAL */}
      {bookingConfirmed && (
        <div className={styles.modalBackdrop}>
          <div className={`${styles.successCard} glass-panel animate-slide-up`}>
            <CheckCircle className={styles.successIcon} size={48} />
            <h2>Ticketing Confirmed!</h2>
            <p>Your seats are locked and registered. A copy of the SVG tickets QR codes is ready.</p>

            <div className={styles.ticketDetailsBox}>
              <p>Booking ID: <strong>{bookingConfirmed.id}</strong></p>
              <p>Seats: <strong>{bookingConfirmed.seats}</strong> ({bookingConfirmed.ticketType})</p>
              <p>Total Paid: <strong>${bookingConfirmed.totalPrice.toFixed(2)}</strong></p>
            </div>

            {/* Display generated SVG QR Ticket */}
            <div
              className={styles.qrDisplayBox}
              dangerouslySetInnerHTML={{ __html: bookingConfirmed.qrCode }}
            />

            <div className={styles.loyaltyAwardedRow}>
              <Coins size={16} />
              <span>Congratulations! Awarded <strong>{Math.floor(grandTotal / 10)} Loyalty Coins</strong></span>
            </div>

            <button
              onClick={() => {
                setShowCheckout(false);
                router.push('/bookings');
              }}
              className="btn-primary"
              style={{ width: '100%', justifyContent: 'center' }}
            >
              Go to My Tickets
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
