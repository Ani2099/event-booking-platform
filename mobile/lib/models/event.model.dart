import 'dart:convert';

class CategoryModel {
  final String id;
  final String name;
  final String icon;

  CategoryModel({required this.id, required this.name, required this.icon});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? '',
    );
  }
}

class VenueModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final int capacity;

  VenueModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.capacity,
  });

  factory VenueModel.fromJson(Map<String, dynamic> json) {
    return VenueModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      capacity: json['capacity'] ?? 0,
    );
  }
}

class ReviewModel {
  final String id;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  ReviewModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: (json['user'] != null) ? (json['user']['name'] ?? '') : '',
      rating: json['rating'] ?? 5,
      comment: json['comment'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}

class SeatLayoutModel {
  final String id;
  final String eventId;
  final int rows;
  final int cols;
  final List<String> vipRows;
  final List<String> premiumRows;
  final List<String> goldRows;
  final List<String> silverRows;
  final List<String> blockedSeats;

  SeatLayoutModel({
    required this.id,
    required this.eventId,
    required this.rows,
    required this.cols,
    required this.vipRows,
    required this.premiumRows,
    required this.goldRows,
    required this.silverRows,
    required this.blockedSeats,
  });

  factory SeatLayoutModel.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic val) {
      if (val == null) return [];
      if (val is List) return val.map((e) => e.toString()).toList();
      if (val is String) {
        if (val.trim().isEmpty) return [];
        return val.split(',').map((e) => e.trim()).toList();
      }
      return [];
    }

    return SeatLayoutModel(
      id: json['id'] ?? '',
      eventId: json['eventId'] ?? '',
      rows: json['rows'] ?? 10,
      cols: json['cols'] ?? 12,
      vipRows: parseList(json['vipRows']),
      premiumRows: parseList(json['premiumRows']),
      goldRows: parseList(json['goldRows']),
      silverRows: parseList(json['silverRows']),
      blockedSeats: parseList(json['blockedSeats']),
    );
  }
}

class TicketTypeModel {
  final String name;
  final double priceMultiplier;
  final String description;

  TicketTypeModel({
    required this.name,
    required this.priceMultiplier,
    required this.description,
  });

  factory TicketTypeModel.fromJson(Map<String, dynamic> json) {
    return TicketTypeModel(
      name: json['name'] ?? 'Regular',
      priceMultiplier: (json['priceMultiplier'] as num?)?.toDouble() ?? 1.0,
      description: json['description'] ?? '',
    );
  }
}

class EventModel {
  final String id;
  final String title;
  final String description;
  final String coverImage;
  final List<String> galleryUrls;
  final double price;
  final String date;
  final String time;
  final String duration;
  final String ageRestriction;
  final String languages;
  final String facilities;
  final String organizerId;
  final VenueModel? venue;
  final CategoryModel? category;
  final List<TicketTypeModel> ticketTypes;
  final SeatLayoutModel? seatLayout;
  final List<ReviewModel> reviews;
  final List<String> bookedSeats; // Added field

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.coverImage,
    required this.galleryUrls,
    required this.price,
    required this.date,
    required this.time,
    required this.duration,
    required this.ageRestriction,
    required this.languages,
    required this.facilities,
    required this.organizerId,
    this.venue,
    this.category,
    required this.ticketTypes,
    this.seatLayout,
    required this.reviews,
    required this.bookedSeats,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Parse Gallery URLs
    List<String> parsedGallery = [];
    var rawGallery = json['galleryUrls'];
    if (rawGallery is String) {
      try {
        var decoded = jsonDecode(rawGallery);
        if (decoded is List) {
          parsedGallery = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    } else if (rawGallery is List) {
      parsedGallery = rawGallery.map((e) => e.toString()).toList();
    }

    // Parse Ticket Types
    List<TicketTypeModel> parsedTickets = [];
    var rawTickets = json['ticketTypes'];
    if (rawTickets is String) {
      try {
        var decoded = jsonDecode(rawTickets);
        if (decoded is List) {
          parsedTickets = decoded.map((e) => TicketTypeModel.fromJson(e)).toList();
        }
      } catch (_) {}
    } else if (rawTickets is List) {
      parsedTickets = rawTickets.map((e) => TicketTypeModel.fromJson(e)).toList();
    }

    // Parse Seat Layout
    SeatLayoutModel? layout;
    if (json['seatLayouts'] != null) {
      // Backend includes as an array or object
      if (json['seatLayouts'] is List && (json['seatLayouts'] as List).isNotEmpty) {
        layout = SeatLayoutModel.fromJson(json['seatLayouts'][0]);
      } else if (json['seatLayouts'] is Map) {
        layout = SeatLayoutModel.fromJson(json['seatLayouts']);
      }
    }

    // Parse Reviews
    List<ReviewModel> parsedReviews = [];
    if (json['reviews'] != null && json['reviews'] is List) {
      parsedReviews = (json['reviews'] as List).map((e) => ReviewModel.fromJson(e)).toList();
    }

    // Parse Booked Seats from bookings list
    List<String> parsedBooked = [];
    if (json['bookings'] != null && json['bookings'] is List) {
      for (var b in json['bookings']) {
        if (b['status'] == 'CONFIRMED' && b['seats'] != null) {
          parsedBooked.addAll((b['seats'] as String).split(',').map((s) => s.trim()));
        }
      }
    }

    return EventModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      coverImage: json['coverImage'] ?? '',
      galleryUrls: parsedGallery,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      duration: json['duration'] ?? '',
      ageRestriction: json['ageRestriction'] ?? '',
      languages: json['languages'] ?? '',
      facilities: json['facilities'] ?? '',
      organizerId: json['organizerId'] ?? '',
      venue: json['venue'] != null ? VenueModel.fromJson(json['venue']) : null,
      category: json['category'] != null ? CategoryModel.fromJson(json['category']) : null,
      ticketTypes: parsedTickets,
      seatLayout: layout,
      reviews: parsedReviews,
      bookedSeats: parsedBooked,
    );
  }
}
