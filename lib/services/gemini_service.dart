import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class GeminiService {
  // Local caching variables for the lease token
  static String? _cachedLeaseToken;
  static int? _leaseTokenExpiry;

  // Sanitize backend URL helper
  static String _sanitizeUrl(String url) {
    String sanitized = url.trim();
    if (sanitized.endsWith('/')) {
      sanitized = sanitized.substring(0, sanitized.length - 1);
    }
    return sanitized;
  }

  // Robust number parsing helper to handle string values returned from LLM
  static double _parseNumber(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      // Strip any units like "g", "mg", "kcal", spaces, etc.
      final clean = value.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(clean) ?? 0.0;
    }
    return 0.0;
  }

  // Get or lease token from Vercel Backend
  static Future<String> _getLeaseToken(
    String backendUrl,
    String internalSecret,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // Use cached token if valid (with 1 minute buffer)
    if (_cachedLeaseToken != null &&
        _leaseTokenExpiry != null &&
        _leaseTokenExpiry! > nowMs + 60000) {
      return _cachedLeaseToken!;
    }

    final sanitizedUrl = _sanitizeUrl(backendUrl);
    final response = await http.post(
      Uri.parse('$sanitizedUrl/api/lease'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'secret': internalSecret}),
    );

    if (response.statusCode != 200) {
      final Map<String, dynamic> errorData = jsonDecode(response.body);
      throw Exception(
        errorData['error'] ?? 'Failed to lease token from backend.',
      );
    }

    final data = jsonDecode(response.body);
    _cachedLeaseToken = data['token'] as String;
    _leaseTokenExpiry = data['expiresAt'] as int;

    return _cachedLeaseToken!;
  }

  // Fetch location via GPS snapshot first, fallback to Vercel Backend or client-side IP API
  static Future<String> getInferredLocation(UserProfile profile) async {
    // 1. Try GPS snapshot (crude and fast)
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          // Attempt last known position first (instant / crude)
          Position? position = await Geolocator.getLastKnownPosition();

          // If no last known position, request low accuracy current position with tight timeout
          position ??= await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 3),
            ),
          );

          // Use geocoding to resolve coordinates
          final placemarks = await placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          ).timeout(const Duration(seconds: 3));

          if (placemarks.isNotEmpty) {
            final placemark = placemarks.first;
            final city = placemark.locality ?? '';
            final region = placemark.administrativeArea ?? '';
            final country = placemark.country ?? '';

            final gpsResult = '$city, $region, $country'
                .replaceAll(RegExp(r',\s*,'), ',')
                .trim();

            // Clean leading/trailing commas
            String cleanedGpsResult = gpsResult;
            if (cleanedGpsResult.startsWith(',')) {
              cleanedGpsResult = cleanedGpsResult.substring(1).trim();
            }
            if (cleanedGpsResult.endsWith(',')) {
              cleanedGpsResult = cleanedGpsResult.substring(0, cleanedGpsResult.length - 1).trim();
            }

            if (cleanedGpsResult.isNotEmpty) {
              debugPrint('Location inferred via GPS: $cleanedGpsResult');
              return cleanedGpsResult;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting GPS location, falling back to APIs: $e');
    }

    // 2. Fallback: Check if Vercel Backend settings are configured (Recommended Mode)
    if (profile.backendUrl.trim().isNotEmpty &&
        profile.internalSecret.trim().isNotEmpty) {
      try {
        final token = await _getLeaseToken(profile.backendUrl, profile.internalSecret);
        final sanitizedUrl = _sanitizeUrl(profile.backendUrl);

        final response = await http.get(
          Uri.parse('$sanitizedUrl/api/location'),
          headers: {
            'Authorization': 'Bearer $token',
          },
        ).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          final backendLocation = data['location'] as String? ?? 'Unknown Location';
          if (backendLocation != 'Unknown Location' && backendLocation.isNotEmpty) {
            debugPrint('Location inferred via backend API: $backendLocation');
            return backendLocation;
          }
        }
      } catch (e) {
        debugPrint('Error getting location via backend: $e');
      }
    }

    // 3. Fallback: Direct client-side lookup
    String locationResult = 'Unknown Location';
    try {
      final response = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final city = data['city'] ?? '';
        final region = data['region'] ?? '';
        final country = data['country_name'] ?? '';
        if (city.isNotEmpty || region.isNotEmpty || country.isNotEmpty) {
          locationResult = '$city, $region, $country'.trim();
        }
      }
    } catch (e) {
      debugPrint('Error inferring location via ipapi: $e');
    }

    if (locationResult == 'Unknown Location' || locationResult.isEmpty) {
      try {
        final response = await http
            .get(Uri.parse('http://ip-api.com/json/'))
            .timeout(const Duration(seconds: 4));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final city = data['city'] ?? '';
          final region = data['regionName'] ?? '';
          final country = data['country'] ?? '';
          if (city.isNotEmpty || region.isNotEmpty || country.isNotEmpty) {
            locationResult = '$city, $region, $country'.trim();
          }
        }
      } catch (e) {
        debugPrint('Error inferring location via ip-api: $e');
      }
    }

    debugPrint('Location inferred via IP/API fallback: $locationResult');
    return locationResult;
  }

  // General analyze text handler (selects mode based on profile config)
  static Future<FoodEntry> analyzeFoodText({
    required String text,
    required UserProfile profile,
  }) async {
    FoodEntry entry;

    // 1. Check if Vercel Backend settings are configured (Recommended Mode)
    if (profile.backendUrl.trim().isNotEmpty &&
        profile.internalSecret.trim().isNotEmpty) {
      entry = await _analyzeTextViaBackend(
        text,
        profile.backendUrl,
        profile.internalSecret,
      );
    }
    // 2. Check if Direct Gemini API Key is configured
    else if (profile.geminiApiKey.trim().isNotEmpty) {
      entry = await _analyzeTextDirect(text, profile.geminiApiKey);
    }
    // 3. Fallback to Sandbox Mode
    else {
      entry = _mockTextAnalysis(text);
    }

    return entry.copyWith(description: text);
  }

  // General analyze image handler (selects mode based on profile config)
  static Future<FoodEntry> analyzeFoodImage({
    required Uint8List imageBytes,
    required String mimeType,
    required UserProfile profile,
    String? text, // Added optional text description
  }) async {
    FoodEntry entry;

    // 1. Check if Vercel Backend settings are configured (Recommended Mode)
    if (profile.backendUrl.trim().isNotEmpty &&
        profile.internalSecret.trim().isNotEmpty) {
      entry = await _analyzeImageViaBackend(
        imageBytes,
        mimeType,
        profile.backendUrl,
        profile.internalSecret,
        text: text,
      );
    }
    // 2. Check if Direct Gemini API Key is configured
    else if (profile.geminiApiKey.trim().isNotEmpty) {
      entry = await _analyzeImageDirect(
        imageBytes,
        mimeType,
        profile.geminiApiKey,
        text: text,
      );
    }
    // 3. Fallback to Sandbox Mode
    else {
      entry = _mockImageAnalysis(text: text);
    }

    return entry.copyWith(description: text);
  }

  // --- MODE 1: SECURE VERCEL BACKEND LEASE PROXY ---

  static Future<FoodEntry> _analyzeTextViaBackend(
    String text,
    String backendUrl,
    String internalSecret,
  ) async {
    try {
      final token = await _getLeaseToken(backendUrl, internalSecret);
      final sanitizedUrl = _sanitizeUrl(backendUrl);

      final response = await http.post(
        Uri.parse('$sanitizedUrl/api/analyze'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'type': 'text', 'text': text}),
      );

      if (response.statusCode != 200) {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        throw Exception(errorData['error'] ?? 'Backend analysis failed.');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      return FoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: data['name']?.toString() ?? text,
        protein: _parseNumber(data['protein']),
        fat: _parseNumber(data['fat']),
        carbs: _parseNumber(data['carbs']),
        fiber: _parseNumber(data['fiber']),
        iron: _parseNumber(data['iron']),
        sodium: _parseNumber(data['sodium']),
        calcium: _parseNumber(data['calcium']),
        potassium: _parseNumber(data['potassium']),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Backend Proxy Text Scan Error: $e');
      throw Exception('Backend Analysis failed: $e');
    }
  }

  static Future<FoodEntry> _analyzeImageViaBackend(
    Uint8List imageBytes,
    String mimeType,
    String backendUrl,
    String internalSecret, {
    String? text,
  }) async {
    try {
      final token = await _getLeaseToken(backendUrl, internalSecret);
      final sanitizedUrl = _sanitizeUrl(backendUrl);
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse('$sanitizedUrl/api/analyze'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'type': 'image',
          'image': base64Image,
          'mimeType': mimeType,
          'text': text, // Pass optional text context
        }),
      );

      if (response.statusCode != 200) {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        throw Exception(errorData['error'] ?? 'Backend image analysis failed.');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      return FoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: data['name']?.toString() ?? 'Scanned Food',
        protein: _parseNumber(data['protein']),
        fat: _parseNumber(data['fat']),
        carbs: _parseNumber(data['carbs']),
        fiber: _parseNumber(data['fiber']),
        iron: _parseNumber(data['iron']),
        sodium: _parseNumber(data['sodium']),
        calcium: _parseNumber(data['calcium']),
        potassium: _parseNumber(data['potassium']),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Backend Proxy Image Scan Error: $e');
      throw Exception('Backend Image Analysis failed: $e');
    }
  }

  // --- MODE 2: DIRECT GEMINI API CLIENT ---

  static Future<FoodEntry> _analyzeTextDirect(
    String text,
    String apiKey,
  ) async {
    try {
      final model = GenerativeModel(
        model: 'gemini-3.1-flash-lite',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

      final prompt =
          '''
Analyze this food description: "$text".
Estimate the macronutrient contents in grams (protein, fat, carbs) and micronutrient contents (fiber in grams, iron in milligrams, sodium in milligrams, calcium in milligrams, potassium in milligrams) for a reasonable standard serving size or the size specified in the text.
Return a JSON object containing the food name, protein, fat, carbs, fiber, iron, sodium, calcium, and potassium.
The JSON must follow this exact format:
{
  "name": "Short Name of the Food (e.g. Oatmeal with Bananas)",
  "protein": 12.5,
  "fat": 4.5,
  "carbs": 45.0,
  "fiber": 4.0,
  "iron": 1.8,
  "sodium": 5.0,
  "calcium": 25.0,
  "potassium": 150.0
}
Use double numbers for all nutrients. Be realistic. If the description is not food, estimate 0.0 for all nutrient values.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        throw Exception('Received empty response from Gemini API');
      }

      final Map<String, dynamic> data = jsonDecode(responseText);
      return FoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: data['name']?.toString() ?? text,
        protein: _parseNumber(data['protein']),
        fat: _parseNumber(data['fat']),
        carbs: _parseNumber(data['carbs']),
        fiber: _parseNumber(data['fiber']),
        iron: _parseNumber(data['iron']),
        sodium: _parseNumber(data['sodium']),
        calcium: _parseNumber(data['calcium']),
        potassium: _parseNumber(data['potassium']),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Direct Gemini Text Scan Error: $e');
      throw Exception('Direct Gemini analysis failed: $e');
    }
  }

  static Future<FoodEntry> _analyzeImageDirect(
    Uint8List imageBytes,
    String mimeType,
    String apiKey, {
    String? text,
  }) async {
    try {
      final model = GenerativeModel(
        model: 'gemini-3.1-flash-lite',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

      String prompt = '''
Analyze this food image. Estimate the macronutrient contents in grams (protein, fat, carbs) and micronutrient contents (fiber in grams, iron in milligrams, sodium in milligrams, calcium in milligrams, potassium in milligrams) for the entire portion shown in the image.
Return a JSON object containing the food name, protein, fat, carbs, fiber, iron, sodium, calcium, and potassium.
The JSON must follow this exact format:
{
  "name": "Short Name of the Food (e.g. Avocado Toast with Egg)",
  "protein": 15.0,
  "fat": 12.0,
  "carbs": 28.0,
  "fiber": 5.5,
  "iron": 2.1,
  "sodium": 340.0,
  "calcium": 45.0,
  "potassium": 280.0
}
Use double numbers for all nutrients. Be realistic. If there is no food in the image, estimate 0.0 for all nutrient values.
''';
      if (text != null && text.trim().isNotEmpty) {
        prompt += '\nAdditional user description/context for accuracy: "$text"';
      }

      final parts = [DataPart(mimeType, imageBytes), TextPart(prompt)];

      final response = await model.generateContent([Content.multi(parts)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        throw Exception('Received empty response from Gemini API');
      }

      final Map<String, dynamic> data = jsonDecode(responseText);
      return FoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: data['name']?.toString() ?? 'Scanned Food',
        protein: _parseNumber(data['protein']),
        fat: _parseNumber(data['fat']),
        carbs: _parseNumber(data['carbs']),
        fiber: _parseNumber(data['fiber']),
        iron: _parseNumber(data['iron']),
        sodium: _parseNumber(data['sodium']),
        calcium: _parseNumber(data['calcium']),
        potassium: _parseNumber(data['potassium']),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Direct Gemini Image Scan Error: $e');
      throw Exception('Direct Gemini image analysis failed: $e');
    }
  }

  // --- MODE 3: LOCAL MOCK SANDBOX ---

  static FoodEntry _mockTextAnalysis(String text) {
    final cleanText = text.toLowerCase();
    String name = text;
    double protein = 0.0;
    double fat = 0.0;
    double carbs = 0.0;
    double fiber = 0.0;
    double iron = 0.0;
    double sodium = 0.0;
    double calcium = 0.0;
    double potassium = 0.0;

    if (cleanText.contains('chicken') || cleanText.contains('breast')) {
      name = 'Chicken Breast (Mock)';
      protein = 31.0;
      fat = 3.6;
      carbs = 0.0;
      iron = 1.0;
      sodium = 74.0;
      calcium = 15.0;
      potassium = 256.0;
    } else if (cleanText.contains('rice')) {
      name = 'White Rice (Mock)';
      protein = 2.7;
      fat = 0.3;
      carbs = 28.0;
      fiber = 0.4;
      iron = 0.2;
      sodium = 1.0;
      calcium = 10.0;
      potassium = 35.0;
    } else if (cleanText.contains('egg')) {
      name = 'Boiled Eggs x2 (Mock)';
      protein = 12.0;
      fat = 10.0;
      carbs = 1.0;
      iron = 1.2;
      sodium = 124.0;
      calcium = 50.0;
      potassium = 126.0;
    } else if (cleanText.contains('banana')) {
      name = 'Banana (Mock)';
      protein = 1.3;
      fat = 0.3;
      carbs = 27.0;
      fiber = 3.1;
      iron = 0.3;
      sodium = 1.0;
      calcium = 6.0;
      potassium = 358.0;
    } else if (cleanText.contains('apple')) {
      name = 'Apple (Mock)';
      protein = 0.5;
      fat = 0.3;
      carbs = 25.0;
      fiber = 4.4;
      iron = 0.1;
      sodium = 2.0;
      calcium = 8.0;
      potassium = 195.0;
    } else if (cleanText.contains('oatmeal') || cleanText.contains('oats')) {
      name = 'Oatmeal (Mock)';
      protein = 6.0;
      fat = 3.0;
      carbs = 32.0;
      fiber = 4.0;
      iron = 1.7;
      sodium = 2.0;
      calcium = 20.0;
      potassium = 115.0;
    } else if (cleanText.contains('salad')) {
      name = 'Garden Salad (Mock)';
      protein = 2.0;
      fat = 5.0;
      carbs = 8.0;
      fiber = 2.5;
      iron = 0.8;
      sodium = 150.0;
      calcium = 30.0;
      potassium = 220.0;
    } else if (cleanText.contains('milk')) {
      name = 'Glass of Milk (Mock)';
      protein = 8.0;
      fat = 8.0;
      carbs = 12.0;
      iron = 0.1;
      sodium = 105.0;
      calcium = 300.0;
      potassium = 366.0;
    } else if (cleanText.contains('protein shake') ||
        cleanText.contains('whey')) {
      name = 'Protein Shake (Mock)';
      protein = 25.0;
      fat = 2.0;
      carbs = 3.0;
      iron = 0.5;
      sodium = 160.0;
      calcium = 150.0;
      potassium = 220.0;
    } else if (cleanText.contains('salmon') || cleanText.contains('fish')) {
      name = 'Grilled Salmon (Mock)';
      protein = 22.0;
      fat = 13.0;
      carbs = 0.0;
      iron = 0.9;
      sodium = 60.0;
      calcium = 12.0;
      potassium = 363.0;
    } else if (cleanText.contains('avocado')) {
      name = 'Avocado (Mock)';
      protein = 2.0;
      fat = 15.0;
      carbs = 9.0;
      fiber = 7.0;
      iron = 0.6;
      sodium = 7.0;
      calcium = 12.0;
      potassium = 485.0;
    } else {
      name = '$text (Mock)';
      protein = 10.0;
      fat = 8.0;
      carbs = 20.0;
      fiber = 2.0;
      iron = 1.0;
      sodium = 100.0;
      calcium = 40.0;
      potassium = 150.0;
    }

    return FoodEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      protein: protein,
      fat: fat,
      carbs: carbs,
      fiber: fiber,
      iron: iron,
      sodium: sodium,
      calcium: calcium,
      potassium: potassium,
      timestamp: DateTime.now(),
    );
  }

  static FoodEntry _mockImageAnalysis({String? text}) {
    final mocks = [
      {
        'name': 'Avocado Toast with Egg (Mock)',
        'protein': 14.0,
        'fat': 12.5,
        'carbs': 24.0,
        'fiber': 6.0,
        'iron': 2.0,
        'sodium': 320.0,
        'calcium': 60.0,
        'potassium': 350.0,
      },
      {
        'name': 'Grilled Chicken Rice Bowl (Mock)',
        'protein': 35.0,
        'fat': 8.0,
        'carbs': 40.0,
        'fiber': 3.5,
        'iron': 2.2,
        'sodium': 480.0,
        'calcium': 45.0,
        'potassium': 520.0,
      },
      {
        'name': 'Greek Yogurt with Berries (Mock)',
        'protein': 18.0,
        'fat': 4.0,
        'carbs': 15.0,
        'fiber': 2.0,
        'iron': 0.2,
        'sodium': 70.0,
        'calcium': 200.0,
        'potassium': 280.0,
      },
      {
        'name': 'Protein Beef Burger (Mock)',
        'protein': 28.0,
        'fat': 18.0,
        'carbs': 32.0,
        'fiber': 2.5,
        'iron': 3.5,
        'sodium': 650.0,
        'calcium': 120.0,
        'potassium': 420.0,
      },
      {
        'name': 'Mixed Nut Salad (Mock)',
        'protein': 8.0,
        'fat': 16.0,
        'carbs': 12.0,
        'fiber': 4.5,
        'iron': 1.5,
        'sodium': 180.0,
        'calcium': 80.0,
        'potassium': 310.0,
      },
    ];

    final index = DateTime.now().millisecond % mocks.length;
    final selection = mocks[index];

    String finalName = selection['name'] as String;
    if (text != null && text.trim().isNotEmpty) {
      finalName = '${text.trim()} (Mock)';
    }

    return FoodEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: finalName,
      protein: selection['protein'] as double,
      fat: selection['fat'] as double,
      carbs: selection['carbs'] as double,
      fiber: selection['fiber'] as double,
      iron: selection['iron'] as double,
      sodium: selection['sodium'] as double,
      calcium: selection['calcium'] as double,
      potassium: selection['potassium'] as double,
      timestamp: DateTime.now(),
    );
  }

  // --- NUTRITIONAL ADVISOR CHAT ---

  static Future<String> chatWithAdvisor({
    required String message,
    required List<Map<String, String>> history,
    required UserProfile profile,
    required String contextPrompt,
  }) async {
    // 1. Check if Vercel Backend settings are configured (Recommended Mode)
    if (profile.backendUrl.trim().isNotEmpty &&
        profile.internalSecret.trim().isNotEmpty) {
      return await _chatViaBackend(
        message,
        history,
        profile.backendUrl,
        profile.internalSecret,
        contextPrompt,
      );
    }
    // 2. Check if Direct Gemini API Key is configured
    else if (profile.geminiApiKey.trim().isNotEmpty) {
      return await _chatDirect(
        message,
        history,
        profile.geminiApiKey,
        contextPrompt,
      );
    }
    // 3. Fallback to Sandbox Mode
    else {
      return await _mockChat(message);
    }
  }

  static Future<String> _chatViaBackend(
    String message,
    List<Map<String, String>> history,
    String backendUrl,
    String internalSecret,
    String contextPrompt,
  ) async {
    try {
      final token = await _getLeaseToken(backendUrl, internalSecret);
      final sanitizedUrl = _sanitizeUrl(backendUrl);

      final response = await http.post(
        Uri.parse('$sanitizedUrl/api/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': message,
          'history': history,
          'context': contextPrompt,
        }),
      );

      if (response.statusCode != 200) {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        throw Exception(errorData['error'] ?? 'Backend chat failed.');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      return data['reply']?.toString() ?? 'No reply received.';
    } catch (e) {
      debugPrint('Backend Proxy Chat Error: $e');
      throw Exception('Backend Chat failed: $e');
    }
  }

  static Future<String> _chatDirect(
    String message,
    List<Map<String, String>> history,
    String apiKey,
    String contextPrompt,
  ) async {
    try {
      final systemInstruction =
          '''
You are NutriLens AI Advisor, a professional nutritionist and health coach.
Context about the user:
$contextPrompt

Provide helpful, friendly, and actionable dietary advice, suggestions, and answers based on the user's profile, location, and weekly logs. Keep your answers relatively concise, encouraging, and focused on healthy habits.
''';

      final model = GenerativeModel(
        model: 'gemini-3.1-flash-lite',
        apiKey: apiKey,
        systemInstruction: Content.system(systemInstruction),
      );

      final List<Content> chatHistory = [];
      bool foundFirstUser = false;
      for (final msg in history) {
        final role = msg['role'] == 'user' ? 'user' : 'model';
        if (role == 'user') {
          foundFirstUser = true;
        }
        if (foundFirstUser) {
          final text = msg['message'] ?? msg['text'] ?? '';
          chatHistory.add(Content(role, [TextPart(text)]));
        }
      }

      final chat = model.startChat(history: chatHistory);
      final response = await chat.sendMessage(Content.text(message));
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        throw Exception('Received empty response from Gemini API');
      }

      return responseText;
    } catch (e) {
      debugPrint('Direct Gemini Chat Error: $e');
      throw Exception('Direct Gemini chat failed: $e');
    }
  }

  static Future<String> _mockChat(String message) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    final msg = message.toLowerCase();
    if (msg.contains('hello') || msg.contains('hi')) {
      return "Hello! I am your NutriLens AI Advisor. How can I help you with your nutrition or meal plans today?";
    }
    if (msg.contains('calorie') || msg.contains('kcal')) {
      return "Based on your targets, keeping an eye on calorie intake is a great starting point. Try focusing on nutrient-dense whole foods like lean proteins, vegetables, and complex carbohydrates to stay full and energized!";
    }
    if (msg.contains('diet') ||
        msg.contains('vegetarian') ||
        msg.contains('carnivore') ||
        msg.contains('peat')) {
      return "Adjusting your diet to fit your dietary choice is very important! Focus on sourcing high-quality foods within your chosen style. Let me know if you need specific meal suggestions!";
    }
    return "That's an interesting question! To give you the best advice, I'm considering your profile, dietary choices, and location. Let me know if you want recipes or a specific plan!";
  }
}
