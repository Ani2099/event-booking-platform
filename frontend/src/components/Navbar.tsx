'use client';

import Link from 'next/link';
import { useAuth } from './Providers';
import { Music, Trophy, Laugh, Sparkles, User, Calendar, LogOut, Shield, Briefcase, Coins } from 'lucide-react';
import styles from '@/styles/components/Navbar.module.css';

export default function Navbar() {
  const { user, logout } = useAuth();

  return (
    <header className={`${styles.navbar} glass-panel`}>
      <div className={styles.navContainer}>
        {/* Logo */}
        <Link href="/" className={styles.logo}>
          <Sparkles className={styles.logoIcon} />
          <span>EPIC<span>PASS</span></span>
        </Link>

        {/* Navigation Categories Links */}
        <nav className={styles.navLinks}>
          <Link href="/?category=Concerts" className={styles.navItem}>
            <Music size={16} />
            <span>Concerts</span>
          </Link>
          <Link href="/?category=Sports" className={styles.navItem}>
            <Trophy size={16} />
            <span>Sports</span>
          </Link>
          <Link href="/?category=Comedy" className={styles.navItem}>
            <Laugh size={16} />
            <span>Comedy</span>
          </Link>
        </nav>

        {/* User Auth Profiles Controls */}
        <div className={styles.actions}>
          {user ? (
            <>
              {/* Loyalty coins tag */}
              <div className={styles.loyaltyBadge}>
                <Coins size={15} className={styles.goldCoins} />
                <span>{user.loyaltyPoints} Coins</span>
              </div>

              {/* Conditional dashboards */}
              {user.role === 'ADMIN' && (
                <Link href="/admin" className={`${styles.dashboardBtn} ${styles.adminGlow}`}>
                  <Shield size={16} />
                  <span>Admin</span>
                </Link>
              )}

              {user.role === 'ORGANIZER' && (
                <Link href="/organizer" className={styles.dashboardBtn}>
                  <Briefcase size={16} />
                  <span>Organizer</span>
                </Link>
              )}

              <Link href="/bookings" className={styles.navIconLink} title="My Tickets">
                <Calendar size={18} />
                <span className={styles.mobileText}>Tickets</span>
              </Link>

              <div className={styles.profileSection}>
                <div className={styles.userAvatar}>
                  <User size={16} />
                </div>
                <div className={styles.userDetails}>
                  <p className={styles.userName}>{user.name}</p>
                  <p className={styles.userRole}>{user.role.toLowerCase()}</p>
                </div>
                <button onClick={logout} className={styles.logoutBtn} title="Sign Out">
                  <LogOut size={16} />
                </button>
              </div>
            </>
          ) : (
            <div className={styles.authButtons}>
              <Link href="/login" className={styles.loginBtn}>Sign In</Link>
              <Link href="/signup" className="btn-primary">Register</Link>
            </div>
          )}
        </div>
      </div>
    </header>
  );
}
