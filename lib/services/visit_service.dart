import 'package:cloud_firestore/cloud_firestore.dart';

class VisitService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Book a visit
  Future<void> bookVisit({
    required String propertyId,
    required String propertyName,
    required String propertyImage,
    required String location,
    required String price,
    required String brokerId,
    required String brokerName,
    required String brokerImage,
    required String brokerPhone,
    required String brokerEmail,
    required String brokerRating,
    required String visitorName,
    required String visitorId,
    required String visitorPhone,
    required DateTime date,
    required String time,
    required int numberOfVisitors,
    required String purpose,
    required String message,
    required String contactMethod,
  }) async {
    await _firestore.collection('visits').add({
      'propertyId': propertyId,
      'propertyName': propertyName,
      'propertyImage': propertyImage,
      'location': location,
      'price': price,
      'brokerId': brokerId,
      'brokerName': brokerName,
      'brokerImage': brokerImage,
      'brokerPhone': brokerPhone,
      'brokerEmail': brokerEmail,
      'brokerRating': brokerRating,
      'visitorName': visitorName,
      'visitorId': visitorId,
      'visitorPhone': visitorPhone,
      'date': Timestamp.fromDate(date),
      'time': time,
      'numberOfVisitors': numberOfVisitors,
      'purpose': purpose,
      'message': message,
      'contactMethod': contactMethod,
      'status': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get visits for a specific buyer
  Stream<QuerySnapshot> getBuyerVisits(String buyerId) {
    return _firestore
        .collection('visits')
        .where('visitorId', isEqualTo: buyerId)
        .orderBy('date', descending: true)
        .snapshots();
  }

  // Get visits for a specific broker
  Stream<QuerySnapshot> getBrokerVisits(String brokerId) {
    return _firestore
        .collection('visits')
        .where('brokerId', isEqualTo: brokerId)
        .orderBy('date', descending: true)
        .snapshots();
  }

  // Update visit status
  Future<void> updateVisitStatus(String visitId, String status) async {
    await _firestore.collection('visits').doc(visitId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Cancel visit
  Future<void> cancelVisit(String visitId) async {
    await updateVisitStatus(visitId, 'Cancelled');
  }

  // Confirm visit
  Future<void> confirmVisit(String visitId) async {
    await updateVisitStatus(visitId, 'Confirmed');
  }

  // Complete visit
  Future<void> completeVisit(String visitId) async {
    await updateVisitStatus(visitId, 'Completed');
  }

  // Check if slot is booked for broker
  Future<bool> isSlotBooked({
    required String brokerId,
    required DateTime date,
    required String time,
  }) async {
    final snapshot = await _firestore
        .collection('visits')
        .where('brokerId', isEqualTo: brokerId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime(date.year, date.month, date.day)))
        .where('date', isLessThan: Timestamp.fromDate(DateTime(date.year, date.month, date.day + 1)))
        .where('time', isEqualTo: time)
        .where('status', whereIn: ['Pending', 'Confirmed'])
        .get();

    return snapshot.docs.isNotEmpty;
  }
}
