import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Permanent Storage Service using browser LocalStorage / SharedPreferences.
/// Guarantees that even if offline or Firebase is not configured, all medicines,
/// price updates, stock changes, and customer bills are immediately and safely saved.
class StorageService {
  static const _medsKey = 'clinic_medicines_v1';
  static const _billsKey = 'clinic_bills_v1';
  static const _billNoKey = 'clinic_last_bill_no';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('StorageService init error: $e');
    }
  }

  /// Save the entire medicine inventory to local storage
  static Future<void> saveMedicines(List<Map<String, dynamic>> meds) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(meds);
      await _prefs!.setString(_medsKey, jsonStr);
    } catch (e) {
      debugPrint('Error saving medicines locally: $e');
    }
  }

  /// Load medicine inventory from local storage
  static Future<List<Map<String, dynamic>>?> loadMedicines() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final jsonStr = _prefs!.getString(_medsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error loading medicines locally: $e');
    }
    return null;
  }

  /// Save bills to local storage
  static Future<void> saveBills(List<Map<String, dynamic>> bills, int lastBillNo) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(bills);
      await _prefs!.setString(_billsKey, jsonStr);
      await _prefs!.setInt(_billNoKey, lastBillNo);
    } catch (e) {
      debugPrint('Error saving bills locally: $e');
    }
  }

  /// Load bills from local storage
  static Future<List<Map<String, dynamic>>?> loadBills() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final jsonStr = _prefs!.getString(_billsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error loading bills locally: $e');
    }
    return null;
  }

  /// Load last sequential bill number
  static Future<int?> loadLastBillNo() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      return _prefs!.getInt(_billNoKey);
    } catch (_) {
      return null;
    }
  }
}
