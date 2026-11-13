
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
        fullName: _nameController.text,
        mobileNumber: _mobileController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: roleLabel,
        vehicleType: selectedRole == RegistrationRole.driver
            ? _vehicleType
            : null,
        vehiclePlate: selectedRole == RegistrationRole.driver
            ? _vehiclePlateController.text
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
          backgroundColor: TriCoraTheme.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      onPressed: isLoading
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: TriCoraTheme.red,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.directions_car_filled_outlined,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'TRI',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: TriCoraTheme.navy,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'CORA',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: TriCoraTheme.red,
                                    ),
                                  ),
                                ],
                              ),
                              style: TextStyle(fontSize: 20),
                            ),
                            Text(
                              'TAWI-TAWI TRANSPORT',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.5,
                                color: TriCoraTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 36),

                    const Text(
                      'JOIN TRICORA',
                      style: TextStyle(
                        color: TriCoraTheme.red,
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
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),

                    SegmentedButton<RegistrationRole>(
                      segments: const [
                        ButtonSegment(
                          value: RegistrationRole.passenger,
                          label: Text('Passenger'),
                          icon: Icon(Icons.person_outline),
                        ),
                        ButtonSegment(
                          value: RegistrationRole.driver,
                          label: Text('Driver'),
                          icon: Icon(Icons.directions_car_outlined),
                        ),
                      ],
                      selected: {selectedRole},
                      onSelectionChanged: isLoading
                          ? null
                          : (selection) {
                              setState(() {
                                selectedRole = selection.first;
                              });
                            },
                    ),

                    const SizedBox(height: 22),

                    buildInputLabel('Full name'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      enabled: !isLoading,
                      decoration: const InputDecoration(
                        hintText: 'Enter your full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Please enter your full name.'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    buildInputLabel('Mobile number'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      enabled: !isLoading,
                      decoration: const InputDecoration(
                        hintText: '09XXXXXXXXX',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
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
                      const SizedBox(height: 22),
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text(
                        'VEHICLE INFORMATION',
                        style: TextStyle(
                          color: TriCoraTheme.red,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 14),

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
                            value == null ? 'Please select a vehicle type.' : null,
                      ),

                      const SizedBox(height: 16),

                      buildInputLabel('Vehicle plate number'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _vehiclePlateController,
                        textCapitalization: TextCapitalization.characters,
                        enabled: !isLoading,
                        decoration: const InputDecoration(
                          hintText: 'Enter plate number',
                          prefixIcon: Icon(Icons.confirmation_number_outlined),
                        ),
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
                      const SizedBox(height: 16),
                    ],

                    buildInputLabel('Email address'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !isLoading,
                      decoration: const InputDecoration(
                        hintText: 'Enter your email address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Please enter a valid email address.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    buildInputLabel('Password'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: obscurePassword,
                      enabled: !isLoading,
                      decoration: InputDecoration(
                        hintText: 'Create a password',
                        prefixIcon: const Icon(Icons.lock_outline),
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

                    const SizedBox(height: 16),

                    buildInputLabel('Confirm password'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: obscureConfirmPassword,
                      enabled: !isLoading,
                      decoration: InputDecoration(
                        hintText: 'Re-enter your password',
                        prefixIcon: const Icon(Icons.lock_outline),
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

                    const SizedBox(height: 26),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : registerAccount,
                        child: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Create account'),
                      ),
                    ),

                    const SizedBox(height: 18),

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
