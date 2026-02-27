// This screen shows basic profile info and logout.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'change_password_page.dart';
import 'otp_verify_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);
  static const Color _borderColor = Color(0xFF334155);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;
  int? _lastUserId;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _displayNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _syncFromUser(AuthProvider authProvider) {
    final user = authProvider.user;
    _nameController.text = user?.name ?? '';
    _usernameController.text = user?.username ?? '';
    _displayNameController.text = user?.displayName ?? '';
    _phoneController.text = user?.phoneNumber ?? '';
    _emailController.text = user?.email ?? '';
  }

  Future<void> _saveProfile(AuthProvider authProvider) async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
    });

    try {
      await authProvider.updateUserInfo(
        name: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        displayName: _displayNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        email: _emailController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cập nhật hồ sơ thành công.')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    if (!_initialized || _lastUserId != user?.id) {
      _syncFromUser(authProvider);
      _lastUserId = user?.id;
      _initialized = true;
    }

    final displayName = user?.displayName ?? user?.name ?? 'Người học Kanji';
    final email = user?.email ?? 'unknown@email.com';
    final avatarUrl = user?.avatarUrl ?? '';
    final initials =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'K';

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 56),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _primaryColor,
                    Color(0xFF1F2937),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: const Color(0xFF38BDF8),
                    backgroundImage: avatarUrl.isNotEmpty
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: avatarUrl.isEmpty
                        ? Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 30,
                              color: Color(0xFF0B1020),
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    style: const TextStyle(color: Color(0xFFE5E7EB)),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: authProvider.isLoading
                        ? null
                        : () => _showAvatarDialog(context, avatarUrl),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Đổi URL ảnh đại diện'),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _ProfileCard(
                      title: 'Thông tin tài khoản',
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _ProfileField(
                              label: 'Họ tên',
                              controller: _nameController,
                            ),
                            _ProfileField(
                              label: 'Tên đăng nhập',
                              controller: _usernameController,
                            ),
                            _ProfileField(
                              label: 'Tên hiển thị',
                              controller: _displayNameController,
                            ),
                            _ProfileField(
                              label: 'Email',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            _ProfileField(
                              label: 'Số điện thoại',
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _saving
                                    ? null
                                    : () => _saveProfile(authProvider),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  _saving ? 'Đang lưu...' : 'Lưu thay đổi',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProfileCard(
                      title: 'Trạng thái',
                      child: Column(
                        children: [
                          _ProfileRow(
                            label: 'Đã xác minh',
                            value: user?.isVerified == true ? 'Có' : 'Không',
                          ),
                          _ProfileRow(
                            label: 'Hoạt động',
                            value: user?.isActive == true ? 'Có' : 'Không',
                          ),
                          _ProfileRow(
                            label: 'Nhà cung cấp',
                            value: user?.authProvider,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProfileCard(
                      title: 'Bảo mật',
                      child: Column(
                        children: [
                          if (user?.isVerified != true) ...[
                            _ProfileActionButton(
                              label: 'Xác minh email (OTP)',
                              onPressed: authProvider.isLoading
                                  ? null
                                  : () => _handleOtpRequest(
                                        context,
                                        authProvider,
                                        user?.email,
                                      ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          _ProfileActionButton(
                            label: 'Đổi mật khẩu',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ChangePasswordPage(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: authProvider.isLoading
                            ? null
                            : () => authProvider.logout(),
                        icon: const Icon(Icons.logout),
                        label: const Text('Đăng xuất'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showAvatarDialog(BuildContext context, String currentUrl) async {
  final controller = TextEditingController(text: currentUrl);
  final messenger = ScaffoldMessenger.of(context);

  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Cập nhật URL ảnh đại diện'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'URL ảnh đại diện',
            hintText: 'https://example.com/avatar.png',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              controller.text.trim(),
            ),
            child: const Text('Lưu'),
          ),
        ],
      );
    },
  );

  controller.dispose();

  if (result == null) return;
  if (result.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Vui lòng nhập URL ảnh đại diện.')),
    );
    return;
  }

  try {
    await context.read<AuthProvider>().updateAvatarUrl(result);
    messenger.showSnackBar(
      const SnackBar(content: Text('Cập nhật ảnh đại diện thành công.')),
    );
  } on Exception catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }
}

Future<void> _handleOtpRequest(
  BuildContext context,
  AuthProvider authProvider,
  String? email,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final safeEmail = email?.trim() ?? '';
  if (safeEmail.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Cần email để xác minh.')),
    );
    return;
  }

  try {
    await authProvider.requestOtp(email: safeEmail);
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OtpVerifyPage(email: safeEmail),
      ),
    );
  } on Exception catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(value?.isNotEmpty == true ? value! : '-'),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: const InputDecoration(
          labelText: '',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF334155)),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF0B1020), width: 2),
          ),
        ).copyWith(labelText: label),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Vui lòng nhập $label';
          }
          return null;
        },
      ),
    );
  }
}

class _ProfileActionButton extends StatelessWidget {
  const _ProfileActionButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
          side: const BorderSide(color: Color(0xFF0B1020)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF0B1020),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
