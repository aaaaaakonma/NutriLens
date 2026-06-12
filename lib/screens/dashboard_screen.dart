import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/food_entry.dart';
import '../services/gemini_service.dart';
import '../services/nutrition_store.dart';

const Color emerald = Color(0xFF10B981);
const Color emeraldDark = Color(0xFF047857);
const Color slateGrey = Color(0xFF64748B);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _selectedDate = DateTime.now();
  final ImagePicker _picker = ImagePicker();
  bool _isAnalyzing = false;
  String _analysisMessage = '';

  // Format date helper
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final checkDate = DateTime(date.year, date.month, date.day);

    if (checkDate == today) return 'Today';
    if (checkDate == yesterday) return 'Yesterday';
    return DateFormat('EEE, MMM d, y').format(date);
  }

  // Change date
  void _changeDate(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
  }

  // Select date from picker
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: emerald,
              onPrimary: Theme.of(context).textTheme.bodyMedium!.color!,
              surface: Theme.of(context).cardColor,
              onSurface: Theme.of(context).textTheme.bodyMedium!.color!,
            ),
            dialogTheme: DialogThemeData(backgroundColor: Theme.of(context).scaffoldBackgroundColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // Handle text food analysis
  Future<void> _analyzeTextFood(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _isAnalyzing = true;
      _analysisMessage = 'Gemini is estimating macros...';
    });

    try {
      final store = Provider.of<NutritionStore>(context, listen: false);
      final FoodEntry entry = await GeminiService.analyzeFoodText(
        text: text,
        profile: store.userProfile,
      );

      // Save to store, adjusted to selected date
      final adjustedEntry = entry.copyWith(timestamp: _selectedDate);
      await store.addFoodEntry(adjustedEntry);

      _showSuccessSnackBar(adjustedEntry);
    } catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  // Pick image and show preview dialog
  Future<void> _pickAndPreviewImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image == null) return;

      final bytes = await image.readAsBytes();
      final extension = image.path.split('.').last.toLowerCase();

      // Determine mime type
      String mimeType = 'image/jpeg';
      if (extension == 'png') {
        mimeType = 'image/png';
      } else if (extension == 'webp') {
        mimeType = 'image/webp';
      }

      _showImagePreviewDialog(bytes, mimeType);
    } catch (e) {
      _showErrorDialog('Failed to load image: $e');
    }
  }

  // Show Image Preview Dialog
  void _showImagePreviewDialog(Uint8List bytes, String mimeType) {
    final descriptionController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text('Food Image Preview', style: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium!.color!,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Universal image preview from bytes memory
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(bytes, height: 180, fit: BoxFit.cover),
                ),
                SizedBox(height: 16),
                Text('Add details/serving size (optional):', style: TextStyle(
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.color!.withOpacity(0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                TextField(
                  controller: descriptionController,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 250,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium!.color!,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'e.g. "Portion is 1.5 cups", "Dressing is light olive oil", or details Gemini might miss...',
                    hintStyle: TextStyle(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.24),
                      fontSize: 12,
                    ),
                    counterStyle: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.3),
                      fontSize: 10,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: emerald, width: 1.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: slateGrey)),
            ),
            ElevatedButton(
              onPressed: () {
                final description = descriptionController.text.trim();
                Navigator.pop(context);
                _uploadImageForAnalysis(bytes, mimeType, description);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: emerald,
                foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text('Analyze & Log', style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // Upload image to backend/Gemini
  Future<void> _uploadImageForAnalysis(
    Uint8List bytes,
    String mimeType,
    String description,
  ) async {
    setState(() {
      _isAnalyzing = true;
      _analysisMessage = 'Scanning image with Gemini...';
    });

    try {
      final store = Provider.of<NutritionStore>(context, listen: false);
      final FoodEntry entry = await GeminiService.analyzeFoodImage(
        imageBytes: bytes,
        mimeType: mimeType,
        profile: store.userProfile,
        text: description.isNotEmpty ? description : null,
      );

      // Save to store, adjusted to selected date
      final adjustedEntry = entry.copyWith(timestamp: _selectedDate);
      await store.addFoodEntry(adjustedEntry);

      _showSuccessSnackBar(adjustedEntry);
    } catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  void _showSuccessSnackBar(FoodEntry entry) {
    ScaffoldMessenger.of(context).clearSnackBars();
    final controller = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Logged: ${entry.name} (${entry.calories.toStringAsFixed(0)} kcal)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        duration: const Duration(seconds: 3),
        backgroundColor: emeraldDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Theme.of(context).textTheme.bodyMedium!.color!,
          onPressed: () {
            Provider.of<NutritionStore>(
              context,
              listen: false,
            ).deleteFoodEntry(entry.id);
          },
        ),
      ),
    );

    // Force close after 3 seconds to ensure dismissal even if accessibility service overrides it
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        try {
          controller.close();
        } catch (_) {}
      }
    });
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.redAccent),
            SizedBox(width: 8),
            Text(
              'Scan Error',
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium!.color!,
              ),
            ),
          ],
        ),
        content: Text(
          error,
          style: TextStyle(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.7),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: emerald)),
          ),
        ],
      ),
    );
  }

  // Open Log Modal Bottom Sheet
  void _openAddFoodSheet(BuildContext context) {
    final textController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bottom sheet handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.color!.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Text('Scan or Describe Food', style: TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium!.color!,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text('Gemini will analyze your meal to estimate protein, fat, and carbs.', style: TextStyle(color: slateGrey, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24),

              // Image Scanning Buttons
              Row(
                children: [
                  Expanded(
                    child: _buildScanOptionButton(
                      icon: Icons.camera_alt_outlined,
                      label: 'Take Photo',
                      onPressed: () {
                        Navigator.pop(context);
                        _pickAndPreviewImage(ImageSource.camera);
                      },
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: _buildScanOptionButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onPressed: () {
                        Navigator.pop(context);
                        _pickAndPreviewImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Divider
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.10),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'OR',
                      style: TextStyle(color: slateGrey, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.10),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Text Field Input
              TextField(
                controller: textController,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium!.color!,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Describe your meal (e.g. "Lunch: 200g chicken breast with a cup of brown rice and a small avocado")',
                  hintStyle: TextStyle(
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.color!.withOpacity(0.30),
                    fontSize: 13,
                  ),
                  counterStyle: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.3),
                    fontSize: 10,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: emerald, width: 1.5),
                  ),
                ),
              ),
              SizedBox(height: 16),

              ElevatedButton(
                onPressed: () {
                  final text = textController.text;
                  Navigator.pop(context);
                  _analyzeTextFood(text);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: emerald,
                  foregroundColor: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.color!,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text('Describe and Analyze', style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanOptionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.05),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: emerald, size: 36),
            SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium!.color!,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NutritionStore>(
      builder: (context, store, child) {
        final profile = store.userProfile;
        final entriesForDay = store.getEntriesForDay(_selectedDate);

        // Daily targets
        final targetProtein = profile.targetProtein;
        final targetFat = profile.targetFat;
        final targetCarbs = profile.targetCarbs;

        // Daily consumed
        final consumedProtein = store.totalProteinForEntries(entriesForDay);
        final consumedFat = store.totalFatForEntries(entriesForDay);
        final consumedCarbs = store.totalCarbsForEntries(entriesForDay);

        // Calorie target vs consumed
        final targetCal =
            (targetProtein * 4) + (targetFat * 9) + (targetCarbs * 4);
        final consumedCal =
            (consumedProtein * 4) + (consumedFat * 9) + (consumedCarbs * 4);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Stack(
            children: [
              // Main content
              SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Header Date Picker
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('NutriLens', style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium!.color!,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                            // Date selector widget
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyMedium!
                                      .color!
                                      .withOpacity(0.05),
                                ),
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.chevron_left,
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodyMedium!
                                          .color!
                                          .withOpacity(0.7),
                                      size: 20,
                                    ),
                                    onPressed: () => _changeDate(-1),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                  ),
                                  InkWell(
                                    onTap: () => _selectDate(context),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0,
                                      ),
                                      child: Text(
                                        _formatDate(_selectedDate),
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium!.color!,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.chevron_right,
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodyMedium!
                                          .color!
                                          .withOpacity(0.7),
                                      size: 20,
                                    ),
                                    onPressed: () => _changeDate(1),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Calorie and Macro Summary Card
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).colorScheme.surface,
                                Theme.of(context).colorScheme.surface.withOpacity(0.9),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!.withOpacity(0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Calorie progress row
                              Row(
                                children: [
                                  // Calorie circle
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 86,
                                        height: 86,
                                        child: CircularProgressIndicator(
                                          value: targetCal > 0
                                              ? (consumedCal / targetCal).clamp(
                                                  0.0,
                                                  1.0,
                                                )
                                              : 0,
                                          strokeWidth: 9,
                                          backgroundColor: Theme.of(context)
                                              .textTheme
                                              .bodyMedium!
                                              .color!
                                              .withOpacity(0.05),
                                          color: emerald,
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            consumedCal.toStringAsFixed(0),
                                            style: TextStyle(
                                              color: Theme.of(
                                                context,
                                              ).textTheme.bodyMedium!.color!,
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text('kcal', style: TextStyle(
                                              color: slateGrey,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  SizedBox(width: 20),
                                  // Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Daily Calories', style: TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium!.color!,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Target: ${targetCal.toStringAsFixed(0)} kcal',
                                          style: TextStyle(
                                            color: slateGrey,
                                            fontSize: 12,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          consumedCal > targetCal
                                              ? 'Calories over target: ${(consumedCal - targetCal).toStringAsFixed(0)} kcal'
                                              : 'Remaining calories: ${(targetCal - consumedCal).toStringAsFixed(0)} kcal',
                                          style: TextStyle(
                                            color: consumedCal > targetCal
                                                ? Colors.redAccent
                                                : emerald,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 24),
                              Divider(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium!
                                    .color!
                                    .withOpacity(0.10),
                              ),
                              SizedBox(height: 16),

                              // Macros Row (Protein, Fat, Carbs)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: _buildMacroProgress(
                                      name: 'Protein',
                                      consumed: consumedProtein,
                                      target: targetProtein,
                                      color: Colors.blueAccent,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: _buildMacroProgress(
                                      name: 'Fat',
                                      consumed: consumedFat,
                                      target: targetFat,
                                      color: Colors.amber,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: _buildMacroProgress(
                                      name: 'Carbs',
                                      consumed: consumedCarbs,
                                      target: targetCarbs,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Divider(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium!
                                    .color!
                                    .withOpacity(0.05),
                              ),
                              const SizedBox(height: 12),
                              // Micronutrients Toggle or Row header
                              Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                ),
                                child: ExpansionTile(
                                  title: Row(
                                    children: [
                                      Icon(
                                        Icons.biotech_outlined,
                                        size: 18,
                                        color: emerald,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Daily Micronutrients',
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodyMedium!
                                              .color!
                                              .withOpacity(0.85),
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding: const EdgeInsets.only(top: 8),
                                  initiallyExpanded: false,
                                  children: [
                                    // Row 1: Fiber & Iron
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildMicroProgress(
                                            name: 'Dietary Fiber',
                                            consumed: store.totalFiberForEntries(entriesForDay),
                                            target: 30.0,
                                            color: const Color(0xFF10B981), // Emerald
                                            unit: 'g',
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildMicroProgress(
                                            name: 'Iron',
                                            consumed: store.totalIronForEntries(entriesForDay),
                                            target: 12.0,
                                            color: const Color(0xFFEC4899), // Pink/Iron color
                                            unit: 'mg',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    // Row 2: Calcium & Potassium
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildMicroProgress(
                                            name: 'Calcium',
                                            consumed: store.totalCalciumForEntries(entriesForDay),
                                            target: 1000.0,
                                            color: const Color(0xFF6366F1), // Indigo
                                            unit: 'mg',
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildMicroProgress(
                                            name: 'Potassium',
                                            consumed: store.totalPotassiumForEntries(entriesForDay),
                                            target: 3500.0,
                                            color: const Color(0xFF8B5CF6), // Purple
                                            unit: 'mg',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    // Row 3: Sodium
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildMicroProgress(
                                            name: 'Sodium',
                                            consumed: store.totalSodiumForEntries(entriesForDay),
                                            target: 2300.0,
                                            color: const Color(0xFFF59E0B), // Amber
                                            unit: 'mg',
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        const Expanded(child: SizedBox()), // empty spacing for grid alignment
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Logged Food section header
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 20.0,
                          right: 16.0,
                          top: 20.0,
                          bottom: 8.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Today\'s Logs', style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium!.color!,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (entriesForDay.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  _showClearAllDialog(store);
                                },
                                child: Text('Clear All', style: TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // List of logged food entries
                    if (entriesForDay.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 32.0,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium!
                                    .color!
                                    .withOpacity(0.03),
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.restaurant_outlined,
                                  color: slateGrey,
                                  size: 48,
                                ),
                                SizedBox(height: 12),
                                Text('No meals logged for this day', style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium!.color!,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text('Scan a food photo or type a description to start tracking your daily nutrients.', style: TextStyle(
                                    color: slateGrey,
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: () => _openAddFoodSheet(context),
                                  icon: Icon(Icons.add, size: 18),
                                  label: Text('Add Meal'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: emerald,
                                    foregroundColor: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium!.color!,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final entry = entriesForDay[index];
                          return _buildFoodEntryItem(entry, store);
                        }, childCount: entriesForDay.length),
                      ),

                    // Extra spacing at bottom for FAB
                    const SliverToBoxAdapter(child: SizedBox(height: 90)),
                  ],
                ),
              ),

              // Glassmorphic Loading Overlay
              if (_isAnalyzing)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withOpacity(0.6),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 32,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium!.color!.withOpacity(0.1),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 50,
                              height: 50,
                              child: CircularProgressIndicator(
                                color: emerald,
                                strokeWidth: 4,
                              ),
                            ),
                            SizedBox(height: 24),
                            Text(
                              _analysisMessage,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium!.color!,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text('Gemini is running computer vision / language reasoning models. This may take a moment...', style: TextStyle(color: slateGrey, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddFoodSheet(context),
            backgroundColor: emerald,
            foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
            icon: Icon(Icons.photo_camera_outlined),
            label: Text('Scan & Log Meal', style: TextStyle(fontWeight: FontWeight.bold),
            ),
            elevation: 5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMacroProgress({
    required String name,
    required double consumed,
    required double target,
    required Color color,
  }) {
    final double pct = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: TextStyle(
                color: Theme.of(
                  context,
                ).textTheme.bodyMedium!.color!.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${consumed.toStringAsFixed(0)}/${target.toStringAsFixed(0)}g',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: 6),
        // Linear Progress Bar
        Stack(
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            FractionallySizedBox(
              widthFactor: pct,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMicroProgress({
    required String name,
    required double consumed,
    required double target,
    required Color color,
    required String unit,
  }) {
    final double pct = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: TextStyle(
                color: Theme.of(
                  context,
                ).textTheme.bodyMedium!.color!.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${consumed.toStringAsFixed(1)}$unit / ${target.toStringAsFixed(0)}$unit',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Linear Progress Bar
        Stack(
          children: [
            Container(
              height: 5,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
            FractionallySizedBox(
              widthFactor: pct,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2.5),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFoodEntryItem(FoodEntry entry, NutritionStore store) {
    // Time formatted
    final timeStr = DateFormat('h:mm a').format(entry.timestamp);

    return Dismissible(
      key: Key(entry.id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        store.deleteFoodEntry(entry.id);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Deleted ${entry.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline, color: Colors.redAccent, size: 28),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.04),
          ),
        ),
        child: Row(
          children: [
            // Meal Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: emerald.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.flatware_outlined, color: emerald, size: 22),
            ),
            SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // Display optional description/context if present
                  if (entry.description != null &&
                      entry.description!.trim().isNotEmpty) ...[
                    SizedBox(height: 3),
                    Text(
                      entry.description!,
                      style: TextStyle(
                        color: Theme.of(
                          context,
                        ).textTheme.bodyMedium!.color!.withOpacity(0.54),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  SizedBox(height: 5),
                  Row(
                    children: [
                      Text(
                        timeStr,
                        style: TextStyle(color: slateGrey, fontSize: 11),
                      ),
                      SizedBox(width: 8),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: slateGrey,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${entry.calories.toStringAsFixed(0)} kcal',
                        style: TextStyle(
                          color: emerald,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  // Small macro/micro pills
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _buildMacroBadge(
                        'P',
                        '${entry.protein.toStringAsFixed(0)}g',
                        Colors.blueAccent,
                      ),
                      _buildMacroBadge(
                        'F',
                        '${entry.fat.toStringAsFixed(0)}g',
                        Colors.amber,
                      ),
                      _buildMacroBadge(
                        'C',
                        '${entry.carbs.toStringAsFixed(0)}g',
                        Colors.redAccent,
                      ),
                      if (entry.fiber > 0)
                        _buildMacroBadge(
                          'Fib',
                          '${entry.fiber.toStringAsFixed(1)}g',
                          const Color(0xFF10B981),
                        ),
                      if (entry.iron > 0)
                        _buildMacroBadge(
                          'Fe',
                          '${entry.iron.toStringAsFixed(1)}mg',
                          const Color(0xFFEC4899),
                        ),
                      if (entry.sodium > 0)
                        _buildMacroBadge(
                          'Na',
                          '${entry.sodium.toStringAsFixed(0)}mg',
                          const Color(0xFFF59E0B),
                        ),
                      if (entry.calcium > 0)
                        _buildMacroBadge(
                          'Ca',
                          '${entry.calcium.toStringAsFixed(0)}mg',
                          const Color(0xFF6366F1),
                        ),
                      if (entry.potassium > 0)
                        _buildMacroBadge(
                          'K',
                          '${entry.potassium.toStringAsFixed(0)}mg',
                          const Color(0xFF8B5CF6),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Delete button
            IconButton(
              icon: Icon(Icons.delete_outline, color: slateGrey, size: 20),
              onPressed: () {
                store.deleteFoodEntry(entry.id);
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Deleted ${entry.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(
                context,
              ).textTheme.bodyMedium!.color!.withOpacity(0.7),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showClearAllDialog(NutritionStore store) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text('Clear All Logs?', style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium!.color!,
          ),
        ),
        content: Text('Are you sure you want to clear all logs? This action cannot be undone.', style: TextStyle(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.7),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: slateGrey)),
          ),
          TextButton(
            onPressed: () {
              store.clearEntries();
              Navigator.pop(context);
            },
            child: Text('Clear All', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
