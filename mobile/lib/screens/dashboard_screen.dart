import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../models/event.model.dart';
import '../services/api_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/custom_text_field.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      final data = await ApiService.getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = data;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load dashboard stats: $e');
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadDashboardStats,
          color: AppTheme.accentPurple,
          backgroundColor: AppTheme.bgDark,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 120.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Organizer Portal',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 20),

                // Stats Cards Grid
                _isLoadingStats
                    ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
                    : _buildStatsGrid(),

                const SizedBox(height: 32),
                const Text(
                  'Manage Shows',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 16),

                // Create Event CTA
                GlassContainer(
                  borderRadius: 16,
                  padding: const EdgeInsets.all(24),
                  borderOpacity: 0.15,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.rocket_launch_outlined, color: AppTheme.accentBlue, size: 36),
                      const SizedBox(height: 16),
                      const Text(
                        'Launch a New Event',
                        style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Create event passes, set up layout seating configurations, and use AI to generate rich descriptions.',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          gradient: AppTheme.gradPrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ElevatedButton(
                          onPressed: _openCreateEventPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, size: 20),
                              SizedBox(width: 8),
                              Text('Create Event', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    final revenue = _stats['revenue'] ?? 0.0;
    final bookingsCount = _stats['bookingsCount'] ?? 0;
    final activeEvents = _stats['activeEvents'] ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Revenue',
                '₹${revenue.toStringAsFixed(2)}',
                Icons.monetization_on_outlined,
                AppTheme.accentBlue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Ticket Sales',
                '$bookingsCount',
                Icons.confirmation_number_outlined,
                AppTheme.accentPurple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildStatCard(
          'Active Managed Events',
          '$activeEvents events',
          Icons.campaign_outlined,
          AppTheme.accentPink,
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, {bool isFullWidth = false}) {
    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(18),
      borderOpacity: 0.1,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openCreateEventPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateEventPage(),
      ),
    );
  }
}

