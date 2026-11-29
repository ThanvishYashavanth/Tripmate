import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/features/vendor/vendor_listing_form_screen.dart';
import 'package:tripmate/services/vendor_listing_service.dart';

class VendorListingsScreen extends StatelessWidget {
  const VendorListingsScreen({super.key});

  // Keep the main listing first.
  // If no listing is marked as the main listing, use the oldest listing.
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sortListings(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final sortedDocuments =
        List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(documents);

    sortedDocuments.sort((first, second) {
      final firstData = first.data();
      final secondData = second.data();

      final firstIsMain = firstData['isMainListing'] == true;
      final secondIsMain = secondData['isMainListing'] == true;

      if (firstIsMain && !secondIsMain) {
        return -1;
      }

      if (!firstIsMain && secondIsMain) {
        return 1;
      }

      final firstCreatedAt = firstData['createdAt'];
      final secondCreatedAt = secondData['createdAt'];

      if (firstCreatedAt is Timestamp && secondCreatedAt is Timestamp) {
        final dateComparison = firstCreatedAt.compareTo(secondCreatedAt);

        if (dateComparison != 0) {
          return dateComparison;
        }
      }

      if (firstCreatedAt is Timestamp && secondCreatedAt is! Timestamp) {
        return -1;
      }

      if (firstCreatedAt is! Timestamp && secondCreatedAt is Timestamp) {
        return 1;
      }

      return first.id.compareTo(second.id);
    });

    return sortedDocuments;
  }

  Future<void> _addListing(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const VendorListingFormScreen(),
      ),
    );
  }

  Future<void> _editListing(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => VendorListingFormScreen(
          listingId: document.id,
          initialData: document.data(),
        ),
      ),
    );
  }

  Future<void> _deleteListing(
    BuildContext context,
    VendorListingService service,
    String listingId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete listing?'),
          content: const Text(
            'This listing will be permanently removed. '
            'Customer reviews and related information may also '
            'be affected by deleting a listing.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await service.deleteListing(listingId);

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing deleted successfully.')),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete listing: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = VendorListingService();

    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addListing(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Listing'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.watchMyListings(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load your listings. '
                  'Please check your connection and access permissions.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.store_outlined, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      'No listings yet',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your registered business should be your main '
                      'listing. You can add more hotels, restaurants, '
                      'or travel services later.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _addListing(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add First Listing'),
                    ),
                  ],
                ),
              ),
            );
          }

          final sortedDocuments = _sortListings(documents);

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: sortedDocuments.length,
            itemBuilder: (context, index) {
              final document = sortedDocuments[index];
              final data = document.data();

              // The first listing is the fallback main listing.
              // An explicit isMainListing flag takes priority in sorting.
              final isMainListing = index == 0;

              final name = data['businessName'] as String? ?? 'Unnamed listing';
              final category = data['category'] as String? ?? 'Other';
              final address = data['address'] as String? ?? '';
              final price = data['price'] ?? 0;
              final views = data['viewsCount'] ?? 0;

              IconData categoryIcon = Icons.business_outlined;

              if (category.toLowerCase() == 'restaurant') {
                categoryIcon = Icons.restaurant;
              } else if (category.toLowerCase() == 'hotel' ||
                  category.toLowerCase() == 'accommodation') {
                categoryIcon = Icons.hotel_outlined;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(radius: 24, child: Icon(categoryIcon)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                if (isMainListing)
                                  const Chip(
                                    label: Text('Main Listing'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(category),
                            if (address.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                address,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              '₹$price  •  $views views',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                  color: Colors.green,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Published',
                                  style: TextStyle(color: Colors.green),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Listing options',
                        onSelected: (value) async {
                          if (value == 'edit') {
                            await _editListing(context, document);
                            return;
                          }

                          if (value == 'delete' && !isMainListing) {
                            await _deleteListing(context, service, document.id);
                          }
                        },
                        itemBuilder: (context) {
                          final options = <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                          ];

                          if (!isMainListing) {
                            options.add(
                              const PopupMenuItem<String>(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            );
                          }

                          return options;
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
