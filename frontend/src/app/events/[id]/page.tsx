'use client';

import { useState, useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { eventAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import Link from 'next/link';
import { MapPin, Calendar, Clock, Sparkles, User, Star, ArrowLeft, Heart, ShieldAlert, Award, Compass, MessageSquare } from 'lucide-react';
import styles from '@/styles/components/EventDetails.module.css';

export default function EventDetails() {
  const { id } = useParams();
  const router = useRouter();
  const { user } = useAuth();

  const [event, setEvent] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  // Review states
  const [rating, setRating] = useState(5);
  const [comment, setComment] = useState('');
  const [submittingReview, setSubmittingReview] = useState(false);

  // Map Active Layer (Restaurants, Transit, Parking)
  const [mapLayer, setMapLayer] = useState<'transit' | 'food' | 'parking'>('transit');

  const fetchEventDetails = async () => {
    try {
      const data = await eventAPI.getOne(String(id));
      setEvent(data);
    } catch (e: any) {
      setError(e.message || 'Failed to load event details');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (id) fetchEventDetails();
  }, [id]);

  const handleReviewSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!user) {
      router.push('/login');
      return;
    }
    setSubmittingReview(true);
    try {
      await eventAPI.addReview(event.id, rating, comment);
      setComment('');
      fetchEventDetails();
    } catch (err: any) {
      alert(err.message || 'Failed to submit review');
    } finally {
      setSubmittingReview(false);
    }
  };

  if (loading) {
    return (
      <div className="container" style={{ paddingTop: '40px' }}>
        <div className="skeleton" style={{ height: '350px', borderRadius: '16px', marginBottom: '24px' }}></div>
        <div className="skeleton" style={{ height: '40px', width: '60%', marginBottom: '16px' }}></div>
        <div className="skeleton" style={{ height: '20px', width: '30%', marginBottom: '24px' }}></div>
        <div className="skeleton" style={{ height: '120px', borderRadius: '12px' }}></div>
      </div>
    );
  }

  if (error || !event) {
    return (
      <div className="container" style={{ padding: '60px 24px', textAlign: 'center' }}>
        <h2 style={{ color: 'var(--color-danger)' }}>Event Not Found</h2>
        <p style={{ color: 'var(--text-secondary)', marginTop: '8px' }}>{error || 'The requested event could not be retrieved.'}</p>
        <Link href="/" className="btn-primary" style={{ marginTop: '20px' }}>Back to Home</Link>
      </div>
    );
  }

  const ticketTypes = JSON.parse(event.ticketTypes);
  const galleryUrls = JSON.parse(event.galleryUrls || '[]');

  // Map markers depending on selected layer
  const mapPins = {
    transit: [
      { x: 60, y: 70, label: 'Silicon Station (Metro)' },
      { x: 140, y: 90, label: 'Central Bus Terminal' }
    ],
    food: [
      { x: 40, y: 120, label: 'Gourmet Bistro & Grill' },
      { x: 120, y: 50, label: 'Vegan Garden Restaurant' }
    ],
    parking: [
      { x: 80, y: 130, label: 'General Venue Parking (Zone A)' },
      { x: 150, y: 40, label: 'Multi-story Garage (Zone B)' }
    ]
  };

  return (
    <div className="container">
      {/* Back link */}
      <Link href="/" className={styles.backLink}>
        <ArrowLeft size={16} />
        <span>Back to Events list</span>
      </Link>

      {/* 1. COVER CONTAINER */}
      <section className={`${styles.coverWrapper} glass-panel animate-slide-up`}>
        <img src={event.coverImage} alt={event.title} className={styles.coverImage} />
        <div className={styles.coverOverlay}></div>
        <div className={styles.coverMeta}>
          <span className={styles.badge}>{event.category?.name}</span>
          <h1 className={styles.title}>{event.title}</h1>
          <p className={styles.organizer}>Organized by: <strong>{event.organizer?.name || 'Live Events Org'}</strong></p>
        </div>
      </section>

      {/* 2. MAIN LAYOUT GRID */}
      <div className={styles.gridContainer}>
        {/* LEFT COLUMN: Details */}
        <div className={styles.leftCol}>
          {/* Info Card */}
          <div className={`${styles.infoCard} glass-panel`}>
            <h2>Event Details</h2>
            <div className={styles.metaGrid}>
              <div className={styles.metaRow}>
                <Calendar size={20} className={styles.metaIcon} />
                <div>
                  <p>Date</p>
                  <strong>{event.date}</strong>
                </div>
              </div>
              <div className={styles.metaRow}>
                <Clock size={20} className={styles.metaIcon} />
                <div>
                  <p>Time & Duration</p>
                  <strong>{event.time} ({event.duration})</strong>
                </div>
              </div>
              <div className={styles.metaRow}>
                <MapPin size={20} className={styles.metaIcon} />
                <div>
                  <p>Venue Address</p>
                  <strong>{event.venue?.name} • {event.venue?.address}</strong>
                </div>
              </div>
              <div className={styles.metaRow}>
                <Award size={20} className={styles.metaIcon} />
                <div>
                  <p>Age Restrictions</p>
                  <strong>{event.ageRestriction}</strong>
                </div>
              </div>
            </div>
          </div>

          {/* Description */}
          <div className={`${styles.descriptionCard} glass-panel`}>
            <h2>About the Experience</h2>
            <div
              className={styles.htmlContent}
              dangerouslySetInnerHTML={{ __html: event.description }}
            />
          </div>

          {/* Gallery Carousel */}
          {galleryUrls.length > 0 && (
            <div className={`${styles.galleryCard} glass-panel`}>
              <h2>Gallery Showcase</h2>
              <div className={styles.galleryScroll}>
                {galleryUrls.map((url: string, index: number) => (
                  <img key={index} src={url} alt={`Gallery ${index}`} className={styles.galleryThumb} />
                ))}
              </div>
            </div>
          )}

          {/* Interactive Venues & Maps */}
          <div className={`${styles.mapCard} glass-panel`}>
            <div className={styles.mapHeader}>
              <div>
                <h2>Venue Map & Directions</h2>
                <p>Nearby food, parking, and public transit terminals</p>
              </div>
              {/* Map tabs */}
              <div className={styles.mapTabs}>
                <button
                  className={mapLayer === 'transit' ? styles.activeMapTab : ''}
                  onClick={() => setMapLayer('transit')}
                >
                  Transit
                </button>
                <button
                  className={mapLayer === 'food' ? styles.activeMapTab : ''}
                  onClick={() => setMapLayer('food')}
                >
                  Food
                </button>
                <button
                  className={mapLayer === 'parking' ? styles.activeMapTab : ''}
                  onClick={() => setMapLayer('parking')}
                >
                  Parking
                </button>
              </div>
            </div>

            {/* Premium Custom SVG Map View */}
            <div className={styles.mapCanvas}>
              {/* Map background grids */}
              <svg width="100%" height="100%" viewBox="0 0 200 150" xmlns="http://www.w3.org/2000/svg">
                {/* Background Grid */}
                <rect width="200" height="150" fill="#0f172a" rx="10"/>
                <path d="M 0,25 L 200,25 M 0,50 L 200,50 M 0,75 L 200,75 M 0,100 L 200,100 M 0,125 L 200,125" stroke="#1e293b" strokeWidth="0.5" />
                <path d="M 25,0 L 25,150 M 50,0 L 50,150 M 75,0 L 75,150 M 100,0 L 100,150 M 125,0 L 125,150 M 150,0 L 150,150 M 175,0 L 175,150" stroke="#1e293b" strokeWidth="0.5" />
                
                {/* Transit road paths */}
                <path d="M 10,60 C 50,60 150,110 190,110" fill="none" stroke="#334155" strokeWidth="6" strokeLinecap="round" />
                <path d="M 10,60 C 50,60 150,110 190,110" fill="none" stroke="#64748b" strokeWidth="1" strokeDasharray="3,3" strokeLinecap="round" />
                
                {/* Venue Circle Pin */}
                <circle cx="100" cy="75" r="14" fill="rgba(168, 85, 247, 0.2)" stroke="#a855f7" strokeWidth="2"/>
                <circle cx="100" cy="75" r="5" fill="#a855f7" className="pulse-glow"/>
                <text x="100" y="55" fill="#ffffff" fontSize="7" fontWeight="bold" fontFamily="sans-serif" textAnchor="middle">VENUE</text>

                {/* Conditional Map Layer Pins */}
                {mapPins[mapLayer].map((pin, i) => (
                  <g key={i}>
                    <circle cx={pin.x} cy={pin.y} r="8" fill="rgba(6, 182, 212, 0.2)" stroke="#06b6d4" strokeWidth="1"/>
                    <circle cx={pin.x} cy={pin.y} r="3" fill="#06b6d4"/>
                    <text x={pin.x} y={pin.y - 8} fill="#94a3b8" fontSize="5.5" fontWeight="600" fontFamily="sans-serif" textAnchor="middle">{pin.label}</text>
                  </g>
                ))}
              </svg>
            </div>
            <p className={styles.mapTip}>Directions: Google Map coordinates available on ticket receipt confirmation.</p>
          </div>

          {/* Reviews Section */}
          <div className={`${styles.reviewsCard} glass-panel`}>
            <h2>Reviews & Rating ({event.reviews.length})</h2>
            
            {/* Create review form */}
            <form onSubmit={handleReviewSubmit} className={styles.reviewForm}>
              <h3>Write a Review</h3>
              <div className={styles.ratingRow}>
                <span>Your Rating:</span>
                <div className={styles.stars}>
                  {[1, 2, 3, 4, 5].map((star) => (
                    <button
                      key={star}
                      type="button"
                      onClick={() => setRating(star)}
                      className={rating >= star ? styles.starActive : styles.starInactive}
                    >
                      <Star size={18} fill={rating >= star ? 'currentColor' : 'none'} />
                    </button>
                  ))}
                </div>
              </div>
              <textarea
                placeholder="Share your thoughts about this event experience..."
                value={comment}
                onChange={(e) => setComment(e.target.value)}
                required
                className="glass-input"
                rows={3}
              />
              <button type="submit" disabled={submittingReview} className="btn-primary" style={{ alignSelf: 'flex-start' }}>
                {submittingReview ? 'Submitting...' : 'Submit Review'}
              </button>
            </form>

            {/* List Reviews */}
            <div className={styles.reviewsList}>
              {event.reviews.length === 0 ? (
                <p className={styles.noReviews}>No reviews written yet. Be the first to share your experience!</p>
              ) : (
                event.reviews.map((rev: any) => (
                  <div key={rev.id} className={styles.reviewItem}>
                    <div className={styles.reviewHeader}>
                      <div className={styles.reviewUser}>
                        <div className={styles.avatar}>{rev.user?.name[0]}</div>
                        <strong>{rev.user?.name}</strong>
                      </div>
                      <div className={styles.reviewMeta}>
                        <div className={styles.starDisplay}>
                          {[1, 2, 3, 4, 5].map((s) => (
                            <Star key={s} size={12} fill={rev.rating >= s ? 'currentColor' : 'none'} className={rev.rating >= s ? styles.gold : styles.muted} />
                          ))}
                        </div>
                        <span>{new Date(rev.createdAt).toLocaleDateString()}</span>
                      </div>
                    </div>
                    <p className={styles.reviewComment}>{rev.comment}</p>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>

        {/* RIGHT COLUMN: Ticket tiers & Sticky bookings CTA */}
        <div className={styles.rightCol}>
          <div className={`${styles.ticketTiersCard} glass-panel`}>
            <h3>Ticket Admission Tiers</h3>
            <p className={styles.subtext}>Choose your experience grade</p>
            
            <div className={styles.tiersList}>
              {ticketTypes.map((type: any, index: number) => (
                <div key={index} className={styles.tierItem}>
                  <div className={styles.tierHeader}>
                    <strong>{type.name}</strong>
                    <span>${(event.price * type.priceMultiplier).toFixed(2)}</span>
                  </div>
                  <p className={styles.tierDesc}>{type.description}</p>
                </div>
              ))}
            </div>

            <div className={styles.featuresList}>
              <div className={styles.featureLine}>
                <Compass size={16} />
                <span>Instant SVG QR ticket generation</span>
              </div>
              <div className={styles.featureLine}>
                <Heart size={16} />
                <span>Loyalty coins multiplier awards</span>
              </div>
            </div>

            <Link href={`/events/${event.id}/book`} className="btn-primary" style={{ width: '100%', justifyContent: 'center' }}>
              Select Seating Passes
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
}
