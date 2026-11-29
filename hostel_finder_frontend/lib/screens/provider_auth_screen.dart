import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/api_service.dart';
import 'package:http/http.dart' as http;

import 'provider_dashboard_screen.dart';

class ProviderAuthScreen extends StatefulWidget {
  const ProviderAuthScreen({super.key});

  @override
  State<ProviderAuthScreen> createState() => _ProviderAuthScreenState();
}

class _ProviderAuthScreenState extends State<ProviderAuthScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final codeController = TextEditingController();

  bool isLogin = true;
  bool isVerificationStep = false;
  bool isLoading = false;
  bool obscurePassword = true;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const teal = Color(0xFF0F766E);
  static const tealDark = Color(0xFF115E59);
  static const dark1 = Color(0xFF111827);
  static const bgGrey = Color(0xFFF1F5F9);

  // ======================================================
  // BACKEND URL
  // ======================================================

  // Android Emulator:
  static const String baseUrl = "https://hostel-finder-black-pi.vercel.app";

  // ======================================================
  // SHOW MESSAGE
  // ======================================================

  void showMessage(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
      ),
    );
  }

  // ======================================================
  // LOGIN
  // ======================================================

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage("Please enter email and password");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Student accounts can't use the provider dashboard
      if (await ApiService.getStudentProfile() != null) {
        await _auth.signOut();
        showMessage("This is a student account. Please use a provider account.");
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        return;
      }

      showMessage("Login Successful");

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ProviderDashboardScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? "Login failed");
    } catch (e) {
      showMessage("Something went wrong");
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  // ======================================================
  // SEND VERIFICATION CODE
  // ======================================================

  Future<void> sendVerificationCode() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage("Please enter email and password");
      return;
    }

    // Basic email validation
    final emailRegex =
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

    if (!emailRegex.hasMatch(email)) {
      showMessage("Please enter a valid email address");
      return;
    }

    if (password.length < 6) {
      showMessage("Password must be at least 6 characters");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/provider/send-code"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "email": email,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data["success"] == true) {
        showMessage("Verification code sent to your email");

        if (mounted) {
          setState(() {
            isVerificationStep = true;
          });
        }
      } else {
        showMessage(
          data["message"] ?? "Could not send verification code",
        );
      }
    } catch (e) {
      showMessage(
        "Could not connect to server. Make sure backend is running.",
      );
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  // ======================================================
  // VERIFY CODE AND CREATE FIREBASE ACCOUNT
  // ======================================================

  Future<void> verifyCodeAndSignUp() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final code = codeController.text.trim();

    if (code.isEmpty) {
      showMessage("Please enter the verification code");
      return;
    }

    if (code.length != 4) {
      showMessage("Verification code must be 4 digits");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // --------------------------------------------------
      // STEP 1: VERIFY CODE WITH BACKEND
      // --------------------------------------------------

      final response = await http.post(
        Uri.parse("$baseUrl/provider/verify-code"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "email": email,
          "code": code,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 ||
          data["success"] != true) {
        showMessage(
          data["message"] ?? "Invalid verification code",
        );

        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }

        return;
      }

      // --------------------------------------------------
      // STEP 2: EMAIL VERIFIED
      // --------------------------------------------------

      showMessage("Email verified successfully");

      // --------------------------------------------------
      // STEP 3: CREATE FIREBASE ACCOUNT
      // --------------------------------------------------

      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      showMessage("Provider account created successfully");

      // --------------------------------------------------
      // STEP 4: OPEN PROVIDER DASHBOARD
      // --------------------------------------------------

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ProviderDashboardScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? "Could not create account");
    } catch (e) {
      showMessage("Something went wrong");
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  // ======================================================
  // GO BACK TO EMAIL/PASSWORD STEP
  // ======================================================

  void goBackToSignUpDetails() {
    setState(() {
      isVerificationStep = false;
      codeController.clear();
    });
  }

  // ======================================================
  // DISPOSE
  // ======================================================

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    codeController.dispose();
    super.dispose();
  }

  // ======================================================
  // UI HELPERS
  // ======================================================

  InputDecoration fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Widget? suffix,
    bool hideCounter = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: hideCounter ? "" : null,
      prefixIcon: Icon(icon, color: Colors.black45),
      suffixIcon: suffix,
      filled: true,
      fillColor: bgGrey,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      labelStyle: const TextStyle(color: Colors.black54),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: teal, width: 1.5),
      ),
    );
  }

  Widget passwordField() {
    return TextField(
      controller: passwordController,
      obscureText: obscurePassword,
      decoration: fieldDecoration(
        label: "Password",
        icon: Icons.lock_outline,
        suffix: IconButton(
          icon: Icon(
            obscurePassword ? Icons.visibility : Icons.visibility_off,
            color: Colors.black45,
          ),
          onPressed: () {
            setState(() {
              obscurePassword = !obscurePassword;
            });
          },
        ),
      ),
    );
  }

  Widget primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: teal.withOpacity(0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  // Login / Sign up tab switch (same state change as old text button)
  Widget tabSwitch() {
    Widget tab(String label, bool loginTab) {
      final selected = isLogin == loginTab;

      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() {
              isLogin = loginTab;
              isVerificationStep = false;
              codeController.clear();
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? teal : Colors.black54,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          tab("Login", true),
          tab("Sign up", false),
        ],
      ),
    );
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: teal,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [teal, tealDark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [

              // ==================================================
              // HEADER
              // ==================================================

              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: teal,
                        size: 30,
                      ),
                    ),

                    const SizedBox(height: 14),

                    const Text(
                      "Hostel Owner Portal",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      isLogin
                          ? "Login to manage your hostels"
                          : isVerificationStep
                              ? "Verify your email address"
                              : "Create provider account",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // ==================================================
              // WHITE CARD
              // ==================================================

              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Column(
                      children: [

                        // TABS (hidden during verification, same as old switch)
                        if (!isVerificationStep) ...[
                          tabSwitch(),
                          const SizedBox(height: 24),
                        ],

                        // ==================================================
                        // LOGIN SCREEN
                        // ==================================================

                        if (isLogin) ...[
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: fieldDecoration(
                              label: "Email",
                              icon: Icons.email_outlined,
                            ),
                          ),

                          const SizedBox(height: 16),

                          passwordField(),

                          const SizedBox(height: 24),

                          primaryButton(
                            "Sign In to Dashboard",
                            isLoading ? null : login,
                          ),
                        ]

                        // ==================================================
                        // SIGN UP - EMAIL/PASSWORD SCREEN
                        // ==================================================

                        else if (!isVerificationStep) ...[
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: fieldDecoration(
                              label: "Gmail",
                              hint: "example@gmail.com",
                              icon: Icons.email_outlined,
                            ),
                          ),

                          const SizedBox(height: 16),

                          passwordField(),

                          const SizedBox(height: 24),

                          primaryButton(
                            "Next",
                            isLoading ? null : sendVerificationCode,
                          ),
                        ]

                        // ==================================================
                        // SIGN UP - VERIFICATION SCREEN
                        // ==================================================

                        else ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: teal.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.mark_email_read,
                              size: 40,
                              color: teal,
                            ),
                          ),

                          const SizedBox(height: 16),

                          const Text(
                            "Verify Your Email",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: dark1,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            "We sent a 4-digit verification code to:",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            emailController.text.trim(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: dark1,
                            ),
                          ),

                          const SizedBox(height: 22),

                          TextField(
                            controller: codeController,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8,
                            ),
                            decoration: fieldDecoration(
                              label: "Verification Code",
                              hint: "1234",
                              icon: Icons.verified_outlined,
                              hideCounter: true,
                            ),
                          ),

                          const SizedBox(height: 24),

                          primaryButton(
                            "Sign Up",
                            isLoading ? null : verifyCodeAndSignUp,
                          ),

                          const SizedBox(height: 10),

                          TextButton(
                            onPressed:
                                isLoading ? null : goBackToSignUpDetails,
                            child: const Text(
                              "Change Email or Password",
                              style: TextStyle(color: Colors.black54),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}