import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/core/routing/route_names.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/admin/admin_dashboard_screen.dart';
import 'package:tripmate/features/auth/login_screen.dart';
import 'package:tripmate/models/destination_model.dart';
import 'package:tripmate/services/auth_service.dart';
import 'package:tripmate/services/places_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PlacesService _placesService = PlacesService();
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  List<DestinationModel> _destinations = [];

  bool _isLoading = true;
  bool _isLoggingOut = false;
  bool _isAdmin = false;

  String _errorMessage = '';
  final int _selectedIndex = 0;

  static const List<_NavigationItem> _navigationItems = [
    _NavigationItem(label: 'Explore', icon: Icons.explore_outlined),
    _NavigationItem(label: 'Stays', icon: Icons.hotel_outlined),
    _NavigationItem(label: 'Dining', icon: Icons.restaurant_outlined),
    _NavigationItem(label: 'My Trips', icon: Icons.luggage_outlined),
    _NavigationItem(label: 'Profile', icon: Icons.person_outline_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _loadDestinations();
    _loadAdminRole();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  String get _userEmail {
    final email = _currentUser?.email ?? '';

    if (email.isEmpty) {
      return 'Email not available';
    }

    return email;
  }

  String get _userDisplayName {
    final displayName = _currentUser?.displayName?.trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName;
    }

    final email = _userEmail;

    if (email.contains('@')) {
      return email.split('@').first;
    }

    return 'TripMate traveller';
  }

  // Read the signed-in user's role from Firestore.
  // The admin dashboard is shown only when the role is verified.
  Future<void> _loadAdminRole() async {
    final user = _currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isAdmin = false;
      });

      return;
    }

    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      final data = profile.data();
      final role = data?['role'] as String? ?? 'customer';

      setState(() {
        _isAdmin = profile.exists && role == 'admin';
      });
    } catch (error) {
      debugPrint('Checking admin role failed: $error');

      if (!mounted) return;

      // Fail closed if the user's role cannot be verified.
      setState(() {
        _isAdmin = false;
      });
    }
  }

  Future<void> _openAdminDashboard() async {
    if (!_isAdmin || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const AdminDashboardScreen(),
      ),
    );
  }

  Future<void> _loadDestinations() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final destinations = await _placesService.getDestinations();

      if (!mounted) return;

      setState(() {
        _destinations = destinations;
        _isLoading = false;
        _errorMessage = '';
      });
    } catch (error) {
      debugPrint('Loading destinations failed: $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load destinations. Please try again.';
      });
    }
  }

  Future<void> _searchDestinations(String query) async {
    try {
      final results = await _placesService.searchDestinations(query);

      if (!mounted) return;

      setState(() {
        _destinations = results;
        _errorMessage = '';
      });
    } catch (error) {
      debugPrint('Searching destinations failed: $error');

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to search destinations. Please try again.';
      });
    }
  }

  // Connect each navigation item to its registered route.
  void _selectTab(int index) {
    if (index < 0 || index >= _navigationItems.length) return;
    if (index == 0) {
      Navigator.of(context).pushNamed(RouteNames.destinations);
      return;
    }

    if (index == 1) {
      Navigator.of(context).pushNamed(RouteNames.hotels);
      return;
    }

    if (index == 2) {
      Navigator.of(context).pushNamed(RouteNames.restaurants);
      return;
    }

    if (index == 3) {
      Navigator.of(context).pushNamed(RouteNames.myTrips);
      return;
    }

    if (index == 4) {
      Navigator.of(context).pushNamed(RouteNames.profile);
    }
  }

  Future<void> _confirmLogout() async {
    if (!mounted || _isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to sign out of TripMate?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('Firebase logout failed: ${error.code} - ${error.message}');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to logout. Please try again.')),
      );
    } catch (error) {
      debugPrint('Logout failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong while logging out.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: _openAdminDashboard,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.admin_panel_settings_rounded),
              label: const Text('Admin Dashboard'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isDesktop),
            Expanded(child: _buildBody(isDesktop)),
          ],
        ),
      ),
      bottomNavigationBar: isDesktop ? null : _buildBottomNavigation(),
    );
  }

  Widget _buildHeader(bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 48 : 20,
        vertical: 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.travel_explore_rounded,
            color: AppColors.primary,
            size: 34,
          ),
          const SizedBox(width: 10),
          const Text(
            'TripMate',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(width: 14),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.notifications),
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 32),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: List.generate(_navigationItems.length, (index) {
                  final item = _navigationItems[index];

                  if (index == 4) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: PopupMenuButton<String>(
                        tooltip: 'Account menu',
                        onSelected: (value) {
                          if (value == 'profile') {
                            Navigator.of(context).pushNamed(RouteNames.profile);
                          } else if (value == 'logout') {
                            _confirmLogout();
                          }
                        },
                        itemBuilder: (context) {
                          return [
                            PopupMenuItem<String>(
                              enabled: false,
                              child: SizedBox(
                                width: 230,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _userDisplayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      _userEmail,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem<String>(
                              value: 'profile',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 10),
                                  Text('My Profile'),
                                ],
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'logout',
                              child: Row(
                                children: [
                                  Icon(Icons.logout_rounded, color: Colors.red),
                                  SizedBox(width: 10),
                                  Text(
                                    'Logout',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ];
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextButton.icon(
                      onPressed: () => _selectTab(index),
                      icon: Icon(item.icon, size: 19),
                      label: Text(item.label),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ] else ...[
            const Spacer(),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.notifications),
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.primary,
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'Open Profile',
                onPressed: () {
                  Navigator.of(context).pushNamed(RouteNames.profile);
                },
                icon: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(bool isDesktop) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 40 : 20,
            vertical: 26,
          ),
          children: [
            _buildWelcomeSection(),
            const SizedBox(height: 24),
            _buildSearchField(),
            const SizedBox(height: 30),
            _buildQuickActions(isDesktop),
            const SizedBox(height: 34),
            _buildDestinationHeading(),
            const SizedBox(height: 18),
            _buildDestinations(isDesktop),
            const SizedBox(height: 30),
            _buildTripBanner(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YOUR NEXT ADVENTURE',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.7,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Where will you go next?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Discover places, plan your journey and keep every trip in one place.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Welcome, $_userDisplayName',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: _searchDestinations,
      decoration: InputDecoration(
        hintText: 'Search destinations or states...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
        suffixIcon: IconButton(
          tooltip: 'Clear search',
          onPressed: () {
            _searchController.clear();
            _searchDestinations('');
          },
          icon: const Icon(Icons.close_rounded),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildQuickActions(bool isDesktop) {
    final actions = [
      _QuickAction(
        title: 'Explore',
        subtitle: 'Find new places',
        icon: Icons.explore_rounded,
        color: const Color(0xFFE3F2EC),
        onTap: () => _selectTab(0),
      ),
      _QuickAction(
        title: 'Hotels',
        subtitle: 'Find a stay',
        icon: Icons.hotel_rounded,
        color: const Color(0xFFFFEED9),
        onTap: () => _selectTab(1),
      ),
      _QuickAction(
        title: 'Restaurants',
        subtitle: 'Discover food',
        icon: Icons.restaurant_rounded,
        color: const Color(0xFFFCE6E2),
        onTap: () => _selectTab(2),
      ),
      _QuickAction(
        title: 'My Trips',
        subtitle: 'Plan and track',
        icon: Icons.luggage_rounded,
        color: const Color(0xFFE6EAFE),
        onTap: () => _selectTab(3),
      ),
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: actions.map((action) {
        return SizedBox(
          width: isDesktop ? 250 : 155,
          child: InkWell(
            onTap: action.onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: action.color,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      action.icon,
                      color: AppColors.primary,
                      size: 23,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    action.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    action.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDestinationHeading() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Explore destinations',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Ideas for your next getaway',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pushNamed(RouteNames.destinations);
          },
          child: const Text('View all'),
        ),
      ],
    );
  }

  Widget _buildDestinations(bool isDesktop) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(_errorMessage, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadDestinations,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_destinations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No destinations found. Try another search.',
          textAlign: TextAlign.center,
        ),
      );
    }

    final cardWidth = isDesktop ? 265.0 : 230.0;

    return SizedBox(
      height: 285,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _destinations.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 16);
        },
        itemBuilder: (context, index) {
          final destination = _destinations[index];

          return SizedBox(
            width: cardWidth,
            child: _DestinationCard(
              destination: destination,
              onTap: () {
                Navigator.of(context).pushNamed(
                  RouteNames.destinationDetails,
                  arguments: destination,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildTripBanner() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Every trip, one place.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Create an itinerary and track your travel expenses.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Icon(Icons.map_rounded, color: Colors.white, size: 44),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectTab,
      destinations: _navigationItems.map((item) {
        return NavigationDestination(icon: Icon(item.icon), label: item.label);
      }).toList(),
    );
  }
}

// ================================================================
// DESTINATION CARD
// Supports local asset images and network images.
// ================================================================

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination, required this.onTap});

  final DestinationModel destination;
  final VoidCallback onTap;

  Widget _buildDestinationImage() {
    final imagePath = destination.imageUrl.trim();

    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Destination asset image failed: $imagePath');
          debugPrint('Error: $error');
          return _buildImagePlaceholder();
        },
      );
    }

    if (imagePath.startsWith('https://') || imagePath.startsWith('http://')) {
      return Image.network(
        imagePath,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }

          return Container(
            color: Colors.grey.shade100,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      );
    }

    return _buildImagePlaceholder();
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF176B55), Color(0xFF80B9A0)],
        ),
      ),
      child: const Stack(
        children: [
          Positioned(
            right: 12,
            bottom: 8,
            child: Icon(
              Icons.landscape_rounded,
              size: 92,
              color: Colors.white24,
            ),
          ),
          Center(
            child: Icon(
              Icons.travel_explore_rounded,
              size: 55,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = destination.name.trim().isNotEmpty
        ? destination.name
        : 'Unnamed destination';

    final category = destination.category.trim().isNotEmpty
        ? destination.category
        : 'Destination';

    final locationParts = [
      destination.state.trim(),
      destination.country.trim(),
    ].where((part) => part.isNotEmpty).toList();

    final location = locationParts.isNotEmpty
        ? locationParts.join(', ')
        : 'Location unavailable';

    final hasRating = destination.rating > 0 && destination.rating.isFinite;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildDestinationImage(),
                      Positioned(
                        left: 14,
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            category,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (hasRating) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            destination.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
}

class _QuickAction {
  const _QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _NavigationItem {
  const _NavigationItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
