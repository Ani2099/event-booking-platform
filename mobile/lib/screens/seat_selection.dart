import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../constants/theme.dart';
import '../models/event.model.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/glass_container.dart';
import 'checkout_screen.dart';

class SeatSelectionScreen extends StatefulWidget {
  final EventModel event;
  const SeatSelectionScreen({super.key, required this.event});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  late EventModel _event;
  bool _isLoading = true;

  List<String> _selectedSeats = [];
  String _ticketType = 'Regular';
  List<String> _bookedSeats = [];

  // Hold Timer
  Timer? _timer;
  int _timeLeft = 600; // 10 minutes in seconds
  bool _timerActive = false;

  // SSE subscription & client
  http.Client? _sseClient;
  StreamSubscription? _sseSubscription;
  List<String> _heldSeats = [];

  @override
  void initState() {
    super.initState();
    _event = widget.event;
    _bookedSeats = List.from(_event.bookedSeats);
    _refreshEventData();
    _subscribeToRealTimeUpdates();
  }

  Future<void> _refreshEventData() async {
    try {
      final updated = await ApiService.getEventDetails(_event.id);
      if (mounted) {
        setState(() {
          _event = updated;
          _bookedSeats = List.from(updated.bookedSeats);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to refresh seats: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _subscribeToRealTimeUpdates() async {
    try {
      _sseSubscription?.cancel();
      _sseClient?.close();
      
      _sseClient = http.Client();
      
      final url = '${ApiService.baseUrl}/events/${_event.id}/seat-status-stream';
      final request = http.Request('GET', Uri.parse(url));
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';

      final response = await _sseClient!.send(request);
      
      if (response.statusCode == 200) {
        _sseSubscription = response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((line) {
          if (line.startsWith('data:')) {
            final dataStr = line.substring(5).trim();
            if (dataStr.isEmpty) return;
            try {
              final Map<String, dynamic> data = jsonDecode(dataStr);
              final List<dynamic> booked = data['bookedSeats'] ?? [];
              final List<dynamic> held = data['heldSeats'] ?? [];
              
              if (mounted) {
                setState(() {
                  _bookedSeats = booked.map((e) => e.toString()).toList();
                  _heldSeats = held.map((e) => e.toString()).toList();
                  
                  // Deselect any seats that are now booked by other users
                  _selectedSeats.removeWhere((seat) => _bookedSeats.contains(seat));
                });
              }
            } catch (e) {
              debugPrint('Error decoding SSE data: $e');
            }
          }
        }, onError: (err) {
          debugPrint('SSE stream error: $err');
          _reconnectSse();
        }, onDone: () {
          debugPrint('SSE stream closed by server');
          _reconnectSse();
        });
      } else {
        debugPrint('SSE stream failed with status: ${response.statusCode}');
        _reconnectSse();
      }
    } catch (e) {
      debugPrint('Failed to connect to SSE: $e');
      _reconnectSse();
    }
  }

  void _reconnectSse() {
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _subscribeToRealTimeUpdates();
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _timeLeft = 600;
      _timerActive = true;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_timeLeft <= 0) {
        _timer?.cancel();
        setState(() {
          _timerActive = false;
          _selectedSeats.clear();
        });
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.bgDark,
            title: const Text('Hold Expired', style: TextStyle(color: Colors.white, fontFamily: 'Outfit')),
            content: const Text('Your seat hold has expired. Please re-select your seats.', style: TextStyle(color: AppTheme.textSecondary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(color: AppTheme.accentPurple)),
              ),
            ],
          ),
        );
      } else {
        setState(() {
          _timeLeft--;
        });
      }
    });
  }

  String _formatTimer() {
    final min = (_timeLeft ~/ 60).toString().padLeft(2, '0');
    final sec = (_timeLeft % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  Future<void> _toggleSeat(String seatId, String seatCategory) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to select seats'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    if (_bookedSeats.contains(seatId)) return; // Already booked

    // Check if another user holds this seat (i.e. it is in _heldSeats but not selected by us)
    if (_heldSeats.contains(seatId) && !_selectedSeats.contains(seatId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This seat is held by another user.'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    List<String> newSelection = List.from(_selectedSeats);
    if (newSelection.contains(seatId)) {
      newSelection.remove(seatId);
    } else {
      // Enforce same category for simplicity
      if (newSelection.isNotEmpty && seatCategory != _ticketType) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You can only select seats within the same pricing category ($_ticketType).'),
            backgroundColor: AppTheme.warning,
          ),
        );
        return;
      }
      newSelection.add(seatId);
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (newSelection.isEmpty) {
        // Released all seats
        await ApiService.releaseSeats(_event.id);
        setState(() {
          _selectedSeats.clear();
          _timer?.cancel();
          _timerActive = false;
        });
      } else {
        // Hold the updated list of seats
        await ApiService.holdSeats(_event.id, newSelection);
        setState(() {
          _selectedSeats = newSelection;
          _ticketType = seatCategory;
          if (!_timerActive) {
            _startTimer();
          }
        });
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.toString().replaceAll('Exception: ', '')), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleAutoRecommend() {
    final layout = _event.seatLayout;
    if (layout == null) return;

    final count = 2; // Recommend 2 seats
    final bestRow = 'C'; // Row C is center premium
    final midColStart = (layout.cols ~/ 2) - 1;

    final recommended = <String>[];
    for (int i = 0; i < count; i++) {
      final col = midColStart + i;
      final seat = '$bestRow-$col';
      if (!_bookedSeats.contains(seat)) {
        recommended.add(seat);
      }
    }

    if (recommended.length == count) {
      setState(() {
        _selectedSeats = recommended;
        _ticketType = 'Premium';
        _startTimer();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find center premium seats. Select manually.'), backgroundColor: AppTheme.warning),
      );
    }
  }

  Color _getSeatColor(String seatId, String rowChar, bool isSelected) {
    if (_bookedSeats.contains(seatId)) return AppTheme.seatBooked;
    if (isSelected) return AppTheme.seatSelected;
    if (_heldSeats.contains(seatId)) return AppTheme.warning.withOpacity(0.5);

    final layout = _event.seatLayout!;
    if (layout.vipRows.contains(rowChar)) return AppTheme.seatVip;
    if (layout.premiumRows.contains(rowChar)) return AppTheme.seatPremium;
    if (layout.goldRows.contains(rowChar)) return AppTheme.seatGold;
    if (layout.silverRows.contains(rowChar)) return AppTheme.seatSilver;

    return AppTheme.seatAvailable;
  }

  String _getSeatCategory(String rowChar) {
    final layout = _event.seatLayout!;
    if (layout.vipRows.contains(rowChar)) return 'VIP';
    if (layout.premiumRows.contains(rowChar)) return 'Premium';
    if (layout.goldRows.contains(rowChar)) return 'Gold';
    if (layout.silverRows.contains(rowChar)) return 'Silver';
    return 'Regular';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sseSubscription?.cancel();
    _sseClient?.close();
    if (_selectedSeats.isNotEmpty) {
      ApiService.releaseSeats(_event.id).catchError((err) {
        debugPrint('Failed to release seats on exit: $err');
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _event.seatLayout;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: Text(_event.title, style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshEventData,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background Gradient
          Container(decoration: const BoxDecoration(gradient: AppTheme.gradDark)),

          _isLoading
              ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
              : (layout == null)
                  ? const Center(child: Text('Seat layout not configured for this event.', style: TextStyle(color: Colors.white)))
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 150.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          // Screen Indicator Visual
                          _buildScreenVisual(),
                          const SizedBox(height: 32),

                          // Seat Grid
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                                  child: Column(
                                    children: List.generate(layout.rows, (rIndex) {
                                      final rowChar = String.fromCharCode(65 + rIndex); // A, B, C, etc.
                                      return Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: List.generate(layout.cols, (cIndex) {
                                          final seatId = '$rowChar-$cIndex';
                                          final isSelected = _selectedSeats.contains(seatId);
                                          final isBooked = _bookedSeats.contains(seatId);

                                          return GestureDetector(
                                            onTap: () => _toggleSeat(seatId, _getSeatCategory(rowChar)),
                                            child: Container(
                                              margin: const EdgeInsets.all(4.0),
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: _getSeatColor(seatId, rowChar, isSelected),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: Colors.white.withOpacity(0.05),
                                                ),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  isBooked ? 'X' : '$rowChar${cIndex + 1}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Legend Overview
                          _buildLegendRow(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),

          // Bottom Bar containing Timer, pricing, and checkout actions
          if (layout != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildBottomStatusBar(),
            ),
        ],
      ),
    );
  }

  Widget _buildScreenVisual() {
    return Column(
      children: [
        Container(
          width: 240,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              colors: [AppTheme.accentPurple, AppTheme.accentBlue],
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentBlue.withOpacity(0.5),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'STAGE / SCREEN',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 10,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildLegendItem('VIP', AppTheme.seatVip),
          const SizedBox(width: 12),
          _buildLegendItem('Premium', AppTheme.seatPremium),
          const SizedBox(width: 12),
          _buildLegendItem('Gold', AppTheme.seatGold),
          const SizedBox(width: 12),
          _buildLegendItem('Silver', AppTheme.seatSilver),
          const SizedBox(width: 12),
          _buildLegendItem('Booked', AppTheme.seatBooked),
          const SizedBox(width: 12),
          _buildLegendItem('Selected', AppTheme.seatSelected),
          const SizedBox(width: 12),
          _buildLegendItem('Held', AppTheme.warning.withOpacity(0.5)),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
      ],
    );
  }

  Widget _buildBottomStatusBar() {
    return GlassContainer(
      padding: const EdgeInsets.all(24.0),
      borderRadius: 0,
      color: const Color(0xF20B0F19),
      borderOpacity: 0.1,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Timer & Auto recommendation row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_timerActive)
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: AppTheme.accentPink, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Hold Expiring: ${_formatTimer()}',
                        style: const TextStyle(
                          color: AppTheme.accentPink,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  )
                else
                  const Text('Select seats to start hold', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                TextButton.icon(
                  onPressed: _handleAutoRecommend,
                  icon: const Icon(Icons.auto_awesome, size: 14, color: AppTheme.accentBlue),
                  label: const Text('Auto-Recommend', style: TextStyle(color: AppTheme.accentBlue, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 20),
            // Proceed Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedSeats.isNotEmpty
                          ? '${_selectedSeats.length} seat(s) • $_ticketType'
                          : 'No seats selected',
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedSeats.isNotEmpty
                          ? '\$${_calculateSubtotal().toStringAsFixed(2)}'
                          : '\$0.00',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        color: AppTheme.accentBlue,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: _selectedSeats.isNotEmpty ? AppTheme.gradPrimary : null,
                    color: _selectedSeats.isEmpty ? Colors.white.withOpacity(0.05) : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ElevatedButton(
                    onPressed: _selectedSeats.isEmpty
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CheckoutScreen(
                                  event: _event,
                                  seatIds: _selectedSeats,
                                  ticketTypeName: _ticketType,
                                  subtotal: _calculateSubtotal(),
                                ),
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      disabledForegroundColor: AppTheme.textMuted,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Row(
                      children: [
                        Text('Book Now', style: TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.payment, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  double _calculateSubtotal() {
    if (_selectedSeats.isEmpty) return 0.0;
    final selectedType = _event.ticketTypes.firstWhere(
      (t) => t.name == _ticketType,
      orElse: () => TicketTypeModel(name: 'Regular', priceMultiplier: 1.0, description: ''),
    );
    return _event.price * selectedType.priceMultiplier * _selectedSeats.length;
  }
}
