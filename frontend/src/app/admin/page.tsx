'use client';

import { useState, useEffect } from 'react';
import { dashboardAPI, eventAPI, adminAPI } from '@/utils/api';
import { useAuth } from '@/components/Providers';
import { useRouter } from 'next/navigation';
import { ShieldCheck, ShieldAlert, Users, Compass, DollarSign, Calendar, RefreshCcw, Plus, Edit, Trash2, Search, SlidersHorizontal } from 'lucide-react';
import styles from '@/styles/components/Admin.module.css';

// Material UI Imports
import {
  ThemeProvider,
  createTheme,
  Box,
  Tab,
  Tabs,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  Select,
  MenuItem,
  FormControl,
  InputLabel,
  Grid,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  TablePagination,
  CircularProgress,
  Snackbar,
  Alert
} from '@mui/material';

// Dark Theme matches EpicPass palette
const darkTheme = createTheme({
  palette: {
    mode: 'dark',
    primary: { main: '#a855f7' }, // Purple Accent
    secondary: { main: '#06b6d4' }, // Sky Blue Accent
    background: {
      default: '#0b0f19',
      paper: '#111827',
    },
    text: {
      primary: '#f3f4f6',
      secondary: '#9ca3af',
    }
  },
  typography: {
    fontFamily: 'Outfit, system-ui, sans-serif',
  },
  components: {
    MuiDialog: {
      styleOverrides: {
        paper: {
          border: '1px solid rgba(255, 255, 255, 0.08)',
          boxShadow: '0 8px 32px 0 rgba(0, 0, 0, 0.37)',
          backdropFilter: 'blur(8px)',
        }
      }
    }
  }
});

interface TabPanelProps {
  children?: React.ReactNode;
  index: number;
  value: number;
}

function CustomTabPanel(props: TabPanelProps) {
  const { children, value, index, ...other } = props;
  return (
    <div
      role="tabpanel"
      hidden={value !== index}
      id={`simple-tabpanel-${index}`}
      aria-labelledby={`simple-tab-${index}`}
      {...other}
    >
      {value === index && <Box sx={{ pt: 3 }}>{children}</Box>}
    </div>
  );
}

