import 'package:cloud_firestore/cloud_firestore.dart';

class DealService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create deal request
  Future<String> createDealRequest({
    required String propertyId,
    required String propertyName,
    required String propertyImage,
    required String location,
    required String price,
    required String brokerId,
    required String brokerName,
    required String buyerId,
    required String buyerName,
    required String buyerPhone,
    required String buyerEmail,
    required String message,
  }) async {
    final doc = await _firestore.collection('deals').add({
      'propertyId': propertyId,
      'propertyName': propertyName,
      'propertyImage': propertyImage,
      'location': location,
      'price': price,
      'brokerId': brokerId,
      'brokerName': brokerName,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'buyerPhone': buyerPhone,
      'buyerEmail': buyerEmail,
      'message': message,
      'status': 'Pending',
      'dealStatus': 'Pending',
      'paymentStatus': 'Pending',
      'documentsStatus': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  // Get buyer's deals
  Stream<QuerySnapshot> getBuyerDeals(String buyerId) {
    return _firestore
        .collection('deals')
        .where('buyerId', isEqualTo: buyerId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get broker's deals
  Stream<QuerySnapshot> getBrokerDeals(String brokerId) {
    return _firestore
        .collection('deals')
        .where('brokerId', isEqualTo: brokerId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Update deal status
  Future<void> updateDealStatus(String dealId, String status) async {
    await _firestore.collection('deals').doc(dealId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update deal payment status
  Future<void> updatePaymentStatus(String dealId, String status) async {
    await _firestore.collection('deals').doc(dealId).update({
      'paymentStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update deal documents status
  Future<void> updateDocumentsStatus(String dealId, String status) async {
    await _firestore.collection('deals').doc(dealId).update({
      'documentsStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update deal details
  Future<void> updateDealDetails(String dealId, Map<String, dynamic> data) async {
    await _firestore.collection('deals').doc(dealId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
