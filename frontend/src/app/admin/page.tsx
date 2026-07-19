'use client';

import { useState, useEffect } from 'react';
import { dashboardAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import { useRouter } from 'next/navigation';
import { ShieldCheck, ShieldAlert, Users, Compass, DollarSign, Calendar, Flame, RefreshCcw } from 'lucide-react';
import styles from '@/styles/components/Admin.module.css';

export default function Admin() {
  const router = useRouter();
  const { user } = useAuth();

  const [metrics, setMetrics] = useState<any>(null);
  const [flaggedTx, setFlaggedTx] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  const fetchAdminData = async () => {
    setLoading(true);
    try {
      const data = await dashboardAPI.getAdminStats();
      setMetrics(data.metrics);
      setFlaggedTx(data.flaggedTransactions);
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (!user || user.role !== 'ADMIN') {
      router.push('/login');
      return;
    }
    fetchAdminData();
  }, [user]);

  // Handle Moderation actions
  const handleModerate = (id: string, action: 'APPROVE' | 'REJECT') => {
    alert(`Platform Action: Transaction ${id} has been moderated as ${action}.`);
    // Filter out locally
    setFlaggedTx((prev) => prev.filter((item) => item.id !== id));
  };

  if (loading) {
    return <div className="container" style={{ padding: '40px' }}><div className="skeleton" style={{ height: '300px' }}></div></div>;
  }

  return (
    <div className="container">
      <div className={styles.header}>
        <div>
          <h1>Global System Center</h1>
          <p>Oversee platform scaling metrics, audit financial logs, and moderate transaction risks</p>
        </div>
        <button onClick={fetchAdminData} className="btn-secondary" style={{ padding: '8px 14px' }}>
          <RefreshCcw size={14} />
          <span>Sync Logs</span>
        </button>
      </div>

      {/* 1. METRICS CARDS */}
      {metrics && (
        <section className={styles.metricsGrid}>
          <div className={`${styles.metricCard} glass-panel`}>
            <div className={styles.metricHeader}>
              <Users size={18} />
              <span>Registered Buyers</span>
            </div>
            <h3>{metrics.users}</h3>
          </div>

          <div className={`${styles.metricCard} glass-panel`}>
            <div className={styles.metricHeader}>
              <Users size={18} style={{ color: 'var(--accent-purple)' }} />
              <span>Host Organizers</span>
            </div>
            <h3>{metrics.organizers}</h3>
          </div>

          <div className={`${styles.metricCard} glass-panel`}>
            <div className={styles.metricHeader}>
              <Compass size={18} style={{ color: 'var(--accent-blue)' }} />
              <span>Live Listings</span>
            </div>
            <h3>{metrics.events}</h3>
          </div>

          <div className={`${styles.metricCard} glass-panel`}>
            <div className={styles.metricHeader}>
              <DollarSign size={18} style={{ color: 'var(--color-success)' }} />
              <span>Platform Revenue</span>
            </div>
            <h3 className={styles.revenueText}>${metrics.revenue.toFixed(2)}</h3>
          </div>
        </section>
      )}

      {/* 2. AI SCALPER & FRAUD CONTROL LIST */}
      <section className={`${styles.fraudCard} glass-panel`}>
        <div className={styles.cardHeader}>
          <ShieldAlert className={styles.alertIcon} size={22} />
          <div>
            <h2>AI Scalper & Fraud Moderation</h2>
            <p>Transactions flagged automatically for bulk buying scalper patterns, proxies, or high-value velocity risks</p>
          </div>
        </div>

        <div className={styles.flaggedList}>
          {flaggedTx.length === 0 ? (
            <div className={styles.emptyFraudState}>
              <ShieldCheck className={styles.okIcon} size={36} />
              <p>All clear! No pending high-risk transaction alerts detected on the gateway.</p>
            </div>
          ) : (
            flaggedTx.map((tx) => (
              <div key={tx.id} className={styles.flaggedItem}>
                <div className={styles.flaggedMeta}>
                  <div className={styles.badgeRow}>
                    <span className={styles.severityBadge}>{tx.severity} RISK</span>
                    <span className={styles.bookingId}>Tx ID: {tx.id}</span>
                  </div>
                  <p className={styles.reasonText}>Reason: <strong>{tx.reason}</strong></p>
                  <p className={styles.userText}>User Persona: {tx.userId} | Amount: <strong>${tx.amount.toFixed(2)}</strong></p>
                </div>
                <div className={styles.flaggedActions}>
                  <button
                    onClick={() => handleModerate(tx.id, 'APPROVE')}
                    className="btn-primary"
                    style={{ padding: '8px 12px', fontSize: '12px', background: 'var(--color-success)', boxShadow: 'none' }}
                  >
                    Authorize
                  </button>
                  <button
                    onClick={() => handleModerate(tx.id, 'REJECT')}
                    className="btn-secondary"
                    style={{ padding: '8px 12px', fontSize: '12px', color: 'var(--color-danger)' }}
                  >
                    Void & Refund
                  </button>
                </div>
              </div>
            ))
          )}
        </div>
      </section>
    </div>
  );
}
