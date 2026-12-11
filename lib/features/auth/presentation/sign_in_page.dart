
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../passenger/presentation/passenger_dashboard.dart';
import '../../driver/presentation/driver_dashboard.dart';
import '../../terminal/presentation/terminal_dashboard.dart';
import '../services/auth_service.dart';
import 'register_page.dart';

enum AccountRole { passenger, driver, admin }

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  static const Color brandRed = Color(0xFFBE0021);
  static const Color darkText = Color(0xFF172033);
  static const Color mutedText = Color(0xFF788493);
  static const Color fieldBackground = Color(0xFFF8F9FB);
  static const Color borderColor = Color(0xFFE1E6EB);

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
        return 'terminal';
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

    setState(() => isLoading = true);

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
            builder: (_) => PassengerDashboard(),
          ),
        );
      } else if (selectedRole == AccountRole.driver) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverDashboard(),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminDashboard(),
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
          message = 'Please check your internet connection.';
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
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> forgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your valid email address first.'),
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset email sent. Check your inbox.'),
        ),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.code == 'user-not-found'
                ? 'No account was found with that email.'
                : 'Unable to send reset email. Please try again.',
          ),
        ),
      );
    }
  }

  void openRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterPage(),
      ),
    );
  }

  Widget _buildRoleCard({
    required AccountRole role,
    required String label,
    required IconData icon,
  }) {
    final selected = selectedRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: isLoading
            ? null
            : () {
                setState(() => selectedRole = role);
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 82,
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFFFF1F3)
                : Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? brandRed : borderColor,
              width: selected ? 1.2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: brandRed.withValues(alpha: 0.08),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? brandRed : mutedText,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? brandRed : mutedText,
                  fontSize: 14,
                  fontWeight:
                      selected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: darkText,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: mutedText,
        fontSize: 13,
      ),
      filled: true,
      fillColor: fieldBackground,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: brandRed,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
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
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(30, 12, 30, 25),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
               

                  const SizedBox(height: 18),

                  // CENTERED TRICORA BRANDING
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 92,
                          height: 92,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 12),
                        const Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'TRI',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              TextSpan(
                                text: 'CORA',
                                style: TextStyle(
                                  color: brandRed,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            fontSize: 25,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Sign in to continue',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: darkText,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

              
                    Row(
                      children: [
                        _buildRoleCard(
                          role: AccountRole.passenger,
                          label: 'Passenger',
                          icon: Icons.person_outline,
                        ),
                        const SizedBox(width: 8),
                        _buildRoleCard(
                          role: AccountRole.driver,
                          label: 'Driver',
                          icon: Icons.two_wheeler,
                        ),
                        const SizedBox(width: 8),
                        _buildRoleCard(
                          role: AccountRole.admin,
                          label: 'Terminal',
                          icon: Icons.grid_view_rounded,
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // EMAIL
                    _buildLabel('Mobile number or email'),

                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !isLoading,
                      decoration: _inputDecoration('Enter your account'),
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

                    const SizedBox(height: 17),

                    // PASSWORD
                    _buildLabel('Password'),

                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: obscurePassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isLoading,
                      onFieldSubmitted: (_) {
                        if (!isLoading) signIn();
                      },
                      decoration: _inputDecoration(
                        'Enter your password',
                      ).copyWith(
                        suffixIcon: TextButton(
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                          child: Text(
                            obscurePassword ? 'Show' : 'Hide',
                            style: const TextStyle(
                              color: brandRed,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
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

                    const SizedBox(height: 8),

                    // REMEMBER ME AND FORGOT PASSWORD
                    Row(
                      children: [
                        SizedBox(
                          width: 22,
                          height: 32,
                          child: Checkbox(
                            value: rememberMe,
                            activeColor: brandRed,
                            side: const BorderSide(color: mutedText),
                            onChanged: isLoading
                                ? null
                                : (value) {
                                    setState(() {
                                      rememberMe = value ?? false;
                                    });
                                  },
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'Remember me',
                          style: TextStyle(
                            color: mutedText,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: isLoading ? null : forgotPassword,
                          style: TextButton.styleFrom(
                            foregroundColor: brandRed,
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 13),

                    // SIGN IN BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 49,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : signIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brandRed,
                          foregroundColor: Colors.white,
                          elevation: 5,
                          shadowColor: brandRed.withValues(alpha: 0.22),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sign in as $roleLabel',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.arrow_forward,
                                    size: 17,
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 19),

                    // REGISTRATION
                    if (selectedRole != AccountRole.admin)
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              'New to TriCora? ',
                              style: TextStyle(
                                color: mutedText,
                                fontSize: 11,
                              ),
                            ),
                            GestureDetector(
                              onTap: isLoading ? null : openRegister,
                              child: const Text(
                                'Create an account',
                                style: TextStyle(
                                  color: brandRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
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
