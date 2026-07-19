import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/event.model.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/glass_container.dart';
import 'seat_selection.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;
  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  EventModel? _event;
  bool _isLoading = true;
  final TextEditingController _reviewController = TextEditingController();
  int _newRating = 5;

  @override
  void initState() {
    super.initState();
    _fetchEventData();
  }

  Future<void> _fetchEventData() async {
    try {
      final item = await ApiService.getEventDetails(widget.eventId);
      setState(() {
        _event = item;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Failed to load event details: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load event: $e'), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _submitReview() async {
    if (_reviewController.text.trim().isEmpty) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to leave a review'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    try {
      final review = await ApiService.addReview(
        widget.eventId,
        _newRating,
        _reviewController.text.trim(),
      );
      _reviewController.clear();
      setState(() {
        _event?.reviews.insert(0, review);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review submitted!'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit review: $e'), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.bgDark,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple),
          ),
        ),
      );
    }

    if (_event == null) {
      return Scaffold(
        backgroundColor: AppTheme.bgDark,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const Center(
          child: Text('Event details not found', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final ev = _event!;
    final descClean = ev.description.replaceAll(RegExp(r'<[^>]*>'), '');
    final facilitiesList = ev.facilities.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        children: [
          // Background Glows
          Container(decoration: const BoxDecoration(gradient: AppTheme.gradDark)),

          // Parallax Scroll Body
          CustomScrollView(
            slivers: [
              // Event Hero Banner Header
              SliverAppBar(
                expandedHeight: 320,
                pinned: true,
                backgroundColor: AppTheme.bgDark,
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.bgDark.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(ev.coverImage, fit: BoxFit.cover),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppTheme.bgDark.withOpacity(0.7),
                              AppTheme.bgDark,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Scrollable Details
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 120.0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Title & Category
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            ev.title,
                            style: Theme.of(context).textTheme.displaySmall?.copyWith(fontFamily: 'Outfit'),
                          ),
                        ),
                        if (ev.category != null)
                          GlassContainer(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            borderRadius: 20,
                            color: AppTheme.accentBlue.withOpacity(0.1),
                            borderOpacity: 0.2,
                            child: Text(
                              ev.category!.name,
                              style: const TextStyle(color: AppTheme.accentBlue, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Venue Card Info
                    GlassContainer(
                      borderRadius: 16,
                      child: Row(
                        children: [
                          const Icon(Icons.location_on, color: AppTheme.accentPurple, size: 28),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ev.venue?.name ?? 'Venue Details',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ev.venue?.address ?? '',
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Time & Duration Card
                    Row(
                      children: [
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 12,
                            child: Column(
                              children: [
                                const Icon(Icons.calendar_today, color: AppTheme.accentBlue, size: 20),
                                const SizedBox(height: 8),
                                Text(ev.date, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(ev.time, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 12,
                            child: Column(
                              children: [
                                const Icon(Icons.hourglass_empty, color: AppTheme.accentPink, size: 20),
                                const SizedBox(height: 8),
                                Text(ev.duration, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(ev.ageRestriction, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Description
                    const Text('About the Event', style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(
                      descClean,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
                    ),
                    const SizedBox(height: 24),

                    // Facilities Chip List
                    if (facilitiesList.isNotEmpty) ...[
                      const Text('Facilities Available', style: TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: facilitiesList.map((fac) {
                          return GlassContainer(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            borderRadius: 20,
                            color: Colors.white.withOpacity(0.02),
                            child: Text(fac, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Reviews Showcase
                    const Text('Audience Reviews', style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildAddReviewBox(),
                    const SizedBox(height: 16),
                    _buildReviewsList(ev.reviews),
                  ]),
                ),
              ),
            ],
          ),

          // Floating Bottom CTA Booking Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomCTA(ev),
          ),
        ],
      ),
    );
  }

  Widget _buildAddReviewBox() {
    final auth = Provider.of<AuthProvider>(context);
    if (!auth.isAuthenticated) return const SizedBox();

    return GlassContainer(
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Rate this Event', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Row(
                children: List.generate(5, (index) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _newRating = index + 1;
                      });
                    },
                    child: Icon(
                      index < _newRating ? Icons.star : Icons.star_border,
                      color: AppTheme.warning,
                      size: 24,
                    ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reviewController,
            maxLines: 2,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Share your thoughts about the show...',
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
              filled: true,
              fillColor: Colors.black.withOpacity(0.2),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: _submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPurple,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Post Review', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsList(List<ReviewModel> list) {
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16.0),
        child: Center(
          child: Text('No reviews yet. Be the first to share!', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final r = list[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          child: GlassContainer(
            borderRadius: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r.userName.isNotEmpty ? r.userName : 'Anonymous', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Row(
                      children: List.generate(5, (starIdx) {
                        return Icon(
                          starIdx < r.rating ? Icons.star : Icons.star_border,
                          color: AppTheme.warning,
                          size: 14,
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(r.comment, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomCTA(EventModel ev) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      borderRadius: 0,
      color: const Color(0xF20B0F19),
      borderOpacity: 0.1,
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Price starts from', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                const SizedBox(height: 4),
                Text(
                  '\$${ev.price.toStringAsFixed(2)}',
                  style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 22, color: AppTheme.accentBlue),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                gradient: AppTheme.gradPrimary,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentPurple.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SeatSelectionScreen(event: ev)),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Row(
                  children: [
                    Text('Select Seats', style: TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
