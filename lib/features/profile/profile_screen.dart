import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/auth/login_screen.dart';
import 'package:tripmate/models/user_model.dart';
import 'package:tripmate/services/auth_service.dart';
import 'package:tripmate/services/firestore_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  UserModel? _profile;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isLoggingOut = false;

  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final User? firebaseUser = _authService.currentUser;

      if (firebaseUser == null) {
        if (!mounted) {
          return;
        }

        setState(() {
          _profile = null;
          _isLoading = false;
          _errorMessage = 'Please sign in to view your profile.';
        });

        return;
      }

      // Use Firebase Authentication details if a Firestore
      UserModel? profile = await _authService.getCurrentUserProfile();

      // Use Firebase Authentication details if a Firestore
      // profile has not been created yet.
      profile ??= UserModel(
        uid: firebaseUser.uid,
        fullName: firebaseUser.displayName ?? '',
        email: firebaseUser.email ?? '',
        createdAt: firebaseUser.metadata.creationTime ?? DateTime.now(),
        photoUrl: firebaseUser.photoURL ?? '',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _profile = profile;
        _isLoading = false;
        _errorMessage = '';
      });
    } catch (error) {
      debugPrint('Loading profile failed: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load your profile. Please try again.';
      });
    }
  }

  Future<void> _editProfile() async {
    final UserModel? profile = _profile;

    if (profile == null || _isSaving) return;

    final nameController = TextEditingController(text: profile.fullName);
    final phoneController = TextEditingController(text: profile.phoneNumber);
    final countryController = TextEditingController(text: profile.country);

    final formKey = GlobalKey<FormState>();

    try {
      final bool saved =
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Edit Profile'),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your name.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: countryController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Country',
                            prefixIcon: Icon(Icons.public_rounded),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your country.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        Navigator.pop(dialogContext, true);
                      }
                    },
                    child: const Text('Save Changes'),
                  ),
                ],
              );
            },
          ) ??
          false;

      if (!saved || !mounted) return;

      setState(() {
        _isSaving = true;
      });

      final updatedProfile = profile.copyWith(
        fullName: nameController.text.trim(),
        phoneNumber: phoneController.text.trim(),
        country: countryController.text.trim(),
      );

      // Save the updated profile in Cloud Firestore.
      await _firestoreService.saveUserProfile(updatedProfile);

      // Synchronize the display name in Firebase Authentication.
      try {
        await _authService.currentUser?.updateDisplayName(
          updatedProfile.fullName,
        );
      } catch (error) {
        debugPrint('Updating Firebase display name failed: $error');
      }

      if (!mounted) return;

      // Update the screen immediately with the saved details.
      setState(() {
        _profile = updatedProfile;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (error) {
      debugPrint('Updating profile failed: $error');

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update your profile. Please try again.'),
        ),
      );
    } finally {
      nameController.dispose();
      phoneController.dispose();
      countryController.dispose();
    }
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut || !mounted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text(
            'Are you sure you want to sign out of your TripMate account?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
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

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.signOut();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (error) {
      debugPrint('Logout failed: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to logout. Please try again.')),
      );
    }
  }

  void _openMyTrips() {
    Navigator.of(context).pushNamed('/my-trips');
  }

  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) {
      return 'Not available';
    }

    const List<String> months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _displayName(UserModel profile) {
    if (profile.fullName.trim().isNotEmpty) {
      return profile.fullName.trim();
    }

    if (profile.email.contains('@')) {
      return profile.email.split('@').first;
    }

    return 'TripMate Traveller';
  }

  Widget _buildAvatar(UserModel profile) {
    final String photoUrl = profile.photoUrl.trim();

    return Container(
      width: 94,
      height: 94,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: photoUrl.isNotEmpty
          ? Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildFallbackAvatar(profile);
              },
            )
          : _buildFallbackAvatar(profile),
    );
  }

  Widget _buildFallbackAvatar(UserModel profile) {
    final String name = _displayName(profile);

    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'T',
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 38,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildProfileHeader(UserModel profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          _buildAvatar(profile),
          const SizedBox(height: 16),
          Text(
            _displayName(profile),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            profile.email.isNotEmpty ? profile.email : 'Email not available',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              profile.role.name.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInformationCard(UserModel profile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          _buildInformationRow(
            icon: Icons.person_outline_rounded,
            title: 'Full name',
            value: profile.fullName.isNotEmpty
                ? profile.fullName
                : 'Not provided',
          ),
          const Divider(height: 1, color: AppColors.divider),
          _buildInformationRow(
            icon: Icons.email_outlined,
            title: 'Email address',
            value: profile.email.isNotEmpty ? profile.email : 'Not available',
          ),
          const Divider(height: 1, color: AppColors.divider),
          _buildInformationRow(
            icon: Icons.phone_outlined,
            title: 'Phone number',
            value: profile.phoneNumber.isNotEmpty
                ? profile.phoneNumber
                : 'Not provided',
          ),
          const Divider(height: 1, color: AppColors.divider),
          _buildInformationRow(
            icon: Icons.public_rounded,
            title: 'Country',
            value: profile.country.isNotEmpty
                ? profile.country
                : 'Not provided',
          ),
          const Divider(height: 1, color: AppColors.divider),
          _buildInformationRow(
            icon: Icons.calendar_month_outlined,
            title: 'Member since',
            value: _formatDate(profile.createdAt),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color iconColor = AppColors.primary,
    bool showArrow = true,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (showArrow)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_circle_outlined,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _loadProfile,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isLoading ? null : _loadProfile,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profile == null
          ? _buildErrorState()
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 48 : 20,
                  vertical: 24,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildProfileHeader(_profile!),
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              Expanded(
                                child: _buildSectionTitle(
                                  'Personal Information',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _isSaving ? null : _editProfile,
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: Text(_isSaving ? 'Saving...' : 'Edit'),
                              ),
                            ],
                          ),
                          _buildInformationCard(_profile!),
                          const SizedBox(height: 28),
                          _buildSectionTitle('Your TripMate Account'),
                          _buildActionCard(
                            icon: Icons.luggage_outlined,
                            title: 'My Trips',
                            subtitle: 'View and manage your planned trips',
                            onTap: _openMyTrips,
                          ),
                          const SizedBox(height: 12),
                          _buildActionCard(
                            icon: Icons.logout_rounded,
                            title: _isLoggingOut ? 'Logging out...' : 'Logout',
                            subtitle: 'Sign out of your account',
                            iconColor: Colors.red,
                            showArrow: false,
                            onTap: _isLoggingOut ? () {} : _confirmLogout,
                          ),
                          const SizedBox(height: 24),
                          const Center(
                            child: Text(
                              'Your journeys, all in one place.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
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
