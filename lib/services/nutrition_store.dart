import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/food_entry.dart';

class NutritionStore extends ChangeNotifier {
  static const String _profileKey = 'nutrilens_profile';
  static const String _entriesKey = 'nutrilens_entries';

  UserProfile _userProfile = UserProfile(
    userId: '',
    height: 170.0,
    weight: 65.0,
    targetBmi: 22.0,
    geminiApiKey: '',
    gender: 'General',
    age: 25,
  );

  List<FoodEntry> _foodEntries = [];
  bool _initialized = false;

  UserProfile get userProfile => _userProfile;
  List<FoodEntry> get foodEntries => _foodEntries;
  bool get initialized => _initialized;

  // Constructor triggers loading data
  NutritionStore() {
    init();
  }

  bool get isLoggedIn => Supabase.instance.client.auth.currentUser != null;

  // Load data from SharedPreferences and sync with Supabase
  Future<void> init() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      // Load profile locally
      final profileStr = prefs.getString(_profileKey);
      if (profileStr != null) {
        try {
          _userProfile = UserProfile.fromJson(jsonDecode(profileStr));
        } catch (e) {
          debugPrint('Error parsing user profile: $e');
        }
      }

      // Check current session from Supabase
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        _userProfile = _userProfile.copyWith(userId: currentUser.id);
      } else {
        _userProfile = _userProfile.copyWith(userId: '');
      }

      // Load entries locally
      final entriesStr = prefs.getString(_entriesKey);
      if (entriesStr != null) {
        try {
          final List<dynamic> decoded = jsonDecode(entriesStr);
          _foodEntries = decoded
              .map((item) => FoodEntry.fromJson(item))
              .toList();
        } catch (e) {
          debugPrint('Error parsing food entries: $e');
        }
      }

      // Sync from Supabase if we have a user ID
      if (_userProfile.userId.isNotEmpty) {
        await syncData();
      }
    } catch (e) {
      debugPrint('Error initializing SharedPreferences: $e');
    }

    _initialized = true;
    notifyListeners();
  }

  // Sync profile and food entries from Supabase
  Future<void> syncData() async {
    if (_userProfile.userId.isEmpty) return;

    try {
      final supabase = Supabase.instance.client;
      final prefs = await SharedPreferences.getInstance();

      // Fetch profile
      final profileData = await supabase
          .from('user_profiles')
          .select()
          .eq('user_id', _userProfile.userId)
          .maybeSingle();

      if (profileData != null) {
        _userProfile = _userProfile.copyWith(
          height: (profileData['height'] as num).toDouble(),
          weight: (profileData['weight'] as num).toDouble(),
          targetBmi: (profileData['target_bmi'] as num).toDouble(),
          gender: profileData['gender'] as String,
          age: profileData['age'] as int,
          backendUrl: profileData['backend_url'] as String?,
          internalSecret: profileData['internal_secret'] as String?,
          geminiApiKey: profileData['gemini_api_key'] as String?,
        );
        // Save updated profile locally
        await prefs.setString(_profileKey, jsonEncode(_userProfile.toJson()));
      }

      // Fetch food entries
      final List<dynamic> entriesData = await supabase
          .from('food_entries')
          .select()
          .eq('user_id', _userProfile.userId)
          .order('logged_at', ascending: false);

      if (entriesData.isNotEmpty) {
        _foodEntries = entriesData.map((item) {
          return FoodEntry(
            id: item['id'] as String,
            name: item['name'] as String,
            protein: (item['protein'] as num).toDouble(),
            fat: (item['fat'] as num).toDouble(),
            carbs: (item['carbs'] as num).toDouble(),
            fiber: (item['fiber'] as num?)?.toDouble() ?? 0.0,
            iron: (item['iron'] as num?)?.toDouble() ?? 0.0,
            sodium: (item['sodium'] as num?)?.toDouble() ?? 0.0,
            calcium: (item['calcium'] as num?)?.toDouble() ?? 0.0,
            potassium: (item['potassium'] as num?)?.toDouble() ?? 0.0,
            timestamp: DateTime.parse(item['logged_at'] as String).toLocal(),
          );
        }).toList();
        // Save updated entries locally
        final list = _foodEntries.map((e) => e.toJson()).toList();
        await prefs.setString(_entriesKey, jsonEncode(list));
      }
    } catch (e) {
      debugPrint('Error syncing from Supabase: $e');
    }
  }

  // Register a new user and insert their profile
  Future<void> signUp(
    String email,
    String password, {
    required double height,
    required double weight,
    required double targetBmi,
    required int age,
    required String gender,
  }) async {
    final response = await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user != null) {
      // Create user profile in user_profiles
      await Supabase.instance.client.from('user_profiles').insert({
        'user_id': user.id,
        'height': height,
        'weight': weight,
        'target_bmi': targetBmi,
        'gender': gender,
        'age': age,
      });

      // Insert record to user_logins
      await Supabase.instance.client.from('user_logins').insert({
        'user_id': user.id,
      });

      // Update local state
      _userProfile = UserProfile(
        userId: user.id,
        height: height,
        weight: weight,
        targetBmi: targetBmi,
        gender: gender,
        age: age,
      );

      // Save profile locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(_userProfile.toJson()));

      notifyListeners();
    }
  }

  // Sign in an existing user
  Future<void> signIn(String email, String password) async {
    final response = await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user != null) {
      // Insert record to user_logins
      await Supabase.instance.client.from('user_logins').insert({
        'user_id': user.id,
      });

      // Fetch profile and food entries
      _userProfile = _userProfile.copyWith(userId: user.id);
      await syncData();
      notifyListeners();
    }
  }

  // Sign out the current user
  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();

    // Clear local cache
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
    await prefs.remove(_entriesKey);

    // Reset local profile
    _userProfile = UserProfile(
      userId: '',
      height: 170.0,
      weight: 65.0,
      targetBmi: 22.0,
      gender: 'General',
      age: 25,
    );
    _foodEntries = [];
    notifyListeners();
  }

  // Save profile and notify UI
  Future<void> saveProfile(UserProfile profile) async {
    UserProfile finalProfile = profile;
    try {
      final supabase = Supabase.instance.client;
      if (profile.userId.isEmpty) {
        // First time saving, or no ID: insert to get generated uuid
        final response = await supabase.from('user_profiles').insert({
          'height': profile.height,
          'weight': profile.weight,
          'target_bmi': profile.targetBmi,
          'gender': profile.gender,
          'age': profile.age,
          'backend_url': profile.backendUrl,
          'internal_secret': profile.internalSecret,
          'gemini_api_key': profile.geminiApiKey,
        }).select('user_id').single();
        
        final generatedId = response['user_id'] as String;
        finalProfile = profile.copyWith(userId: generatedId);
      } else {
        // Update
        await supabase.from('user_profiles').upsert({
          'user_id': profile.userId,
          'height': profile.height,
          'weight': profile.weight,
          'target_bmi': profile.targetBmi,
          'gender': profile.gender,
          'age': profile.age,
          'backend_url': profile.backendUrl,
          'internal_secret': profile.internalSecret,
          'gemini_api_key': profile.geminiApiKey,
        });
      }
    } catch (e) {
      debugPrint('Error syncing profile to Supabase: $e');
    }

    _userProfile = finalProfile;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(_userProfile.toJson()));
    } catch (e) {
      debugPrint('Error saving user profile: $e');
    }
  }

  // Add a food entry
  Future<void> addFoodEntry(FoodEntry entry) async {
    _foodEntries.add(entry);
    // Sort entries by date/time (latest first)
    _foodEntries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
    await _saveEntries();

    // Sync to Supabase
    try {
      if (_userProfile.userId.isNotEmpty) {
        final supabase = Supabase.instance.client;
        try {
          // Attempt upserting with new columns
          await supabase.from('food_entries').upsert({
            'id': entry.id,
            'user_id': _userProfile.userId,
            'name': entry.name,
            'protein': entry.protein,
            'fat': entry.fat,
            'carbs': entry.carbs,
            'fiber': entry.fiber,
            'iron': entry.iron,
            'sodium': entry.sodium,
            'calcium': entry.calcium,
            'potassium': entry.potassium,
            'logged_at': entry.timestamp.toUtc().toIso8601String(),
          });
        } catch (dbError) {
          debugPrint('Error syncing food entry with new columns: $dbError. Falling back to macros only.');
          // Fallback to basic macros if the remote db columns are missing
          await supabase.from('food_entries').upsert({
            'id': entry.id,
            'user_id': _userProfile.userId,
            'name': entry.name,
            'protein': entry.protein,
            'fat': entry.fat,
            'carbs': entry.carbs,
            'logged_at': entry.timestamp.toUtc().toIso8601String(),
          });
        }
      }
    } catch (e) {
      debugPrint('Error syncing food entry to Supabase: $e');
    }
  }

  // Delete a food entry
  Future<void> deleteFoodEntry(String id) async {
    _foodEntries.removeWhere((entry) => entry.id == id);
    notifyListeners();
    await _saveEntries();

    // Sync to Supabase
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('food_entries').delete().eq('id', id);
    } catch (e) {
      debugPrint('Error deleting food entry from Supabase: $e');
    }
  }

  // Helper to persist food entries
  Future<void> _saveEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _foodEntries.map((e) => e.toJson()).toList();
      await prefs.setString(_entriesKey, jsonEncode(list));
    } catch (e) {
      debugPrint('Error saving food entries: $e');
    }
  }

  // Clear all entries
  Future<void> clearEntries() async {
    _foodEntries.clear();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_entriesKey);
    } catch (e) {
      debugPrint('Error clearing food entries: $e');
    }

    // Sync to Supabase
    try {
      if (_userProfile.userId.isNotEmpty) {
        final supabase = Supabase.instance.client;
        await supabase.from('food_entries').delete().eq('user_id', _userProfile.userId);
      }
    } catch (e) {
      debugPrint('Error clearing food entries from Supabase: $e');
    }
  }


  // Get food entries for a specific day
  List<FoodEntry> getEntriesForDay(DateTime date) {
    return _foodEntries.where((entry) {
      return entry.timestamp.year == date.year &&
          entry.timestamp.month == date.month &&
          entry.timestamp.day == date.day;
    }).toList();
  }

  // Helper calculation metrics for a list of entries
  double totalProteinForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.protein);
  }

  double totalFatForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.fat);
  }

  double totalCarbsForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.carbs);
  }

  double totalFiberForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.fiber);
  }

  double totalIronForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.iron);
  }

  double totalSodiumForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.sodium);
  }

  double totalCalciumForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.calcium);
  }

  double totalPotassiumForEntries(List<FoodEntry> entries) {
    return entries.fold(0.0, (sum, entry) => sum + entry.potassium);
  }
}
