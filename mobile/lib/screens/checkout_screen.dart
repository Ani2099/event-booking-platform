import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../constants/theme.dart';
import '../models/event.model.dart';
import '../models/booking.model.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/glass_container.dart';
import 'home_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final EventModel event;
  final List<String> seatIds;
  final String ticketTypeName;
  final double subtotal;

  const CheckoutScreen({
    super.key,
    required this.event,
    required this.seatIds,
    required this.ticketTypeName,
    required this.subtotal,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _couponController = TextEditingController();

  double _discount = 0.0;
  double _taxes = 0.0;
  double _totalPrice = 0.0;

  CouponModel? _appliedCoupon;
  String _couponError = '';
  bool _isValidatingCoupon = false;

  String _paymentMethod = 'Razorpay';
  bool _isProcessingCheckout = false;

  late Razorpay _razorpay;
  String? _currentBookingId;
  String? _currentOrderId;

  // Addons states
  Map<String, dynamic>? _cabEstimates;
  List<dynamic>? _restaurants;
  Map<String, dynamic>? _parkingDetails;
  bool _loadingAddons = true;

  Future<void> _fetchAddons() async {
    try {
      final token = await ApiService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      
      final cabRes = await http.get(
        Uri.parse('${ApiService.baseUrl}/addons/transport?venueId=${widget.event.venue?.id ?? "default"}'),
        headers: headers,
      );
      final restRes = await http.get(
        Uri.parse('${ApiService.baseUrl}/addons/restaurants?venueId=${widget.event.venue?.id ?? "default"}'),
        headers: headers,
      );
      final parkRes = await http.get(
        Uri.parse('${ApiService.baseUrl}/addons/parking?venueId=${widget.event.venue?.id ?? "default"}'),
        headers: headers,
      );
      
      if (mounted) {
        setState(() {
          _cabEstimates = jsonDecode(cabRes.body);
          _restaurants = jsonDecode(restRes.body);
          _parkingDetails = jsonDecode(parkRes.body);
          _loadingAddons = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load addons: $e');
      if (mounted) {
        setState(() {
          _loadingAddons = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _calculatePricing();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void _calculatePricing() {
    _taxes = double.parse((widget.subtotal * 0.18).toStringAsFixed(2)); // 18% Tax
    _totalPrice = double.parse((widget.subtotal - _discount + _taxes).toStringAsFixed(2));
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    debugPrint('[Razorpay Success] Payment Success: ${response.paymentId} | ${response.orderId}');
    if (_currentBookingId == null) return;

    setState(() {
      _isProcessingCheckout = true;
    });

    try {
      final token = await ApiService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      // Verify signature in backend
      final verifyRes = await http.post(
        Uri.parse('${ApiService.baseUrl}/payment/verify'),
        headers: headers,
        body: jsonEncode({
          'razorpayOrderId': response.orderId ?? _currentOrderId,
          'razorpayPaymentId': response.paymentId,
          'razorpaySignature': response.signature ?? 'mockSignature',
          'bookingId': _currentBookingId
        }),
      );

      final verifyData = jsonDecode(verifyRes.body);
      if (verifyRes.statusCode != 200) {
        throw Exception(verifyData['message'] ?? 'Signature verification failed');
      }

      final BookingModel confirmedBooking = BookingModel.fromJson(verifyData['booking']);

      // Refresh loyalty coins
      await Provider.of<AuthProvider>(context, listen: false).refreshProfile();

      if (mounted) {
        _showSuccessDialog(confirmedBooking);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment verification failed: $e'), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingCheckout = false;
        });
      }
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint('[Razorpay Failure] Error code: ${response.code} | Message: ${response.message}');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Payment cancelled or failed (Code ${response.code}): ${response.message}'),
        backgroundColor: AppTheme.danger,
      ),
    );
    // Release the seat hold in backend
    if (_currentBookingId != null) {
      ApiService.releaseSeats(widget.event.id).catchError((_) {});
    }
    setState(() {
      _isProcessingCheckout = false;
    });
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('[Razorpay Wallet] External Wallet: ${response.walletName}');
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _isValidatingCoupon = true;
      _couponError = '';
    });

    try {
      final coupon = await ApiService.verifyCoupon(code, widget.subtotal);
      setState(() {
        _appliedCoupon = coupon;
        if (coupon.discountType == 'PERCENT') {
          _discount = (widget.subtotal * coupon.discountValue) / 100;
          if (_discount > coupon.maxDiscount) _discount = coupon.maxDiscount;
        } else {
          _discount = coupon.discountValue;
        }
        _calculatePricing();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Coupon "$code" applied successfully!'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      setState(() {
        _appliedCoupon = null;
        _discount = 0.0;
        _couponError = e.toString().replaceAll('Exception: ', '');
        _calculatePricing();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isValidatingCoupon = false;
        });
      }
    }
  }

  void _removeCoupon() {
    setState(() {
      _appliedCoupon = null;
      _discount = 0.0;
      _couponController.clear();
      _couponError = '';
      _calculatePricing();
    });
  }

  Future<void> _processCheckout() async {
    setState(() {
      _isProcessingCheckout = true;
    });

    if (_paymentMethod == 'Razorpay') {
      try {
        final token = await ApiService.getToken();
        final headers = {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        };

        // 1. Create order on backend
        final orderRes = await http.post(
          Uri.parse('${ApiService.baseUrl}/payment/create-order'),
          headers: headers,
          body: jsonEncode({
            'eventId': widget.event.id,
            'seatIds': widget.seatIds,
            'ticketType': widget.ticketTypeName,
            'subtotal': widget.subtotal,
            'taxes': _taxes,
            'discount': _discount,
            'totalPrice': _totalPrice,
          }),
        );

        final orderData = jsonDecode(orderRes.body);
        if (orderRes.statusCode != 201) {
          throw Exception(orderData['message'] ?? 'Failed to initiate payment order.');
        }

        final orderId = orderData['id'] as String;
        final bookingId = orderData['bookingId'] as String;
        final int amount = orderData['amount'] as int;
        final String keyId = orderData['keyId'] as String;

        _currentBookingId = bookingId;
        _currentOrderId = orderId;

        // 2. Open Razorpay checkout UI
        final options = {
          'key': keyId,
          'amount': amount,
          'name': 'EpicPass',
          'description': 'Booking for ${widget.event.title}',
          'order_id': orderId,
          'timeout': 300, // 5 minutes timeout
          'prefill': {
            'contact': '9876543210',
            'email': 'user@gmail.com'
          },
          'external': {
            'wallets': ['paytm']
          }
        };

        _razorpay.open(options);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: AppTheme.danger),
          );
          setState(() {
            _isProcessingCheckout = false;
          });
        }
      }
      return;
    }

    // Fallback for Credit Card/PayPal
    try {
      final booking = await ApiService.checkout(
        eventId: widget.event.id,
        seatIds: widget.seatIds,
        ticketTypeName: widget.ticketTypeName,
        couponCode: _appliedCoupon?.code,
        paymentMethod: _paymentMethod,
      );

      // Refresh loyalty points in auth provider
      if (mounted) {
        await Provider.of<AuthProvider>(context, listen: false).refreshProfile();
      }

      if (mounted) {
        _showSuccessDialog(booking);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingCheckout = false;
        });
      }
    }
  }

  Widget _buildAddonHeading(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.accentPurple, size: 16),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white, fontFamily: 'Outfit')),
      ],
    );
  }

  Widget _buildCabCard(dynamic ride) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_car, color: AppTheme.accentBlue, size: 18),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ride['provider'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  Text('${ride['type']} • ETA ${ride['eta']} mins', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                ],
              ),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentBlue.withOpacity(0.12),
              foregroundColor: AppTheme.accentBlue,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Ride requested via ${ride['provider']}! Safe travels!'),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: Text('\$${ride['fare']} • Book', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildParkingCard(dynamic park) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(park['name'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              Text('${park['available']} slots available • ${park['distance']} walk', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple.withOpacity(0.12),
              foregroundColor: AppTheme.accentPurple,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Parking slot reserved successfully!'), backgroundColor: AppTheme.success),
              );
            },
            child: Text('\$${park['pricePerHour']}/h • Hold', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantCard(dynamic rest) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rest['name'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              Text('${rest['cuisine']} • ${rest['time']} away', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.success.withOpacity(0.12),
              foregroundColor: AppTheme.success,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Table reserved! Confirmed with dining desk.'), backgroundColor: AppTheme.success),
              );
            },
            child: const Text('Reserve', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(BookingModel booking) {
    _fetchAddons();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              backgroundColor: AppTheme.bgDark,
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: AppTheme.gradDark,
                      borderRadius: BorderRadius.all(Radius.circular(24))
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(
                            child: Icon(Icons.check_circle_outline, color: AppTheme.success, size: 56),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Booking Confirmed!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Ticket ID: ${booking.id}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppTheme.accentBlue, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 20),

                          // ADDONS PLANNER TITLE
                          const Text(
                            'Complete Your Experience',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                          ),
                          const SizedBox(height: 12),

                          _loadingAddons
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 24.0),
                                    child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)),
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // TRANSIT/CAB COMPONENT
                                    if (_cabEstimates != null) ...[
                                      _buildAddonHeading(Icons.local_taxi, 'Smart Transport (Cab)'),
                                      const SizedBox(height: 8),
                                      ...(_cabEstimates!['rides'] as List).map((ride) => _buildCabCard(ride)),
                                      const SizedBox(height: 16),
                                    ],

                                    // PARKING COMPONENT
                                    if (_parkingDetails != null) ...[
                                      _buildAddonHeading(Icons.local_parking, 'Venue Parking Reservation'),
                                      const SizedBox(height: 8),
                                      _buildParkingCard(_parkingDetails!),
                                      const SizedBox(height: 16),
                                    ],

                                    // DINING COMPONENT
                                    if (_restaurants != null) ...[
                                      _buildAddonHeading(Icons.restaurant, 'Nearby Dining Recommendations'),
                                      const SizedBox(height: 8),
                                      ..._restaurants!.map((rest) => _buildRestaurantCard(rest)),
                                      const SizedBox(height: 16),
                                    ],
                                  ],
                                ),

                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentPurple,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const HomeScreen()),
                                (route) => false,
                              );
                            },
                            child: const Text('Go to My Passes', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    );
  }

  @override
  void dispose() {
    _couponController.dispose();
    _razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('Checkout Summary', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Background Glows
          Container(decoration: const BoxDecoration(gradient: AppTheme.gradDark)),

          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. EVENT CARD OVERVIEW
                GlassContainer(
                  borderRadius: 16,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          widget.event.coverImage,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.event.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Seats Selected: ${widget.seatIds.join(', ')}',
                              style: const TextStyle(color: AppTheme.accentBlue, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.event.date} • ${widget.event.time}',
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 2. COUPON BOX
                const Text('Promo Code / Coupons', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassContainer(
                        padding: EdgeInsets.zero,
                        borderRadius: 12,
                        color: Colors.black.withOpacity(0.2),
                        borderOpacity: 0.1,
                        child: TextField(
                          controller: _couponController,
                          enabled: _appliedCoupon == null,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Enter code (e.g. WELCOME50)',
                            hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                            contentPadding: EdgeInsets.symmetric(horizontal: 16),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _appliedCoupon == null
                        ? ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentPurple,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isValidatingCoupon ? null : _applyCoupon,
                            child: _isValidatingCoupon
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
                          )
                        : TextButton(
                            onPressed: _removeCoupon,
                            child: const Text('Remove', style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.bold)),
                          ),
                  ],
                ),
                if (_couponError.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0, left: 4.0),
                    child: Text(_couponError, style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
                  ),
                const SizedBox(height: 24),

                // 3. PAYMENT METHOD SELECTION
                const Text('Choose Payment Method', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                _buildPaymentOption('Razorpay', Icons.payment),
                const SizedBox(height: 12),
                _buildPaymentOption('Credit Card', Icons.credit_card),
                const SizedBox(height: 12),
                _buildPaymentOption('PayPal', Icons.paypal),
                const SizedBox(height: 12),
                _buildPaymentOption('Loyalty Points', Icons.stars),
                const SizedBox(height: 32),

                // 4. ORDER BREAKDOWN COST CARD
                GlassContainer(
                  borderRadius: 16,
                  borderOpacity: 0.12,
                  child: Column(
                    children: [
                      _buildCostRow('Subtotal', '\$${widget.subtotal.toStringAsFixed(2)}'),
                      const SizedBox(height: 12),
                      _buildCostRow('Taxes & Fees (18%)', '\$${_taxes.toStringAsFixed(2)}'),
                      if (_discount > 0) ...[
                        const SizedBox(height: 12),
                        _buildCostRow('Coupon Discount', '-\$${_discount.toStringAsFixed(2)}', color: AppTheme.success),
                      ],
                      const Divider(color: Colors.white10, height: 24),
                      _buildCostRow(
                        'Total Payable',
                        '\$${_totalPrice.toStringAsFixed(2)}',
                        isTotal: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),

                // checkout actions
                _isProcessingCheckout
                    ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
                    : Container(
                        decoration: BoxDecoration(
                          gradient: AppTheme.gradPrimary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accentPurple.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _processCheckout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 16.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text(
                            'Complete Checkout & Pay',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String method, IconData icon) {
    final isSelected = _paymentMethod == method;
    return GestureDetector(
      onTap: () {
        setState(() {
          _paymentMethod = method;
        });
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        borderRadius: 12,
        color: isSelected ? AppTheme.accentPurple.withOpacity(0.12) : Colors.black.withOpacity(0.2),
        borderOpacity: isSelected ? 0.3 : 0.08,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: isSelected ? AppTheme.accentPurple : AppTheme.textSecondary, size: 20),
                const SizedBox(width: 14),
                Text(
                  method,
                  style: TextStyle(
                    color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.accentPurple : AppTheme.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostRow(String label, String val, {bool isTotal = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isTotal ? AppTheme.textPrimary : AppTheme.textSecondary,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 16 : 13,
          ),
        ),
        Text(
          val,
          style: TextStyle(
            color: color ?? (isTotal ? AppTheme.accentBlue : AppTheme.textPrimary),
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 20 : 13,
            fontFamily: isTotal ? 'Outfit' : 'Plus Jakarta Sans',
          ),
        ),
      ],
    );
  }
}