class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});

  @override
  State<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _durationController = TextEditingController();
  final _ageController = TextEditingController();
  final _langController = TextEditingController();
  final _facController = TextEditingController();

  List<VenueModel> _venues = [];
  List<CategoryModel> _categories = [];
  bool _isLoadingDropdowns = true;

  String? _selectedVenueId;
  String? _selectedCategoryId;
  bool _isGeneratingAI = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  Future<void> _loadDropdownData() async {
    try {
      final venues = await ApiService.getVenues();
      final categories = await ApiService.getCategories();
      setState(() {
        _venues = venues;
        _categories = categories;
        _isLoadingDropdowns = false;
      });
    } catch (e) {
      debugPrint('Failed to load dropdown info: $e');
    }
  }

  Future<void> _generateAIDescription() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an event title and select a category first.'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    final categoryName = _categories.firstWhere((c) => c.id == _selectedCategoryId).name;

    setState(() {
      _isGeneratingAI = true;
    });

    try {
      final desc = await ApiService.generateAIDescription(title, categoryName);
      setState(() {
        _descController.text = desc;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI Generation failed: $e'), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingAI = false;
        });
      }
    }
  }

  Future<void> _saveEvent() async {
    if (!_formKey.currentState!.validate() || _selectedVenueId == null || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a Category and a Venue'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final eventMap = {
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'date': _dateController.text.trim(),
        'time': _timeController.text.trim(),
        'duration': _durationController.text.trim().isEmpty ? '2h 00m' : _durationController.text.trim(),
        'ageRestriction': _ageController.text.trim().isEmpty ? 'All Ages' : _ageController.text.trim(),
        'languages': _langController.text.trim().isEmpty ? 'English' : _langController.text.trim(),
        'facilities': _facController.text.trim().isEmpty ? 'Parking, Restrooms' : _facController.text.trim(),
        'venueId': _selectedVenueId,
        'categoryId': _selectedCategoryId,
      };

      await ApiService.createEvent(eventMap);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event and Seat Layout created successfully!'), backgroundColor: AppTheme.success),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save event: $e'), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _durationController.dispose();
    _ageController.dispose();
    _langController.dispose();
    _facController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('Create Event', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.gradDark)),

          _isLoadingDropdowns
              ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      CustomTextField(
                        labelText: 'Event Title',
                        hintText: 'e.g. Neon Horizon Tour',
                        prefixIcon: Icons.title,
                        controller: _titleController,
                        validator: (val) => val == null || val.isEmpty ? 'Title required' : null,
                      ),

                      // Category Selector Dropdown
                      const Padding(
                        padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
                        child: Text(
                          'Category',
                          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                        ),
                      ),
                      GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        borderRadius: 12.0,
                        color: Colors.black.withOpacity(0.3),
                        borderOpacity: 0.1,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategoryId,
                            hint: const Text('Select Theme Category', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                            dropdownColor: AppTheme.bgDark,
                            isExpanded: true,
                            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                            items: _categories.map((c) {
                              return DropdownMenuItem(value: c.id, child: Text(c.name));
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedCategoryId = val;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // AI Description Generator row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'About Show / Description',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                          ),
                          _isGeneratingAI
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : TextButton.icon(
                                  onPressed: _generateAIDescription,
                                  icon: const Icon(Icons.auto_awesome, size: 14, color: AppTheme.accentBlue),
                                  label: const Text('AI Write', style: TextStyle(color: AppTheme.accentBlue, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GlassContainer(
                        padding: EdgeInsets.zero,
                        borderRadius: 12,
                        color: Colors.black.withOpacity(0.3),
                        borderOpacity: 0.1,
                        child: TextFormField(
                          controller: _descController,
                          maxLines: 4,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: 'Enter details or use AI Write helper...',
                            hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                            contentPadding: EdgeInsets.all(16),
                            border: InputBorder.none,
                          ),
                          validator: (val) => val == null || val.isEmpty ? 'Description required' : null,
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Price (₹)',
                              hintText: '499.00',
                              prefixIcon: Icons.currency_rupee,
                              controller: _priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (val) => val == null || double.tryParse(val) == null ? 'Invalid price' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Event Date',
                              hintText: 'YYYY-MM-DD',
                              prefixIcon: Icons.calendar_month,
                              controller: _dateController,
                              validator: (val) => val == null || val.isEmpty ? 'Date required' : null,
                            ),
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Start Time',
                              hintText: '19:30',
                              prefixIcon: Icons.access_time,
                              controller: _timeController,
                              validator: (val) => val == null || val.isEmpty ? 'Time required' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Duration',
                              hintText: '2h 30m',
                              prefixIcon: Icons.timer,
                              controller: _durationController,
                            ),
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Age Limits',
                              hintText: '16+ / All Ages',
                              prefixIcon: Icons.verified_user_outlined,
                              controller: _ageController,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: CustomTextField(
                              labelText: 'Languages',
                              hintText: 'English',
                              prefixIcon: Icons.language,
                              controller: _langController,
                            ),
                          ),
                        ],
                      ),

                      CustomTextField(
                        labelText: 'Facilities available',
                        hintText: 'Parking, Restrooms, Food Stalls',
                        prefixIcon: Icons.local_activity,
                        controller: _facController,
                      ),

                      // Venue Selector Dropdown
                      const Padding(
                        padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
                        child: Text(
                          'Select Venue Location',
                          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                        ),
                      ),
                      GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        borderRadius: 12.0,
                        color: Colors.black.withOpacity(0.3),
                        borderOpacity: 0.1,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedVenueId,
                            hint: const Text('Select Location Address', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                            dropdownColor: AppTheme.bgDark,
                            isExpanded: true,
                            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                            items: _venues.map((v) {
                              return DropdownMenuItem(value: v.id, child: Text('${v.name} (${v.address.split(',').last.trim()})'));
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedVenueId = val;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),

                      _isSaving
                          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple)))
                          : Container(
                              decoration: BoxDecoration(
                                gradient: AppTheme.gradPrimary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ElevatedButton(
                                onPressed: _saveEvent,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shadowColor: Colors.transparent,
                                  padding: const EdgeInsets.symmetric(vertical: 14.0),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Create Event Layout & Launch', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15)),
                              ),
                            ),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
        ],
      ),
    );
  }
}
