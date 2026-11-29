import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';

/// Student login / sign up.
///
/// Sign up: name + email + password -> 4-digit email code ->
/// Firebase account -> student profile on the backend.
///
/// Pops with `true` once a student is logged in, so the caller
/// (e.g. "Write a review") can continue.
class StudentAuthScreen extends StatefulWidget {
  const StudentAuthScreen({super.key});

  @override
  State<StudentAuthScreen> createState() => _StudentAuthScreenState();
}

class _StudentAuthScreenState extends State<StudentAuthScreen> {
  static const teal = Color(0xFF0F766E);
  static const bgGrey = Color(0xFFF1F5F9);

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final codeController = TextEditingController();

  bool isLogin = true;
  bool codeSent = false;
  bool isLoading = false;
  bool obscurePassword = true;

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void setLoading(bool value) {
    if (mounted) setState(() => isLoading = value);
  }

  bool validEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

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

    setLoading(true);

    try {
      // A provider may be logged in on this phone: switch accounts
      if (_auth.currentUser != null) {
        await _auth.signOut();
      }

      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      var profile = await ApiService.getStudentProfile();

      // Account created but profile step didn't finish last time
      if (profile == null) {
        final name = _auth.currentUser?.displayName ?? "";
        if (name.isNotEmpty) {
          final result = await ApiService.registerStudent(name);
          if (result["success"] == true) {
            profile = await ApiService.getStudentProfile();
          }
        }
      }

      if (profile == null) {
        await _auth.signOut();
        showMessage("This is not a student account. Please sign up as a student.");
        setLoading(false);
        return;
      }

      showMessage("Welcome, ${profile["name"]}");
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? "Login failed");
      setLoading(false);
    } catch (e) {
      showMessage("Something went wrong");
      setLoading(false);
    }
  }

  // ======================================================
  // SIGN UP: STEP 1 - SEND CODE
  // ======================================================

  Future<void> sendCode() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (name.length < 2) {
      showMessage("Please enter your name");
      return;
    }
    if (!validEmail(email)) {
      showMessage("Please enter a valid email address");
      return;
    }
    if (password.length < 6) {
      showMessage("Password must be at least 6 characters");
      return;
    }

    setLoading(true);
    final result = await ApiService.sendCode(email);
    setLoading(false);

    if (result["success"] == true) {
      setState(() => codeSent = true);
      showMessage("Verification code sent to your email");
    } else {
      showMessage(result["message"] ?? "Could not send code");
    }
  }

  // ======================================================
  // SIGN UP: STEP 2 - VERIFY CODE + CREATE ACCOUNT
  // ======================================================

  Future<void> verifyAndSignUp() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final code = codeController.text.trim();

    if (code.length != 4) {
      showMessage("Verification code must be 4 digits");
      return;
    }

    setLoading(true);

    try {
      final verified = await ApiService.verifyCode(email, code);

      if (verified["success"] != true) {
        showMessage(verified["message"] ?? "Invalid verification code");
        setLoading(false);
        return;
      }

      if (_auth.currentUser != null) {
        await _auth.signOut();
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);

      final result = await ApiService.registerStudent(name);

      if (result["success"] != true) {
        // Don't leave a half-created account behind
        await credential.user?.delete();
        showMessage(result["message"] ?? "Could not create student account");
        setLoading(false);
        return;
      }

      showMessage("Student account created");
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      showMessage(
        e.code == "email-already-in-use"
            ? "This email already has an account. Please log in."
            : (e.message ?? "Could not create account"),
      );
      setLoading(false);
    } catch (e) {
      showMessage("Something went wrong");
      setLoading(false);
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();
    if (!validEmail(email)) {
      showMessage("Enter your email first");
      return;
    }
    try {
      await _auth.sendPasswordResetEmail(email: email);
      showMessage("Password reset email sent");
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? "Could not send reset email");
    }
  }

  // ======================================================
  // UI
  // ======================================================

  InputDecoration fieldDecoration(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      counterText: "",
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

  @override
  Widget build(BuildContext context) {
    final title = isLogin
        ? "Student Login"
        : (codeSent ? "Verify your email" : "Create Student Account");

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Student Account"),
        backgroundColor: teal,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Icon(Icons.school_rounded, size: 64, color: teal),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isLogin
                    ? "Log in to write reviews for hostels"
                    : (codeSent
                        ? "Enter the 4-digit code sent to ${emailController.text.trim()}"
                        : "Students can rate and review hostels"),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),

              if (!isLogin && !codeSent) ...[
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 50,
                  decoration: fieldDecoration("Full name", Icons.person_outline),
                ),
                const SizedBox(height: 14),
              ],

              if (!codeSent) ...[
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: fieldDecoration("Email", Icons.email_outlined),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: fieldDecoration(
                    "Password",
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        obscurePassword ? Icons.visibility_off : Icons.visibility,
                        color: Colors.black45,
                      ),
                      onPressed: () =>
                          setState(() => obscurePassword = !obscurePassword),
                    ),
                  ),
                ),
              ],

              if (codeSent)
                TextField(
                  controller: codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, letterSpacing: 12),
                  decoration: fieldDecoration("Code", Icons.mark_email_read),
                ),

              if (isLogin)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading ? null : resetPassword,
                    child: const Text("Forgot password?"),
                  ),
                )
              else
                const SizedBox(height: 20),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : (isLogin
                          ? login
                          : (codeSent ? verifyAndSignUp : sendCode)),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isLogin
                              ? "Log In"
                              : (codeSent ? "Verify & Create Account" : "Send Code"),
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),

              if (codeSent)
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => setState(() {
                            codeSent = false;
                            codeController.clear();
                          }),
                  child: const Text("Change email / resend code"),
                ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: isLoading
                    ? null
                    : () => setState(() {
                          isLogin = !isLogin;
                          codeSent = false;
                          codeController.clear();
                        }),
                child: Text(
                  isLogin
                      ? "New student? Create an account"
                      : "Already have an account? Log in",
                  style: const TextStyle(color: teal),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    codeController.dispose();
    super.dispose();
  }
}
