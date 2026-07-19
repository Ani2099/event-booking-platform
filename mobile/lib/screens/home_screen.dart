import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/event.model.dart';
import '../models/movie.model.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../services/movie_provider.dart';
import '../widgets/glass_container.dart';
import 'auth_screen.dart';
import 'event_details.dart';
import 'movie_details.dart';
import 'bookings_screen.dart';
import 'dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentTab = 0; // 0: Home, 1: Bookings, 2: Dashboard (Organizers only)

  // Filters
  String _searchQuery = '';
  String _selectedCategory = '';
  String _selectedLocation = '';
  String _selectedPrice = '';
  String _selectedDate = '';

  List<EventModel> _events = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final cats = await ApiService.getCategories();
      _categories = cats;

      final Map<String, String> filters = {};
      if (_searchQuery.isNotEmpty) filters['keyword'] = _searchQuery;
      if (_selectedCategory.isNotEmpty) filters['category'] = _selectedCategory;
      if (_selectedLocation.isNotEmpty) filters['location'] = _selectedLocation;
      if (_selectedPrice == 'free') {
        filters['maxPrice'] = '0';
      } else if (_selectedPrice == 'paid') {
        filters['minPrice'] = '1';
      }
      if (_selectedDate == 'today') {
        final today = DateTime.now().toIso8601String().split('T')[0];
        filters['date'] = today;
      }

      final evts = await ApiService.getEvents(filters: filters);
      _events = evts;
    } catch (e) {
      debugPrint('Failed to load home page data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _selectedCategory = '';
      _selectedLocation = '';
      _selectedPrice = '';
      _selectedDate = '';
    });
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    // Determine tabs based on role
    final showDashboard = user != null && (user.role == 'ORGANIZER' || user.role == 'ADMIN');

    Widget bodyWidget;
    if (_currentTab == 1) {
      bodyWidget = const BookingsScreen();
    } else if (_currentTab == 2 && showDashboard) {
      bodyWidget = const DashboardScreen();
    } else {
      bodyWidget = _buildHomeContent(user);
    }

    return Scaffold(
      body: Stack(
        children: [
          // Global Background
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.gradDark,
            ),
          ),
          // Main Body Content
          bodyWidget,
          // Floating Glass Bottom Navigation Bar
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: _buildFloatingNavBar(showDashboard),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeContent(dynamic user) {
    final featuredEvent = _events.isNotEmpty ? _events.first : null;
    final otherEvents = _events.isNotEmpty ? _events.skip(1).toList() : <EventModel>[];
    final movieProvider = Provider.of<MovieProvider>(context);
    final isMovieSelected = _categories.any((c) => c.id == _selectedCategory && c.name.toLowerCase() == 'movies');

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await _loadData();
          await movieProvider.refresh();
        },
        color: AppTheme.accentPurple,
        backgroundColor: AppTheme.bgDark,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 120.0), // Padding to prevent nav bar overlap
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. TOP CUSTOM BAR
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${user?.name ?? "Guest"}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (user != null)
                          Row(
                            children: [
                              const Icon(Icons.stars, color: AppTheme.warning, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                '${user.loyaltyPoints} Loyalty Points',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout_outlined, color: AppTheme.danger),
                      onPressed: () async {
                        await Provider.of<AuthProvider>(context, listen: false).logout();
                        if (mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const AuthScreen()),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),

              // 2. SEARCH & FILTER SECTION
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: GlassContainer(
                        padding: EdgeInsets.zero,
                        borderRadius: 12.0,
                        borderOpacity: 0.1,
                        color: Colors.black.withOpacity(0.2),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          onSubmitted: (val) {
                            setState(() {
                              _searchQuery = val.trim();
                            });
                            _loadData();
                          },
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search, color: AppTheme.textSecondary, size: 20),
                            hintText: 'Search concerts, standups...',
                            hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _showFilterDrawer,
                      child: GlassContainer(
                        padding: const EdgeInsets.all(12),
                        borderRadius: 12,
                        color: _hasActiveFilters() ? AppTheme.accentPurple.withOpacity(0.15) : AppTheme.bgCard,
                        borderOpacity: _hasActiveFilters() ? 0.3 : 0.08,
                        child: Icon(
                          Icons.tune,
                          color: _hasActiveFilters() ? AppTheme.accentPurple : AppTheme.textPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_isLoading) ...[
                const SizedBox(height: 64),
                const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple),
                  ),
                ),
              ] else if (_events.isEmpty && !isMovieSelected) ...[
                const SizedBox(height: 64),
                Center(
                  child: Column(
                    children: [
                      const Icon(Icons.event_busy_outlined, size: 64, color: AppTheme.textMuted),
                      const SizedBox(height: 16),
                      const Text(
                        'No Events Found',
                        style: TextStyle(fontFamily: 'Outfit', fontSize: 18, color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text('Try adjusting your filters or keyword query', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _clearFilters,
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentPurple),
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // 3. FEATURED EVENT SHOWCASE (Only if movies NOT selected)
                if (!isMovieSelected && featuredEvent != null && _searchQuery.isEmpty && !_hasActiveFilters()) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome, color: AppTheme.accentPurple, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'FEATURED EXPERIENCE',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1.2,
                            color: AppTheme.accentPurple,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildFeaturedCard(featuredEvent),
                ],

                // 4. CATEGORIES LIST
                const Padding(
                  padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
                  child: Text(
                    'Explore Categories',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                _buildCategoriesRow(),

                // 5. TRENDING EVENTS OR MOVIES LISTS
                if (isMovieSelected) ...[
                  if (movieProvider.isOffline)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        color: AppTheme.warning.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8.0),
                        border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.wifi_off, color: AppTheme.warning, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Offline. Showing cached TMDB movies.',
                              style: TextStyle(color: AppTheme.warning, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (movieProvider.isLoading) ...[
                    const SizedBox(height: 64),
                    const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple),
                      ),
                    ),
                  ] else if (movieProvider.error != null && movieProvider.nowPlayingMovies.isEmpty) ...[
                    const SizedBox(height: 64),
                    Center(
                      child: Column(
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: AppTheme.danger),
                          const SizedBox(height: 12),
                          Text('TMDB Load Failed: ${movieProvider.error}', style: const TextStyle(color: AppTheme.textPrimary)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => movieProvider.refresh(),
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentPurple),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
                      child: Text(
                        'Now Playing in Theaters',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    _buildMoviesHorizontalList(movieProvider.nowPlayingMovies),

                    const Padding(
                      padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
                      child: Text(
                        'Upcoming Blockbusters',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    _buildMoviesHorizontalList(movieProvider.upcomingMovies),
                  ],
                ] else ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
                    child: Text(
                      'Trending Events Nearby',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    itemCount: otherEvents.isNotEmpty ? otherEvents.length : _events.length,
                    itemBuilder: (context, index) {
                      final item = otherEvents.isNotEmpty ? otherEvents[index] : _events[index];
                      return _buildEventCard(item);
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _hasActiveFilters() {
    return _selectedCategory.isNotEmpty ||
        _selectedLocation.isNotEmpty ||
        _selectedPrice.isNotEmpty ||
        _selectedDate.isNotEmpty;
  }

  Widget _buildFeaturedCard(EventModel event) {
    return Container(
      height: 240,
      margin: const EdgeInsets.symmetric(horizontal: 24.0),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)),
          );
        },
        child: GlassContainer(
          padding: EdgeInsets.zero,
          borderRadius: 20,
          child: Stack(
            children: [
              // Cover Image
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    event.coverImage,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image)),
                  ),
                ),
              ),
              // Dark Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withOpacity(0.85)],
                    ),
                  ),
                ),
              ),
              // Meta info
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: AppTheme.accentBlue),
                        const SizedBox(width: 4),
                        Text(
                          event.venue?.name ?? '',
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.calendar_month, size: 14, color: AppTheme.accentPurple),
                        const SizedBox(width: 4),
                        Text(
                          event.date,
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesRow() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat.id;

          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = isSelected ? '' : cat.id;
                });
                _loadData();
              },
              child: GlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                borderRadius: 25.0,
                color: isSelected
                    ? AppTheme.accentPurple.withOpacity(0.15)
                    : AppTheme.bgCard,
                borderOpacity: isSelected ? 0.3 : 0.08,
                child: Center(
                  child: Row(
                    children: [
                      const Icon(Icons.explore_outlined, size: 16, color: AppTheme.textPrimary),
                      const SizedBox(width: 8),
                      Text(
                        cat.name,
                        style: TextStyle(
                          color: isSelected ? AppTheme.accentPurple : AppTheme.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventCard(EventModel event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)),
          );
        },
        child: GlassContainer(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          child: Row(
            children: [
              // Cover
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  image: DecorationImage(
                    image: NetworkImage(event.coverImage),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.category?.name ?? '',
                        style: const TextStyle(
                          color: AppTheme.accentBlue,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 12, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${event.venue?.name} • ${event.venue?.address.split(',').last.trim()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '\$${event.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppTheme.accentPurple,
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingNavBar(bool showDashboard) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      borderRadius: 40.0,
      color: const Color(0xE60B0F19),
      borderOpacity: 0.15,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(0, Icons.home_outlined, Icons.home, 'Home'),
          _buildNavItem(1, Icons.confirmation_number_outlined, Icons.confirmation_number, 'Tickets'),
          if (showDashboard)
            _buildNavItem(2, Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'Manage'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData outlineIcon, IconData filledIcon, String label) {
    final isSelected = _currentTab == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentTab = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? filledIcon : outlineIcon,
            color: isSelected ? AppTheme.accentPurple : AppTheme.textSecondary,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppTheme.textPrimary : AppTheme.textMuted,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.0),
          topRight: Radius.circular(24.0),
        ),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return GlassContainer(
              padding: const EdgeInsets.all(24.0),
              borderRadius: 24.0,
              color: AppTheme.bgDark,
              borderOpacity: 0.1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: Text(
                      'Search Filters',
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // City Filter
                  const Text('Select City', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  DropdownButton<String>(
                    value: _selectedLocation.isEmpty ? null : _selectedLocation,
                    hint: const Text('All Cities', style: TextStyle(color: AppTheme.textSecondary)),
                    dropdownColor: AppTheme.bgDark,
                    isExpanded: true,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    items: const [
                      DropdownMenuItem(value: 'New York', child: Text('New York')),
                      DropdownMenuItem(value: 'London', child: Text('London')),
                      DropdownMenuItem(value: 'Toronto', child: Text('Toronto')),
                      DropdownMenuItem(value: 'San Francisco', child: Text('San Francisco')),
                    ],
                    onChanged: (val) {
                      setModalState(() {
                        _selectedLocation = val ?? '';
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  // Price Filter
                  const Text('Pricing', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  DropdownButton<String>(
                    value: _selectedPrice.isEmpty ? null : _selectedPrice,
                    hint: const Text('All Prices', style: TextStyle(color: AppTheme.textSecondary)),
                    dropdownColor: AppTheme.bgDark,
                    isExpanded: true,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    items: const [
                      DropdownMenuItem(value: 'free', child: Text('Free Admission')),
                      DropdownMenuItem(value: 'paid', child: Text('Paid Admission')),
                    ],
                    onChanged: (val) {
                      setModalState(() {
                        _selectedPrice = val ?? '';
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  // Date Filter
                  const Text('Date Selection', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  DropdownButton<String>(
                    value: _selectedDate.isEmpty ? null : _selectedDate,
                    hint: const Text('Any Date', style: TextStyle(color: AppTheme.textSecondary)),
                    dropdownColor: AppTheme.bgDark,
                    isExpanded: true,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    items: const [
                      DropdownMenuItem(value: 'today', child: Text('Today')),
                    ],
                    onChanged: (val) {
                      setModalState(() {
                        _selectedDate = val ?? '';
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            _clearFilters();
                            Navigator.pop(context);
                          },
                          child: const Text('Clear All', style: TextStyle(color: AppTheme.danger)),
                        ),
                      ),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentPurple),
                          onPressed: () {
                            setState(() {}); // Updates main state
                            _loadData();
                            Navigator.pop(context);
                          },
                          child: const Text('Apply Filters'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMoviesHorizontalList(List<MovieModel> movies) {
    if (movies.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
        child: Text('No movies available.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
      );
    }
    return SizedBox(
      height: 230,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        itemCount: movies.length,
        itemBuilder: (context, index) {
          final movie = movies[index];
          return Container(
            width: 130,
            margin: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () => _showMovieDetails(movie),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GlassContainer(
                      padding: EdgeInsets.zero,
                      borderRadius: 12.0,
                      color: AppTheme.bgCard,
                      borderOpacity: 0.1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          movie.posterUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.movie_creation_outlined, color: AppTheme.textMuted, size: 32),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    movie.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, color: AppTheme.warning, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        movie.rating.toStringAsFixed(1),
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showMovieDetails(MovieModel movie) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MovieDetailsScreen(movie: movie),
      ),
    );
  }
}
