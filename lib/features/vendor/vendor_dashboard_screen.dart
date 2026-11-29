import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/features/vendor/vendor_listings_screen.dart';
import 'package:tripmate/features/vendor/vendor_reviews_screen.dart';

class VendorDashboardScreen extends StatelessWidget {
  const VendorDashboardScreen({this.isPendingReview = false, super.key});

  final bool isPendingReview;

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Please try again.')),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) {
      return;
    }

    await _logout(context);
  }

  void _openScreen(BuildContext context, Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.explore_rounded),
            SizedBox(width: 10),
            Text(
              'Vendor Dashboard',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Account options',
            onSelected: (value) {
              if (value == 'logout') {
                _confirmLogout(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 10),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final pagePadding = isWide ? 28.0 : 16.0;

            return SingleChildScrollView(
              padding: EdgeInsets.all(pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1150),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section 1: Business created during registration.
                      _SectionHeading(
                        number: '01',
                        title: 'Registered Business',
                        subtitle: 'Your main business listing and registration details.',
                      ),
                      const SizedBox(height: 14),

                      if (user == null)
                        const _MessageCard(
                          icon: Icons.account_circle_outlined,
                          message: 'Please sign in to view your business.',
                        )
                      else
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('vendorApplications')
                              .doc(user.uid)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const _MessageCard(
                                icon: Icons.error_outline,
                                message:
                                    'Unable to load your registration details. '
                                    'Please check your connection and access permissions.',
                              );
                            }

                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const SizedBox(
                                height: 150,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            if (!snapshot.hasData || !snapshot.data!.exists) {
                              return const _MessageCard(
                                icon: Icons.store_outlined,
                                message:
                                    'No vendor registration details were found. '
                                    'Your registration record must be available '
                                    'to display your main business here.',
                              );
                            }

                            final data = snapshot.data!.data()!;
                            final businessName =
                                data['businessName'] as String? ??
                                'Registered Business';
                            final category =
                                data['category'] as String? ?? 'Other';
                            final description =
                                data['description'] as String? ?? '';
                            final phoneNumber =
                                data['phoneNumber'] as String? ?? '';
                            final address = data['address'] as String? ?? '';
                            final status =
                                data['status'] as String? ?? 'pending';

                            final isApproved = status == 'approved';
                            final statusColor = isApproved
                                ? Colors.green
                                : status == 'rejected'
                                ? Colors.red
                                : Colors.orange;

                            return Card(
                              elevation: 0,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(color: colors.outlineVariant),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isWide ? 24 : 18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(15),
                                          decoration: BoxDecoration(
                                            color: colors.primaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.storefront_rounded,
                                            size: 32,
                                            color: colors.onPrimaryContainer,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                businessName,
                                                style: theme
                                                    .textTheme
                                                    .titleLarge
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                category,
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: colors
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                              const SizedBox(height: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: statusColor.withValues(
                                                    alpha: 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  status.toUpperCase(),
                                                  style: TextStyle(
                                                    color: statusColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    const Divider(),
                                    if (description.isNotEmpty)
                                      _BusinessDetail(
                                        icon: Icons.description_outlined,
                                        label: 'Description',
                                        value: description,
                                      ),
                                    if (phoneNumber.isNotEmpty)
                                      _BusinessDetail(
                                        icon: Icons.phone_outlined,
                                        label: 'Contact number',
                                        value: phoneNumber,
                                      ),
                                    if (address.isNotEmpty)
                                      _BusinessDetail(
                                        icon: Icons.location_on_outlined,
                                        label: 'Business address',
                                        value: address,
                                      ),
                                    if (description.isEmpty &&
                                        phoneNumber.isEmpty &&
                                        address.isEmpty)
                                      Text(
                                        'Additional business details have '
                                        'not been provided.',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    if (isApproved) ...[
                                      const SizedBox(height: 12),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Business editing will be available once the registration '
                                                      'edit form is connected.',
                                                    ),
                                                  ),
                                                );
                                          },
                                          icon: const Icon(Icons.edit_outlined),
                                          label: const Text(
                                            'Edit business details',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                      const SizedBox(height: 30),

                      // Section 2: Reviews and feedback.
                      _SectionHeading(
                        number: '02',
                        title: 'Reviews & Feedback',
                        subtitle: 'Check the feedback area for your business.',
                      ),
                      const SizedBox(height: 14),
                      _DashboardActionCard(
                        icon: Icons.star_outline_rounded,
                        title: 'Customer Reviews',
                        description:
                            'Open your insights page to see the review '
                            'information currently available.',
                        accentColor: const Color(0xFFB7791F),
                        enabled: !isPendingReview,
                        onTap: () {
                          _openScreen(context, const VendorInsightsScreen());
                        },
                      ),

                      const SizedBox(height: 30),

                      // Section 3: Additional listings.
                      _SectionHeading(
                        number: '03',
                        title: 'Additional Listings',
                        subtitle:
                            'Add and manage other hotels, restaurants, '
                            'or travel services.',
                      ),
                      const SizedBox(height: 14),
                      _DashboardActionCard(
                        icon: Icons.add_business_rounded,
                        title: 'Manage Additional Listings',
                        description:
                            'View your existing listings, add new ones, '
                            'or edit their details.',
                        accentColor: const Color(0xFF237A68),
                        enabled: !isPendingReview,
                        onTap: () {
                          _openScreen(context, const VendorListingsScreen());
                        },
                      ),

                      if (isPendingReview) ...[
                        const SizedBox(height: 22),
                        const _MessageCard(
                          icon: Icons.hourglass_top_rounded,
                          message:
                              'Your application is awaiting approval. '
                              'Listing management is unavailable until '
                              'your account is approved.',
                        ),
                      ],

                      const SizedBox(height: 28),
                      Center(
                        child: Text(
                          'TripMate • Vendor Workspace',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BusinessDetail extends StatelessWidget {
  const _BusinessDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary, size: 25),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(height: 1.5))),
          ],
        ),
      ),
    );
  }
}

class _DashboardActionCard extends StatelessWidget {
  const _DashboardActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accentColor;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: accentColor, size: 29),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: enabled ? colors.onSurfaceVariant : colors.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
