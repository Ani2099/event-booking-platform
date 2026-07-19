'use client';

import { Suspense, useState, useEffect } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { eventAPI } from '@/utils/api';
import Link from 'next/link';
import { Search, MapPin, Calendar, Compass, Star, ChevronRight, SlidersHorizontal, Sparkles } from 'lucide-react';
import styles from '@/styles/components/Home.module.css';

function HomeContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const categoryParam = searchParams.get('category') || '';

  const [events, setEvents] = useState<any[]>([]);
  const [categories, setCategories] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  // Search filter states
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCategory, setSelectedCategory] = useState(categoryParam);
  const [selectedLocation, setSelectedLocation] = useState('');
  const [selectedPrice, setSelectedPrice] = useState(''); // '', 'free', 'paid'
  const [selectedDate, setSelectedDate] = useState(''); // '', 'today', 'tomorrow'

  // Fetch categories and events
  const loadData = async () => {
    setLoading(true);
    try {
      const cats = await eventAPI.getCategories();
      setCategories(cats);

      // Build filters
      const filters: Record<string, string> = {};
      if (searchQuery) filters.keyword = searchQuery;
      if (selectedCategory) filters.category = selectedCategory;
      if (selectedLocation) filters.location = selectedLocation;
      if (selectedPrice === 'free') {
        filters.maxPrice = '0';
      } else if (selectedPrice === 'paid') {
        filters.minPrice = '1';
      }
      if (selectedDate === 'today') {
        const today = new Date().toISOString().split('T')[0];
        filters.date = today;
      }

      const evts = await eventAPI.getAll(filters);
      setEvents(evts);
    } catch (e) {
      console.error('Failed to load home page data:', e);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadData();
  }, [selectedCategory, selectedLocation, selectedPrice, selectedDate]);

  useEffect(() => {
    if (categoryParam) {
      setSelectedCategory(categoryParam);
    }
  }, [categoryParam]);

  const handleSearchSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    loadData();
  };

  const handleClearFilters = () => {
    setSearchQuery('');
    setSelectedCategory('');
    setSelectedLocation('');
    setSelectedPrice('');
    setSelectedDate('');
    router.push('/');
  };

  // Highlights/Featured event (usually the first one)
  const featuredEvent = events[0];

  return (
    <div className="container">
      {/* 1. HERO SHOWCASE */}
      {featuredEvent && (
        <section className={`${styles.heroSection} glass-panel animate-slide-up`}>
          <div className={styles.heroImageOverlay}></div>
          <img
            src={featuredEvent.coverImage}
            alt={featuredEvent.title}
            className={styles.heroBgImage}
          />
          <div className={styles.heroContent}>
            <div className={styles.featuredBadge}>
              <Sparkles size={14} />
              <span>FEATURED EVENT</span>
            </div>
            <h1 className={styles.heroTitle}>{featuredEvent.title}</h1>
            <p className={styles.heroDesc}>{featuredEvent.description.replace(/<[^>]*>/g, '').substring(0, 160)}...</p>
            
            <div className={styles.heroMeta}>
              <div className={styles.heroMetaItem}>
                <MapPin size={16} />
                <span>{featuredEvent.venue?.name}</span>
              </div>
              <div className={styles.heroMetaItem}>
                <Calendar size={16} />
                <span>{featuredEvent.date}</span>
              </div>
            </div>

            <Link href={`/events/${featuredEvent.id}`} className="btn-primary">
              <span>Book Passes Now</span>
              <ChevronRight size={18} />
            </Link>
          </div>
        </section>
      )}

      {/* 2. SEARCH & FILTER DRAWER */}
      <section className={`${styles.searchSection} glass-panel`}>
        <form onSubmit={handleSearchSubmit} className={styles.searchForm}>
          <div className={styles.searchBar}>
            <Search className={styles.searchIcon} size={18} />
            <input
              type="text"
              placeholder="Search concerts, standups, tournaments..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="glass-input"
            />
          </div>

          <div className={styles.filtersRow}>
            {/* Location selector */}
            <div className={styles.filterItem}>
              <MapPin size={16} className={styles.filterIcon} />
              <select
                value={selectedLocation}
                onChange={(e) => setSelectedLocation(e.target.value)}
                className={styles.filterSelect}
              >
                <option value="">All Cities</option>
                <option value="New York">New York</option>
                <option value="London">London</option>
                <option value="Toronto">Toronto</option>
                <option value="San Francisco">San Francisco</option>
              </select>
            </div>

            {/* Price selector */}
            <div className={styles.filterItem}>
              <SlidersHorizontal size={16} className={styles.filterIcon} />
              <select
                value={selectedPrice}
                onChange={(e) => setSelectedPrice(e.target.value)}
                className={styles.filterSelect}
              >
                <option value="">All Prices</option>
                <option value="paid">Paid Admission</option>
                <option value="free">Free Events</option>
              </select>
            </div>

            {/* Date selector */}
            <div className={styles.filterItem}>
              <Calendar size={16} className={styles.filterIcon} />
              <select
                value={selectedDate}
                onChange={(e) => setSelectedDate(e.target.value)}
                className={styles.filterSelect}
              >
                <option value="">Any Date</option>
                <option value="today">Today</option>
              </select>
            </div>

            <button type="submit" className="btn-primary" style={{ padding: '8px 16px', fontSize: '13px' }}>
              Apply
            </button>

            {(searchQuery || selectedCategory || selectedLocation || selectedPrice || selectedDate) && (
              <button type="button" onClick={handleClearFilters} className={styles.clearBtn}>
                Clear
              </button>
            )}
          </div>
        </form>
      </section>

      {/* 3. CATEGORIES ROW */}
      <section className={styles.categoriesSection}>
        <div className={styles.sectionHeader}>
          <h2>Explore Categories</h2>
          <p>Find the best experiences by theme</p>
        </div>
        <div className={styles.categoriesGrid}>
          {categories.map((cat) => {
            const isActive = selectedCategory === cat.id;
            return (
              <button
                key={cat.id}
                onClick={() => setSelectedCategory(isActive ? '' : cat.id)}
                className={`${styles.categoryCard} ${isActive ? styles.activeCategory : ''} glass-panel`}
              >
                <Compass size={22} className={styles.categoryIcon} />
                <span>{cat.name}</span>
              </button>
            );
          })}
        </div>
      </section>

      {/* 4. MAIN EVENTS CATALOG */}
      <section className={styles.eventsCatalog}>
        <div className={styles.sectionHeader}>
          <h2>Trending Events Nearby</h2>
          <p>Highly anticipated bookings selling out soon</p>
        </div>

        {loading ? (
          <div className={styles.eventsGrid}>
            {[1, 2, 3, 4].map((i) => (
              <div key={i} className={`${styles.skeletonCard} glass-panel`}>
                <div className="skeleton" style={{ height: '200px', borderRadius: '12px 12px 0 0' }}></div>
                <div style={{ padding: '16px' }}>
                  <div className="skeleton" style={{ height: '20px', width: '80%', marginBottom: '12px' }}></div>
                  <div className="skeleton" style={{ height: '14px', width: '40%', marginBottom: '16px' }}></div>
                  <div className="skeleton" style={{ height: '36px', width: '100%' }}></div>
                </div>
              </div>
            ))}
          </div>
        ) : events.length === 0 ? (
          <div className={`${styles.emptyState} glass-panel`}>
            <h3>No Events Found</h3>
            <p>We couldn't find any events matching your active filter criteria.</p>
            <button onClick={handleClearFilters} className="btn-secondary">Reset Filters</button>
          </div>
        ) : (
          <div className={styles.eventsGrid}>
            {events.map((event) => (
              <div key={event.id} className={`${styles.eventCard} glass-panel`}>
                <div className={styles.cardHeader}>
                  <img src={event.coverImage} alt={event.title} className={styles.cardImg} />
                  <span className={styles.cardCategory}>{event.category?.name}</span>
                </div>
                <div className={styles.cardBody}>
                  <div className={styles.cardLocation}>
                    <MapPin size={12} />
                    <span>{event.venue?.name} • {event.venue?.address.split(',').slice(-2)[0]}</span>
                  </div>
                  <h3 className={styles.cardTitle}>{event.title}</h3>
                  <div className={styles.cardFooter}>
                    <div className={styles.cardPrice}>
                      <span>Starts from</span>
                      <p>${event.price.toFixed(2)}</p>
                    </div>
                    <Link href={`/events/${event.id}`} className="btn-secondary" style={{ padding: '8px 16px', fontSize: '13px' }}>
                      Details
                    </Link>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}

export default function Home() {
  return (
    <Suspense fallback={
      <div className="container" style={{ padding: '40px' }}>
        <div className="skeleton" style={{ height: '300px' }}></div>
      </div>
    }>
      <HomeContent />
    </Suspense>
  );
}
