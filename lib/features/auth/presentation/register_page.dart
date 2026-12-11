
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/auth_service.dart';

enum RegistrationRole { passenger, driver }

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _vehiclePlateController = TextEditingController();

  final AuthService _authService = AuthService();

  RegistrationRole selectedRole = RegistrationRole.passenger;
  String? _vehicleType;

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool isLoading = false;

  static const Color brandRed = Color(0xFFBE0021);

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _vehiclePlateController.dispose();
    super.dispose();
  }

  String get roleLabel =>
      selectedRole == RegistrationRole.passenger
          ? 'passenger'
          : 'driver';

  Widget buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12,
        color: TriCoraTheme.navy,
      ),
    );
  }

  String getFirebaseErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email address is already registered.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Your password is too weak.';
        case 'operation-not-allowed':
          return 'Email and password registration is not enabled.';
        case 'network-request-failed':
          return 'Network error. Please check your connection.';
        default:
          return error.message ?? 'Unable to create your account.';
      }
    }

    return 'Registration failed. Please try again. Details: $error';
  }

  Future<void> registerAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      await _authService.registerUser(
        fullName: _nameController.text.trim(),
        mobileNumber: _mobileController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: roleLabel,
        vehicleType: selectedRole == RegistrationRole.driver
            ? _vehicleType
            : null,
        vehiclePlate: selectedRole == RegistrationRole.driver
            ? _vehiclePlateController.text.trim()
            : null,
      );

      await _authService.signOut();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.green,
            size: 48,
          ),
          title: const Text('Account created!'),
          content: Text(
            selectedRole == RegistrationRole.driver
                ? 'Your driver account has been created successfully. '
                    'Your application is pending terminal verification.'
                : 'Your passenger account has been created successfully. '
                    'You can now sign in to TriCora.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Continue'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(getFirebaseErrorMessage(error)),
          backgroundColor: brandRed,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Widget _buildRoleSelector() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: Colors.grey.shade500,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Expanded(
            child: _roleOption(
              role: RegistrationRole.passenger,
              label: 'Passenger',
              icon: Icons.check,
              isLeft: true,
            ),
          ),
          Container(
            width: 1,
            color: Colors.grey.shade400,
          ),
          Expanded(
            child: _roleOption(
              role: RegistrationRole.driver,
              label: 'Driver',
              icon: Icons.directions_car_outlined,
              isLeft: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleOption({
    required RegistrationRole role,
    required String label,
    required IconData icon,
    required bool isLeft,
  }) {
    final isSelected = selectedRole == role;

    return GestureDetector(
      onTap: isLoading
          ? null
          : () {
              setState(() {
                selectedRole = role;

                if (role == RegistrationRole.passenger) {
                  _vehicleType = null;
                }
              });
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: double.infinity,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF9DEDC)
              : Colors.transparent,
          borderRadius: BorderRadius.horizontal(
            left: isLeft
                ? const Radius.circular(25)
                : Radius.zero,
            right: isLeft
                ? Radius.zero
                : const Radius.circular(25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected ? brandRed : TriCoraTheme.navy,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isSelected ? brandRed : TriCoraTheme.navy,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildInputLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: !isLoading,
          keyboardType: keyboardType,
          textCapitalization: capitalization,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            suffixIcon: suffixIcon,
          ),
          validator: validator,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // BACK BUTTON
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: isLoading
                            ? null
                            : () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: TriCoraTheme.navy,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // OFFICIAL TRICORA LOGO
                    Center(
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 190,
                        height: 120,
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // REGISTRATION HEADING
                    const Text(
                      'JOIN TRICORA',
                      style: TextStyle(
                        color: brandRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Create your account',
                      style: TextStyle(
                        color: TriCoraTheme.navy,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Register to access convenient and organized '
                      'tricycle transportation.',
                      style: TextStyle(
                        color: TriCoraTheme.muted,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 28),

                    const Text(
                      'I want to register as',
                      style: TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // PASSENGER / DRIVER SELECTOR
                    _buildRoleSelector(),

                    const SizedBox(height: 24),

                    // FULL NAME
                    _buildTextField(
                      label: 'Full name',
                      controller: _nameController,
                      hint: 'Enter your full name',
                      icon: Icons.person_outline,
                      capitalization: TextCapitalization.words,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Please enter your full name.'
                              : null,
                    ),

                    const SizedBox(height: 18),

                    // MOBILE NUMBER
                    _buildTextField(
                      label: 'Mobile number',
                      controller: _mobileController,
                      hint: '09XXXXXXXXX',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        final mobile = value?.trim() ?? '';

                        if (!RegExp(r'^09\d{9}$').hasMatch(mobile)) {
                          return 'Enter a valid 11-digit PH mobile number.';
                        }

                        return null;
                      },
                    ),

                    // DRIVER-ONLY INFORMATION
                    if (selectedRole == RegistrationRole.driver) ...[
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),

                      const Text(
                        'VEHICLE INFORMATION',
                        style: TextStyle(
                          color: brandRed,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),

                      const SizedBox(height: 16),

                      buildInputLabel('Vehicle type'),
                      const SizedBox(height: 8),

                      DropdownButtonFormField<String>(
                        initialValue: _vehicleType,
                        decoration: const InputDecoration(
                          hintText: 'Select vehicle type',
                          prefixIcon: Icon(Icons.two_wheeler_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Tricycle',
                            child: Text('Tricycle'),
                          ),
                          DropdownMenuItem(
                            value: 'Motorcycle',
                            child: Text('Motorcycle'),
                          ),
                          DropdownMenuItem(
                            value: 'Other',
                            child: Text('Other'),
                          ),
                        ],
                        onChanged: isLoading
                            ? null
                            : (value) {
                                setState(() => _vehicleType = value);
                              },
                        validator: (value) =>
                            value == null
                                ? 'Please select a vehicle type.'
                                : null,
                      ),

                      const SizedBox(height: 18),

                      _buildTextField(
                        label: 'Vehicle plate number',
                        controller: _vehiclePlateController,
                        hint: 'Enter plate number',
                        icon: Icons.confirmation_number_outlined,
                        capitalization: TextCapitalization.characters,
                        validator: (value) {
                          if (selectedRole != RegistrationRole.driver) {
                            return null;
                          }

                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your vehicle plate number.';
                          }

                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 18),

                    // EMAIL ADDRESS
                    _buildTextField(
                      label: 'Email address',
                      controller: _emailController,
                      hint: 'Enter your email address',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Please enter a valid email address.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // PASSWORD
                    _buildTextField(
                      label: 'Password',
                      controller: _passwordController,
                      hint: 'Create a password',
                      icon: Icons.lock_outline,
                      obscureText: obscurePassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please create a password.';
                        }

                        if (value.length < 6) {
                          return 'Password must be at least 6 characters.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // CONFIRM PASSWORD
                    _buildTextField(
                      label: 'Confirm password',
                      controller: _confirmPasswordController,
                      hint: 'Re-enter your password',
                      icon: Icons.lock_outline,
                      obscureText: obscureConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscureConfirmPassword =
                                !obscureConfirmPassword;
                          });
                        },
                        icon: Icon(
                          obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password.';
                        }

                        if (value != _passwordController.text) {
                          return 'Passwords do not match.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

                    // CREATE ACCOUNT BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : registerAccount,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brandRed,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create account',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // SIGN IN LINK
                    Center(
                      child: TextButton(
                        onPressed: isLoading
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text(
                          'Already have an account? Sign in',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}