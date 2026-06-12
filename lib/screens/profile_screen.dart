import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../services/nutrition_store.dart';

const Color emerald = Color(0xFF10B981);
const Color emeraldDark = Color(0xFF047857);
const Color slateGrey = Color(0xFF64748B);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  late TextEditingController _apiKeyController;
  late TextEditingController _backendUrlController;
  late TextEditingController _internalSecretController;
  late TextEditingController _customPreferenceController;

  String _gender = 'General';
  double _targetBmi = 22.0;
  bool _obscureApiKey = true;
  bool _obscureSecret = true;
  String _dietaryChoice = 'None';
  String _languagePreference = 'English';

  @override
  void initState() {
    super.initState();
    final store = Provider.of<NutritionStore>(context, listen: false);
    final profile = store.userProfile;

    _heightController = TextEditingController(
      text: profile.height.toStringAsFixed(1),
    );
    _weightController = TextEditingController(
      text: profile.weight.toStringAsFixed(1),
    );
    _ageController = TextEditingController(text: profile.age.toString());
    _apiKeyController = TextEditingController(text: profile.geminiApiKey);
    _backendUrlController = TextEditingController(text: profile.backendUrl);
    _internalSecretController = TextEditingController(
      text: profile.internalSecret,
    );
    _customPreferenceController = TextEditingController(
      text: profile.customPreference,
    );
    _gender = profile.gender;
    _targetBmi = profile.targetBmi;
    _dietaryChoice = profile.dietaryChoice;
    _languagePreference = profile.languagePreference;
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _apiKeyController.dispose();
    _backendUrlController.dispose();
    _internalSecretController.dispose();
    _customPreferenceController.dispose();
    super.dispose();
  }

  // Get color for BMI Category
  Color _getBmiColor(double bmi) {
    if (bmi < 18.5) return Colors.lightBlue; // Underweight
    if (bmi < 25.0) return emerald; // Normal
    if (bmi < 30.0) return Colors.amber; // Overweight
    return Colors.redAccent; // Obese
  }

  // Calculate live BMI based on current input text
  double _getLiveBmi() {
    double? h = double.tryParse(_heightController.text);
    double? w = double.tryParse(_weightController.text);
    if (h == null || w == null || h <= 0) return 0.0;
    return w / ((h / 100) * (h / 100));
  }

  String _getLiveBmiCategory(double bmi) {
    if (bmi <= 0) return 'Enter values';
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Normal Weight';
    if (bmi < 30.0) return 'Overweight';
    return 'Obese';
  }

  void _saveProfile() {
    if (_formKey.currentState!.validate()) {
      final store = Provider.of<NutritionStore>(context, listen: false);
      final newProfile = UserProfile(
        height: double.parse(_heightController.text),
        weight: double.parse(_weightController.text),
        targetBmi: _targetBmi,
        geminiApiKey: _apiKeyController.text.trim(),
        backendUrl: _backendUrlController.text.trim(),
        internalSecret: _internalSecretController.text.trim(),
        gender: _gender,
        age: int.parse(_ageController.text),
        dietaryChoice: _dietaryChoice,
        customPreference: _customPreferenceController.text.trim(),
        languagePreference: _languagePreference,
      );

      store.saveProfile(newProfile);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: Theme.of(context).textTheme.bodyMedium!.color!,
              ),
              SizedBox(width: 8),
              Text('Profile saved successfully! Daily macros updated.'),
            ],
          ),
          backgroundColor: emeraldDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveBmi = _getLiveBmi();
    final bmiColor = _getBmiColor(liveBmi);
    final bmiCategoryStr = _getLiveBmiCategory(liveBmi);

    // Live calculations for targets
    double liveTargetWeight = 0.0;
    double? heightVal = double.tryParse(_heightController.text);
    if (heightVal != null && heightVal > 0) {
      liveTargetWeight = _targetBmi * ((heightVal / 100) * (heightVal / 100));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('My Profile & BMI', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Live BMI Display Card (Glassmorphic look)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.surface,
                        Theme.of(context).colorScheme.surface.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text('Your Current BMI', style: TextStyle(
                          color: slateGrey,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        liveBmi > 0 ? liveBmi.toStringAsFixed(1) : '--.-',
                        style: TextStyle(
                          color: bmiColor,
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: bmiColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          bmiCategoryStr.toUpperCase(),
                          style: TextStyle(
                            color: bmiColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      // Gauge Line
                      Stack(
                        children: [
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: Theme.of(context).dividerColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: (liveBmi / 40).clamp(0.0, 1.0),
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Colors.lightBlue,
                                    emerald,
                                    Colors.amber,
                                    Colors.redAccent,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '15.0',
                            style: TextStyle(color: slateGrey, fontSize: 10),
                          ),
                          Text(
                            '18.5',
                            style: TextStyle(color: slateGrey, fontSize: 10),
                          ),
                          Text(
                            '25.0',
                            style: TextStyle(color: slateGrey, fontSize: 10),
                          ),
                          Text(
                            '30.0',
                            style: TextStyle(color: slateGrey, fontSize: 10),
                          ),
                          Text(
                            '40.0',
                            style: TextStyle(color: slateGrey, fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                // Inputs Card
                _buildSectionHeader('Body Composition'),
                SizedBox(height: 12),
                _buildCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _heightController,
                              label: 'Height (cm)',
                              icon: Icons.height,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (value) {
                                if (value == null || value.isEmpty)
                                  return 'Required';
                                final double? val = double.tryParse(value);
                                if (val == null || val <= 50 || val > 300)
                                  return '50 - 300 cm';
                                return null;
                              },
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _weightController,
                              label: 'Weight (kg)',
                              icon: Icons.monitor_weight_outlined,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (value) {
                                if (value == null || value.isEmpty)
                                  return 'Required';
                                final double? val = double.tryParse(value);
                                if (val == null || val <= 10 || val > 500)
                                  return '10 - 500 kg';
                                return null;
                              },
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _ageController,
                              label: 'Age',
                              icon: Icons.calendar_today,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty)
                                  return 'Required';
                                final int? val = int.tryParse(value);
                                if (val == null || val < 1 || val > 120)
                                  return '1 - 120 yrs';
                                return null;
                              },
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _gender,
                              decoration: InputDecoration(
                                labelText: 'Gender',
                                labelStyle: TextStyle(color: slateGrey),
                                prefixIcon: Icon(
                                  Icons.people_outline,
                                  color: emerald,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium!
                                        .color!
                                        .withOpacity(0.1),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium!
                                        .color!
                                        .withOpacity(0.1),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: emerald,
                                    width: 1.5,
                                  ),
                                ),
                                filled: true,
                                fillColor: Theme.of(context).scaffoldBackgroundColor,
                              ),
                              dropdownColor: Theme.of(context).colorScheme.surface,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium!.color!,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'General',
                                  child: Text('General'),
                                ),
                                DropdownMenuItem(
                                  value: 'Male',
                                  child: Text('Male'),
                                ),
                                DropdownMenuItem(
                                  value: 'Female',
                                  child: Text('Female'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _gender = val;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                // Dietary & Chat Preferences Card
                _buildSectionHeader('Dietary & Chat Preferences'),
                SizedBox(height: 12),
                _buildCard(
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _dietaryChoice,
                        decoration: InputDecoration(
                          labelText: 'Dietary Choice',
                          labelStyle: TextStyle(color: slateGrey),
                          prefixIcon: Icon(Icons.restaurant_menu, color: emerald),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!.withOpacity(0.1),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!.withOpacity(0.1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: emerald, width: 1.5),
                          ),
                          filled: true,
                          fillColor: Color(0xFF0F172A),
                        ),
                        dropdownColor: Color(0xFF1E293B),
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyMedium!.color!,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'None',
                            child: Text('No Specific Diet'),
                          ),
                          DropdownMenuItem(
                            value: 'Vegetarian',
                            child: Text('Vegetarian'),
                          ),
                          DropdownMenuItem(
                            value: 'Pescatarian',
                            child: Text('Pescatarian'),
                          ),
                          DropdownMenuItem(
                            value: 'Peaters',
                            child: Text('Ray Peat (Peaters)'),
                          ),
                          DropdownMenuItem(
                            value: 'Carnivore',
                            child: Text('Carnivore'),
                          ),
                          DropdownMenuItem(
                            value: 'Other',
                            child: Text('Other / Custom'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _dietaryChoice = val;
                            });
                          }
                        },
                      ),
                      SizedBox(height: 16),
                      TextFormField(
                        controller: _customPreferenceController,
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyMedium!.color!,
                          fontSize: 13,
                        ),
                        maxLines: 2,
                        decoration: _buildInputDecoration(
                          'Additional Preferences & Allergies (e.g. gluten-free, peanut allergy)',
                          Icons.description_outlined,
                        ),
                      ),
                      SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _languagePreference,
                        decoration: InputDecoration(
                          labelText: 'Preferred Chat Language',
                          labelStyle: TextStyle(color: slateGrey),
                          prefixIcon: Icon(Icons.language, color: emerald),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!.withOpacity(0.1),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!.withOpacity(0.1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: emerald, width: 1.5),
                          ),
                          filled: true,
                          fillColor: Color(0xFF0F172A),
                        ),
                        dropdownColor: Color(0xFF1E293B),
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyMedium!.color!,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'English',
                            child: Text('English'),
                          ),
                          DropdownMenuItem(
                            value: 'Spanish',
                            child: Text('Spanish (Español)'),
                          ),
                          DropdownMenuItem(
                            value: 'French',
                            child: Text('French (Français)'),
                          ),
                          DropdownMenuItem(
                            value: 'German',
                            child: Text('German (Deutsch)'),
                          ),
                          DropdownMenuItem(
                            value: 'Portuguese',
                            child: Text('Portuguese (Português)'),
                          ),
                          DropdownMenuItem(
                            value: 'Italian',
                            child: Text('Italian (Italiano)'),
                          ),
                          DropdownMenuItem(
                            value: 'Chinese',
                            child: Text('Chinese (中文)'),
                          ),
                          DropdownMenuItem(
                            value: 'Japanese',
                            child: Text('Japanese (日本語)'),
                          ),
                          DropdownMenuItem(
                            value: 'Korean',
                            child: Text('Korean (한국어)'),
                          ),
                          DropdownMenuItem(
                            value: 'Arabic',
                            child: Text('Arabic (العربية)'),
                          ),
                          DropdownMenuItem(
                            value: 'Russian',
                            child: Text('Russian (Русский)'),
                          ),
                          DropdownMenuItem(
                            value: 'Indonesian',
                            child: Text('Indonesian (Bahasa Indonesia)'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _languagePreference = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                // Target BMI Slider Card
                _buildSectionHeader('Target BMI Goal'),
                SizedBox(height: 12),
                _buildCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Target BMI:', style: TextStyle(
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.color!,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            _targetBmi.toStringAsFixed(1),
                            style: TextStyle(
                              color: emerald,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _targetBmi,
                        min: 15.0,
                        max: 35.0,
                        divisions: 200,
                        activeColor: emerald,
                        inactiveColor: Theme.of(context).dividerColor,
                        onChanged: (val) {
                          setState(() {
                            _targetBmi = val;
                          });
                        },
                      ),
                      if (liveTargetWeight > 0)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: emerald.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: emerald.withOpacity(0.15),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: emerald, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodyMedium!
                                          .color!
                                          .withOpacity(0.7),
                                      fontSize: 13,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'Target weight for this BMI is ',
                                      ),
                                      TextSpan(
                                        text:
                                            '${liveTargetWeight.toStringAsFixed(1)} kg',
                                        style: TextStyle(
                                          color: emerald,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const TextSpan(text: '. '),
                                      if (double.tryParse(
                                            _weightController.text,
                                          ) !=
                                          null) ...[
                                        TextSpan(
                                          text: _getWeightDirectionString(
                                            double.parse(
                                              _weightController.text,
                                            ),
                                            liveTargetWeight,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 32),


                // Save Button
                ElevatedButton(
                  onPressed: _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: emerald,
                    foregroundColor: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.color!,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                    shadowColor: emerald.withOpacity(0.4),
                  ),
                  child: Text('Save Settings & Update Targets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final store = Provider.of<NutritionStore>(context, listen: false);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Sign Out'),
                        content: const Text('Are you sure you want to sign out? Your local offline cache will be cleared.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await store.signOut();
                    }
                  },
                  icon: const Icon(Icons.logout, color: Colors.redAccent),
                  label: const Text('Sign Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getConnectionModeText() {
    if (_backendUrlController.text.trim().isNotEmpty &&
        _internalSecretController.text.trim().isNotEmpty) {
      return 'Vercel Proxy Mode Active';
    }
    if (_apiKeyController.text.trim().isNotEmpty) {
      return 'Direct Gemini API Active';
    }
    return 'Sandbox Simulation Active';
  }

  String _getConnectionModeDescription() {
    if (_backendUrlController.text.trim().isNotEmpty &&
        _internalSecretController.text.trim().isNotEmpty) {
      return '⚡ Safe connection: Gemini API Key is hosted securely on the server.';
    }
    if (_apiKeyController.text.trim().isNotEmpty) {
      return '⚠️ Key is stored client-side. The API Key may be exposed in mobile builds.';
    }
    return '⚙️ Offline / Sandbox mode. Food entries are estimated locally using heuristics.';
  }

  InputDecoration _buildInputDecoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: slateGrey, fontSize: 12),
      prefixIcon: Icon(icon, color: emerald, size: 18),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.08),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.08),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: emerald, width: 1.2),
      ),
      filled: true,
      fillColor: Theme.of(context).scaffoldBackgroundColor,
    );
  }

  String _getWeightDirectionString(double current, double target) {
    double diff = target - current;
    if (diff.abs() < 0.2) return 'This matches your current weight!';
    if (diff > 0) {
      return 'Requires gaining ${diff.toStringAsFixed(1)} kg.';
    } else {
      return 'Requires losing ${diff.abs().toStringAsFixed(1)} kg.';
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyMedium!.color!,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.05),
        ),
      ),
      child: child,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required TextInputType keyboardType,
    required String? Function(String?) validator,
    required void Function(String) onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
      validator: validator,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: slateGrey),
        prefixIcon: Icon(icon, color: emerald),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.1),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: emerald, width: 1.5),
        ),
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
      ),
    );
  }
}
