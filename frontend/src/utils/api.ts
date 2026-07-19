const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000/api';

export async function apiRequest(endpoint: string, options: RequestInit = {}) {
  const token = typeof window !== 'undefined' ? localStorage.getItem('token') : null;

  const headers = {
    'Content-Type': 'application/json',
    ...(token ? { 'Authorization': `Bearer ${token}` } : {}),
    ...options.headers,
  };

  const response = await fetch(`${API_BASE_URL}${endpoint}`, {
    ...options,
    headers,
  });

  const data = await response.json();

  if (!response.ok) {
    throw new Error(data.message || 'Something went wrong');
  }

  return data;
}

export const authAPI = {
  login: (credentials: any) => apiRequest('/auth/login', { method: 'POST', body: JSON.stringify(credentials) }),
  signup: (userData: any) => apiRequest('/auth/signup', { method: 'POST', body: JSON.stringify(userData) }),
  socialLogin: (payload: any) => apiRequest('/auth/social-login', { method: 'POST', body: JSON.stringify(payload) }),
  sendOTP: (phone: string) => apiRequest('/auth/otp-send', { method: 'POST', body: JSON.stringify({ phone }) }),
  verifyOTP: (phone: string, code: string) => apiRequest('/auth/otp-verify', { method: 'POST', body: JSON.stringify({ phone, code }) }),
  getMe: () => apiRequest('/auth/me'),
};

export const eventAPI = {
  getAll: (filters: Record<string, string> = {}) => {
    const params = new URLSearchParams(filters).toString();
    return apiRequest(`/events?${params}`);
  },
  getOne: (id: string) => apiRequest(`/events/${id}`),
  getCategories: () => apiRequest('/events/categories'),
  getVenues: () => apiRequest('/events/venues'),
  generateAIDescription: (title: string, category: string) =>
    apiRequest('/events/ai-description', { method: 'POST', body: JSON.stringify({ title, category }) }),
  create: (eventData: any) => apiRequest('/events', { method: 'POST', body: JSON.stringify(eventData) }),
  addReview: (eventId: string, rating: number, comment: string) =>
    apiRequest(`/events/${eventId}/reviews`, { method: 'POST', body: JSON.stringify({ rating, comment }) }),
};

export const bookingAPI = {
  getMine: () => apiRequest('/bookings'),
  holdSeats: (eventId: string, seatIds: string[]) =>
    apiRequest('/bookings/hold', { method: 'POST', body: JSON.stringify({ eventId, seatIds }) }),
  checkout: (payload: any) =>
    apiRequest('/bookings/checkout', { method: 'POST', body: JSON.stringify(payload) }),
  verifyCoupon: (code: string, amount: number) =>
    apiRequest('/bookings/verify-coupon', { method: 'POST', body: JSON.stringify({ code, amount }) }),
  cancel: (bookingId: string) =>
    apiRequest(`/bookings/${bookingId}/cancel`, { method: 'POST' }),
  transfer: (bookingId: string, recipientEmail: string) =>
    apiRequest(`/bookings/${bookingId}/transfer`, { method: 'POST', body: JSON.stringify({ recipientEmail }) }),
};

export const dashboardAPI = {
  getOrganizerStats: () => apiRequest('/dashboard/organizer'),
  getAdminStats: () => apiRequest('/dashboard/admin'),
  scanTicket: (bookingId: string) =>
    apiRequest('/dashboard/organizer/scan', { method: 'POST', body: JSON.stringify({ bookingId }) }),
};

export const adminAPI = {
  login: (credentials: any) => apiRequest('/admin/login', { method: 'POST', body: JSON.stringify(credentials) }),
  getEvents: (params: { page?: number; limit?: number; sortBy?: string; sortOrder?: string; search?: string } = {}) => {
    const searchParams = new URLSearchParams();
    if (params.page) searchParams.append('page', String(params.page));
    if (params.limit) searchParams.append('limit', String(params.limit));
    if (params.sortBy) searchParams.append('sortBy', params.sortBy);
    if (params.sortOrder) searchParams.append('sortOrder', params.sortOrder);
    if (params.search) searchParams.append('search', params.search);
    return apiRequest(`/admin/events?${searchParams.toString()}`);
  },
  createEvent: (eventData: any) => apiRequest('/admin/events', { method: 'POST', body: JSON.stringify(eventData) }),
  updateEvent: (id: string, eventData: any) => apiRequest(`/admin/events/${id}`, { method: 'PUT', body: JSON.stringify(eventData) }),
  deleteEvent: (id: string) => apiRequest(`/admin/events/${id}`, { method: 'DELETE' }),
  uploadImage: (formData: FormData) => {
    const token = typeof window !== 'undefined' ? localStorage.getItem('token') : null;
    return fetch(`${API_BASE_URL.replace('/api', '')}/upload`, {
      method: 'POST',
      headers: {
        ...(token ? { 'Authorization': `Bearer ${token}` } : {}),
      },
      body: formData,
    }).then(res => res.json());
  },
};
