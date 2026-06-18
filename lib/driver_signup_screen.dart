import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'screens/driver_dashboard_screen.dart';
import 'screens/email_verification_screen.dart';

class DriverSignUpScreen extends StatefulWidget {
  const DriverSignUpScreen({super.key});

  @override
  State<DriverSignUpScreen> createState() => _DriverSignUpScreenState();
}

class _DriverSignUpScreenState extends State<DriverSignUpScreen> {
  // Colors inspired from your Figma UI
  final Color primaryColor = const Color(0xFFFFA500); // orange button
  final Color backgroundColor = const Color(0xFFF5F5F5); // light grey bg
  final Color cardColor = Colors.white;
  final Color hintTextColor = const Color(0xFFB0B0B0);
  final Color textColor = const Color(0xFF333333);

  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  // For web, you need to provide the web client ID from Firebase Console
  // Get it from: Firebase Console > Project Settings > Your apps > Web app > OAuth client ID
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Web client ID - Replace with your actual web client ID from Firebase Console
    // For now, this will work on Android/iOS. For web, you need to add the client ID
    clientId: kIsWeb 
        ? '359428998947-urpas71cu2rsjkkmduocp5sc1efvhdri.apps.googleusercontent.com' // Web client ID from google-services.json
        : null, // Android/iOS don't need clientId
  );

  // Controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _vehicleController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
  TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _onSignUpPressed() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final vehicle = _vehicleController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);

    try {
      // 1) Firebase Auth: create user
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = credential.user!;
      final uid = user.uid;

      // 2) Send email verification
      await user.sendEmailVerification();
      
      if (!mounted) return;

      // 3) Firestore: create driver profile (but mark as unverified)
      await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
        'email': email,
        'phone': phone,
        'vehicle_number': vehicle,
        'email_verified': false, // Track verification status
        'created_at': FieldValue.serverTimestamp(),
        'is_active': false, // Don't activate until email is verified
      });

      if (!mounted) return;

      // 4) Show verification screen instead of going to dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EmailVerificationScreen(
            email: email,
            userId: uid,
          ),
        ),
      );

    } on FirebaseAuthException catch (e) {
      String message = 'Something went wrong';

      if (e.code == 'email-already-in-use') {
        // Check if this email exists in Firestore and is unverified
        try {
          // Query Firestore to find driver with this email
          final driversQuery = await FirebaseFirestore.instance
              .collection('drivers')
              .where('email', isEqualTo: email.toLowerCase())
              .limit(1)
              .get();
          
          if (driversQuery.docs.isNotEmpty) {
            final driverData = driversQuery.docs.first.data();
            final emailVerified = driverData['email_verified'] ?? false;
            
            if (!emailVerified) {
              // Account exists but not verified
              message = 'This email is registered but not verified. Please check your email inbox/spam folder and verify your account. You can also use "Resend Verification" on the login screen.';
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('⚠️ $message'),
                    duration: const Duration(seconds: 6),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
              return;
            } else {
              message = 'This email is already registered and verified. Please login instead.';
            }
          } else {
            message = 'This email is already registered. Please login instead.';
          }
        } catch (queryError) {
          // If query fails, use default message
          message = 'This email is already registered. Please login instead.';
        }
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address';
      } else if (e.code == 'weak-password') {
        message = 'Password is too weak';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ $message')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;

    // Login form content
    Widget signupForm = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isDesktop) ...[
          const SizedBox(height: 12),
          // Back arrow (only on mobile)
          IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.arrow_back_ios_new),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(height: 24),
        ],

        // Title
        Text(
          'Sign Up for Free',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),

        const SizedBox(height: 32),

              // Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Email
                    _buildTextField(
                      controller: _emailController,
                      hintText: 'Your Email Address',
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter email';
                        }
                        
                        final email = value.trim().toLowerCase();
                        
                        // Proper email validation regex
                        final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                        
                        if (!emailRegex.hasMatch(email)) {
                          return 'Please enter a valid email address';
                        }
                        
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Phone Number
                    _buildTextField(
                      controller: _phoneController,
                      hintText: 'Your Phone Number',
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter phone number';
                        }

                        final phone = value.trim();

                        // Pakistani number: 03XXXXXXXXX or +923XXXXXXXXX
                        final pattern = r'^(?:\+92|0)?3[0-9]{9}$';
                        final regExp = RegExp(pattern);

                        if (!regExp.hasMatch(phone)) {
                          return 'Enter a valid Pakistani number (e.g. 03XXXXXXXXX)';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Vehicle Number
                    _buildTextField(
                      controller: _vehicleController,
                      hintText: 'Your Vehicle Number',
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your vehicle number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password
                    _buildTextField(
                      controller: _passwordController,
                      hintText: 'Your Password',
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 20,
                          color: hintTextColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter password';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password
                    _buildTextField(
                      controller: _confirmPasswordController,
                      hintText: 'Your Confirm Password',
                      obscureText: _obscureConfirmPassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 20,
                          color: hintTextColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword =
                            !_obscureConfirmPassword;
                          });
                        },
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm password';
                        }
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Sign Up button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onSignUpPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                            AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                            : const Text(
                          'Sign Up',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Or sign up with
              Center(
                child: Text(
                  'or Sign Up with',
                  style: TextStyle(
                    color: hintTextColor,
                    fontSize: 13,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Google Sign-In Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _signUpWithGoogle,
                  icon: const Icon(Icons.g_mobiledata, color: Color(0xFF333333)),
                  label: const Text(
                    'Sign Up with Google',
                    style: TextStyle(
                      color: Color(0xFF333333),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),

        const SizedBox(height: 32),

        // Already have account
        Center(
          child: RichText(
            text: TextSpan(
              text: 'Already have an account? ',
              style: TextStyle(
                color: hintTextColor,
                fontSize: 13,
              ),
              children: [
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Sign In',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: isDesktop
            ? Center(
                child: SingleChildScrollView(
                  child: Container(
                    width: 400,
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: signupForm,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: signupForm,
              ),
      ),
    );
  }

  Future<void> _signUpWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) return;

      final uid = user.uid;

      // Check if user already exists
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .get();

      if (driverDoc.exists) {
        // User already exists, just navigate to dashboard
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverDashboardScreen(),
          ),
        );
        return;
      }

      // Show dialog to collect vehicle number and date of birth
      if (!mounted) return;
      final result = await _showAdditionalInfoDialog(
        context,
        email: user.email ?? '',
        phone: user.phoneNumber ?? '',
      );

      if (result != null) {
        // Create driver profile with Google account info + additional info
        await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
          'email': user.email ?? '',
          'phone': result['phone'] ?? user.phoneNumber ?? '',
          'vehicle_numbers': [result['vehicle_number']],
          'date_of_birth': result['date_of_birth'] ?? '',
          'created_at': FieldValue.serverTimestamp(),
          'is_active': true,
        });

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const DriverDashboardScreen(),
            ),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Account created successfully!')),
          );
        }
      } else {
        // User cancelled, sign them out
        await FirebaseAuth.instance.signOut();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-Up failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<Map<String, String>?> _showAdditionalInfoDialog(
    BuildContext context, {
    required String email,
    required String phone,
  }) async {
    final vehicleController = TextEditingController();
    DateTime? selectedDate;

    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Additional Information'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: vehicleController,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Number *',
                        border: OutlineInputBorder(),
                        hintText: 'Enter your vehicle number',
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now()
                              .subtract(const Duration(days: 365 * 18)),
                          firstDate: DateTime(1950),
                          lastDate: DateTime.now()
                              .subtract(const Duration(days: 365 * 18)),
                        );
                        if (picked != null) {
                          setState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedDate != null
                                  ? DateFormat('yyyy-MM-dd').format(selectedDate!)
                                  : 'Date of Birth *',
                              style: TextStyle(
                                color: selectedDate != null
                                    ? Colors.black
                                    : Colors.grey,
                              ),
                            ),
                            const Icon(Icons.calendar_today),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (vehicleController.text.trim().isEmpty ||
                        selectedDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please fill all required fields'),
                        ),
                      );
                      return;
                    }
                    Navigator.of(dialogContext).pop({
                      'vehicle_number': vehicleController.text.trim(),
                      'date_of_birth': DateFormat('yyyy-MM-dd').format(selectedDate!),
                      'phone': phone,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: InputBorder.none,
          hintText: hintText,
          hintStyle: TextStyle(
            color: hintTextColor,
            fontSize: 14,
          ),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

}
