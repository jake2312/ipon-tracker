import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreTrackerDataSource {
  FirestoreTrackerDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> userDoc(String uid) => _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> goals(String uid) => userDoc(uid).collection('goals');

  CollectionReference<Map<String, dynamic>> transactions(String uid) => userDoc(uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> dailyAllocations(String uid) =>
      userDoc(uid).collection('daily_allocations');

  CollectionReference<Map<String, dynamic>> dailySummaries(String uid) =>
      userDoc(uid).collection('daily_summaries');

  CollectionReference<Map<String, dynamic>> contributors(String uid) =>
      userDoc(uid).collection('contributors');

  FirebaseFirestore get firestore => _firestore;
}
