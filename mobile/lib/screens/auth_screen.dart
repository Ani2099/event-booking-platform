import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../services/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/custom_text_field.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isLogin = true;
  String _selectedRole = 'USER';

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final creds = await ApiService.getCredentials();
    if (creds['email'] != null && creds['password'] != null) {
      setState(() {
        _emailController.text = creds['email']!;
        _passwordController.text = creds['password']!;
      });
    }
  }

  void _forgotPassword() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email address to reset password'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset Password', style: TextStyle(color: Colors.white, fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        content: Text('Do you want to send a password reset code to $email?', style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final res = await http.post(
                  Uri.parse('${ApiService.baseUrl}/auth/reset-password'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({'email': email, 'password': 'newSecurePassword2026'}),
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password reset successfully to default: "newSecurePassword2026". Check email.'), backgroundColor: AppTheme.success),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to reset password. User not found.'), backgroundColor: AppTheme.danger),
                  );
                }
              }
            },
            child: const Text('Reset', style: TextStyle(color: AppTheme.accentPurple)),
          ),
        ],
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      if (_isLogin) {
        await auth.login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        await auth.signup(
          _nameController.text.trim(),
          _emailController.text.trim(),
          _passwordController.text.trim(),
          _selectedRole,
        );
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Background
          Container(
            height: size.height,
            width: size.width,
            decoration: const BoxDecoration(gradient: AppTheme.gradDark),
          ),
          // Glow Circles
          Positioned(
            top: -50,
            left: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.gradGlow(const Offset(-0.3, -0.3)),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.gradGlow(const Offset(0.3, 0.3)),
              ),
            ),
          ),
          // Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: size.height - 100),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Header
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: AppTheme.bgCard,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.confirmation_number_outlined,
                              size: 40,
                              color: AppTheme.accentBlue,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _isLogin ? 'Welcome Back' : 'Create Account',
                            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                  fontFamily: 'Outfit',
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isLogin
                                ? 'Sign in to access your booked passes'
                                : 'Join Epic Pass to explore live experiences',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    // Form Glass Card
                    GlassContainer(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(24.0),
                      borderOpacity: 0.12,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!_isLogin)
                              CustomTextField(
                                labelText: 'Full Name',
                                hintText: 'Enter your name',
                                prefixIcon: Icons.person_outline,
                                controller: _nameController,
                                validator: (val) => val == null || val.isEmpty
                                    ? 'Name is required'
                                    : null,
                              ),
                            CustomTextField(
                              labelText: 'Email Address',
                              hintText: 'name@example.com',
                              prefixIcon: Icons.email_outlined,
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              validator: (val) {
                                if (val == null || val.isEmpty) return 'Email is required';
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(val)) {
                                  return 'Enter a valid email';
                                }
                                return null;
                              },
                            ),
                            CustomTextField(
                              labelText: 'Password',
                              hintText: 'Enter password',
                              prefixIcon: Icons.lock_outline,
                              controller: _passwordController,
                              obscureText: true,
                              validator: (val) => val == null || val.length < 6
                                  ? 'Password must be at least 6 characters'
                                  : null,
                            ),
                            if (!_isLogin) ...[
                              const Padding(
                                padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
                                child: Text(
                                  'Register As',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildRoleButton('USER', 'User'),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildRoleButton('ORGANIZER', 'Organizer'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                            ],
                            const SizedBox(height: 8),
                            if (_isLogin) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      SizedBox(
                                        height: 24,
                                        width: 24,
                                        child: Checkbox(
                                          value: auth.rememberMe,
                                          activeColor: AppTheme.accentPurple,
                                          onChanged: (val) {
                                            if (val != null) auth.setRememberMe(val);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text('Remember Me', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: _forgotPassword,
                                    child: const Text('Forgot Password?', style: TextStyle(color: AppTheme.accentBlue, fontSize: 13)),
                                  )
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],
                            auth.isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentPurple),
                                    ),
                                  )
                                : Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: AppTheme.gradPrimary,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppTheme.accentPurple.withOpacity(0.3),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: ElevatedButton(
                                            onPressed: _submit,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.transparent,
                                              foregroundColor: Colors.white,
                                              shadowColor: Colors.transparent,
                                              padding: const EdgeInsets.symmetric(vertical: 14.0),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                            ),
                                            child: Text(
                                              _isLogin ? 'Sign In' : 'Sign Up',
                                              style: const TextStyle(
                                                fontFamily: 'Outfit',
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_isLogin) ...[
                                        const SizedBox(width: 12),
                                        Container(
                                          decoration: BoxDecoration(
                                            color: AppTheme.accentPurple.withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppTheme.accentPurple.withOpacity(0.3)),
                                          ),
                                          child: IconButton(
                                            icon: const Icon(Icons.fingerprint, color: AppTheme.accentBlue, size: 28),
                                            onPressed: () async {
                                              final success = await auth.authenticateBiometrically();
                                              if (success && mounted) {
                                                Navigator.of(context).pushReplacement(
                                                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                                                );
                                              } else if (mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('Biometric auth failed or credentials not saved.'), backgroundColor: AppTheme.danger),
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                      ]
                                    ],
                                  ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Toggle Mode
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isLogin ? "Don't have an account? " : "Already have an account? ",
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isLogin = !_isLogin;
                            });
                          },
                          child: Text(
                            _isLogin ? 'Sign Up' : 'Sign In',
                            style: const TextStyle(
                              color: AppTheme.accentBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleButton(String role, String label) {
    final isSelected = _selectedRole == role;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        borderRadius: 10.0,
        color: isSelected
            ? AppTheme.accentPurple.withOpacity(0.15)
            : Colors.black.withOpacity(0.2),
        borderOpacity: isSelected ? 0.3 : 0.08,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? AppTheme.accentPurple : AppTheme.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
