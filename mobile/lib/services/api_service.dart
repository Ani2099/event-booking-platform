import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.model.dart';
import '../models/event.model.dart';
import '../models/booking.model.dart';

class ApiService {
  static const _storage = FlutterSecureStorage();

  static String get baseUrl {
    return 'https://event-booking-platform-k1sh.onrender.com/api';
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: 'refresh_token');
  }

  static Future<void> saveTokens(String token, String refreshToken) async {
    await _storage.write(key: 'auth_token', value: token);
    await _storage.write(key: 'refresh_token', value: refreshToken);
  }

  static Future<void> clearTokens() async {
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'refresh_token');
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

  // Resilient requests that automatically refresh expired tokens
  static Future<http.Response> _authenticatedRequest(
    String method,
    String url, {
    Map<String, String>? headers,
    dynamic body,
  }) async {
    var reqHeaders = await _headers();
    if (headers != null) {
      reqHeaders.addAll(headers);
    }

    late http.Response res;
    try {
      if (method == 'GET') {
        res = await http.get(Uri.parse(url), headers: reqHeaders);
      } else if (method == 'POST') {
        res = await http.post(Uri.parse(url), headers: reqHeaders, body: body);
      } else if (method == 'PUT') {
        res = await http.put(Uri.parse(url), headers: reqHeaders, body: body);
      } else if (method == 'DELETE') {
        res = await http.delete(Uri.parse(url), headers: reqHeaders);
      } else {
        throw Exception('Invalid HTTP method: $method');
      }

      if (res.statusCode == 401) {
        // Access token expired, attempt to refresh
        final refreshSuccess = await refreshAccessToken();
        if (refreshSuccess) {
          // Re-query new headers and retry request
          reqHeaders = await _headers();
          if (headers != null) {
            reqHeaders.addAll(headers);
          }
          if (method == 'GET') {
            res = await http.get(Uri.parse(url), headers: reqHeaders);
          } else if (method == 'POST') {
            res = await http.post(Uri.parse(url), headers: reqHeaders, body: body);
          } else if (method == 'PUT') {
            res = await http.put(Uri.parse(url), headers: reqHeaders, body: body);
          } else if (method == 'DELETE') {
            res = await http.delete(Uri.parse(url), headers: reqHeaders);
          }
        }
      }
    } catch (e) {
      debugPrint('Authenticated request network failure: $e');
      rethrow;
    }
    return res;
  }

  static Future<bool> refreshAccessToken() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) return false;

      final res = await http.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        await saveTokens(data['token'], data['refreshToken']);
        return true;
      } else {
        await clearTokens();
        return false;
      }
    } catch (_) {
      return false;
    }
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
    // Save tokens in secure storage
    await saveTokens(data['token'], data['refreshToken']);
    return data;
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
    // Save tokens in secure storage
    await saveTokens(data['token'], data['refreshToken']);
    return data;
  }

  static Future<UserModel> getProfile() async {
    final res = await _authenticatedRequest('GET', '$baseUrl/auth/profile');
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
      query = '?${Uri(queryParameters: filters).query}';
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
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/events/$eventId/reviews',
      body: jsonEncode({'rating': rating, 'comment': comment}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to submit review');
    }
    return ReviewModel.fromJson(data);
  }

  static Future<String> generateAIDescription(String title, String category) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/events/ai-description',
      body: jsonEncode({'title': title, 'category': category}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'AI description generation failed');
    }
    return data['description'] ?? '';
  }

  static Future<EventModel> createEvent(Map<String, dynamic> eventData) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/events',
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
    final res = await _authenticatedRequest('GET', '$baseUrl/bookings');
    if (res.statusCode != 200) throw Exception('Failed to load bookings');
    final List list = jsonDecode(res.body);
    return list.map((e) => BookingModel.fromJson(e)).toList();
  }

  static Future<void> holdSeats(String eventId, List<String> seatIds) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/seat/lock',
      body: jsonEncode({'eventId': eventId, 'seatIds': seatIds}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Hold seats failed');
    }
  }

  static Future<void> releaseSeats(String eventId) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/seat/release',
      body: jsonEncode({'eventId': eventId}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Release seats failed');
    }
  }

  static Future<CouponModel> verifyCoupon(String code, double amount) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/bookings/verify-coupon',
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

    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/bookings/checkout',
      body: jsonEncode(body),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 201) {
      throw Exception(data['message'] ?? 'Checkout failed');
    }
    return BookingModel.fromJson(data['booking']);
  }

  static Future<void> cancelBooking(String bookingId) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/bookings/$bookingId/cancel',
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Cancellation failed');
    }
  }

  static Future<void> transferBooking(String bookingId, String recipientEmail) async {
    final res = await _authenticatedRequest(
      'POST',
      '$baseUrl/bookings/$bookingId/transfer',
      body: jsonEncode({'recipientEmail': recipientEmail}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Transfer failed');
    }
  }

  // --- Organizer/Admin Dashboard APIs ---
  static Future<Map<String, dynamic>> getDashboardStats() async {
    final res = await _authenticatedRequest('GET', '$baseUrl/dashboard/stats');
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load stats');
    }
    return data;
  }

  // --- Credentials caching for Remember Me ---
  static Future<void> saveCredentials(String email, String password) async {
    await _storage.write(key: 'saved_email', value: email);
    await _storage.write(key: 'saved_password', value: password);
  }

  static Future<Map<String, String?>> getCredentials() async {
    final email = await _storage.read(key: 'saved_email');
    final password = await _storage.read(key: 'saved_password');
    return {'email': email, 'password': password};
  }

  static Future<void> clearCredentials() async {
    await _storage.delete(key: 'saved_email');
    await _storage.delete(key: 'saved_password');
  }
}
