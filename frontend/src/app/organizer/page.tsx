'use client';

import { useState, useEffect } from 'react';
import { dashboardAPI, eventAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import { useRouter } from 'next/navigation';
import { TrendingUp, Users, DollarSign, Calendar, Sparkles, PlusCircle, ScanLine, Compass, MapPin } from 'lucide-react';
import styles from '@/styles/components/Organizer.module.css';

export default function Organizer() {
  const router = useRouter();
  const { user } = useAuth();

  // Metrics
  const [metrics, setMetrics] = useState<any>(null);
  const [eventSales, setEventSales] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  // Create Event Form States
  const [showCreateForm, setShowCreateForm] = useState(false);
  const [categories, setCategories] = useState<any[]>([]);
  const [venues, setVenues] = useState<any[]>([]);

  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [price, setPrice] = useState('');
  const [date, setDate] = useState('');
  const [time, setTime] = useState('');
  const [duration, setDuration] = useState('2h 30m');
  const [categoryId, setCategoryId] = useState('');
  const [venueId, setVenueId] = useState('');
  const [generatingAI, setGeneratingAI] = useState(false);
  const [submittingEvent, setSubmittingEvent] = useState(false);

  // Ticket Scanner Simulation States
  const [scanCode, setScanCode] = useState('');
  const [scanResult, setScanResult] = useState<any>(null);
  const [scanError, setScanError] = useState('');
  const [scanning, setScanning] = useState(false);

  const fetchOrganizerData = async () => {
    try {
      const data = await dashboardAPI.getOrganizerStats();
      setMetrics(data.metrics);
      setEventSales(data.eventSalesBreakdown);

      const cats = await eventAPI.getCategories();
      setCategories(cats);
      const vens = await eventAPI.getVenues();
      setVenues(vens);
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (!user || (user.role !== 'ORGANIZER' && user.role !== 'ADMIN')) {
      router.push('/login');
      return;
    }
    fetchOrganizerData();
  }, [user]);

  // AI Description Generator trigger
  const handleAIGenerate = async () => {
    if (!title || !categoryId) {
      alert('Please fill out the Event Title and select a Category first so the AI has context.');
      return;
    }
    setGeneratingAI(true);
    try {
      const catObj = categories.find((c) => c.id === categoryId);
      const res = await eventAPI.generateAIDescription(title, catObj ? catObj.name : 'Events');
      setDescription(res.description);
    } catch (err: any) {
      alert(err.message || 'AI Generation failed');
    } finally {
      setGeneratingAI(false);
    }
  };

  // Submit Event Form
  const handleCreateSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!categoryId || !venueId) {
      alert('Please choose a valid Category and Venue.');
      return;
    }
    setSubmittingEvent(true);
    try {
      await eventAPI.create({
        title,
        description,
        price,
        date,
        time,
        duration,
        venueId,
        categoryId
      });
      alert('Event created successfully with seat layouts generated!');
      setShowCreateForm(false);
      // Reset fields
      setTitle('');
      setDescription('');
      setPrice('');
      setDate('');
      setTime('');
      fetchOrganizerData();
    } catch (err: any) {
      alert(err.message || 'Failed to create event');
    } finally {
      setSubmittingEvent(false);
    }
  };

  // Scan Ticket Verification
  const handleScanTicket = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!scanCode) return;
    setScanning(true);
    setScanResult(null);
    setScanError('');
    try {
      const res = await dashboardAPI.scanTicket(scanCode);
      setScanResult(res);
    } catch (err: any) {
      setScanError(err.message || 'Ticket verification failed. Access Denied.');
    } finally {
      setScanning(false);
    }
  };

  if (loading) {
    return <div className="container" style={{ padding: '40px' }}><div className="skeleton" style={{ height: '300px' }}></div></div>;
  }

  return (
    <div className="container">
      {/* Header */}
      <div className={styles.header}>
        <div>
          <h1>Organizer Control Desk</h1>
          <p>Schedule shows, audit ticket metrics, and scan gates admittance</p>
        </div>
        
        <div className={styles.headerActions}>
          <button onClick={() => setShowCreateForm(!showCreateForm)} className="btn-primary">
            <PlusCircle size={16} />
            <span>{showCreateForm ? 'View Dashboard' : 'Host New Event'}</span>
          </button>
        </div>
      </div>

      {!showCreateForm ? (
        <>
          {/* 1. METRICS CARDS */}
          {metrics && (
            <section className={styles.metricsGrid}>
              <div className={`${styles.metricCard} glass-panel`}>
                <div className={styles.metricHeader}>
                  <Compass size={20} className={styles.metricIcon} />
                  <span>Hosted Events</span>
                </div>
                <h3>{metrics.eventsCount}</h3>
              </div>

              <div className={`${styles.metricCard} glass-panel`}>
                <div className={styles.metricHeader}>
                  <Users size={20} className={styles.metricIcon} />
                  <span>Tickets Sold</span>
                </div>
                <h3>{metrics.totalTicketsSold}</h3>
              </div>

              <div className={`${styles.metricCard} glass-panel`}>
                <div className={styles.metricHeader}>
                  <DollarSign size={20} className={styles.metricIcon} />
                  <span>Total Earnings</span>
                </div>
                <h3 className={styles.glowText}>${metrics.totalRevenue.toFixed(2)}</h3>
              </div>
            </section>
          )}

          {/* 2. DUAL LAYOUT: Left Sales Breakdown | Right Gates Scanner */}
          <div className={styles.dualGrid}>
            <div className={`${styles.breakdownCard} glass-panel`}>
              <h2>Ticketing Sales Breakdown</h2>
              
              <div className={styles.tableWrapper}>
                <table className={styles.salesTable}>
                  <thead>
                    <tr>
                      <th>Event Title</th>
                      <th>Scheduled Date</th>
                      <th>Tickets Sold</th>
                      <th>Gross Revenue</th>
                    </tr>
                  </thead>
                  <tbody>
                    {eventSales.length === 0 ? (
                      <tr>
                        <td colSpan={4} style={{ textAlign: 'center', color: 'var(--text-muted)' }}>
                          No sales tracked yet.
                        </td>
                      </tr>
                    ) : (
                      eventSales.map((sales) => (
                        <tr key={sales.eventId}>
                          <td><strong>{sales.title}</strong></td>
                          <td>{sales.date}</td>
                          <td>{sales.ticketsCount} sold</td>
                          <td style={{ color: 'var(--accent-blue)', fontWeight: 700 }}>${sales.revenue.toFixed(2)}</td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>
            </div>

            {/* Simulated Gates QR barcode Scanner */}
            <div className={`${styles.scannerCard} glass-panel`}>
              <div className={styles.scannerHeader}>
                <ScanLine size={20} />
                <h2>Gate Check-in Verification</h2>
              </div>
              <p className={styles.scannerMeta}>Simulate terminal ticket validation. Type a Booking ID to authorize admittance.</p>

              <form onSubmit={handleScanTicket} className={styles.scanForm}>
                <input
                  type="text"
                  placeholder="Booking ID (e.g. BK-YHZ)"
                  value={scanCode}
                  onChange={(e) => setScanCode(e.target.value.toUpperCase())}
                  required
                  className="glass-input"
                />
                <button type="submit" disabled={scanning} className="btn-primary" style={{ justifyContent: 'center' }}>
                  {scanning ? 'Verifying...' : 'Validate Code'}
                </button>
              </form>

              {scanError && <div className={styles.scanErrorAlert}>{scanError}</div>}
              {scanResult && (
                <div className={styles.scanSuccessAlert}>
                  <h4>{scanResult.message}</h4>
                  <div className={styles.scanDetails}>
                    <p>Event: <strong>{scanResult.details.eventTitle}</strong></p>
                    <p>Seats: <strong>{scanResult.details.seats}</strong></p>
                    <p>Class: <strong>{scanResult.details.ticketType}</strong></p>
                    <p>Count: <strong>{scanResult.details.quantity}</strong></p>
                  </div>
                </div>
              )}
            </div>
          </div>
        </>
      ) : (
        /* Host Event Form */
        <section className={`${styles.createFormCard} glass-panel animate-slide-up`}>
          <h2>Configure Event Show Details</h2>
          <p className={styles.formMeta}>Seating configurations and layout metrics will be automatically generated upon creation.</p>
          
          <form onSubmit={handleCreateSubmit} className={styles.createForm}>
            <div className={styles.formGrid}>
              <div className={styles.inputGroup}>
                <label>Event Name / Title</label>
                <input
                  type="text"
                  required
                  placeholder="Neon Horizon World Tour"
                  value={title}
                  onChange={(e) => setTitle(e.target.value)}
                  className="glass-input"
                />
              </div>

              <div className={styles.inputGroup}>
                <label>Select Category</label>
                <select
                  value={categoryId}
                  onChange={(e) => setCategoryId(e.target.value)}
                  className="glass-input"
                  required
                >
                  <option value="">Choose category...</option>
                  {categories.map((c) => (
                    <option key={c.id} value={c.id}>{c.name}</option>
                  ))}
                </select>
              </div>

              <div className={styles.inputGroup}>
                <label>Standard Admission Base Price ($)</label>
                <input
                  type="number"
                  required
                  placeholder="50.00"
                  value={price}
                  onChange={(e) => setPrice(e.target.value)}
                  className="glass-input"
                />
              </div>

              <div className={styles.inputGroup}>
                <label>Scheduled Show Date</label>
                <input
                  type="date"
                  required
                  value={date}
                  onChange={(e) => setDate(e.target.value)}
                  className="glass-input"
                />
              </div>

              <div className={styles.inputGroup}>
                <label>Start Time (24h format)</label>
                <input
                  type="text"
                  required
                  placeholder="19:30"
                  value={time}
                  onChange={(e) => setTime(e.target.value)}
                  className="glass-input"
                />
              </div>

              <div className={styles.inputGroup}>
                <label>Event Duration</label>
                <input
                  type="text"
                  required
                  value={duration}
                  onChange={(e) => setDuration(e.target.value)}
                  className="glass-input"
                />
              </div>

              <div className={styles.inputGroup} style={{ gridColumn: 'span 2' }}>
                <label>Select Location Venue</label>
                <select
                  value={venueId}
                  onChange={(e) => setVenueId(e.target.value)}
                  className="glass-input"
                  required
                >
                  <option value="">Choose venue...</option>
                  {venues.map((v) => (
                    <option key={v.id} value={v.id}>{v.name} ({v.address})</option>
                  ))}
                </select>
              </div>

              <div className={styles.inputGroup} style={{ gridColumn: 'span 2' }}>
                <div className={styles.labelRow}>
                  <label>HTML Description (Or use AI to generate)</label>
                  <button
                    type="button"
                    onClick={handleAIGenerate}
                    disabled={generatingAI}
                    className={styles.aiBtn}
                  >
                    <Sparkles size={14} />
                    <span>{generatingAI ? 'AI Writing...' : 'AI Generate Description'}</span>
                  </button>
                </div>
                <textarea
                  rows={6}
                  required
                  placeholder="Write details about the show context, lineup, facilities, and food stalls..."
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  className="glass-input"
                />
              </div>
            </div>

            <div className={styles.formActions}>
              <button type="submit" disabled={submittingEvent} className="btn-primary">
                {submittingEvent ? 'Creating Event...' : 'Launch Show'}
              </button>
              <button type="button" onClick={() => setShowCreateForm(false)} className="btn-secondary">
                Cancel
              </button>
            </div>
          </form>
        </section>
      )}
    </div>
  );
}
