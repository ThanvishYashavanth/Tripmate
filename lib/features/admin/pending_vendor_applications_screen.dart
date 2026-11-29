import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PendingVendorApplicationsScreen extends StatefulWidget {
  const PendingVendorApplicationsScreen({super.key});

  @override
  State<PendingVendorApplicationsScreen> createState() =>
      _PendingVendorApplicationsScreenState();
}

class _PendingVendorApplicationsScreenState
    extends State<PendingVendorApplicationsScreen> {
  final Set<String> _processingIds = <String>{};

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _reviewApplication({
    required String applicationId,
    required String businessName,
    required bool approve,
  }) async {
    if (_processingIds.contains(applicationId)) {
      return;
    }

    String action = 'reject';
    if (approve) {
      action = 'approve';
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        String message = 'Are you sure you want to reject "$businessName"?';

        if (approve) {
          message =
              'Are you sure you want to approve "$businessName"? '
              'The applicant will receive the vendor role.';
        }

        return AlertDialog(
          title: Text(
            'Confirm ${action[0].toUpperCase()}${action.substring(1)}',
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: approve ? Colors.green : Colors.red,
              ),
              child: Text(action.toUpperCase()),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _processingIds.add(applicationId);
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw StateError('Please sign in before reviewing applications.');
      }

      final applicationRef = _firestore
          .collection('vendorApplications')
          .doc(applicationId);
      final userRef = _firestore.collection('users').doc(applicationId);

      await _firestore.runTransaction<void>((transaction) async {
        // Read every required document before writing.
        final applicationSnapshot = await transaction.get(applicationRef);

        if (!applicationSnapshot.exists) {
          throw StateError('The vendor application was not found.');
        }

        final application = applicationSnapshot.data()!;

        if (application['status'] != 'pending') {
          throw StateError('This application has already been reviewed.');
        }

        if (application['ownerUid'] != applicationId) {
          throw StateError('The application owner information is invalid.');
        }

        if (approve) {
          final userSnapshot = await transaction.get(userRef);

          if (!userSnapshot.exists) {
            throw StateError('The applicant user profile was not found.');
          }

          final userData = userSnapshot.data()!;

          if (userData['role'] != 'customer') {
            throw StateError(
              'The applicant must have the customer role before approval.',
            );
          }

          // Both changes commit together or neither change is applied.
          transaction.update(userRef, {'role': 'vendor'});
        }

        String newStatus = 'rejected';
        if (approve) {
          newStatus = 'approved';
        }

        transaction.update(applicationRef, {
          'status': newStatus,
          'reviewedBy': user.uid,
          'reviewedAt': Timestamp.now(),
        });
      });

      if (!mounted) {
        return;
      }

      String successMessage = '$businessName has been rejected.';
      if (approve) {
        successMessage = '$businessName has been approved successfully.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage), backgroundColor: Colors.green),
      );
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }

      String message = 'Unable to review the application. Please try again.';

      if (error.code == 'permission-denied') {
        message =
            'Permission denied. Check that your admin profile and '
            'published Firestore rules are correct.';
      } else if (error.code == 'unavailable') {
        message = 'Firestore is unavailable. Check your internet connection.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingIds.remove(applicationId);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final applicationsQuery = _firestore
        .collection('vendorApplications')
        .where('status', isEqualTo: 'pending');

    return Scaffold(
      appBar: AppBar(title: const Text('Pending Applications')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: applicationsQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load applications. Check your '
                  'Firestore permissions and internet connection.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final applications = snapshot.data?.docs ?? [];

          if (applications.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined, size: 60, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No pending applications',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'New shop applications will appear here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: applications.length,
            itemBuilder: (context, index) {
              final document = applications[index];
              final data = document.data();

              final businessName =
                  data['businessName'] as String? ?? 'Unnamed business';
              final category = data['category'] as String? ?? 'Other';
              final phone = data['phoneNumber'] as String? ?? '';
              final address = data['address'] as String? ?? '';
              final description = data['description'] as String? ?? '';
              final latitude = data['latitude'];
              final longitude = data['longitude'];

              final isProcessing = _processingIds.contains(document.id);

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        businessName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Chip(label: Text(category)),
                      const SizedBox(height: 8),
                      _detailRow(
                        Icons.phone_outlined,
                        phone.isEmpty ? 'No phone number provided' : phone,
                      ),
                      _detailRow(
                        Icons.location_on_outlined,
                        address.isEmpty ? 'No address provided' : address,
                      ),
                      if (description.isNotEmpty)
                        _detailRow(Icons.info_outline, description),
                      const Divider(height: 28),
                      const Text(
                        'Submitted shop location',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      if (latitude is num && longitude is num)
                        SelectableText(
                          'Latitude: $latitude\nLongitude: $longitude',
                        )
                      else
                        const Text('Location coordinates unavailable.'),
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          Icon(Icons.hourglass_top, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Awaiting review'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (isProcessing)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _reviewApplication(
                                    applicationId: document.id,
                                    businessName: businessName,
                                    approve: false,
                                  );
                                },
                                icon: const Icon(Icons.close),
                                label: const Text('Reject'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () {
                                  _reviewApplication(
                                    applicationId: document.id,
                                    businessName: businessName,
                                    approve: true,
                                  );
                                },
                                icon: const Icon(Icons.check),
                                label: const Text('Approve'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.green,
                                ),
                              ),
                            ),
                          ],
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

  Widget _detailRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
