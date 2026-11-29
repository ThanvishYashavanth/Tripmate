import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/services/vendor_listing_service.dart';

class VendorInsightsScreen extends StatelessWidget {
  const VendorInsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = VendorListingService();

    return Scaffold(
      appBar: AppBar(title: const Text('Insights & Reviews')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.watchMyListings(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load business insights.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final listings = snapshot.data?.docs ?? [];
          var totalViews = 0;

          for (final listing in listings) {
            final value = listing.data()['viewsCount'];

            if (value is num) {
              totalViews += value.toInt();
            }
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Business Performance',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'A summary of the activity currently recorded for your listings.',
              ),
              const SizedBox(height: 24),
              _InsightCard(
                icon: Icons.store_outlined,
                title: 'Total Listings',
                value: '${listings.length}',
                subtitle: 'Listings owned by your account',
              ),
              const SizedBox(height: 12),
              _InsightCard(
                icon: Icons.visibility_outlined,
                title: 'Recorded Views',
                value: '$totalViews',
                subtitle: 'Views recorded in listing documents',
              ),
              const SizedBox(height: 12),
              const _InsightCard(
                icon: Icons.mark_email_unread_outlined,
                title: 'Customer Enquiries',
                value: 'Not connected',
                subtitle: 'Enquiry tracking has not been implemented yet.',
              ),
              const SizedBox(height: 12),
              const _InsightCard(
                icon: Icons.star_outline_rounded,
                title: 'Customer Reviews',
                value: 'Not connected',
                subtitle: 'Ratings and reviews need a review data source.',
              ),
              const SizedBox(height: 24),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Note: listing views will remain at zero until view '
                    'tracking is connected to the traveller-facing screens. '
                    'No estimated ratings or enquiries are shown as real data.',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}