export default function Admin() {
  const router = useRouter();
  const { user } = useAuth();

  // Navigation Tabs state
  const [tabValue, setTabValue] = useState(0);

  // States for System health
  const [metrics, setMetrics] = useState<any>(null);
  const [flaggedTx, setFlaggedTx] = useState<any[]>([]);
  const [loadingStats, setLoadingStats] = useState(true);

  // States for Events tab
  const [events, setEvents] = useState<any[]>([]);
  const [categories, setCategories] = useState<any[]>([]);
  const [venues, setVenues] = useState<any[]>([]);
  const [totalEventsCount, setTotalEventsCount] = useState(0);
  const [loadingEvents, setLoadingEvents] = useState(true);

  // Filters state
  const [page, setPage] = useState(0);
  const [rowsPerPage, setRowsPerPage] = useState(5);
  const [searchQuery, setSearchQuery] = useState('');
  const [sortBy, setSortBy] = useState('createdAt');
  const [sortOrder, setSortOrder] = useState('desc');

  // Dialog forms state
  const [openFormDialog, setOpenFormDialog] = useState(false);
  const [isEditing, setIsEditing] = useState(false);
  const [selectedEventId, setSelectedEventId] = useState<string | null>(null);

  // Form Fields
  const [formTitle, setFormTitle] = useState('');
  const [formDescription, setFormDescription] = useState('');
  const [formPrice, setFormPrice] = useState<number>(50);
  const [formDate, setFormDate] = useState('');
  const [formTime, setFormTime] = useState('');
  const [formDuration, setFormDuration] = useState('2h 00m');
  const [formAgeRestriction, setFormAgeRestriction] = useState('All Ages');
  const [formLanguages, setFormLanguages] = useState('English');
  const [formFacilities, setFormFacilities] = useState('Parking, Restrooms, Food Stall');
  const [formVenueId, setFormVenueId] = useState('');
  const [formCategoryId, setFormCategoryId] = useState('');
  const [formCoverImage, setFormCoverImage] = useState('');
  const [formRows, setFormRows] = useState<number>(8);
  const [formCols, setFormCols] = useState<number>(10);
  
  // Custom specifications (FAQs, Terms, Refund Policy)
  const [formFAQs, setFormFAQs] = useState('');
  const [formTerms, setFormTerms] = useState('');
  const [formRefundPolicy, setFormRefundPolicy] = useState('');

  // Notifications status
  const [toastOpen, setToastOpen] = useState(false);
  const [toastMessage, setToastMessage] = useState('');
  const [toastSeverity, setToastSeverity] = useState<'success' | 'error'>('success');

  const showToast = (message: string, severity: 'success' | 'error' = 'success') => {
    setToastMessage(message);
    setToastSeverity(severity);
    setToastOpen(true);
  };

  const handleTabChange = (event: React.SyntheticEvent, newValue: number) => {
    setTabValue(newValue);
  };

  const fetchAdminData = async () => {
    setLoadingStats(true);
    try {
      const data = await dashboardAPI.getAdminStats();
      setMetrics(data.metrics);
      setFlaggedTx(data.flaggedTransactions);
    } catch (e) {
      console.error(e);
      showToast('Failed to load system metrics', 'error');
    } finally {
      setLoadingStats(false);
    }
  };

  const fetchEventsData = async () => {
    setLoadingEvents(true);
    try {
      const data = await adminAPI.getEvents({
        page: page + 1,
        limit: rowsPerPage,
        sortBy,
        sortOrder,
        search: searchQuery
      });
      setEvents(data.events);
      setTotalEventsCount(data.total);
    } catch (e) {
      console.error(e);
      showToast('Failed to fetch events list', 'error');
    } finally {
      setLoadingEvents(false);
    }
  };

  const loadDropdowns = async () => {
    try {
      const [cats, vens] = await Promise.all([
        eventAPI.getCategories(),
        eventAPI.getVenues()
      ]);
      setCategories(cats);
      setVenues(vens);
    } catch (e) {
      console.error('Failed to load category/venue dropdown data', e);
    }
  };

  useEffect(() => {
    if (!user || (user.role !== 'ADMIN' && user.role !== 'ORGANIZER')) {
      router.push('/login');
      return;
    }
    fetchAdminData();
    fetchEventsData();
    loadDropdowns();
  }, [user, page, rowsPerPage, sortBy, sortOrder]);

  const handleModerate = (id: string, action: 'APPROVE' | 'REJECT') => {
    showToast(`Transaction ${id} moderated: ${action}`, 'success');
    setFlaggedTx((prev) => prev.filter((item) => item.id !== id));
  };

  const handleSearchSubmit = (e: any) => {
    e.preventDefault();
    setPage(0);
    fetchEventsData();
  };

  const handleOpenCreateDialog = () => {
    setIsEditing(false);
    setSelectedEventId(null);
    setFormTitle('');
    setFormDescription('');
    setFormPrice(50);
    setFormDate('');
    setFormTime('');
    setFormDuration('2h 00m');
    setFormAgeRestriction('All Ages');
    setFormLanguages('English');
    setFormFacilities('Parking, Restrooms, Food Stall');
    setFormVenueId(venues[0]?.id || '');
    setFormCategoryId(categories[0]?.id || '');
    setFormCoverImage('');
    setFormRows(8);
    setFormCols(10);
    setFormFAQs('');
    setFormTerms('');
    setFormRefundPolicy('');
    setOpenFormDialog(true);
  };

  const handleOpenEditDialog = (event: any) => {
    setIsEditing(true);
    setSelectedEventId(event.id);
    setFormTitle(event.title);
    setFormDescription(event.description);
    setFormPrice(event.price);
    setFormDate(event.date);
    setFormTime(event.time);
    setFormDuration(event.duration);
    setFormAgeRestriction(event.ageRestriction);
    setFormLanguages(event.languages);
    setFormFacilities(event.facilities);
    setFormVenueId(event.venueId);
    setFormCategoryId(event.categoryId);
    setFormCoverImage(event.coverImage);
    setFormRows(event.seatLayouts?.[0]?.rows || 8);
    setFormCols(event.seatLayouts?.[0]?.cols || 10);

    // Extract optional values from description if encoded
    setFormFAQs('');
    setFormTerms('');
    setFormRefundPolicy('');
    setOpenFormDialog(true);
  };

  const handleFormSubmit = async () => {
    if (!formTitle || !formDescription || !formDate || !formTime || !formVenueId || !formCategoryId) {
      showToast('Please fill out all required fields', 'error');
      return;
    }

    const payload = {
      title: formTitle,
      description: formDescription,
      price: formPrice,
      date: formDate,
      time: formTime,
      duration: formDuration,
      ageRestriction: formAgeRestriction,
      languages: formLanguages,
      facilities: formFacilities,
      venueId: formVenueId,
      categoryId: formCategoryId,
      coverImage: formCoverImage,
      rows: formRows,
      cols: formCols
    };

    try {
      if (isEditing && selectedEventId) {
        await adminAPI.updateEvent(selectedEventId, payload);
        showToast('Event updated successfully!');
      } else {
        await adminAPI.createEvent(payload);
        showToast('Event created successfully!');
      }
      setOpenFormDialog(false);
      fetchEventsData();
      fetchAdminData();
    } catch (e: any) {
      showToast(e.message || 'Operation failed', 'error');
    }
  };

  const handleDeleteEvent = async (id: string) => {
    if (!confirm('Are you sure you want to delete this event? This action is permanent.')) return;
    try {
      await adminAPI.deleteEvent(id);
      showToast('Event deleted successfully');
      fetchEventsData();
      fetchAdminData();
    } catch (e: any) {
      showToast(e.message || 'Deletion failed', 'error');
    }
  };

  const handleImageUploadMock = async () => {
    try {
      const response = await adminAPI.uploadImage(new FormData());
      setFormCoverImage(response.url);
      showToast('Image uploaded successfully (Mock Cloudinary integration)');
    } catch (e) {
      showToast('Mock upload failed', 'error');
    }
  };

  if (loadingStats && !metrics) {
    return (
      <div className="container" style={{ padding: '40px', display: 'flex', justifyContent: 'center' }}>
        <CircularProgress color="primary" />
      </div>
    );
  }

  return (
    <ThemeProvider theme={darkTheme}>
      <div className="container" style={{ paddingBottom: '100px' }}>
        <div className={styles.header}>
          <div>
            <h1>Global Administrative Console</h1>
            <p>Admin: {user?.name} | Role: {user?.role}</p>
          </div>
          <button onClick={fetchAdminData} className="btn-secondary" style={{ padding: '8px 14px' }}>
            <RefreshCcw size={14} />
            <span>Sync Stats</span>
          </button>
        </div>

        <Tabs value={tabValue} onChange={handleTabChange} textColor="primary" indicatorColor="primary" sx={{ borderBottom: 1, borderColor: 'divider' }}>
          <Tab label="Telemetry & Audit" sx={{ fontWeight: 'bold' }} />
          <Tab label="Manage Listing Catalog" sx={{ fontWeight: 'bold' }} />
        </Tabs>

        {/* TAB 1: TELEMETRY & AUDIT */}
        <CustomTabPanel value={tabValue} index={0}>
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

          {/* AI SCALPER ALERT PANEL */}
          <section className={`${styles.fraudCard} glass-panel`}>
            <div className={styles.cardHeader}>
              <ShieldAlert className={styles.alertIcon} size={22} />
              <div>
                <h2>AI Security & Scalper Moderation Center</h2>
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
                      <p className={styles.userText}>User ID: {tx.userId} | Amount: <strong>${tx.amount.toFixed(2)}</strong></p>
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
        </CustomTabPanel>

        {/* TAB 2: MANAGE LISTING CATALOG */}
        <CustomTabPanel value={tabValue} index={1}>
          <Box sx={{ mb: 3, display: 'flex', gap: 2, alignItems: 'center', flexWrap: 'wrap' }}>
            <form onSubmit={handleSearchSubmit} style={{ display: 'flex', gap: '8px', flex: 1 }}>
              <TextField
                size="small"
                variant="outlined"
                placeholder="Search catalog by title..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                sx={{ flex: 1 }}
                // @ts-ignore
                InputProps={{
                  startAdornment: <Search size={16} style={{ marginRight: 8, color: '#9ca3af' }} />
                }}
              />
              <Button type="submit" variant="contained" color="secondary" size="small">
                Search
              </Button>
            </form>

            <Button
              variant="contained"
              color="primary"
              startIcon={<Plus size={16} />}
              onClick={handleOpenCreateDialog}
              sx={{ fontWeight: 'bold' }}
            >
              Add Event
            </Button>
          </Box>

          {loadingEvents ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', py: 4 }}>
              <CircularProgress />
            </Box>
          ) : (
            <TableContainer sx={{ border: '1px solid rgba(255,255,255,0.08)', borderRadius: 2 }}>
              <Table>
                <TableHead sx={{ backgroundColor: 'rgba(255,255,255,0.02)' }}>
                  <TableRow>
                    <TableCell>Title</TableCell>
                    <TableCell>Date / Time</TableCell>
                    <TableCell>Venue</TableCell>
                    <TableCell>Category</TableCell>
                    <TableCell align="right">Price</TableCell>
                    <TableCell align="center">Actions</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {events.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center">
                        No events listed in this view.
                      </TableCell>
                    </TableRow>
                  ) : (
                    events.map((evt) => (
                      <TableRow key={evt.id} hover>
                        <TableCell sx={{ fontWeight: 'bold', color: '#fff' }}>{evt.title}</TableCell>
                        <TableCell>{evt.date} @ {evt.time}</TableCell>
                        <TableCell>{evt.venue?.name}</TableCell>
                        <TableCell>{evt.category?.name}</TableCell>
                        <TableCell align="right">${evt.price.toFixed(2)}</TableCell>
                        <TableCell align="center">
                          <Box sx={{ display: 'flex', gap: 1, justifyContent: 'center' }}>
                            <Button
                              variant="outlined"
                              size="small"
                              color="secondary"
                              sx={{ minWidth: 0, p: '6px' }}
                              onClick={() => handleOpenEditDialog(evt)}
                            >
                              <Edit size={14} />
                            </Button>
                            <Button
                              variant="outlined"
                              size="small"
                              color="error"
                              sx={{ minWidth: 0, p: '6px' }}
                              onClick={() => handleDeleteEvent(evt.id)}
                            >
                              <Trash2 size={14} />
                            </Button>
                          </Box>
                        </TableCell>
                      </TableRow>
                    ))
                  )}
                </TableBody>
              </Table>
              <TablePagination
                component="div"
                count={totalEventsCount}
                page={page}
                rowsPerPage={rowsPerPage}
                rowsPerPageOptions={[5, 10, 20]}
                onPageChange={(e, newPage) => setPage(newPage)}
                onRowsPerPageChange={(e) => {
                  setRowsPerPage(parseInt(e.target.value, 10));
                  setPage(0);
                }}
              />
            </TableContainer>
          )}
        </CustomTabPanel>

        {/* DIALOG FORM: CREATE / EDIT EVENT */}
        <Dialog open={openFormDialog} onClose={() => setOpenFormDialog(false)} maxWidth="md" fullWidth>
          <DialogTitle sx={{ fontWeight: 'bold', fontSize: '22px' }}>
            {isEditing ? 'Modify Event Listing' : 'Publish New Experience'}
          </DialogTitle>
          <DialogContent dividers>
            <Grid container spacing={3}>
              <Grid size={{ xs: 12 }}>
                <TextField
                  fullWidth
                  label="Event Title *"
                  value={formTitle}
                  onChange={(e) => setFormTitle(e.target.value)}
                  variant="outlined"
                />
              </Grid>

              <Grid size={{ xs: 12 }}>
                <TextField
                  fullWidth
                  multiline
                  rows={4}
                  label="Description *"
                  value={formDescription}
                  onChange={(e) => setFormDescription(e.target.value)}
                  variant="outlined"
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 6 }}>
                <FormControl fullWidth>
                  <InputLabel id="venue-select-label">Venue *</InputLabel>
                  <Select
                    labelId="venue-select-label"
                    value={formVenueId}
                    label="Venue *"
                    onChange={(e) => setFormVenueId(e.target.value)}
                  >
                    {venues.map((v) => (
                      <MenuItem key={v.id} value={v.id}>
                        {v.name} ({v.address.split(',').slice(-2)[0]?.trim()})
                      </MenuItem>
                    ))}
                  </Select>
                </FormControl>
              </Grid>

              <Grid size={{ xs: 12, sm: 6 }}>
                <FormControl fullWidth>
                  <InputLabel id="category-select-label">Category *</InputLabel>
                  <Select
                    labelId="category-select-label"
                    value={formCategoryId}
                    label="Category *"
                    onChange={(e) => setFormCategoryId(e.target.value)}
                  >
                    {categories.map((c) => (
                      <MenuItem key={c.id} value={c.id}>
                        {c.name}
                      </MenuItem>
                    ))}
                  </Select>
                </FormControl>
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  type="number"
                  label="Base Price ($) *"
                  value={formPrice}
                  onChange={(e) => setFormPrice(parseFloat(e.target.value))}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  placeholder="YYYY-MM-DD"
                  label="Date (YYYY-MM-DD) *"
                  value={formDate}
                  onChange={(e) => setFormDate(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  placeholder="HH:MM"
                  label="Start Time (e.g. 19:00) *"
                  value={formTime}
                  onChange={(e) => setFormTime(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  label="Duration (e.g. 2h 30m)"
                  value={formDuration}
                  onChange={(e) => setFormDuration(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <FormControl fullWidth>
                  <InputLabel>Age Restriction</InputLabel>
                  <Select
                    value={formAgeRestriction}
                    label="Age Restriction"
                    onChange={(e) => setFormAgeRestriction(e.target.value)}
                  >
                    <MenuItem value="All Ages">All Ages</MenuItem>
                    <MenuItem value="12+">12+</MenuItem>
                    <MenuItem value="15+">15+</MenuItem>
                    <MenuItem value="18+">18+</MenuItem>
                  </Select>
                </FormControl>
              </Grid>

              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  label="Languages"
                  value={formLanguages}
                  onChange={(e) => setFormLanguages(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 6 }}>
                <TextField
                  fullWidth
                  label="Facilities (comma-separated)"
                  value={formFacilities}
                  onChange={(e) => setFormFacilities(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 3 }}>
                <TextField
                  fullWidth
                  type="number"
                  label="Seat Rows (Max 15)"
                  value={formRows}
                  onChange={(e) => setFormRows(parseInt(e.target.value, 10))}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 3 }}>
                <TextField
                  fullWidth
                  type="number"
                  label="Seat Columns (Max 20)"
                  value={formCols}
                  onChange={(e) => setFormCols(parseInt(e.target.value, 10))}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 9 }}>
                <TextField
                  fullWidth
                  placeholder="https://..."
                  label="Cover Poster URL"
                  value={formCoverImage}
                  onChange={(e) => setFormCoverImage(e.target.value)}
                />
              </Grid>

              <Grid size={{ xs: 12, sm: 3 }} sx={{ display: 'flex', alignItems: 'center' }}>
                <Button fullWidth variant="outlined" color="secondary" onClick={handleImageUploadMock}>
                  Upload File
                </Button>
              </Grid>

              {/* FAQs, Terms, Refund Policy fields */}
              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  label="FAQs (Optional)"
                  placeholder="e.g. Can I bring food?"
                  value={formFAQs}
                  onChange={(e) => setFormFAQs(e.target.value)}
                />
              </Grid>
              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  label="Terms & Conditions"
                  placeholder="e.g. Non-transferrable"
                  value={formTerms}
                  onChange={(e) => setFormTerms(e.target.value)}
                />
              </Grid>
              <Grid size={{ xs: 12, sm: 4 }}>
                <TextField
                  fullWidth
                  label="Refund Policy"
                  placeholder="e.g. Refund up to 24h before"
                  value={formRefundPolicy}
                  onChange={(e) => setFormRefundPolicy(e.target.value)}
                />
              </Grid>
            </Grid>
          </DialogContent>
          <DialogActions sx={{ p: 3 }}>
            <Button onClick={() => setOpenFormDialog(false)} color="inherit">
              Cancel
            </Button>
            <Button onClick={handleFormSubmit} variant="contained" color="primary">
              {isEditing ? 'Save Changes' : 'Publish Listing'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Snackbar Notification Toast */}
        <Snackbar open={toastOpen} autoHideDuration={4000} onClose={() => setToastOpen(false)}>
          <Alert onClose={() => setToastOpen(false)} severity={toastSeverity} sx={{ width: '100%' }}>
            {toastMessage}
          </Alert>
        </Snackbar>
      </div>
    </ThemeProvider>
  );
}
