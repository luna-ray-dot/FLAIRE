// ignore_for_file: duplicate_import
import 'dart:io';
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../theme/app_theme.dart';
import '../../providers/user_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/input_validator.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/verified_badge.dart';
import '../../services/admin/kyc_verification_service.dart';

import '../../widgets/universal/gradient_scaffold.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  bool _isUsernameLooked = false; // Verified users cannot change username
  String? _originalDisplayName; // Store original name for comparison
  
  // Validation patterns
  static final _emailPattern = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  static final _phonePattern = RegExp(r'^\+?[\d\s\-\(\)]+$');

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _checkUsernameLock();
  }

  Future<void> _checkUsernameLock() async {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      // Check if verified creator - verified users cannot change their username
      if (user.isVerifiedCreator) {
        setState(() => _isUsernameLooked = true);
      } else {
        // Double check with service
        final canChange =
            await KYCVerificationService().canChangeUsername(user.id);
        setState(() => _isUsernameLooked = !canChange);
      }
    }
  }

  void _loadUserData() {
    final user =
        context.read<UserProvider>().user ?? context.read<AuthProvider>().user;
    if (user != null) {
      _displayNameController.text = user.displayName;
      _originalDisplayName = user.displayName; // Store original for comparison
      _emailController.text = user.email;
      _phoneController.text = user.phoneNumber ?? '';
      _bioController.text = user.additionalData['bio'] ?? '';
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Edit Profile',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: Text(
              'Save',
              style: TextStyle(
                color: _isLoading
                    ? context.overlayTextColor.withValues(alpha: 0.5)
                    : context.overlayTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? Center(
                child:
                    CircularProgressIndicator(color: context.overlayIconColor))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildProfilePictureSection(),
                      const SizedBox(height: 24),
                      _buildPersonalInfoSection(),
                      const SizedBox(height: 24),
                      _buildContactInfoSection(),
                      const SizedBox(height: 24),
                      _buildBioSection(),
                      const SizedBox(height: 32),
                      _buildSaveButton(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildProfilePictureSection() {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'Profile Picture',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Stack(
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                child: _selectedImage != null
                    ? ClipOval(
                        child: Image.file(
                          _selectedImage!,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Consumer<UserProvider>(
                        builder: (context, userProvider, child) {
                          final user = userProvider.user ??
                              context.read<AuthProvider>().user;
                          return user?.profilePhoto != null
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: user!.profilePhoto!,
                                    width: 120,
                                    height: 120,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const CircularProgressIndicator(),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                  ),
                                )
                              : const Icon(
                                  Icons.person,
                                  size: 60,
                                  color: AppTheme.primaryColor,
                                );
                        },
                      ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: context.overlayIconColor, width: 2),
                  ),
                  child: IconButton(
                    icon:
                        Icon(Icons.camera_alt, color: context.overlayIconColor),
                    onPressed: _pickImage,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Tap to change profile picture',
            style: glassTextStyle(
              Theme.of(context).textTheme.bodySmall!,
              color: context.overlayTextColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    final user = context.read<AuthProvider>().user;
    final isVerified = user?.isVerifiedCreator ?? false;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Personal Information',
                style: glassTextStyle(
                  Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  color: context.overlayTextColor,
                ),
              ),
              if (isVerified) ...[
                const SizedBox(width: 8),
                const VerifiedBadge.small(),
              ],
            ],
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _displayNameController,
            label: 'Display Name',
            hint: _isUsernameLooked
                ? 'Verified users cannot change username'
                : 'Enter your display name',
            prefixIcon: Icons.person,
            enabled: !_isUsernameLooked, // Disable if username is locked
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Display name is required';
              }
              if (value.trim().length < 2) {
                return 'Display name must be at least 2 characters';
              }
              return null;
            },
          ),
          if (_isUsernameLooked) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3897F0).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFF3897F0).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock,
                    size: 16,
                    color: const Color(0xFF3897F0),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'As a verified creator, your display name is locked to maintain authenticity.',
                      style: TextStyle(
                        color: const Color(0xFF3897F0),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactInfoSection() {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact Information',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _emailController,
            label: 'Email',
            hint: 'Enter your email',
            prefixIcon: Icons.email,
            keyboardType: TextInputType.emailAddress,
            enabled: false, // Email cannot be changed
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email is required';
              }
              if (!_emailPattern.hasMatch(value)) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _phoneController,
            label: 'Phone Number',
            hint: 'Enter your phone number',
            prefixIcon: Icons.phone,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value != null && value.isNotEmpty) {
                if (!_phonePattern.hasMatch(value)) {
                  return 'Please enter a valid phone number';
                }
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBioSection() {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bio',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _bioController,
            label: 'About Me',
            hint: 'Tell us about yourself...',
            prefixIcon: Icons.info,
            maxLines: 4,
            maxLength: 200,
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: context.onPrimaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(context.onPrimaryColor),
                ),
              )
            : const Text(
                'Save Changes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick image: $e');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();

      // Sanitize all text inputs
      final displayName = InputValidator.sanitizeText(
        _displayNameController.text,
        maxLength: 50,
      );
      final phoneNumber = InputValidator.sanitizeText(
        _phoneController.text,
        maxLength: 20,
      );
      final bio = InputValidator.sanitizeText(
        _bioController.text,
        maxLength: 500,
      );

      // Check for XSS attempts
      if (InputValidator.containsXss(_displayNameController.text) ||
          InputValidator.containsXss(_bioController.text)) {
        _showErrorSnackBar(
            'Invalid characters detected. Please remove HTML/script tags.');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Validate display name length
      if (displayName.isEmpty || displayName.length < 2) {
        _showErrorSnackBar('Display name must be at least 2 characters.');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // ✅ Check if verified user is trying to change username
      if (_isUsernameLooked && displayName != _originalDisplayName) {
        _showErrorSnackBar(
            'Verified creators cannot change their display name.');
        // Reset to original name
        _displayNameController.text = _originalDisplayName ?? displayName;
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Prepare update data with sanitized values
      final updateData = {
        'phoneNumber': phoneNumber.isEmpty ? null : phoneNumber,
        'additionalData': {
          'bio': bio,
        },
      };

      // Upload profile image if selected
      String? photoUrl;
      if (_selectedImage != null) {
        try {
          final storageRef = FirebaseStorage.instance
              .ref()
              .child('user_profiles')
              .child(
                  '${authProvider.user!.id}_${DateTime.now().millisecondsSinceEpoch}.jpg');

          await storageRef.putFile(_selectedImage!);
          photoUrl = await storageRef.getDownloadURL();

          updateData['photoURL'] = photoUrl;
        } catch (e) {
          _showErrorSnackBar('Failed to upload profile photo: $e');
          // Continue with other updates even if photo upload fails
        }
      }

      // Update display name via auth provider with sanitized value
      await authProvider.updateProfile(
        displayName: displayName,
      );
      // Update photo URL separately if available
      if (photoUrl != null) {
        updateData['photoURL'] = photoUrl;
      }
      // Update other fields via updateUserData
      await authProvider.updateUserData(updateData);

      _showSuccessSnackBar('Profile updated successfully!');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showErrorSnackBar('An error occurred: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
