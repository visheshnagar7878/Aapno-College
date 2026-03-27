import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'main_screen.dart';
import '../app_theme.dart';
import 'login_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _collegeController = TextEditingController();

  // ✅ Fixed: Make nullable initially and set proper default
  String? _selectedRole; // Start with null
  String? _selectedDepartment; // ✅ Added department selection
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _acceptTerms = false;

  // Role-based access codes
  final Map<String, String> _roleCodes = {
    "authority": "AUTH2025",
    "moderator": "MOD2025",
  };

  // ✅ Added department list
  final List<String> _departments = [
    "Computer Science",
    "Information Technology", 
    "Electronics & Communication",
    "Mechanical Engineering",
    "Civil Engineering",
    "Electrical Engineering",
    "Chemical Engineering",
    "Biotechnology",
    "Business Administration",
    "Commerce",
    "Arts & Humanities",
    "Science",
    "Mathematics",
    "Physics",
    "Chemistry",
    "Other"
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _codeController.dispose();
    _collegeController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      _showErrorSnackBar("Please accept the terms and conditions");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      final enteredCode = _codeController.text.trim();
      final college = _collegeController.text.trim();

      // Validate role selection
      if (_selectedRole == null) {
        _showErrorSnackBar("Please select a role");
        setState(() => _isLoading = false);
        return;
      }

      // ✅ Validate department selection
      if (_selectedDepartment == null) {
        _showErrorSnackBar("Please select a department");
        setState(() => _isLoading = false);
        return;
      }

      // Validate role-specific access codes
      if (_selectedRole != "student") {
        final requiredCode = _roleCodes[_selectedRole!];
        if (requiredCode == null || enteredCode != requiredCode) {
          _showErrorSnackBar("Invalid ${_selectedRole!.toUpperCase()} access code");
          setState(() => _isLoading = false);
          return;
        }
      }

      // ✅ Enhanced: Check username uniqueness across ALL roles (case-insensitive)
      final usernameCheck = await FirebaseFirestore.instance
          .collection('users')
          .where('name', isEqualTo: name)
          .get();

      if (usernameCheck.docs.isNotEmpty) {
        // ✅ Check if any user with this name exists regardless of role
        bool nameExists = false;
        for (var doc in usernameCheck.docs) {
          final userData = doc.data();
          if (userData['name'].toString().toLowerCase() == name.toLowerCase()) {
            nameExists = true;
            break;
          }
        }
        
        if (nameExists) {
          _showErrorSnackBar("Username '$name' is already taken. Please choose another name.");
          setState(() => _isLoading = false);
          return;
        }
      }

      // ✅ Additional check: Case-insensitive username search
      final caseInsensitiveCheck = await FirebaseFirestore.instance
          .collection('users')
          .get();

      bool usernameConflict = false;
      for (var doc in caseInsensitiveCheck.docs) {
        final userData = doc.data();
        if (userData['name'].toString().toLowerCase() == name.toLowerCase()) {
          usernameConflict = true;
          break;
        }
      }

      if (usernameConflict) {
        _showErrorSnackBar("A user with this name already exists. Please choose a different name.");
        setState(() => _isLoading = false);
        return;
      }

      // Create Firebase Auth user
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user!;
      await user.updateDisplayName(name);

      // ✅ Create user document with department field
      final userData = {
        'uid': user.uid,
        'name': name,
        'email': email,
        'role': _selectedRole!,
        'department': _selectedDepartment!, // ✅ Added department field
        'college': college.isEmpty ? "Not specified" : college,
        'createdAt': FieldValue.serverTimestamp(),
        'profilePicture': "",
        'isActive': true, // ✅ Added active status
        'lastLogin': FieldValue.serverTimestamp(), // ✅ Added last login tracking
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(userData);

      if (mounted) {
        _showSuccessSnackBar("Account created successfully! Welcome to आपणो College!");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = _getAuthErrorMessage(e.code);
      _showErrorSnackBar(message);
    } catch (e) {
      _showErrorSnackBar("An unexpected error occurred. Please try again.");
      print("Signup Error: $e"); // ✅ Added error logging for debugging
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please use a different email or try logging in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters with letters, numbers, and symbols.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Registration failed. Please try again.';
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    bool hasToggle = false,
    VoidCallback? onToggle,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: AppTheme.lightTheme.primaryColor),
        labelText: label,
        hintText: hint,
        suffixIcon: hasToggle
            ? IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: onToggle,
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.lightTheme.primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
    );
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (value.trim().length > 50) {
      return 'Name must be less than 50 characters';
    }
    // ✅ Added: Check for special characters
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value.trim())) {
      return 'Name can only contain letters and spaces';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'(?=.*[a-z])').hasMatch(value)) {
      return 'Password must contain at least one lowercase letter';
    }
    if (!RegExp(r'(?=.*[A-Z])').hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!RegExp(r'(?=.*\d)').hasMatch(value)) {
      return 'Password must contain at least one number';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  String? _validateAccessCode(String? value) {
    if (_selectedRole == "student") return null;
    if (value == null || value.trim().isEmpty) {
      return '${_selectedRole!.toUpperCase()} code is required';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.lightTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Header Section
                Column(
                  children: [
                    Hero(
                      tag: "logo",
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: theme.primaryColor.withOpacity(0.2),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Image.asset("assets/logo.png", height: 80),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Create Account",
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Join आपणो College community",
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                // Form Fields
                _buildTextField(
                  controller: _nameController,
                  label: "Full Name",
                  hint: "Enter your full name",
                  icon: Icons.person_outline,
                  validator: _validateName,
                ),
                const SizedBox(height: 20),

                _buildTextField(
                  controller: _emailController,
                  label: "Email Address",
                  hint: "Enter your email",
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                const SizedBox(height: 20),

                _buildTextField(
                  controller: _passwordController,
                  label: "Password",
                  hint: "Create a strong password",
                  icon: Icons.lock_outline,
                  obscure: !_isPasswordVisible,
                  hasToggle: true,
                  onToggle: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                  validator: _validatePassword,
                ),
                const SizedBox(height: 20),

                _buildTextField(
                  controller: _confirmPasswordController,
                  label: "Confirm Password",
                  hint: "Re-enter your password",
                  icon: Icons.lock_outline,
                  obscure: !_isConfirmPasswordVisible,
                  hasToggle: true,
                  onToggle: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                  validator: _validateConfirmPassword,
                ),
                const SizedBox(height: 20),

                _buildTextField(
                  controller: _collegeController,
                  label: "College Name (Optional)",
                  hint: "Enter your college name",
                  icon: Icons.school_outlined,
                ),
                const SizedBox(height: 20),

                // Role Selection Dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedRole,
                  hint: Text(
                    "Select your role",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  items: const [
                    DropdownMenuItem(value: "student", child: Text("Student")),
                    DropdownMenuItem(value: "authority", child: Text("Authority")),
                    DropdownMenuItem(value: "moderator", child: Text("Moderator")),
                  ],
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedRole = newValue;
                      _codeController.clear();
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a role';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                    labelText: "Select Role",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppTheme.lightTheme.primaryColor, width: 2),
                    ),
                  ),
                  isExpanded: true,
                ),

                const SizedBox(height: 20),

                // ✅ Department Selection Dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedDepartment,
                  hint: Text(
                    "Select your department",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  items: _departments.map((String department) {
                    return DropdownMenuItem<String>(
                      value: department,
                      child: Text(department),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedDepartment = newValue;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a department';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.business_outlined,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                    labelText: "Select Department",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppTheme.lightTheme.primaryColor, width: 2),
                    ),
                  ),
                  isExpanded: true,
                  menuMaxHeight: 200, // ✅ Added scrollable dropdown
                ),

                // Access Code Field (for non-students)
                if (_selectedRole != null && _selectedRole != "student") ...[
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _codeController,
                    label: "${_selectedRole!.toUpperCase()} Access Code",
                    hint: "Enter the access code",
                    icon: Icons.key,
                    obscure: true,
                    validator: _validateAccessCode,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Access code is required for ${_selectedRole!} registration. Contact admin if you don't have one.",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Terms and Conditions
                Row(
                  children: [
                    Checkbox(
                      value: _acceptTerms,
                      onChanged: (value) => setState(() => _acceptTerms = value!),
                      activeColor: theme.primaryColor,
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _acceptTerms = !_acceptTerms),
                        child: Text.rich(
                          TextSpan(
                            text: "I agree to the ",
                            style: const TextStyle(fontSize: 14),
                            children: [
                              TextSpan(
                                text: "Terms of Service",
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const TextSpan(text: " and "),
                              TextSpan(
                                text: "Privacy Policy",
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Sign Up Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            "Create Account",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                // Login Link
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    child: Text.rich(
                      TextSpan(
                        text: "Already have an account? ",
                        style: theme.textTheme.bodyMedium,
                        children: [
                          TextSpan(
                            text: "Sign In",
                            style: TextStyle(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
