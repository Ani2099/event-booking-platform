'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useAuth } from '@/components/Providers';
import { authAPI } from '@/utils/api';
import Link from 'next/link';
import { KeyRound, Mail, Sparkles, Phone, Lock, Eye, EyeOff } from 'lucide-react';
import styles from '@/styles/components/Auth.module.css';

export default function Login() {
  const router = useRouter();
  const { login } = useAuth();

  // Tab state: 'email' or 'otp'
  const [authMethod, setAuthMethod] = useState<'email' | 'otp'>('email');

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [phone, setPhone] = useState('');
  const [otpCode, setOtpCode] = useState('');
  const [otpSent, setOtpSent] = useState(false);

  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  // Email Submit
  const handleEmailSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      const data = await authAPI.login({ email, password });
      login(data.token, data.user);
      router.push('/');
    } catch (err: any) {
      setError(err.message || 'Login failed');
    } finally {
      setLoading(false);
    }
  };

  // OTP Send
  const handleSendOTP = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      const data = await authAPI.sendOTP(phone);
      setOtpSent(true);
      alert(data.message); // Notify mock OTP code
    } catch (err: any) {
      setError(err.message || 'Failed to send OTP');
    } finally {
      setLoading(false);
    }
  };

  // OTP Verify
  const handleVerifyOTP = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      const data = await authAPI.verifyOTP(phone, otpCode);
      login(data.token, data.user);
      router.push('/');
    } catch (err: any) {
      setError(err.message || 'Invalid OTP code');
    } finally {
      setLoading(false);
    }
  };

  // Social login mock
  const handleSocialLogin = async (provider: string) => {
    setError('');
    try {
      const data = await authAPI.socialLogin({
        email: `${provider.toLowerCase()}_user@gmail.com`,
        name: `${provider} Guest`,
        provider,
        providerId: `social_${Math.random()}`
      });
      login(data.token, data.user);
      router.push('/');
    } catch (err: any) {
      setError('Social Login failed');
    }
  };

  return (
    <div className={styles.authContainer}>
      <div className={`${styles.authCard} glass-panel animate-slide-up`}>
        {/* Glow */}
        <div className={styles.ambientGlow}></div>

        <div className={styles.header}>
          <Sparkles className={styles.icon} />
          <h1>Welcome Back</h1>
          <p>Login to book your premium event passes</p>
        </div>

        {error && <div className={styles.errorAlert}>{error}</div>}

        {/* Tab Selector */}
        <div className={styles.tabs}>
          <button
            type="button"
            className={authMethod === 'email' ? styles.activeTab : ''}
            onClick={() => { setAuthMethod('email'); setError(''); }}
          >
            Email Login
          </button>
          <button
            type="button"
            className={authMethod === 'otp' ? styles.activeTab : ''}
            onClick={() => { setAuthMethod('otp'); setError(''); }}
          >
            Phone OTP
          </button>
        </div>

        {authMethod === 'email' ? (
          <form onSubmit={handleEmailSubmit} className={styles.form}>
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
              <div className={styles.labelRow}>
                <label>Password</label>
                <a href="#" className={styles.forgot}>Forgot Password?</a>
              </div>
              <div className={styles.inputWrapper}>
                <KeyRound size={16} className={styles.inputIcon} />
                <input
                  type={showPassword ? 'text' : 'password'}
                  required
                  placeholder="••••••••"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="glass-input"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className={styles.eyeBtn}
                >
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <button type="submit" disabled={loading} className="btn-primary">
              {loading ? 'Signing in...' : 'Sign In with Email'}
            </button>
          </form>
        ) : (
          <form onSubmit={otpSent ? handleVerifyOTP : handleSendOTP} className={styles.form}>
            <div className={styles.inputGroup}>
              <label>Phone Number</label>
              <div className={styles.inputWrapper}>
                <Phone size={16} className={styles.inputIcon} />
                <input
                  type="tel"
                  required
                  disabled={otpSent}
                  placeholder="+1 (555) 000-0000"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  className="glass-input"
                />
              </div>
            </div>

            {otpSent && (
              <div className={styles.inputGroup}>
                <label>Enter 6-Digit OTP</label>
                <div className={styles.inputWrapper}>
                  <Lock size={16} className={styles.inputIcon} />
                  <input
                    type="text"
                    required
                    maxLength={6}
                    placeholder="123456"
                    value={otpCode}
                    onChange={(e) => setOtpCode(e.target.value)}
                    className="glass-input"
                  />
                </div>
                <p className={styles.otpTip}>Mock code: <strong>123456</strong></p>
              </div>
            )}

            <button type="submit" disabled={loading} className="btn-primary">
              {loading ? 'Processing...' : otpSent ? 'Verify & Sign In' : 'Send Code'}
            </button>
          </form>
        )}

        {/* Divider */}
        <div className={styles.divider}>
          <span>OR CONTINUE WITH</span>
        </div>

        {/* Social Buttons */}
        <div className={styles.socialButtons}>
          <button onClick={() => handleSocialLogin('Google')} className={styles.socialBtn}>
            <img src="https://images.unsplash.com/photo-1573804633927-bfcbcd909acd?auto=format&fit=crop&q=80&w=24" alt="Google" />
            <span>Google</span>
          </button>
          <button onClick={() => handleSocialLogin('Apple')} className={styles.socialBtn}>
            <img src="https://images.unsplash.com/photo-1611186871348-b1ce696e52c9?auto=format&fit=crop&q=80&w=24" alt="Apple" />
            <span>Apple</span>
          </button>
        </div>

        <p className={styles.footerLink}>
          Don't have an account? <Link href="/signup">Sign Up</Link>
        </p>
      </div>
    </div>
  );
}
