import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/vendor/vendor_business_registration_screen.dart';
import 'package:tripmate/features/vendor/vendor_dashboard_screen.dart';
import 'package:tripmate/models/user_model.dart';
import 'package:tripmate/services/auth_service.dart';

import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Customer registration remains the default.
  bool _registerAsVendor = false;

  String _errorMessage = '';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Registers an account using email and password.
  Future<void> _register() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await _authService.register(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final User? user = _authService.currentUser;

      if (user == null) {
        throw Exception(
          'Your account was created, but the current session is unavailable.',
        );
      }

      final String email = user.email ?? _emailController.text.trim();

      if (_registerAsVendor) {
        // Keep the user signed in while they complete the business form.
        await _openVendorRegistration(user.uid);
      } else {
        // Preserve the existing customer registration behaviour.
        await _authService.signOut();

        if (!mounted) {
          return;
        }

        _navigateToLogin(
          email: email,
          message: 'Account created successfully. Please sign in.',
        );
      }
    } on FirebaseAuthException catch (error) {
      _showError(_firebaseErrorMessage(error));
    } catch (error) {
      debugPrint('Registration error: $error');

      _showError(
        'Unable to complete registration. Please check your connection '
        'and try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Handles Google registration for either selected account type.
  Future<void> _registerWithGoogle() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await _authService.signInWithGoogle();

      final User? user = _authService.currentUser;

      if (user == null) {
        throw Exception('Google sign-in did not return a user.');
      }

      final String email = user.email ?? '';

      if (!_registerAsVendor) {
        // Preserve the original customer Google sign-up behaviour.
        await _authService.signOut();

        if (!mounted) {
          return;
        }

        _navigateToLogin(
          email: email,
          message: 'Google account is ready. Please sign in with Google.',
        );

        return;
      }

      // Do not create a second application for an existing vendor.
      final UserModel? profile = await _authService.getCurrentUserProfile();

      if (!mounted) {
        return;
      }

      if (profile != null && profile.role == UserRole.vendor) {
        _navigateToVendorDashboard(isPendingReview: false);
        return;
      }

      // A previous application may already exist for this account.
      final application = await _firestore
          .collection('vendorApplications')
          .doc(user.uid)
          .get();

      if (!mounted) {
        return;
      }

      if (application.exists) {
        _navigateToVendorDashboard(isPendingReview: true);
        return;
      }

      // New vendor application: collect business information.
      await _openVendorRegistration(user.uid);
    } on FirebaseAuthException catch (error) {
      _showError(_firebaseErrorMessage(error));
    } catch (error) {
      debugPrint('Google registration error: $error');

      _showError(
        'Google sign-up could not be completed. Please check your '
        'connection and Firebase configuration, then try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Opens the business form and submits its result to Firestore.
  Future<void> _openVendorRegistration(String uid) async {
    final Map<String, dynamic>? businessDetails = await Navigator.of(context)
        .push<Map<String, dynamic>>(
          MaterialPageRoute<Map<String, dynamic>>(
            builder: (context) {
              return const VendorBusinessRegistrationScreen();
            },
          ),
        );

    if (!mounted) {
      return;
    }

    // The user pressed Back or cancelled the business form.
    if (businessDetails == null) {
      await _authService.signOut();

      if (!mounted) {
        return;
      }

      _navigateToLogin(
        email: _emailController.text.trim(),
        message:
            'Your account has been created. Sign in again when you are '
            'ready to complete vendor registration.',
      );

      return;
    }

    // Check whether an application was already submitted for this account.
    final applicationReference = _firestore
        .collection('vendorApplications')
        .doc(uid);

    final existingApplication = await applicationReference.get();

    if (!mounted) {
      return;
    }

    if (existingApplication.exists) {
      _navigateToVendorDashboard(isPendingReview: true);
      return;
    }

    // Submit the business application.
    // The user remains a customer until a trusted approval process
    // changes the user's role.
    await applicationReference.set({
      'ownerUid': uid,
      'businessName': businessDetails['businessName'],
      'category': businessDetails['category'],
      'phoneNumber': businessDetails['phoneNumber'],
      'description': businessDetails['description'],
      'address': businessDetails['address'],
      'latitude': businessDetails['latitude'],
      'longitude': businessDetails['longitude'],
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) {
      return;
    }

    _navigateToVendorDashboard(isPendingReview: true);
  }

  // Sends the user to the existing login screen.
  void _navigateToLogin({required String email, required String message}) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) {
          return LoginScreen(initialEmail: email, registrationMessage: message);
        },
      ),
      (route) => false,
    );
  }

  // Opens the vendor dashboard after an application is submitted
  // or when an existing vendor signs in through this screen.
  void _navigateToVendorDashboard({required bool isPendingReview}) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) {
          return VendorDashboardScreen(isPendingReview: isPendingReview);
        },
      ),
      (route) => false,
    );
  }

  String _firebaseErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'email-already-in-use':
        return 'An account already exists with this email. Please sign in.';

      case 'weak-password':
        return 'Choose a stronger password with at least 6 characters.';

      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Authentication.';

      case 'network-request-failed':
        return 'Check your internet connection and try again.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'popup-closed-by-user':
        return 'The Google sign-in window was closed before completion.';

      case 'popup-blocked':
        return 'Your browser blocked the Google sign-in popup. Allow popups and try again.';

      case 'account-exists-with-different-credential':
        return 'This email already uses a different sign-in method. Try signing in with that method.';

      default:
        debugPrint(
          'Firebase registration error: ${error.code} - ${error.message}',
        );

        return 'Registration failed. Please try again.';
    }
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }

    setState(() {
      _errorMessage = message;
    });
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDCE5E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildAccountTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What would you like to do?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                selected: !_registerAsVendor,
                onSelected: _isLoading
                    ? null
                    : (selected) {
                        if (!selected) {
                          return;
                        }

                        setState(() {
                          _registerAsVendor = false;
                          _errorMessage = '';
                        });
                      },
                avatar: const Icon(Icons.luggage_outlined, size: 20),
                label: const Text('Customer'),
                showCheckmark: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ChoiceChip(
                selected: _registerAsVendor,
                onSelected: _isLoading
                    ? null
                    : (selected) {
                        if (!selected) {
                          return;
                        }

                        setState(() {
                          _registerAsVendor = true;
                          _errorMessage = '';
                        });
                      },
                avatar: const Icon(Icons.storefront_outlined, size: 20),
                label: const Text('Business'),
                showCheckmark: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _registerAsVendor
              ? 'Register your hotel, restaurant, homestay or travel business on TripMate.'
              : 'Create an account to explore destinations and plan your trips.',
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F8F6),
        title: const Text('Create Account'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 1,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.travel_explore_rounded,
                          size: 54,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Start your journey',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Create your TripMate account.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 24),

                        _buildAccountTypeSelector(),
                        const SizedBox(height: 24),

                        TextFormField(
                          controller: _nameController,
                          enabled: !_isLoading,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: _inputDecoration(
                            label: 'Full name',
                            icon: Icons.person_outline,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter your full name.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _emailController,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: _inputDecoration(
                            label: 'Email address',
                            icon: Icons.email_outlined,
                          ),
                          validator: (value) {
                            final String email = value?.trim() ?? '';

                            if (email.isEmpty) {
                              return 'Enter your email address.';
                            }

                            if (!email.contains('@') || !email.contains('.')) {
                              return 'Enter a valid email address.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _passwordController,
                          enabled: !_isLoading,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: _inputDecoration(
                            label: 'Password',
                            icon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.length < 6) {
                              return 'Use at least 6 characters.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _confirmPasswordController,
                          enabled: !_isLoading,
                          obscureText: _obscureConfirmPassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.newPassword],
                          onFieldSubmitted: (_) {
                            if (!_isLoading) {
                              _register();
                            }
                          },
                          decoration: _inputDecoration(
                            label: 'Confirm password',
                            icon: Icons.lock_reset_outlined,
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirmPassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _obscureConfirmPassword =
                                            !_obscureConfirmPassword;
                                      });
                                    },
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value != _passwordController.text) {
                              return 'Passwords do not match.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        if (_errorMessage.isNotEmpty) ...[
                          Text(
                            _errorMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _registerAsVendor
                                        ? 'Continue to Business Details'
                                        : 'Create Account',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'OR',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 18),

                        OutlinedButton(
                          onPressed: _isLoading ? null : _registerWithGoogle,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            foregroundColor: Colors.black87,
                            side: const BorderSide(color: Color(0xFFDCE5E0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.network(
                                'https://www.google.com/images/branding/googleg/1x/googleg_standard_color_128dp.png',
                                width: 22,
                                height: 22,
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Center(
                                      child: Text(
                                        'G',
                                        style: TextStyle(
                                          color: Color(0xFF4285F4),
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _registerAsVendor
                                    ? 'Continue with Google'
                                    : 'Sign up with Google',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Already have an account? '),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute<void>(
                                          builder: (context) {
                                            return const LoginScreen();
                                          },
                                        ),
                                      );
                                    },
                              child: const Text('Sign In'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
