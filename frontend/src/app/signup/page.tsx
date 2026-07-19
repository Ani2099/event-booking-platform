'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useAuth } from '@/components/Providers';
import { authAPI } from '@/utils/api';
import Link from 'next/link';
import { KeyRound, Mail, Sparkles, User, Briefcase, ShieldAlert } from 'lucide-react';
import styles from '@/styles/components/Auth.module.css';

export default function Signup() {
  const router = useRouter();
  const { login } = useAuth();

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [role, setRole] = useState<'USER' | 'ORGANIZER' | 'ADMIN'>('USER');

  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      const data = await authAPI.signup({ email, password, name, role });
      login(data.token, data.user);
      router.push('/');
    } catch (err: any) {
      setError(err.message || 'Registration failed');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className={styles.authContainer}>
      <div className={`${styles.authCard} glass-panel animate-slide-up`}>
        <div className={styles.ambientGlow}></div>

        <div className={styles.header}>
          <Sparkles className={styles.icon} />
          <h1>Create Account</h1>
          <p>Sign up to lock in your seat tickets</p>
        </div>

        {error && <div className={styles.errorAlert}>{error}</div>}

        <form onSubmit={handleSubmit} className={styles.form}>
          <div className={styles.inputGroup}>
            <label>Full Name</label>
            <div className={styles.inputWrapper}>
              <User size={16} className={styles.inputIcon} />
              <input
                type="text"
                required
                placeholder="John Doe"
                value={name}
                onChange={(e) => setName(e.target.value)}
                className="glass-input"
              />
            </div>
          </div>

          <div className={styles.inputGroup}>
            <label>Email Address</label>
            <div className={styles.inputWrapper}>
              <Mail size={16} className={styles.inputIcon} />
              <input
                type="email"
                required
                placeholder="name@example.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="glass-input"
              />
            </div>
          </div>

          <div className={styles.inputGroup}>
            <label>Password</label>
            <div className={styles.inputWrapper}>
              <KeyRound size={16} className={styles.inputIcon} />
              <input
                type="password"
                required
                placeholder="Min 6 characters"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="glass-input"
              />
            </div>
          </div>

          {/* Role Choice */}
          <div className={styles.inputGroup}>
            <label>Select User Persona (For Testing Dashboards)</label>
            <div className={styles.roleGrid}>
              <button
                type="button"
                className={`${styles.roleCard} ${role === 'USER' ? styles.activeRole : ''}`}
                onClick={() => setRole('USER')}
              >
                <User size={18} />
                <span>Ticket Buyer</span>
              </button>
              <button
                type="button"
                className={`${styles.roleCard} ${role === 'ORGANIZER' ? styles.activeRole : ''}`}
                onClick={() => setRole('ORGANIZER')}
              >
                <Briefcase size={18} />
                <span>Event Organizer</span>
              </button>
              <button
                type="button"
                className={`${styles.roleCard} ${role === 'ADMIN' ? styles.activeRole : ''}`}
                onClick={() => setRole('ADMIN')}
              >
                <ShieldAlert size={18} />
                <span>Site Admin</span>
              </button>
            </div>
          </div>

          <button type="submit" disabled={loading} className="btn-primary">
            {loading ? 'Creating...' : 'Create Account'}
          </button>
        </form>

        <p className={styles.footerLink}>
          Already have an account? <Link href="/login">Sign In</Link>
        </p>
      </div>
    </div>
  );
}
