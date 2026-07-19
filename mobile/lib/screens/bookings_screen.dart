import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/booking.model.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/glass_container.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  List<BookingModel> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final items = await ApiService.getBookings();
      if (mounted) {
        setState(() {
          _bookings = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load bookings: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _cancelBooking(String id) async {
    try {
      await ApiService.cancelBooking(id);
      _loadBookings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ticket cancelled successfully. Refund initiated.'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cancellation failed: $e'), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _transferBooking(String id, String email) async {
    try {
      await ApiService.transferBooking(id, email);
      _loadBookings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ticket successfully transferred to $email'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transfer failed: $e'), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    if (!auth.isAuthenticated) {
      return const SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 64, color: AppTheme.textMuted),
              SizedBox(height: 16),
              Text(
                'Access Denied',
                style: TextStyle(fontFamily: 'Outfit', fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('Please sign in to view your bookings.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _loadBookings,
        color: AppTheme.accentPurple,
        backgroundColor: AppTheme.bgDark,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
            : _bookings.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 200),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.confirmation_number_outlined, size: 64, color: AppTheme.textMuted),
                            SizedBox(height: 16),
                            Text(
                              'No Bookings Yet',
                              style: TextStyle(fontFamily: 'Outfit', fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text("When you buy tickets, they'll appear here", style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                        child: Text(
                          'My Booked Passes',
                          style: TextStyle(fontFamily: 'Outfit', fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 120.0),
                          itemCount: _bookings.length,
                          itemBuilder: (context, index) {
                            final b = _bookings[index];
                            return _buildBookingCard(b);
                          },
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildBookingCard(BookingModel b) {
    final ev = b.event;
    final isCancelled = b.status == 'CANCELLED';

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      child: GlassContainer(
        borderRadius: 16,
        padding: const EdgeInsets.all(16.0),
        borderOpacity: 0.12,
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ev != null
                      ? Image.network(ev.coverImage, width: 64, height: 64, fit: BoxFit.cover)
                      : const Icon(Icons.confirmation_number, size: 40),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            b.id,
                            style: const TextStyle(color: AppTheme.accentBlue, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          _buildStatusBadge(b.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ev?.title ?? 'Event Details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Seats: ${b.seats.join(', ')} • ${b.ticketType}',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Paid', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                    const SizedBox(height: 2),
                    Text(
                      '\$${b.totalPrice.toStringAsFixed(2)}',
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (!isCancelled) ...[
                      TextButton(
                        onPressed: () => _showTransferDialog(b.id),
                        child: const Text('Transfer', style: TextStyle(color: AppTheme.accentBlue, fontSize: 13)),
                      ),
                      const SizedBox(width: 8),
                    ],
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCancelled ? Colors.transparent : AppTheme.accentPurple,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _showTicketDetailsDialog(b),
                      child: Text(
                        isCancelled ? 'Refund Info' : 'View Pass',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label;
    if (status == 'CONFIRMED') {
      color = AppTheme.success;
      label = 'CONFIRMED';
    } else if (status == 'CANCELLED') {
      color = AppTheme.danger;
      label = 'CANCELLED';
    } else {
      color = AppTheme.warning;
      label = 'PENDING';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showTicketDetailsDialog(BookingModel b) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassContainer(
          padding: const EdgeInsets.all(24),
          borderRadius: 24,
          color: const Color(0xFF0F172A),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                b.event?.title ?? 'Epic Ticket',
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 20),
              ),
              const SizedBox(height: 6),
              Text(
                '${b.event?.date} • ${b.event?.time}',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 24),
              // QR Display using flutter_svg
              Container(
                width: 200,
                height: 200,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.02),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: b.qrCode.isNotEmpty
                    ? SvgPicture.string(b.qrCode)
                    : const Center(child: Icon(Icons.qr_code, size: 64)),
              ),
              const SizedBox(height: 24),
              _buildDialogDetailsRow('Ticket ID', b.id),
              const SizedBox(height: 8),
              _buildDialogDetailsRow('Seats Locked', b.seats.join(', ')),
              const SizedBox(height: 8),
              _buildDialogDetailsRow('Category', b.ticketType),
              const SizedBox(height: 8),
              _buildDialogDetailsRow('Status', b.status, color: b.status == 'CONFIRMED' ? AppTheme.success : AppTheme.danger),
              const Divider(color: Colors.white10, height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close', style: TextStyle(color: AppTheme.textSecondary)),
                  ),
                  if (b.status != 'CANCELLED')
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showCancelConfirmDialog(b.id);
                      },
                      child: const Text('Cancel Booking'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCancelConfirmDialog(String bookingId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgDark,
        title: const Text('Cancel Booking?', style: TextStyle(fontFamily: 'Outfit', color: Colors.white)),
        content: const Text(
          'Are you sure you want to cancel this booking? A refund will be initiated to your payment method.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Ticket', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              Navigator.pop(ctx);
              _cancelBooking(bookingId);
            },
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  void _showTransferDialog(String bookingId) {
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgDark,
        title: const Text('Transfer Ticket', style: TextStyle(fontFamily: 'Outfit', color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter the email address of the recipient. They must be registered on Epic Pass.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'friend@example.com',
                hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                filled: true,
                fillColor: Colors.black.withOpacity(0.2),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentPurple),
            onPressed: () {
              final email = emailCtrl.text.trim();
              if (email.isNotEmpty) {
                Navigator.pop(ctx);
                _transferBooking(bookingId, email);
              }
            },
            child: const Text('Send Transfer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogDetailsRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        Text(
          value,
          style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }
}
