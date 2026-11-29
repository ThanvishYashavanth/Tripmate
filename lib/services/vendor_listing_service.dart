import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VendorListingService {
  VendorListingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _listings =>
      _firestore.collection('vendorListings');

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in to manage your listings.');
    }

    return user.uid;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyListings() {
    return _listings
        .where('ownerUid', isEqualTo: _uid)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMyProfile() {
    return _firestore.collection('users').doc(_uid).snapshots();
  }

  Future<void> saveListing({
    String? listingId,
    required Map<String, dynamic> details,
  }) async {
    final uid = _uid;

    final profile = await _firestore.collection('users').doc(uid).get();

    if (profile.data()?['role'] != 'vendor') {
      throw StateError(
        'Your vendor account must be approved before managing listings.',
      );
    }

    final now = Timestamp.now();

    if (listingId == null) {
      await _listings.add({
        ...details,
        'ownerUid': uid,
        'status': 'published',
        'viewsCount': 0,
        'createdAt': now,
        'updatedAt': now,
      });
    } else {
      final listingRef = _listings.doc(listingId);
      final existing = await listingRef.get();

      if (!existing.exists || existing.data()?['ownerUid'] != uid) {
        throw StateError('You cannot edit this listing.');
      }

      await listingRef.update({...details, 'updatedAt': now});
    }
  }

  Future<void> deleteListing(String listingId) async {
    final listingRef = _listings.doc(listingId);
    final existing = await listingRef.get();

    if (!existing.exists || existing.data()?['ownerUid'] != _uid) {
      throw StateError('You cannot delete this listing.');
    }

    await listingRef.delete();
  }
}
