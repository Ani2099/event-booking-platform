import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../models/movie.model.dart';
import '../models/event.model.dart';
import '../services/movie_service.dart';
import '../widgets/glass_container.dart';
import 'seat_selection.dart';

class MovieDetailsScreen extends StatefulWidget {
  final MovieModel movie;
  const MovieDetailsScreen({super.key, required this.movie});

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> with SingleTickerProviderStateMixin {
  bool _loadingExtra = true;
  Map<String, dynamic>? _extraData;
  
  // Selection states
  int _selectedCinemaIndex = 0;
  String _selectedShowtime = '';
  
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    ));
    _loadMovieDetailsExtra();
  }

  Future<void> _loadMovieDetailsExtra() async {
    try {
      final extra = await MovieService.getMovieDetailsExtra(widget.movie.id);
      if (mounted) {
        setState(() {
          _extraData = extra;
          if (extra['shows'] != null && extra['shows'].isNotEmpty) {
            final List times = extra['shows'][0]['times'] ?? [];
            if (times.isNotEmpty) {
              _selectedShowtime = times[0].toString();
            }
          }
          _loadingExtra = false;
        });
        _animController.forward();
      }
    } catch (e) {
      debugPrint('Failed to load movie extra data: $e');
      if (mounted) {
        setState(() {
          _loadingExtra = false;
        });
        _animController.forward();
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _bookTickets() {
    if (_extraData == null || _selectedShowtime.isEmpty) return;
    
    final cinema = _extraData!['shows'][_selectedCinemaIndex];
    final double price = (cinema['price'] as num?)?.toDouble() ?? 350.0;
    
    // Construct EventModel matching Movie specifications
    final eventModel = EventModel(
      id: 'movie_${widget.movie.id}',
      title: widget.movie.title,
      description: widget.movie.overview,
      coverImage: widget.movie.posterUrl,
      galleryUrls: [widget.movie.backdropUrl],
      price: price,
      date: widget.movie.releaseDate,
      time: _selectedShowtime,
      duration: widget.movie.runtime > 0 ? '${widget.movie.runtime ~/ 60}h ${widget.movie.runtime % 60}m' : '2h 15m',
      ageRestriction: 'UA (12+)',
      languages: widget.movie.language.toUpperCase(),
      facilities: 'Dolby Atmos, Recliner Seats, Food Counter',
      organizerId: 'system_movie',
      venue: VenueModel(
        id: 'cinema_$_selectedCinemaIndex',
        name: cinema['cinema'].toString(),
        address: 'Premium Multiplex Screen, New Delhi',
        latitude: 28.5355,
        longitude: 77.3910,
        capacity: 100
      ),
      category: CategoryModel(id: 'cat_movie', name: 'Movie', icon: 'film'),
      ticketTypes: [
        TicketTypeModel(name: 'Regular', priceMultiplier: 1.0, description: 'Standard Seats'),
        TicketTypeModel(name: 'VIP', priceMultiplier: 1.6, description: 'Premium Lounger Recliners'),
      ],
      seatLayout: SeatLayoutModel(
        id: 'layout_movie_${widget.movie.id}',
        eventId: 'movie_${widget.movie.id}',
        rows: 8,
        cols: 10,
        vipRows: ['A', 'B'],
        premiumRows: ['C', 'D'],
        goldRows: ['E', 'F'],
        silverRows: ['G', 'H'],
        blockedSeats: ['C-4', 'D-5']
      ),
      reviews: [],
      bookedSeats: ['A-1', 'A-2', 'B-4', 'F-7']
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SeatSelectionScreen(event: eventModel),
      ),
    );
  }

  void _watchTrailer() {
    final String url = _extraData?['trailerUrl'] ?? 'https://youtube.com';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Playing Trailer', style: TextStyle(color: Colors.white, fontFamily: 'Outfit')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill, color: AppTheme.accentPurple, size: 64),
            const SizedBox(height: 12),
            Text(
              'Buffering YouTube stream:\n$url',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppTheme.accentBlue)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        children: [
          // Background Gradient
          Container(decoration: const BoxDecoration(gradient: AppTheme.gradDark)),

          CustomScrollView(
            slivers: [
              // Movie Hero Banner
              SliverAppBar(
                expandedHeight: 340,
                pinned: true,
                backgroundColor: AppTheme.bgDark,
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.bgDark.withOpacity(0.6),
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
                      Image.network(
                        movie.backdropUrl.isNotEmpty ? movie.backdropUrl : movie.posterUrl,
                        fit: BoxFit.cover,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppTheme.bgDark.withOpacity(0.5),
                              AppTheme.bgDark,
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: GestureDetector(
                          onTap: _watchTrailer,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.accentPurple.withOpacity(0.85),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.accentPurple.withOpacity(0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                )
                              ]
                            ),
                            child: const Icon(Icons.play_arrow, color: Colors.white, size: 36),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Animated details content
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 120.0),
                sliver: SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title & Rating
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    movie.title,
                                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${movie.releaseDate.split('-')[0]} • ${movie.genres.join(', ')}',
                                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            GlassContainer(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              borderRadius: 12,
                              color: AppTheme.accentPurple.withOpacity(0.12),
                              child: Row(
                                children: [
                                  const Icon(Icons.star, color: AppTheme.warning, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    movie.rating.toStringAsFixed(1),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Storyline / Overview
                        const Text('Storyline', style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 8),
                        Text(
                          movie.overview.isNotEmpty ? movie.overview : 'No overview available.',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
                        ),
                        const SizedBox(height: 24),

                        // Cast horizontal list
                        if (!_loadingExtra && _extraData?['cast'] != null) ...[
                          const Text('Star Cast', style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 105,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: (_extraData!['cast'] as List).length,
                              itemBuilder: (context, idx) {
                                final actor = _extraData!['cast'][idx];
                                return Container(
                                  margin: const EdgeInsets.only(right: 16),
                                  width: 80,
                                  child: Column(
                                    children: [
                                      CircleAvatar(
                                        radius: 28,
                                        backgroundImage: actor['profileUrl'].toString().isNotEmpty
                                            ? NetworkImage(actor['profileUrl'].toString())
                                            : null,
                                        child: actor['profileUrl'].toString().isEmpty
                                            ? const Icon(Icons.person, color: Colors.white)
                                            : null,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        actor['name'].toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        actor['character'].toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 8),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Cinema Shows
                        if (!_loadingExtra && _extraData?['shows'] != null) ...[
                          const Text('Select Cinema & Showtimes', style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 12),
                          
                          // Cinemas list
                          ...List.generate((_extraData!['shows'] as List).length, (cIdx) {
                            final show = _extraData!['shows'][cIdx];
                            final isCinemaSelected = _selectedCinemaIndex == cIdx;
                            
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCinemaIndex = cIdx;
                                  final times = show['times'] as List;
                                  if (times.isNotEmpty) {
                                    _selectedShowtime = times[0].toString();
                                  }
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isCinemaSelected ? AppTheme.accentPurple.withOpacity(0.08) : Colors.black.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCinemaSelected ? AppTheme.accentPurple : Colors.white.withOpacity(0.06),
                                    width: 1.2
                                  )
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(show['cinema'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                        Text('From \$${show['price']}', style: const TextStyle(color: AppTheme.accentBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: (show['times'] as List).map((time) {
                                        final isTimeSelected = isCinemaSelected && _selectedShowtime == time;
                                        return GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _selectedCinemaIndex = cIdx;
                                              _selectedShowtime = time.toString();
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: isTimeSelected ? AppTheme.accentPurple : Colors.white.withOpacity(0.04),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isTimeSelected ? AppTheme.accentPurple : Colors.white.withOpacity(0.1),
                                                width: 1
                                              )
                                            ),
                                            child: Text(
                                              time.toString(),
                                              style: TextStyle(
                                                color: isTimeSelected ? Colors.white : AppTheme.textSecondary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    )
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),

          // Bottom CTA Booking Bar
          if (!_loadingExtra)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: GlassContainer(
                borderRadius: 0,
                padding: const EdgeInsets.all(20),
                color: Colors.black.withOpacity(0.6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Total Cost', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            '\$${_extraData!['shows'][_selectedCinemaIndex]['price']}',
                            style: const TextStyle(color: AppTheme.accentBlue, fontWeight: FontWeight.bold, fontSize: 20, fontFamily: 'Outfit'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 2,
                      child: Container(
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
                          onPressed: _bookTickets,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 14.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Book Seats Now',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
