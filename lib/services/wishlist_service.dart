import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WishlistService {
  // Path: users/{userId}/wishlist/{propertyId}
  CollectionReference<Map<String, dynamic>>? get _wishlist {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) return null;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('wishlist');
  }

  // Waits for Firebase to restore the login before checking the wishlist
  Stream<bool> isSaved(String propertyId) async* {
    if (propertyId.isEmpty) {
      throw Exception('Property ID is missing.');
    }

    final user = await FirebaseAuth.instance.authStateChanges().first;

    if (user == null) {
      yield false;
      return;
    }

    yield* FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(propertyId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getWishlist() {
    final wishlist = _wishlist;

    if (wishlist == null) return const Stream.empty();

    return wishlist.orderBy('savedAt', descending: true).snapshots();
  }

  /// Returns true if the property was added, false if it was removed.
  Future<bool> toggle(Map<String, dynamic> property) async {
    final wishlist = _wishlist;

    if (wishlist == null) {
      throw Exception('Please log in to use the wishlist.');
    }

    final propertyId = (property['id'] ?? property['propertyId'] ?? '')
        .toString()
        .trim();

    if (propertyId.isEmpty) {
      throw Exception('Property ID is missing.');
    }

    final docRef = wishlist.doc(propertyId);

    if ((await docRef.get()).exists) {
      await docRef.delete();
      return false;
    }

    await docRef.set({
      'image': (property['image'] ?? '').toString(),
      'name': (property['title'] ?? property['name'] ?? 'Property').toString(),
      'location': (property['location'] ?? '').toString(),
      'price': (property['price'] ?? '').toString(),
      'type': (property['propertyType'] ?? property['type'] ?? '').toString(),
      'brokerId': (property['brokerId'] ?? '').toString(),
      'savedAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  Future<void> remove(String propertyId) async {
    await _wishlist?.doc(propertyId).delete();
  }
}
