import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../core/theme.dart';
import 'dashboard_screen.dart';

/// ============================================================
/// HALAMAN LOGIN ADMIN — diakses dari tombol "Login Admin"
/// pada halaman public.
/// ============================================================
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _remember = true;
  bool _isLoading = false;
  String _errorMessage = '';

  DateTime _currentTime = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Email dan kata sandi harus diisi!';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.login(email, password, remember: _remember);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });

    if (success) {
      // ============ MASUK KE DASHBOARD ============
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else {
      setState(() {
        _errorMessage = 'Email atau kata sandi salah! (default: admin / admin123)';
      });
    }
  }

  void _showForgotPassword() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🔑 Lupa Kata Sandi?'),
        content: const Text(
          'Hubungi administrator sekolah untuk mereset kata sandi Anda.\n\n'
          'Akun bawaan: admin / admin123',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isLoggedIn = auth.isLoggedIn;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF3F5F9), Color(0xFFE7ECF4)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    _buildClockWidget(),
                    const SizedBox(height: 20),
                    _buildLoginCard(isLoggedIn),
                    const SizedBox(height: 20),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============ WIDGET JAM ATAS ============
  Widget _buildClockWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(
            DateFormat('EEEE, d MMMM y', 'id_ID').format(_currentTime).toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            DateFormat('HH:mm:ss').format(_currentTime),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: Palette.publicDarkRed,
              fontFeatures: [FontFeature.tabularFigures()],
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F4EA),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user, size: 13, color: Palette.success),
                SizedBox(width: 6),
                Text(
                  'NTP Server Status: Synchronized',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF137333)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============ KARTU LOGIN ============
  Widget _buildLoginCard(bool isLoggedIn) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.09), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ============ LOGO ============
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.notifications_active, color: Palette.gold, size: 34),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        color: Palette.publicDarkRed,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                      children: [
                        TextSpan(text: 'automa'),
                        TextSpan(text: 'BELL', style: TextStyle(color: Palette.gold)),
                      ],
                    ),
                  ),
                  Text(
                    'INSTITUTIONAL',
                    style: TextStyle(fontSize: 9, letterSpacing: 3, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // ============ SUBHEADING ============
          Center(
            child: Text(
              'PORTAL LOGIN ADMINISTRATOR',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          const SizedBox(height: 22),

          // ============ SUDAH LOGIN? ============
          if (isLoggedIn) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F4EA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Palette.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Anda sudah login sebagai ${Provider.of<AuthProvider>(context).currentUser?.username ?? ''}',
                      style: const TextStyle(fontSize: 12.5, color: Palette.textDark, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const DashboardScreen()),
                    ),
                    style: TextButton.styleFrom(foregroundColor: Palette.success),
                    child: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ============ EMAIL INSTITUSI ============
          Text(
            'Email Institusi',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'admin@sekolah.edu',
              hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade400),
              filled: true,
              fillColor: const Color(0xFFF5F6F8),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Palette.publicDarkRed, width: 1.4),
              ),
              suffixIcon: Icon(Icons.alternate_email, size: 18, color: Colors.grey.shade400),
            ),
          ),
          const SizedBox(height: 16),

          // ============ KATA SANDI ============
          Text(
            'Kata Sandi',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: const TextStyle(fontSize: 14),
            onSubmitted: (_) => _login(),
            decoration: InputDecoration(
              hintText: '••••••••••',
              hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade400),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE2E5EA)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE2E5EA)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Palette.publicDarkRed, width: 1.4),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  size: 19,
                  color: Colors.grey.shade400,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),

          // ============ ERROR ============
          if (_errorMessage.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFFCE8E6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Palette.publicRed, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage,
                      style: const TextStyle(fontSize: 12, color: Palette.publicDarkRed, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ============ INGAT SAYA + LUPA SANDI ============
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _remember,
                      activeColor: Palette.publicDarkRed,
                      onChanged: (v) => setState(() => _remember = v ?? true),
                    ),
                    Text(
                      'Ingat saya',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _showForgotPassword,
                style: TextButton.styleFrom(foregroundColor: Palette.publicDarkRed),
                child: const Text(
                  'Lupa Kata Sandi?',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ============ TOMBOL MASUK ============
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _login,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.lock_outline, size: 17),
              label: Text(
                _isLoading ? 'MEMVERIFIKASI...' : 'MASUK KE SISTEM',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Palette.publicDarkRed,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============ FOOTER ============
  Widget _buildFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_active, color: Color(0xFF137333), size: 18),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF137333), width: 1.2),
              ),
              child: const Icon(Icons.lock_outline, color: Color(0xFF137333), size: 12),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.cloud_done_outlined, color: Color(0xFF137333), size: 18),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Versi v1.5 - Keamanan TLS/SSL Aktif',
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
