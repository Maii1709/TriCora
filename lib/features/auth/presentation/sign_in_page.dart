
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/auth_service.dart';
import '../../passenger/presentation/passenger_dashboard.dart';
import '../../driver/presentation/driver_dashboard.dart';
import '../../terminal/presentation/terminal_dashboard.dart';
import 'register_page.dart';

enum AccountRole { passenger, driver, admin }

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  AccountRole selectedRole = AccountRole.passenger;

  bool obscurePassword = true;
  bool rememberMe = false;
  bool isLoading = false;

  String get roleLabel {
    switch (selectedRole) {
      case AccountRole.passenger:
        return 'passenger';
      case AccountRole.driver:
        return 'driver';
      case AccountRole.admin:
        return 'admin';
    }
  }

  String get roleValue {
    switch (selectedRole) {
      case AccountRole.passenger:
        return 'passenger';
      case AccountRole.driver:
        return 'driver';
      case AccountRole.admin:
        return 'admin';
    }
  }

  Future<void> signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
    });

    try {
      await _authService.signInUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        expectedRole: roleValue,
      );

      if (!mounted) return;

      if (selectedRole == AccountRole.passenger) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PassengerDashboard(),
          ),
        );
      } else if (selectedRole == AccountRole.driver) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const DriverDashboard(),
          ),
        );
      } else {
        // Temporary: the existing Terminal Dashboard
        // will be renamed to Admin Dashboard in the next step.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminDashboard()
          ),
        );
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      String message;

      switch (error.code) {
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect email or password.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        case 'network-request-failed':
          message =
              'Network error. Please check your internet connection.';
          break;
        default:
          message = 'Unable to sign in. Please try again.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;

      String message = error.toString();

      if (message.contains('not registered as')) {
        message = 'Your account is not registered as $roleLabel.';
      } else if (message.contains('User profile not found')) {
        message = 'Your account profile could not be found.';
      } else {
        message = 'Something went wrong. Please try again.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
                    const SizedBox(height: 28),

                    // TRICORA BRANDING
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

                    const SizedBox(height: 42),

                    // INTRODUCTION
                    const Text(
                      'WELCOME TO TRICORA',
                      style: TextStyle(
                        color: TriCoraTheme.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Sign in to continue',
                      style: TextStyle(
                        color: TriCoraTheme.navy,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Choose how you’re using TriCora, then enter your account details.',
                      style: TextStyle(
                        color: TriCoraTheme.muted,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ACCOUNT ROLE
                    const Text(
                      'I am signing in as',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AccountRole>(
                        segments: const [
                          ButtonSegment(
                            value: AccountRole.passenger,
                            label: Text('Passenger'),
                            icon: Icon(Icons.person_outline),
                          ),
                          ButtonSegment(
                            value: AccountRole.driver,
                            label: Text('Driver'),
                            icon: Icon(Icons.directions_car_outlined),
                          ),
                          ButtonSegment(
                            value: AccountRole.admin,
                            label: Text('Admin'),
                            icon: Icon(Icons.admin_panel_settings_outlined),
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
                    ),

                    const SizedBox(height: 22),

                    // EMAIL INPUT
                    const Text(
                      'Email address',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !isLoading,
                      decoration: const InputDecoration(
                        hintText: 'Enter your email address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your email address.';
                        }

                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value.trim())) {
                          return 'Please enter a valid email address.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // PASSWORD INPUT
                    const Text(
                      'Password',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: obscurePassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isLoading,
                      onFieldSubmitted: (_) {
                        if (!isLoading) signIn();
                      },
                      decoration: InputDecoration(
                        hintText: 'Enter your password',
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
                          return 'Please enter your password.';
                        }

                        if (value.length < 6) {
                          return 'Password must be at least 6 characters.';
                        }

                        return null;
                      },
                    ),

                    // REMEMBER ME
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: rememberMe,
                      onChanged: isLoading
                          ? null
                          : (value) {
                              setState(() {
                                rememberMe = value ?? false;
                              });
                            },
                      title: const Text('Remember me'),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),

                    const SizedBox(height: 10),

                    // SIGN IN BUTTON
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : signIn,
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text('Sign in as $roleLabel'),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // PUBLIC REGISTRATION
                    // Hidden when Admin is selected.
                    if (selectedRole != AccountRole.admin)
                      Center(
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterPage(),
                                    ),
                                  );
                                },
                          child: const Text(
                            'New to TriCora? Create an account',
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
