import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/nutrition_store.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _heightController = TextEditingController(text: '170.0');
  final _weightController = TextEditingController(text: '65.0');
  final _ageController = TextEditingController(text: '25');

  String _gender = 'General';
  double _targetBmi = 22.0;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  double _getLiveTargetWeight() {
    double? heightVal = double.tryParse(_heightController.text);
    if (heightVal == null || heightVal <= 0) return 0.0;
    return _targetBmi * ((heightVal / 100) * (heightVal / 100));
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final store = Provider.of<NutritionStore>(context, listen: false);
      
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final height = double.parse(_heightController.text);
      final weight = double.parse(_weightController.text);
      final age = int.parse(_ageController.text);

      await store.signUp(
        email,
        password,
        height: height,
        weight: weight,
        targetBmi: _targetBmi,
        age: age,
        gender: _gender,
      );

      if (mounted) {
        // Registration successful, pop back to the login/main loading flow
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.toString().replaceAll('Exception: ', ''),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color emerald = Color(0xFF10B981);
    const Color slateGrey = Color(0xFF64748B);
    final targetWeight = _getLiveTargetWeight();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Join NutriLens',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fill in your details below to set up your AI-powered macro tracking profile.',
                    style: TextStyle(
                      color: slateGrey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Step 1: Account Credentials
                  _buildSectionHeader('Account Credentials'),
                  const SizedBox(height: 12),
                  _buildCard(
                    child: Column(
                      children: [
                        // Email
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Email is required';
                            }
                            final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                            if (!emailRegex.hasMatch(value)) {
                              return 'Enter a valid email';
                            }
                            return null;
                          },
                          decoration: _buildInputDecoration('Email Address', Icons.email_outlined),
                        ),
                        const SizedBox(height: 16),

                        // Password
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is required';
                            }
                            if (value.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                          decoration: _buildInputDecoration(
                            'Password',
                            Icons.lock_outline,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: slateGrey,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Confirm Password
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                          decoration: _buildInputDecoration(
                            'Confirm Password',
                            Icons.lock_clock_outlined,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: slateGrey,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword = !_obscureConfirmPassword;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Step 2: Body Composition
                  _buildSectionHeader('Body Composition'),
                  const SizedBox(height: 12),
                  _buildCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _heightController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'Required';
                                  final val = double.tryParse(value);
                                  if (val == null || val <= 50 || val > 300) return '50 - 300';
                                  return null;
                                },
                                onChanged: (_) => setState(() {}),
                                decoration: _buildInputDecoration('Height (cm)', Icons.height),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _weightController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'Required';
                                  final val = double.tryParse(value);
                                  if (val == null || val <= 10 || val > 500) return '10 - 500';
                                  return null;
                                },
                                onChanged: (_) => setState(() {}),
                                decoration: _buildInputDecoration('Weight (kg)', Icons.monitor_weight_outlined),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _ageController,
                                keyboardType: TextInputType.number,
                                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'Required';
                                  final val = int.tryParse(value);
                                  if (val == null || val < 1 || val > 120) return '1 - 120';
                                  return null;
                                },
                                decoration: _buildInputDecoration('Age', Icons.calendar_today),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _gender,
                                decoration: _buildInputDecoration('Gender', Icons.people_outline),
                                dropdownColor: Theme.of(context).colorScheme.surface,
                                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!),
                                items: const [
                                  DropdownMenuItem(value: 'General', child: Text('General')),
                                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                                  DropdownMenuItem(value: 'Female', child: Text('Female')),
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
                  const SizedBox(height: 24),

                  // Step 3: Target BMI Goal
                  _buildSectionHeader('Target BMI Goal'),
                  const SizedBox(height: 12),
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Target BMI:',
                              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color!, fontSize: 15, fontWeight: FontWeight.w500),
                            ),
                            Text(
                              _targetBmi.toStringAsFixed(1),
                              style: const TextStyle(color: emerald, fontSize: 18, fontWeight: FontWeight.bold),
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
                        if (targetWeight > 0)
                          Container(
                            width: double.infinity,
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
                                const Icon(Icons.info_outline, color: emerald, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.7),
                                        fontSize: 13,
                                      ),
                                      children: [
                                        const TextSpan(text: 'Target weight for this BMI is '),
                                        TextSpan(
                                          text: '${targetWeight.toStringAsFixed(1)} kg',
                                          style: const TextStyle(
                                            color: emerald,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const TextSpan(text: '.'),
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
                  const SizedBox(height: 32),

                  // Submit Button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: emerald,
                      foregroundColor: const Color(0xFF0F172A),
                      disabledBackgroundColor: emerald.withOpacity(0.5),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                      shadowColor: emerald.withOpacity(0.3),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Color(0xFF0F172A),
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Complete Registration',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyMedium!.color!,
          fontSize: 16,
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
          color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.05),
        ),
      ),
      child: child,
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon, {Widget? suffixIcon}) {
    const Color emerald = Color(0xFF10B981);
    const Color slateGrey = Color(0xFF64748B);

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: slateGrey, fontSize: 13),
      prefixIcon: Icon(icon, color: emerald, size: 20),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.1),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.1),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: emerald, width: 1.5),
      ),
      filled: true,
      fillColor: Theme.of(context).scaffoldBackgroundColor,
    );
  }
}
