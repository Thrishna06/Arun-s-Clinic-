import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';

/// Firebase Service for Dr. Arun's Clinic.
/// Handles Firestore database operations, real-time inventory synchronization,
/// bill persistence, and graceful offline fallback.
class FirebaseService {
  static final FirebaseService instance = FirebaseService._internal();
  FirebaseService._internal();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  final ValueNotifier<bool> isConnected = ValueNotifier<bool>(false);
  final ValueNotifier<String> statusMessage =
      ValueNotifier<String>('Initializing Firebase...');

  FirebaseFirestore? _firestore;
  FirebaseFirestore? get firestore => _firestore;

  /// Initialize Firebase using DefaultFirebaseOptions.
  Future<bool> initialize() async {
    try {
      if (kIsWeb) {
        // If web API key is placeholder/demo, gracefully run in local mode
        // to avoid unhandled browser JS promise rejections
        if (DefaultFirebaseOptions.web.apiKey.contains('Demo') ||
            DefaultFirebaseOptions.web.projectId.contains('demo')) {
          _initialized = false;
          isConnected.value = false;
          statusMessage.value = 'Local Mode (Web)';
          debugPrint('FirebaseService: Running in Web Local Mode (Configure firebase_options.dart for cloud sync)');
          return false;
        }
      }
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _firestore = FirebaseFirestore.instance;
      _initialized = true;
      isConnected.value = true;
      statusMessage.value = 'Connected to Firebase Firestore';
      debugPrint('FirebaseService: Firebase initialized successfully');
      return true;
    } catch (e) {
      _initialized = false;
      isConnected.value = false;
      statusMessage.value = 'Offline / Local Mode (${e.toString()})';
      debugPrint('FirebaseService init error: $e');
      return false;
    }
  }

  /// Reference to the 'medicines' collection.
  CollectionReference<Map<String, dynamic>>? get _medicinesCol =>
      _firestore?.collection('medicines');

  /// Reference to the 'bills' collection.
  CollectionReference<Map<String, dynamic>>? get _billsCol =>
      _firestore?.collection('bills');

  /// Stream of all medicines from Firestore.
  Stream<List<Map<String, dynamic>>> getMedicinesStream() {
    if (_medicinesCol == null) {
      return const Stream.empty();
    }
    return _medicinesCol!.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Stream of all bills from Firestore.
  Stream<List<Map<String, dynamic>>> getBillsStream() {
    if (_billsCol == null) {
      return const Stream.empty();
    }
    return _billsCol!
        .orderBy('time', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Add a new medicine document to Firestore.
  Future<void> addMedicine({
    required String name,
    required double price,
    required int stock,
  }) async {
    if (_medicinesCol == null) return;
    try {
      await _medicinesCol!.add({
        'name': name,
        'price': price,
        'stock': stock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error adding medicine to Firestore: $e');
    }
  }

  /// Update stock for a medicine by name.
  Future<void> updateMedicineStock(String name, int newStock) async {
    if (_medicinesCol == null) return;
    try {
      final query = await _medicinesCol!.where('name', isEqualTo: name).limit(1).get();
      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.update({
          'stock': newStock,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // If not found in Firestore yet, create it
        await _medicinesCol!.add({
          'name': name,
          'price': 0.0,
          'stock': newStock,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error updating stock in Firestore: $e');
    }
  }

  /// Update full medicine details (name, price, stock) in Firestore.
  Future<void> updateMedicineDetails({
    String? id,
    required String oldName,
    required String name,
    required double price,
    required int stock,
  }) async {
    if (_medicinesCol == null) return;
    try {
      if (id != null && id.isNotEmpty) {
        await _medicinesCol!.doc(id).update({
          'name': name,
          'price': price,
          'stock': stock,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final query = await _medicinesCol!.where('name', isEqualTo: oldName).limit(1).get();
        if (query.docs.isNotEmpty) {
          await query.docs.first.reference.update({
            'name': name,
            'price': price,
            'stock': stock,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      debugPrint('Error updating medicine details in Firestore: $e');
    }
  }

  /// Delete medicine from Firestore.
  Future<void> deleteMedicine({String? id, required String name}) async {
    if (_medicinesCol == null) return;
    try {
      if (id != null && id.isNotEmpty) {
        await _medicinesCol!.doc(id).delete();
      } else {
        final query = await _medicinesCol!.where('name', isEqualTo: name).limit(1).get();
        if (query.docs.isNotEmpty) {
          await query.docs.first.reference.delete();
        }
      }
    } catch (e) {
      debugPrint('Error deleting medicine from Firestore: $e');
    }
  }

  /// Save a completed bill to Firestore.
  Future<void> saveBill({
    required int billNo,
    required String customer,
    required double total,
    required DateTime time,
    required List<Map<String, dynamic>> lines,
  }) async {
    if (_billsCol == null) return;
    try {
      await _billsCol!.add({
        'no': billNo,
        'customer': customer,
        'total': total,
        'time': Timestamp.fromDate(time),
        'lines': lines,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving bill to Firestore: $e');
    }
  }

  /// Seed initial sample medicines to Firestore if empty.
  Future<void> seedInitialDataIfEmpty(List<Map<String, dynamic>> initialMeds) async {
    if (_medicinesCol == null) return;
    try {
      final snapshot = await _medicinesCol!.limit(1).get();
      if (snapshot.docs.isEmpty) {
        debugPrint('FirebaseService: Seeding initial medicines to Firestore...');
        final batch = _firestore!.batch();
        for (final m in initialMeds) {
          final docRef = _medicinesCol!.doc();
          batch.set(docRef, {
            'name': m['name'],
            'price': m['price'],
            'stock': m['stock'],
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
        debugPrint('FirebaseService: Initial medicines seeded successfully.');
      }
    } catch (e) {
      debugPrint('FirebaseService seed check error: $e');
    }
  }
}
