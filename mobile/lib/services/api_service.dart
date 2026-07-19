import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.model.dart';
import '../models/event.model.dart';
import '../models/booking.model.dart';

class ApiService {
  static String get baseUrl {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://192.168.31.44:5000/api';
    }
    return 'http://localhost:5000/api';
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    final headers = {
      'Content-Type': 'application/json',
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // --- Auth APIs ---
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Login failed');
    }
    return data; // contains token and user mapping
  }

  static Future<Map<String, dynamic>> signup(String name, String email, String password, String role) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password, 'role': role}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Registration failed');
    }
    return data; // contains token and user mapping
  }

  static Future<UserModel> getProfile() async {
    final res = await http.get(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load profile');
    }
    return UserModel.fromJson(data);
  }

  // --- Events APIs ---
  static Future<List<CategoryModel>> getCategories() async {
    final res = await http.get(Uri.parse('$baseUrl/events/categories'));
    if (res.statusCode != 200) throw Exception('Failed to load categories');
    final List list = jsonDecode(res.body);
    return list.map((e) => CategoryModel.fromJson(e)).toList();
  }

  static Future<List<VenueModel>> getVenues() async {
    final res = await http.get(Uri.parse('$baseUrl/events/venues'));
    if (res.statusCode != 200) throw Exception('Failed to load venues');
    final List list = jsonDecode(res.body);
    return list.map((e) => VenueModel.fromJson(e)).toList();
  }

  static Future<List<EventModel>> getEvents({Map<String, String>? filters}) async {
    String query = '';
    if (filters != null && filters.isNotEmpty) {
      query = '?' + Uri(queryParameters: filters).query;
    }
    final res = await http.get(Uri.parse('$baseUrl/events$query'));
    if (res.statusCode != 200) throw Exception('Failed to load events');
    final List list = jsonDecode(res.body);
    return list.map((e) => EventModel.fromJson(e)).toList();
  }

  static Future<EventModel> getEventDetails(String eventId) async {
    final res = await http.get(Uri.parse('$baseUrl/events/$eventId'));
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load event details');
    }
    return EventModel.fromJson(data);
  }

  static Future<ReviewModel> addReview(String eventId, int rating, String comment) async {
    final res = await http.post(
      Uri.parse('$baseUrl/events/$eventId/reviews'),
      headers: await _headers(),
      body: jsonEncode({'rating': rating, 'comment': comment}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to submit review');
    }
    return ReviewModel.fromJson(data);
  }

  static Future<String> generateAIDescription(String title, String category) async {
    final res = await http.post(
      Uri.parse('$baseUrl/events/ai-description'),
      headers: await _headers(),
      body: jsonEncode({'title': title, 'category': category}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'AI description generation failed');
    }
    return data['description'] ?? '';
  }

  static Future<EventModel> createEvent(Map<String, dynamic> eventData) async {
    final res = await http.post(
      Uri.parse('$baseUrl/events'),
      headers: await _headers(),
      body: jsonEncode(eventData),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to create event');
    }
    return EventModel.fromJson(data);
  }

  // --- Bookings APIs ---
  static Future<List<BookingModel>> getBookings() async {
    final res = await http.get(
      Uri.parse('$baseUrl/bookings'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw Exception('Failed to load bookings');
    final List list = jsonDecode(res.body);
    return list.map((e) => BookingModel.fromJson(e)).toList();
  }

  static Future<void> holdSeats(String eventId, List<String> seatIds) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bookings/hold'),
      headers: await _headers(),
      body: jsonEncode({'eventId': eventId, 'seatIds': seatIds}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Hold seats failed');
    }
  }

  static Future<void> releaseSeats(String eventId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bookings/release'),
      headers: await _headers(),
      body: jsonEncode({'eventId': eventId}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Release seats failed');
    }
  }

  static Future<CouponModel> verifyCoupon(String code, double amount) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bookings/verify-coupon'),
      headers: await _headers(),
      body: jsonEncode({'code': code, 'amount': amount}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Coupon validation failed');
    }
    return CouponModel.fromJson(data);
  }

  static Future<BookingModel> checkout({
    required String eventId,
    required List<String> seatIds,
    required String ticketTypeName,
    String? couponCode,
    required String paymentMethod,
  }) async {
    final body = {
      'eventId': eventId,
      'seatIds': seatIds,
      'ticketTypeName': ticketTypeName,
      'paymentMethod': paymentMethod,
    };
    if (couponCode != null && couponCode.isNotEmpty) {
      body['couponCode'] = couponCode;
    }

    final res = await http.post(
      Uri.parse('$baseUrl/bookings/checkout'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Checkout failed');
    }
    return BookingModel.fromJson(data['booking']);
  }

  static Future<void> cancelBooking(String bookingId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bookings/$bookingId/cancel'),
      headers: await _headers(),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Cancellation failed');
    }
  }

  static Future<void> transferBooking(String bookingId, String recipientEmail) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bookings/$bookingId/transfer'),
      headers: await _headers(),
      body: jsonEncode({'recipientEmail': recipientEmail}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Transfer failed');
    }
  }

  // --- Organizer/Admin Dashboard APIs ---
  static Future<Map<String, dynamic>> getDashboardStats() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/stats'),
      headers: await _headers(),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load stats');
    }
    return data;
  }
}
