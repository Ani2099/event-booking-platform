import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

  String _paymentMethod = 'Credit Card';
  bool _isProcessingCheckout = false;

  @override
  void initState() {
    super.initState();
    _calculatePricing();
  }

  void _calculatePricing() {
    _taxes = double.parse((widget.subtotal * 0.18).toStringAsFixed(2)); // 18% Tax
    _totalPrice = double.parse((widget.subtotal - _discount + _taxes).toStringAsFixed(2));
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

  void _showSuccessDialog(BookingModel booking) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Center(
          child: Column(
            children: [
              Icon(Icons.check_circle_outline, color: AppTheme.success, size: 64),
              SizedBox(height: 16),
              Text(
                'Booking Confirmed!',
                style: TextStyle(color: Colors.white, fontFamily: 'Outfit', fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your ticket ID is ${booking.id}. A receipt has been sent to your email address.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPurple,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                // Navigate back to HomeScreen and pop everything
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              },
              child: const Text('Go to My Passes', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _couponController.dispose();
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
