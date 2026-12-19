
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ScamIncident {
  final String message;
  final int score;
  final String level;
  final String explanation;
  final DateTime createdAt;

  const ScamIncident({
    required this.message,
    required this.score,
    required this.level,
    required this.explanation,
    required this.createdAt,
  });

  factory ScamIncident.fromMap(Map<String, dynamic> data) {
    return ScamIncident(
      message: data['message'] as String? ?? '',
      score: (data['score'] as num?)?.toInt() ?? 0,
      level: data['level'] as String? ?? 'LOW',
      explanation: data['explanation'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'message': message,
      'score': score,
      'level': level,
      'explanation': explanation,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class ScamStore {
  ScamStore._();
  static final ScamStore instance = ScamStore._();

  final List<ScamIncident> _incidents = [];
  final List<void Function()> _listeners = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  List<ScamIncident> get incidents => List.unmodifiable(_incidents);

  CollectionReference<Map<String, dynamic>> get _userIncidents {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Please login to access your incidents.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('incidents');
  }

  void startListening() {
    _subscription?.cancel();
    _incidents.clear();

    _subscription = _userIncidents
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _incidents
        ..clear()
        ..addAll(
          snapshot.docs.map((doc) => ScamIncident.fromMap(doc.data())),
        );

      _notifyListeners();
    });
  }

  Future<void> add(ScamIncident incident) async {
    await _userIncidents.add(incident.toMap());
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _incidents.clear();
    _notifyListeners();
  }

  void _notifyListeners() {
    for (final listener in List<void Function()>.from(_listeners)) {
      listener();
    }
  }

  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }
}
