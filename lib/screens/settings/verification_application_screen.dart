import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/admin/verification_request.dart';
import '../../services/admin/kyc_verification_service.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/verified_badge.dart';

/// 🔐 Verification Application Screen
/// KYC form for users to apply for verified creator status
class VerificationApplicationScreen extends StatefulWidget {
  const VerificationApplicationScreen({super.key});

  @override
  State<VerificationApplicationScreen> createState() =>
      _VerificationApplicationScreenState();
}

class _VerificationApplicationScreenState
    extends State<VerificationApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _kycService = KYCVerificationService();
  final _imagePicker = ImagePicker();

  // Form controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _documentNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _socialLinksController = TextEditingController();
  final _reasonController = TextEditingController();

  // Form state
  DateTime? _dateOfBirth;
  String _selectedCountry = 'United States';
  DocumentType _selectedDocType = DocumentType.nationalId;
  String _selectedCategory = 'Education';

  // Document images
  File? _idFrontImage;
  File? _idBackImage;
  File? _selfieImage;
  File? _additionalDoc;

  // Upload URLs
  String? _idFrontUrl;
  String? _idBackUrl;
  String? _selfieUrl;
  String? _additionalDocUrl;

  bool _isLoading = false;
  String? _uploadingDocument;
  VerificationRequest? _existingRequest;
  int _currentStep = 0;

  final List<String> _countries = [
    'United States',
    'United Kingdom',
    'Canada',
    'Australia',
    'Germany',
    'France',
    'India',
    'Japan',
    'Brazil',
    'Nigeria',
    'South Africa',
    'Other',
  ];

  final List<String> _categories = [
    'Education',
    'Science & Technology',
    'Arts & Entertainment',
    'Business & Finance',
    'Health & Wellness',
    'Sports & Fitness',
    'Lifestyle',
    'Gaming',
    'Music',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadExistingRequest();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _documentNumberController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _socialLinksController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingRequest() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _isLoading = true);

    final request = await _kycService.getLatestVerificationRequest(user.id);

    setState(() {
      _existingRequest = request;
      _isLoading = false;
    });
  }

  /// Get user's follower count from creator_follows collection
  Future<int> _getFollowerCount(String userId) async {
    try {
      final followsSnapshot = await FirebaseFirestore.instance
          .collection('creator_follows')
          .where('creatorId', isEqualTo: userId)
          .count()
          .get();
      return followsSnapshot.count ?? 0;
    } catch (e) {
      // Fallback: count documents manually if count() not available
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('creator_follows')
            .where('creatorId', isEqualTo: userId)
            .get();
        return snapshot.docs.length;
      } catch (_) {
        return 0;
      }
    }
  }

  /// Get user's content count (marketplace items, notes, flashcard sets)
  Future<int> _getContentCount(String userId) async {
    try {
      int totalCount = 0;

      // Count marketplace items
      final marketplaceSnapshot = await FirebaseFirestore.instance
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: userId)
          .get();
      totalCount += marketplaceSnapshot.docs.length;

      // Count notes
      final notesSnapshot = await FirebaseFirestore.instance
          .collection('notes')
          .where('userId', isEqualTo: userId)
          .get();
      totalCount += notesSnapshot.docs.length;

      // Count flashcard sets (decks)
      final flashcardSnapshot = await FirebaseFirestore.instance
          .collection('flashcard_decks')
          .where('userId', isEqualTo: userId)
          .get();
      totalCount += flashcardSnapshot.docs.length;

      return totalCount;
    } catch (e) {
      return 0;
    }
  }

  Future<void> _pickImage(String type) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: const Color(0xFF1A1F38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Image Source',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.white),
              title:
                  const Text('Camera', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white),
              title:
                  const Text('Gallery', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picked = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );

    if (picked == null) return;

    final file = File(picked.path);

    setState(() {
      switch (type) {
        case 'id_front':
          _idFrontImage = file;
          break;
        case 'id_back':
          _idBackImage = file;
          break;
        case 'selfie':
          _selfieImage = file;
          break;
        case 'additional':
          _additionalDoc = file;
          break;
      }
    });

    // Upload immediately
    await _uploadDocument(type, file);
  }

  Future<void> _uploadDocument(String type, File file) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() {
      _uploadingDocument = type;
    });

    final url = await _kycService.uploadVerificationDocument(
      oderId: user.id,
      file: file,
      documentType: type,
    );

    setState(() {
      _uploadingDocument = null;

      if (url != null) {
        switch (type) {
          case 'id_front':
            _idFrontUrl = url;
            break;
          case 'id_back':
            _idBackUrl = url;
            break;
          case 'selfie':
            _selfieUrl = url;
            break;
          case 'additional':
            _additionalDocUrl = url;
            break;
        }
      }
    });

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to upload document. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    if (_idFrontUrl == null || _idBackUrl == null || _selfieUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload all required documents'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your date of birth'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _isLoading = true);

    // Get actual follower and content counts
    final followerCount = await _getFollowerCount(user.id);
    final contentCount = await _getContentCount(user.id);

    final result = await _kycService.submitVerificationRequest(
      oderId: user.id,
      userEmail: user.email,
      userName: user.displayName,
      legalFirstName: _firstNameController.text.trim(),
      legalLastName: _lastNameController.text.trim(),
      dateOfBirth: _dateOfBirth!,
      country: _selectedCountry,
      phoneNumber: _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : null,
      documentType: _selectedDocType,
      documentNumber: _documentNumberController.text.trim(),
      idFrontUrl: _idFrontUrl!,
      idBackUrl: _idBackUrl!,
      selfieUrl: _selfieUrl!,
      additionalDocUrl: _additionalDocUrl,
      creatorCategory: _selectedCategory,
      reasonForVerification: _reasonController.text.trim(),
      followerCount: followerCount,
      contentCount: contentCount,
      websiteUrl: _websiteController.text.trim().isNotEmpty
          ? _websiteController.text.trim()
          : null,
      socialMediaLinks: _socialLinksController.text.trim().isNotEmpty
          ? _socialLinksController.text.trim()
          : null,
    );

    setState(() => _isLoading = false);

    if (result.success) {
      _showSuccessDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Failed to submit application'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1F38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 48,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Application Submitted!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your verification application has been submitted successfully. '
              'Our team will review your documents and get back to you within 3-5 business days.',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // User data is available via AuthProvider if needed
    final _ = context.watch<AuthProvider>().user;

    if (_isLoading && _existingRequest == null) {
      return Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  Theme.of(context)
                      .colorScheme
                      .secondary
                      .withValues(alpha: 0.1),
                  Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: const Text('Verification',
                  style: TextStyle(color: Colors.white)),
            ),
            body: const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          ),
        ],
      );
    }

    // Show existing request status
    if (_existingRequest != null &&
        (_existingRequest!.status == VerificationStatus.pending ||
            _existingRequest!.status == VerificationStatus.underReview)) {
      return _buildPendingRequestView();
    }

    // Show verification form
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Row(
              children: [
                const VerifiedBadge.large(),
                const SizedBox(width: 8),
                const Text(
                  'Get Verified',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          body: Form(
            key: _formKey,
            child: Stepper(
              currentStep: _currentStep,
              onStepContinue: () {
                if (_currentStep < 3) {
                  setState(() => _currentStep++);
                } else {
                  _submitApplication();
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) {
                  setState(() => _currentStep--);
                }
              },
              controlsBuilder: (context, details) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : details.onStepContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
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
                              : Text(_currentStep == 3
                                  ? 'Submit Application'
                                  : 'Continue'),
                        ),
                      ),
                      if (_currentStep > 0) ...[
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: details.onStepCancel,
                          child: const Text('Back'),
                        ),
                      ],
                    ],
                  ),
                );
              },
              steps: [
                // Step 1: Personal Information
                Step(
                  title: const Text('Personal Info',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Your legal name and details',
                      style: TextStyle(color: Colors.white54)),
                  isActive: _currentStep >= 0,
                  state:
                      _currentStep > 0 ? StepState.complete : StepState.indexed,
                  content: _buildPersonalInfoStep(),
                ),

                // Step 2: Document Upload
                Step(
                  title: const Text('Identity Documents',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Upload ID front, back & selfie',
                      style: TextStyle(color: Colors.white54)),
                  isActive: _currentStep >= 1,
                  state:
                      _currentStep > 1 ? StepState.complete : StepState.indexed,
                  content: _buildDocumentUploadStep(),
                ),

                // Step 3: Creator Info
                Step(
                  title: const Text('Creator Profile',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Tell us about your content',
                      style: TextStyle(color: Colors.white54)),
                  isActive: _currentStep >= 2,
                  state:
                      _currentStep > 2 ? StepState.complete : StepState.indexed,
                  content: _buildCreatorInfoStep(),
                ),

                // Step 4: Review
                Step(
                  title: const Text('Review & Submit',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Confirm your information',
                      style: TextStyle(color: Colors.white54)),
                  isActive: _currentStep >= 3,
                  state: StepState.indexed,
                  content: _buildReviewStep(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingRequestView() {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('Verification Status',
                style: TextStyle(color: Colors.white)),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.hourglass_top,
                      color: Colors.amber,
                      size: 64,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    _existingRequest!.statusDisplayText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Submitted on ${DateFormat('MMM d, yyyy').format(_existingRequest!.submittedAt)}',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Your verification application is being reviewed by our team. '
                      'This usually takes 3-5 business days. You will be notified once a decision is made.',
                      style: TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Legal Name (as it appears on your ID)',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _firstNameController,
                label: 'First Name',
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _lastNameController,
                label: 'Last Name',
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Date of Birth
        const Text(
          'Date of Birth',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now()
                  .subtract(const Duration(days: 6570)), // 18 years
              firstDate: DateTime(1900),
              lastDate: DateTime.now()
                  .subtract(const Duration(days: 4745)), // 13 years
              builder: (context, child) {
                return Theme(
                  data: ThemeData.dark().copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: AppTheme.primaryColor,
                      surface: Color(0xFF1A1F38),
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (date != null) {
              setState(() => _dateOfBirth = date);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.white54),
                const SizedBox(width: 12),
                Text(
                  _dateOfBirth != null
                      ? DateFormat('MMMM d, yyyy').format(_dateOfBirth!)
                      : 'Select date of birth',
                  style: TextStyle(
                    color: _dateOfBirth != null ? Colors.white : Colors.white54,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Country
        const Text(
          'Country',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        _buildDropdown(
          value: _selectedCountry,
          items: _countries,
          onChanged: (v) => setState(() => _selectedCountry = v!),
        ),
        const SizedBox(height: 16),

        // Phone (optional)
        _buildTextField(
          controller: _phoneController,
          label: 'Phone Number (Optional)',
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }

  Widget _buildDocumentUploadStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Document Type
        const Text(
          'Document Type',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        _buildDropdown(
          value: _selectedDocType.name,
          items: DocumentType.values.map((t) => t.name).toList(),
          displayItems: DocumentType.values.map((t) {
            switch (t) {
              case DocumentType.nationalId:
                return 'National ID Card';
              case DocumentType.passport:
                return 'Passport';
              case DocumentType.driversLicense:
                return "Driver's License";
              case DocumentType.studentId:
                return 'Student ID';
              case DocumentType.other:
                return 'Other Government ID';
            }
          }).toList(),
          onChanged: (v) =>
              setState(() => _selectedDocType = DocumentType.values.byName(v!)),
        ),
        const SizedBox(height: 16),

        // Document Number
        _buildTextField(
          controller: _documentNumberController,
          label: 'Document Number',
          validator: (v) => v?.isEmpty == true ? 'Required' : null,
        ),
        const SizedBox(height: 24),

        // ID Front
        _buildDocumentUploader(
          title: 'ID Front Side',
          description: 'Clear photo of the front of your ID',
          file: _idFrontImage,
          url: _idFrontUrl,
          isUploading: _uploadingDocument == 'id_front',
          onTap: () => _pickImage('id_front'),
          required: true,
        ),
        const SizedBox(height: 16),

        // ID Back
        _buildDocumentUploader(
          title: 'ID Back Side',
          description: 'Clear photo of the back of your ID',
          file: _idBackImage,
          url: _idBackUrl,
          isUploading: _uploadingDocument == 'id_back',
          onTap: () => _pickImage('id_back'),
          required: true,
        ),
        const SizedBox(height: 16),

        // Selfie
        _buildDocumentUploader(
          title: 'Selfie with ID',
          description: 'Photo of yourself holding your ID next to your face',
          file: _selfieImage,
          url: _selfieUrl,
          isUploading: _uploadingDocument == 'selfie',
          onTap: () => _pickImage('selfie'),
          required: true,
        ),
        const SizedBox(height: 16),

        // Additional Document (optional)
        _buildDocumentUploader(
          title: 'Additional Document (Optional)',
          description: 'Any additional proof of identity',
          file: _additionalDoc,
          url: _additionalDocUrl,
          isUploading: _uploadingDocument == 'additional',
          onTap: () => _pickImage('additional'),
          required: false,
        ),
      ],
    );
  }

  Widget _buildCreatorInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category
        const Text(
          'Creator Category',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        _buildDropdown(
          value: _selectedCategory,
          items: _categories,
          onChanged: (v) => setState(() => _selectedCategory = v!),
        ),
        const SizedBox(height: 16),

        // Reason
        _buildTextField(
          controller: _reasonController,
          label: 'Why do you want to be verified?',
          maxLines: 4,
          validator: (v) => v?.isEmpty == true ? 'Required' : null,
        ),
        const SizedBox(height: 16),

        // Website
        _buildTextField(
          controller: _websiteController,
          label: 'Website URL (Optional)',
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 16),

        // Social Links
        _buildTextField(
          controller: _socialLinksController,
          label: 'Social Media Links (Optional)',
          hint: 'Instagram, Twitter, YouTube, etc.',
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildReviewStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReviewSection('Personal Information', [
          'Name: ${_firstNameController.text} ${_lastNameController.text}',
          'Date of Birth: ${_dateOfBirth != null ? DateFormat('MMM d, yyyy').format(_dateOfBirth!) : 'Not set'}',
          'Country: $_selectedCountry',
          if (_phoneController.text.isNotEmpty)
            'Phone: ${_phoneController.text}',
        ]),
        const SizedBox(height: 16),
        _buildReviewSection('Identity Document', [
          'Type: ${_selectedDocType.name}',
          'Number: ${_documentNumberController.text}',
          'ID Front: ${_idFrontUrl != null ? '✅ Uploaded' : '❌ Not uploaded'}',
          'ID Back: ${_idBackUrl != null ? '✅ Uploaded' : '❌ Not uploaded'}',
          'Selfie: ${_selfieUrl != null ? '✅ Uploaded' : '❌ Not uploaded'}',
        ]),
        const SizedBox(height: 16),
        _buildReviewSection('Creator Profile', [
          'Category: $_selectedCategory',
          'Reason: ${_reasonController.text}',
          if (_websiteController.text.isNotEmpty)
            'Website: ${_websiteController.text}',
        ]),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'By submitting, you confirm that all information is accurate. '
                  'Once verified, you will NOT be able to change your username.',
                  style: TextStyle(
                    color: Colors.amber.shade100,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewSection(String title, List<String> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  item,
                  style: const TextStyle(color: Colors.white70),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white54),
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    List<String>? displayItems,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1F38),
          style: const TextStyle(color: Colors.white),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
          items: List.generate(
            items.length,
            (i) => DropdownMenuItem(
              value: items[i],
              child: Text(displayItems?[i] ?? items[i]),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDocumentUploader({
    required String title,
    required String description,
    required File? file,
    required String? url,
    required bool isUploading,
    required VoidCallback onTap,
    required bool required,
  }) {
    final bool hasDocument = file != null || url != null;

    return InkWell(
      onTap: isUploading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: hasDocument
              ? Colors.green.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasDocument
                ? Colors.green.withValues(alpha: 0.5)
                : required
                    ? Colors.orange.withValues(alpha: 0.5)
                    : Colors.white24,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: hasDocument
                    ? Colors.green.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: isUploading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryColor,
                      ),
                    )
                  : Icon(
                      hasDocument ? Icons.check_circle : Icons.add_a_photo,
                      color: hasDocument ? Colors.green : Colors.white54,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (required)
                        const Text(
                          ' *',
                          style: TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasDocument ? 'Document uploaded ✓' : description,
                    style: TextStyle(
                      color: hasDocument ? Colors.green : Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (hasDocument && file != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  file,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
