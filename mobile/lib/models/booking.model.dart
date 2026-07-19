import 'event.model.dart';

class BookingModel {
  final String id;
  final String userId;
  final String eventId;
  final List<String> seats;
  final String ticketType;
  final int quantity;
  final double subtotal;
  final double taxes;
  final double discount;
  final double totalPrice;
  final String status; // "PENDING", "CONFIRMED", "CANCELLED"
  final String qrCode; // SVG String
  final DateTime createdAt;
  final EventModel? event;

  BookingModel({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.seats,
    required this.ticketType,
    required this.quantity,
    required this.subtotal,
    required this.taxes,
    required this.discount,
    required this.totalPrice,
    required this.status,
    required this.qrCode,
    required this.createdAt,
    this.event,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    List<String> parsedSeats = [];
    var rawSeats = json['seats'];
    if (rawSeats is String) {
      parsedSeats = rawSeats.split(',').map((e) => e.trim()).toList();
    } else if (rawSeats is List) {
      parsedSeats = rawSeats.map((e) => e.toString()).toList();
    }

    return BookingModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      eventId: json['eventId'] ?? '',
      seats: parsedSeats,
      ticketType: json['ticketType'] ?? '',
      quantity: json['quantity'] ?? 0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      taxes: (json['taxes'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'CONFIRMED',
      qrCode: json['qrCode'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      event: json['event'] != null ? EventModel.fromJson(json['event']) : null,
    );
  }
}

class CouponModel {
  final String id;
  final String code;
  final String discountType; // "PERCENT", "FIXED"
  final double discountValue;
  final double minOrderValue;
  final double maxDiscount;
  final DateTime expiresAt;
  final bool isActive;

  CouponModel({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minOrderValue,
    required this.maxDiscount,
    required this.expiresAt,
    required this.isActive,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      discountType: json['discountType'] ?? 'PERCENT',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      minOrderValue: (json['minOrderValue'] as num?)?.toDouble() ?? 0.0,
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble() ?? 1000.0,
      expiresAt: json['expiresAt'] != null ? DateTime.parse(json['expiresAt']) : DateTime.now(),
      isActive: json['isActive'] ?? true,
    );
  }
}
