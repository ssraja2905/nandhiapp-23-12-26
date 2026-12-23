import 'dart:async';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../theme/nandhi_theme.dart';
import '../../services/social_sign_in_service.dart';
import '../../utils/platform_bridge.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/brand_widgets.dart';
import '../../widgets/nandhi_motion_widgets.dart';
import '../../widgets/nandhi_dropin_motion.dart';
import '../../widgets/nandhi_auth_graphics.dart';

/// Login and registration screen supporting customer, workshop partner, and admin sign-in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  UserRole _selectedRole = UserRole.customer;
  bool _isSignUp = false;
  // Admin sign-in is not advertised to the public; long-press the logo to reveal it in release builds.
  bool _adminTabUnlocked = !kReleaseMode;
  bool _usePhoneOtp = false;
  bool _otpSent = false;
  bool _obscurePassword = true;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  String? _errorText;
  String? _infoText;

  final _nameCtrl = TextEditingController();
  final _workshopNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _workshopNameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startOtpCountdown() {
    _resendTimer?.cancel();
    setState(() {
      _otpSent = true;
      _resendSeconds = 60;
      _errorText = null;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  void _selectRoleTab(UserRole role) {
    setState(() {
      _selectedRole = role;
      if (role == UserRole.admin) {
        _usePhoneOtp = false;
        _isSignUp = false;
      }
      _errorText = null;
      _infoText = null;
      _otpSent = false;
      _resendTimer?.cancel();
      _resendSeconds = 0;
      _nameCtrl.clear();
      _workshopNameCtrl.clear();
      _emailCtrl.clear();
      _passCtrl.clear();
      _phoneCtrl.clear();
      _otpCtrl.clear();
    });
  }

  Future<void> _showForgotPasswordDialog(AuthViewModel authVm) async {
    final resetCtrl = TextEditingController(text: _emailCtrl.text.trim());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset_rounded, color: NandhiColors.nandhiRed),
            SizedBox(width: 8),
            Text('Reset Cloud Password', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your registered email address to receive a Firebase password reset link.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () async {
              final err = await authVm.resetPasswordAsync(resetCtrl.text);
              if (!mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                return;
              }
              Navigator.pop(ctx);
              setState(() => _infoText = 'Password reset link sent to ${resetCtrl.text.trim()}');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Reset link dispatched to ${resetCtrl.text.trim()}')),
              );
            },
            child: const Text('Send Reset Link', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    resetCtrl.dispose();
  }

  Future<void> _handleSubmit(AuthViewModel authVm) async {
    setState(() {
      _errorText = null;
      _infoText = null;
    });
    String? err;
    if (_usePhoneOtp) {
      if (!_otpSent) {
        final digits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length < 10) {
          setState(() => _errorText = 'Enter a valid 10-digit mobile number.');
          return;
        }
        err = await authVm.sendPhoneOtpAsync(_phoneCtrl.text);
        if (mounted) {
          if (err == null) {
            _otpCtrl.clear();
            _startOtpCountdown();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('SMS OTP sent via Google Firebase to +91 ${digits.substring(digits.length - 10)}'),
              ),
            );
          } else {
            setState(() => _errorText = err);
          }
        }
        return;
      }
      err = await authVm.verifyPhoneOtpAsync(
        phone: _phoneCtrl.text,
        otp: _otpCtrl.text,
        role: _selectedRole,
        name: _isSignUp ? _nameCtrl.text : null,
        workshopName: _selectedRole == UserRole.workshopPartner ? _workshopNameCtrl.text : null,
      );
    } else if (_isSignUp) {
      if (_selectedRole == UserRole.workshopPartner && _workshopNameCtrl.text.trim().length < 2) {
        setState(() => _errorText = 'Enter your Workshop / Service Center name.');
        return;
      }
      final signupPhoneDigits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (signupPhoneDigits.length < 10) {
        setState(() => _errorText = 'Enter a valid 10-digit mobile number.');
        return;
      }
      err = await authVm.signUpWithEmailAsync(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        password: _passCtrl.text,
        role: _selectedRole,
        workshopName: _selectedRole == UserRole.workshopPartner ? _workshopNameCtrl.text : null,
      );
      if (mounted && err == null && _selectedRole == UserRole.workshopPartner && authVm.lastSubmittedWorkshopRef != null) {
        final refNum = authVm.lastSubmittedWorkshopRef!;
        final regEmail = authVm.lastSubmittedWorkshopEmail ?? _emailCtrl.text.trim();
        final wsName = authVm.lastSubmittedWorkshopName ?? _workshopNameCtrl.text.trim();
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Text('Workshop Verification Submitted', style: TextStyle(fontWeight: FontWeight.w800)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      const Text('VERIFICATION REFERENCE NUMBER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      SelectableText(refNum, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: NandhiColors.nandhiRed)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('Workshop: $wsName', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'A confirmation email has been queued to $regEmail. Your workshop account is under Admin background verification and will go live on Firebase & Firestore after Admin approval.',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
            actions: [
              MotionElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: () {
                  authVm.clearSubmittedWorkshopRef();
                  Navigator.pop(ctx);
                },
                child: const Text('Got It', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
        if (mounted) {
          setState(() {
            _isSignUp = false;
            _infoText = 'Application $refNum submitted for Admin verification. Check $regEmail for updates.';
          });
        }
        return;
      }
    } else {
      err = await authVm.signInWithEmailAsync(
        email: _emailCtrl.text,
        password: _passCtrl.text,
        role: _selectedRole,
      );
    }
    if (mounted && err != null) {
      setState(() => _errorText = err);
    }
  }

  Future<void> _socialSignIn(AuthProvider provider) async {
    setState(() => _errorText = null);
    final authVm = context.read<AuthViewModel>();
    final err = await authVm.signInWithSocialAsync(provider, UserRole.customer);
    if (!mounted) return;
    if (err == 'PHONE_REQUIRED') {
      await _showMandatoryPhoneDialog(authVm);
      return;
    }
    if (err != null) setState(() => _errorText = err);
  }

  Future<void> _showMandatoryPhoneDialog(AuthViewModel authVm) async {
    final phoneCtrl = TextEditingController();
    String? dialogError;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Mobile Number Required',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Signed in as ${authVm.pendingSocialEmail.isNotEmpty ? authVm.pendingSocialEmail : "your account"}. Enter your 10-digit mobile number to save to your Cloud profile.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number (Required) *',
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone_android_rounded),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 6),
                Text(
                  dialogError!,
                  style: const TextStyle(
                    color: NandhiColors.nandhiRed,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: authVm.isLoading
                  ? null
                  : () async {
                      await authVm.cancelSocialPhoneBindingAsync();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              child: const Text('Cancel'),
            ),
            MotionElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: NandhiColors.nandhiRed,
                foregroundColor: Colors.white,
              ),
              onPressed: authVm.isLoading
                  ? null
                  : () async {
                      final saveErr = await authVm.completeSocialPhoneBindingAsync(phoneCtrl.text);
                      if (!ctx.mounted) return;
                      if (saveErr == null) {
                        Navigator.pop(ctx);
                      } else {
                        setModalState(() => dialogError = saveErr);
                      }
                    },
              child: const Text('Save & Continue', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    phoneCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final appVm = context.watch<AppViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: isDark ? NandhiColors.darkBackground : NandhiColors.canvasCoolGrey50,
      body: Stack(
        children: [
          // Animated automotive backdrop: drifting glows, road with streaming lane dashes, turning gears
          Positioned.fill(child: NandhiAuthBackdrop(isDark: isDark)),
          SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top bar: cloud sync status and theme toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const CloudSyncStatusPill(compact: false),
                      KotlinThemeToggleButton(
                        isDark: isDark,
                        onToggle: () => appVm.toggleDarkMode(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Brand logo with automotive gradient halo & tagline
                  Center(
                    child: GestureDetector(
                      onLongPress: () => setState(() => _adminTabUnlocked = true),
                      child: NandhiAnimatedLogoHalo(
                        isDark: isDark,
                        size: 136,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: SizedBox(
                            width: 100,
                            height: 100,
                            child: Image.asset(
                              'assets/images/nandhi_logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: const Color(0xFF0A0A0C),
                                child: const Icon(Icons.directions_car_filled, color: NandhiColors.nandhiRed, size: 54),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                        children: [
                          TextSpan(
                            text: 'Nandhi',
                            style: TextStyle(color: isDark ? Colors.white : NandhiColors.secondaryNavy),
                          ),
                          const TextSpan(
                            text: 'App',
                            style: TextStyle(color: NandhiColors.nandhiRed),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'EVERYTHING AUTOMOTIVE • ONE APP',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'DRIVE • CONNECT • GROW',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      color: NandhiColors.nandhiRed,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Main Auth Surface Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? NandhiColors.darkSurface : NandhiColors.canvasWhite,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isDark ? NandhiColors.darkOutline : NandhiColors.canvasCoolGrey200,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? 0.25 : 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Tab Pill Glide: Email Login vs Phone OTP (Admin = Email Only)
                        if (_selectedRole != UserRole.admin) ...[
                          NandhiGlideTabBar(
                            tabs: const ['Email Login', 'Phone OTP (SMS)'],
                            selectedIndex: _usePhoneOtp ? 1 : 0,
                            onSelect: (idx) => setState(() {
                              _usePhoneOtp = idx == 1;
                              _errorText = null;
                            }),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Select Access Role Horizontal FilterChips
                        const Text(
                          'Select Access Role',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _RoleAccessChip(
                                label: 'Customer',
                                icon: Icons.person_rounded,
                                selected: _selectedRole == UserRole.customer,
                                onTap: () => _selectRoleTab(UserRole.customer),
                              ),
                              const SizedBox(width: 8),
                              _RoleAccessChip(
                                label: 'Workshop Partner',
                                icon: Icons.build_rounded,
                                selected: _selectedRole == UserRole.workshopPartner,
                                onTap: () => _selectRoleTab(UserRole.workshopPartner),
                              ),
                              if (_adminTabUnlocked) ...[
                                const SizedBox(width: 8),
                                _RoleAccessChip(
                                  label: 'Admin',
                                  icon: Icons.admin_panel_settings_rounded,
                                  selected: _selectedRole == UserRole.admin,
                                  onTap: () => _selectRoleTab(UserRole.admin),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Sign In / Create Account Inline Switcher (Create Account removed for Admin)
                        if (!_usePhoneOtp && _selectedRole != UserRole.admin) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _SubModeChip(
                                  label: 'Sign In',
                                  selected: !_isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = false;
                                    _errorText = null;
                                    _infoText = null;
                                  }),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _SubModeChip(
                                  label: 'Create Account',
                                  selected: _isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = true;
                                    _errorText = null;
                                    _infoText = null;
                                    _nameCtrl.clear();
                                    _workshopNameCtrl.clear();
                                    _emailCtrl.clear();
                                    _passCtrl.clear();
                                    _phoneCtrl.clear();
                                  }),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ] else if (_selectedRole == UserRole.admin) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.verified_user_rounded, color: Color(0xFF7E22CE), size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Restricted Admin Portal: Sign in with authorized NandhiApp Admin credentials. Public account creation is disabled.',
                                    style: TextStyle(fontSize: 11.5, color: Color(0xFF581C87), fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        if (_isSignUp && _selectedRole != UserRole.admin) ...[
                          if (_selectedRole == UserRole.workshopPartner) ...[
                            TextField(
                              controller: _workshopNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Workshop / Service Center Name *',
                                prefixIcon: Icon(Icons.storefront_rounded),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: _selectedRole == UserRole.workshopPartner ? 'Owner / Manager Name *' : 'Full Name *',
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        if (!_usePhoneOtp) ...[
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                            ),
                          ),
                          if (_isSignUp) ...[
                            const SizedBox(height: 10),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Mobile Number (Required) *',
                                prefixText: '+91 ',
                                prefixIcon: Icon(Icons.phone_android_rounded),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          TextField(
                            controller: _passCtrl,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                              ),
                            ),
                          ),
                          if (!_isSignUp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _showForgotPasswordDialog(authVm),
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: NandhiColors.nandhiRed),
                                ),
                              ),
                            ),
                        ] else ...[
                          TextField(
                            controller: _phoneCtrl,
                            enabled: !_otpSent,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: '10-Digit Mobile Number',
                              prefixText: '+91 ',
                              prefixIcon: const Icon(Icons.phone_android_rounded),
                              suffixIcon: _otpSent
                                  ? TextButton(
                                      onPressed: () {
                                        authVm.clearPendingPhoneOtp();
                                        setState(() {
                                          _otpSent = false;
                                          _otpCtrl.clear();
                                          _resendTimer?.cancel();
                                        });
                                      },
                                      child: const Text('Change'),
                                    )
                                  : null,
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 10),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: 'Enter 6-Digit OTP',
                                prefixIcon: Icon(Icons.pin_rounded),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: _resendSeconds > 0
                                  ? Text(
                                      'Resend OTP in ${_resendSeconds}s',
                                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                    )
                                  : TextButton(
                                      onPressed: authVm.isLoading
                                          ? null
                                          : () async {
                                              final err = await authVm.sendPhoneOtpAsync(_phoneCtrl.text);
                                              if (!mounted) return;
                                              if (err == null) {
                                                _startOtpCountdown();
                                              } else {
                                                setState(() => _errorText = err);
                                              }
                                            },
                                      child: const Text('Resend OTP', style: TextStyle(fontWeight: FontWeight.w700)),
                                    ),
                            ),
                          ],
                        ],

                        if (_errorText != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: NandhiColors.errorRedBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: NandhiColors.errorRed.withOpacity(0.35)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: NandhiColors.errorRed, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorText!,
                                    style: const TextStyle(
                                      color: NandhiColors.errorRed,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (_infoText != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: NandhiColors.successGreenBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: NandhiColors.emeraldGreen.withOpacity(0.35)),
                            ),
                            child: Text(
                              _infoText!,
                              style: const TextStyle(
                                color: NandhiColors.successGreenDark,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),
                        authVm.isLoading
                            ? MotionElevatedButton(
                                onPressed: null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: NandhiColors.nandhiRed,
                                  minimumSize: const Size.fromHeight(50),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                child: const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                ),
                              )
                            : NandhiMagneticButton(
                                label: _usePhoneOtp
                                    ? (_otpSent ? 'Verify OTP & Continue' : 'Send 6-Digit SMS OTP')
                                    : (_isSignUp
                                        ? 'Create ${_selectedRole.display} Account'
                                        : 'Sign In as ${_selectedRole.display}'),
                                trailing: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                onPressed: () => _handleSubmit(authVm),
                              ),

                      ],
                    ),
                  ),
                  if (_selectedRole == UserRole.customer) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: const [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('OR CONTINUE WITH', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: MotionOutlinedButton.icon(
                        onPressed: context.watch<AuthViewModel>().isLoading
                            ? null
                            : () => _socialSignIn(AuthProvider.google),
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                        label: const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    if (SocialSignInService.appleAvailable) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: MotionFilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                          onPressed: context.watch<AuthViewModel>().isLoading
                              ? null
                              : () => _socialSignIn(AuthProvider.apple),
                          icon: const Icon(Icons.apple, size: 22),
                          label: const Text('Continue with Apple', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      TextButton(
                        onPressed: () => PlatformBridge.openUrl('https://www.nandhiapp.co.in/privacy'),
                        child: const Text('Privacy Policy', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: () => PlatformBridge.openUrl('https://www.nandhiapp.co.in/delete-account'),
                        child: const Text('Delete Account', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }
}

class _CrimsonPillTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _CrimsonPillTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? NandhiColors.nandhiRed : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? [BoxShadow(color: NandhiColors.nandhiRed.withOpacity(0.32), blurRadius: 8, offset: const Offset(0, 3))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleAccessChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleAccessChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? NandhiColors.nandhiRed.withOpacity(0.14)
              : (isDark ? NandhiColors.darkSurfaceVariant : NandhiColors.canvasCoolGrey100),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? NandhiColors.nandhiRed
                : (isDark ? NandhiColors.darkOutline : NandhiColors.canvasCoolGrey200),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? NandhiColors.nandhiRed : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? NandhiColors.nandhiRed : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubModeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer
              : (isDark ? NandhiColors.darkSurfaceVariant.withOpacity(0.5) : NandhiColors.canvasCoolGrey50),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : (isDark ? NandhiColors.darkOutline : NandhiColors.canvasCoolGrey200),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
