import 'package:flutter/material.dart';

/// Application localization delegate
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  // Supported languages
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'), // English
    Locale('es', 'ES'), // Spanish
    Locale('fr', 'FR'), // French
    Locale('de', 'DE'), // German
    Locale('zh', 'CN'), // Chinese
    Locale('ja', 'JP'), // Japanese
    Locale('pt', 'BR'), // Portuguese
    Locale('ar', 'SA'), // Arabic
  ];

  // Get translations based on locale
  Map<String, String> get _localizedValues {
    switch (locale.languageCode) {
      case 'es':
        return _spanish;
      case 'fr':
        return _french;
      case 'de':
        return _german;
      case 'zh':
        return _chinese;
      case 'ja':
        return _japanese;
      case 'pt':
        return _portuguese;
      case 'ar':
        return _arabic;
      default:
        return _english;
    }
  }

  // Common translations
  String get appName => _localizedValues['app_name'] ?? 'FLAIRE';
  String get welcome => _localizedValues['welcome'] ?? 'Welcome';
  String get login => _localizedValues['login'] ?? 'Login';
  String get signup => _localizedValues['signup'] ?? 'Sign Up';
  String get email => _localizedValues['email'] ?? 'Email';
  String get password => _localizedValues['password'] ?? 'Password';
  String get forgotPassword =>
      _localizedValues['forgot_password'] ?? 'Forgot Password?';
  String get resetPassword =>
      _localizedValues['reset_password'] ?? 'Reset Password';
  String get checkYourEmail =>
      _localizedValues['check_your_email'] ?? 'Check Your Email';
  String get sendResetLink =>
      _localizedValues['send_reset_link'] ?? 'Send Reset Link';
  String get passwordResetDescription =>
      _localizedValues['password_reset_description'] ??
      "Don't worry! Enter your email address and we'll send you a link to reset your password.";
  String get passwordResetSentDescription =>
      _localizedValues['password_reset_sent_description'] ??
      "We've sent a password reset link to your email address. Please check your inbox and follow the instructions to reset your password.";
  String get resendEmail => _localizedValues['resend_email'] ?? 'Resend Email';
  String get rememberYourPassword =>
      _localizedValues['remember_your_password'] ?? 'Remember your password?';
  String get checkEmailAndResetPassword =>
      _localizedValues['check_email_and_reset_password'] ??
      'Please check your email and follow the instructions to reset your password.';
  String get confirmPassword =>
      _localizedValues['confirm_password'] ?? 'Confirm Password';
  String get displayName => _localizedValues['display_name'] ?? 'Display Name';
  String get logout => _localizedValues['logout'] ?? 'Logout';

  // Navigation
  String get dashboard => _localizedValues['dashboard'] ?? 'Dashboard';
  String get study => _localizedValues['study'] ?? 'Study';
  String get exams => _localizedValues['exams'] ?? 'Exams';
  String get review => _localizedValues['review'] ?? 'Review';
  String get analytics => _localizedValues['analytics'] ?? 'Analytics';
  String get chat => _localizedValues['chat'] ?? 'Chat';
  String get settings => _localizedValues['settings'] ?? 'Settings';
  String get profile => _localizedValues['profile'] ?? 'Profile';

  // Study features
  String get flashcards => _localizedValues['flashcards'] ?? 'Flashcards';
  String get aiTutor => _localizedValues['ai_tutor'] ?? 'AI Tutor';
  String get studySession =>
      _localizedValues['study_session'] ?? 'Study Session';
  String get practiceQuiz =>
      _localizedValues['practice_quiz'] ?? 'Practice Quiz';
  String get progressTracking =>
      _localizedValues['progress_tracking'] ?? 'Progress Tracking';

  // Gamification
  String get achievements => _localizedValues['achievements'] ?? 'Achievements';
  String get leaderboard => _localizedValues['leaderboard'] ?? 'Leaderboard';
  String get badges => _localizedValues['badges'] ?? 'Badges';
  String get streak => _localizedValues['streak'] ?? 'Streak';
  String get xpPoints => _localizedValues['xp_points'] ?? 'XP Points';

  // Social
  String get friends => _localizedValues['friends'] ?? 'Friends';
  String get studyGroups => _localizedValues['study_groups'] ?? 'Study Groups';
  String get challenges => _localizedValues['challenges'] ?? 'Challenges';
  String get inviteFriends =>
      _localizedValues['invite_friends'] ?? 'Invite Friends';

  // Actions
  String get save => _localizedValues['save'] ?? 'Save';
  String get cancel => _localizedValues['cancel'] ?? 'Cancel';
  String get delete => _localizedValues['delete'] ?? 'Delete';
  String get edit => _localizedValues['edit'] ?? 'Edit';
  String get share => _localizedValues['share'] ?? 'Share';
  String get download => _localizedValues['download'] ?? 'Download';
  String get send => _localizedValues['send'] ?? 'Send';
  String get next => _localizedValues['next'] ?? 'Next';
  String get back => _localizedValues['back'] ?? 'Back';
  String get finish => _localizedValues['finish'] ?? 'Finish';
  String get skip => _localizedValues['skip'] ?? 'Skip';

  // Messages
  String get loading => _localizedValues['loading'] ?? 'Loading...';
  String get error => _localizedValues['error'] ?? 'Error';
  String get success => _localizedValues['success'] ?? 'Success';
  String get noDataAvailable =>
      _localizedValues['no_data_available'] ?? 'No data available';
  String get tryAgain => _localizedValues['try_again'] ?? 'Try Again';

  // Marketplace
  String get marketplace => _localizedValues['marketplace'] ?? 'Marketplace';
  String get buyNotes => _localizedValues['buy_notes'] ?? 'Buy Notes';
  String get sellNotes => _localizedValues['sell_notes'] ?? 'Sell Notes';
  String get myEarnings => _localizedValues['my_earnings'] ?? 'My Earnings';
  String get publishNote => _localizedValues['publish_note'] ?? 'Publish Note';
  String get noteTitle => _localizedValues['note_title'] ?? 'Note Title';
  String get noteDescription =>
      _localizedValues['note_description'] ?? 'Description';
  String get priceInLP => _localizedValues['price_in_lp'] ?? 'Price (LP)';
  String get uploadFile => _localizedValues['upload_file'] ?? 'Upload File';
  String get selectSubject =>
      _localizedValues['select_subject'] ?? 'Select Subject';
  String get trending => _localizedValues['trending'] ?? 'Trending';
  String get recent => _localizedValues['recent'] ?? 'Recent';
  String get topRated => _localizedValues['top_rated'] ?? 'Top Rated';
  String get myPurchases => _localizedValues['my_purchases'] ?? 'My Purchases';
  String get unlockNote => _localizedValues['unlock_note'] ?? 'Unlock Note';
  String get noteDetails => _localizedValues['note_details'] ?? 'Note Details';
  String get sellerInfo => _localizedValues['seller_info'] ?? 'Seller Info';
  String get purchaseSuccess =>
      _localizedValues['purchase_success'] ?? 'Purchase Successful!';
  String get insufficientBalance =>
      _localizedValues['insufficient_balance'] ?? 'Insufficient Balance';

  // Common UI Elements
  String get search => _localizedValues['search'] ?? 'Search';
  String get filter => _localizedValues['filter'] ?? 'Filter';
  String get sort => _localizedValues['sort'] ?? 'Sort';
  String get apply => _localizedValues['apply'] ?? 'Apply';
  String get reset => _localizedValues['reset'] ?? 'Reset';
  String get close => _localizedValues['close'] ?? 'Close';
  String get confirm => _localizedValues['confirm'] ?? 'Confirm';
  String get viewAll => _localizedValues['view_all'] ?? 'View All';
  String get selectLanguage =>
      _localizedValues['select_language'] ?? 'Select Language';
  String get languageChanged =>
      _localizedValues['language_changed'] ?? 'Language changed successfully';
  String get darkMode => _localizedValues['dark_mode'] ?? 'Dark Mode';
  String get lightMode => _localizedValues['light_mode'] ?? 'Light Mode';
  String get notifications =>
      _localizedValues['notifications'] ?? 'Notifications';

  // Settings Screen translations
  String get customizeExperience =>
      _localizedValues['customize_experience'] ?? 'Customize your experience';
  String get appearance => _localizedValues['appearance'] ?? 'Appearance';
  String get studyPreferences =>
      _localizedValues['study_preferences'] ?? 'Study Preferences';
  String get studyReminders =>
      _localizedValues['study_reminders'] ?? 'Study Reminders';
  String get setDailyReminders =>
      _localizedValues['set_daily_reminders'] ?? 'Set daily study reminders';
  String get sessionDuration =>
      _localizedValues['session_duration'] ?? 'Session Duration';
  String get defaultSessionLength =>
      _localizedValues['default_session_length'] ??
      'Default study session length';
  String get soundEffects =>
      _localizedValues['sound_effects'] ?? 'Sound Effects';
  String get enableDisableSounds =>
      _localizedValues['enable_disable_sounds'] ??
      'Enable/disable study sounds';
  String get visualContentPreferences =>
      _localizedValues['visual_content_preferences'] ??
      'Visual Content Preferences';
  String get diagramPreferences =>
      _localizedValues['diagram_preferences'] ?? 'Diagram Preferences';
  String get customizeDiagramStyle =>
      _localizedValues['customize_diagram_style'] ??
      'Customize diagram style, complexity, and colors';
  String get cacheManagement =>
      _localizedValues['cache_management'] ?? 'Cache Management';
  String get viewCachedDiagrams =>
      _localizedValues['view_cached_diagrams'] ??
      'View cached diagrams and storage usage';
  String get marketplaceNotifications =>
      _localizedValues['marketplace_notifications'] ??
      'Marketplace Notifications';
  String get customizeMarketplaceAlerts =>
      _localizedValues['customize_marketplace_alerts'] ??
      'Customize marketplace alerts';
  String get emailDigests =>
      _localizedValues['email_digests'] ?? 'Email Digests';
  String get manageEmailNotifications =>
      _localizedValues['manage_email_notifications'] ??
      'Manage email notification summaries';
  String get privacySecurity =>
      _localizedValues['privacy_security'] ?? 'Privacy & Security';
  String get connectedDevices =>
      _localizedValues['connected_devices'] ?? 'Connected Devices';
  String get manageDevices =>
      _localizedValues['manage_devices'] ?? 'Manage your logged-in devices';
  String get privacyPolicy =>
      _localizedValues['privacy_policy'] ?? 'Privacy Policy';
  String get readPrivacyPolicy =>
      _localizedValues['read_privacy_policy'] ?? 'Read our privacy policy';
  String get dataSecurity =>
      _localizedValues['data_security'] ?? 'Data Security';
  String get manageDataSecurity =>
      _localizedValues['manage_data_security'] ?? 'Manage your data security';
  String get dataBackup => _localizedValues['data_backup'] ?? 'Data Backup';
  String get backupRestore =>
      _localizedValues['backup_restore'] ?? 'Backup and restore your data';
  String get supportHelp =>
      _localizedValues['support_help'] ?? 'Support & Help';
  String get helpCenter => _localizedValues['help_center'] ?? 'Help Center';
  String get getHelpSupport =>
      _localizedValues['get_help_support'] ?? 'Get help and support';
  String get sendFeedback =>
      _localizedValues['send_feedback'] ?? 'Send Feedback';
  String get shareThoughts =>
      _localizedValues['share_thoughts'] ?? 'Share your thoughts with us';
  String get about => _localizedValues['about'] ?? 'About';
  String get appVersionInfo =>
      _localizedValues['app_version_info'] ?? 'App version and information';
  String get advancedFeatures =>
      _localizedValues['advanced_features'] ?? 'Advanced Features';
  String get gestureControls =>
      _localizedValues['gesture_controls'] ?? 'Gesture Controls';
  String get customizeGestures =>
      _localizedValues['customize_gestures'] ??
      'Customize swipe and tap gestures';
  String get accessibility =>
      _localizedValues['accessibility'] ?? 'Accessibility';
  String get accessibilityOptions =>
      _localizedValues['accessibility_options'] ??
      'Screen reader, high contrast, and more';
  String get language => _localizedValues['language'] ?? 'Language';
  String get languageTranslation =>
      _localizedValues['language_translation'] ?? 'Language & Translation';
  String get multiLanguageSupport =>
      _localizedValues['multi_language_support'] ??
      'Multi-language support and learning';
  String get gamification => _localizedValues['gamification'] ?? 'Gamification';
  String get skillTrees => _localizedValues['skill_trees'] ?? 'Skill Trees';
  String get trackProgress =>
      _localizedValues['track_progress'] ?? 'Track your learning progress';
  String get aiFeatures => _localizedValues['ai_features'] ?? 'AI Features';
  String get automatedInsights =>
      _localizedValues['automated_insights'] ?? 'Automated Insights';
  String get aiGeneratedInsights =>
      _localizedValues['ai_generated_insights'] ??
      'AI-generated learning insights';
  String get adaptiveDifficulty =>
      _localizedValues['adaptive_difficulty'] ?? 'Adaptive Difficulty';
  String get autoAdjustDifficulty =>
      _localizedValues['auto_adjust_difficulty'] ??
      'Auto-adjusting learning difficulty';
  String get learningPaths =>
      _localizedValues['learning_paths'] ?? 'Learning Paths';
  String get personalizedJourneys =>
      _localizedValues['personalized_journeys'] ??
      'Personalized learning journeys';
  String get account => _localizedValues['account'] ?? 'Account';
  String get signOutAccount =>
      _localizedValues['sign_out_account'] ?? 'Sign out of your account';
  String get podcast => _localizedValues['podcast'] ?? 'Podcast';
  String get home => _localizedValues['home'] ?? 'Home';

  // Dashboard translations
  String get errorLoadingDashboard =>
      _localizedValues['error_loading_dashboard'] ?? 'Error loading dashboard';
  String get testingMode => _localizedValues['testing_mode'] ?? 'Testing Mode';
  String get paymentsDisabled =>
      _localizedValues['payments_disabled'] ??
      'Payments are disabled for testing';
  String get viewEarnings =>
      _localizedValues['view_earnings'] ?? 'View Earnings';
  String get publish => _localizedValues['publish'] ?? 'Publish';
  String get myQuickStats =>
      _localizedValues['my_quick_stats'] ?? 'My Quick Stats';
  String get totalStudyTime =>
      _localizedValues['total_study_time'] ?? 'Total Study Time';
  String get cardsReviewed =>
      _localizedValues['cards_reviewed'] ?? 'Cards Reviewed';
  String get accuracy => _localizedValues['accuracy'] ?? 'Accuracy';
  String get currentStreak =>
      _localizedValues['current_streak'] ?? 'Current Streak';
  String get days => _localizedValues['days'] ?? 'days';
  String get hours => _localizedValues['hours'] ?? 'hours';
  String get minutes => _localizedValues['minutes'] ?? 'minutes';

  // Auth Screen translations
  String get welcomeToFlaire =>
      _localizedValues['welcome_to_flaire'] ?? 'Welcome to Flaire';
  String get aiStudyCompanion =>
      _localizedValues['ai_study_companion'] ??
      'Your AI-powered study companion';
  String get enterEmail =>
      _localizedValues['enter_email'] ?? 'Enter your email address';
  String get enterPassword =>
      _localizedValues['enter_password'] ?? 'Enter your password';
  String get pleaseEnterEmail =>
      _localizedValues['please_enter_email'] ?? 'Please enter your email';
  String get pleaseEnterValidEmail =>
      _localizedValues['please_enter_valid_email'] ??
      'Please enter a valid email';
  String get pleaseEnterPassword =>
      _localizedValues['please_enter_password'] ?? 'Please enter your password';
  String get passwordMinLength =>
      _localizedValues['password_min_length'] ??
      'Password must be at least 6 characters';
  String get passwordMinLength8 =>
      _localizedValues['password_min_length_8'] ??
      'Password must be at least 8 characters';
  String get passwordMustContain =>
      _localizedValues['password_must_contain'] ??
      'Password must contain uppercase, number, and special character';
  String get rememberMe => _localizedValues['remember_me'] ?? 'Remember me';
  String get orContinueWith =>
      _localizedValues['or_continue_with'] ?? 'Or continue with';
  String get dontHaveAccount =>
      _localizedValues['dont_have_account'] ?? "Don't have an account?";
  String get alreadyHaveAccount =>
      _localizedValues['already_have_account'] ?? 'Already have an account?';
  String get createAccount =>
      _localizedValues['create_account'] ?? 'Create Account';
  String get signInWithGoogle =>
      _localizedValues['sign_in_with_google'] ?? 'Sign in with Google';
  String get signInWithApple =>
      _localizedValues['sign_in_with_apple'] ?? 'Sign in with Apple';
  String get signIn => _localizedValues['sign_in'] ?? 'Sign In';
  String get orText => _localizedValues['or_text'] ?? 'OR';
  String get continueWithGoogle =>
      _localizedValues['continue_with_google'] ?? 'Continue with Google';
  String get continueWithApple =>
      _localizedValues['continue_with_apple'] ?? 'Continue with Apple';
  String get continueWithPhone =>
      _localizedValues['continue_with_phone'] ?? 'Continue with Phone';
  String get signingIn => _localizedValues['signing_in'] ?? 'Signing in...';

  // Signup Screen translations
  String get joinFlaire => _localizedValues['join_flaire'] ?? 'Join Flaire';
  String get createAccountSubtitle =>
      _localizedValues['create_account_subtitle'] ??
      'Create your account to start your AI-powered learning journey';
  String get fullName => _localizedValues['full_name'] ?? 'Full Name';
  String get enterFullName =>
      _localizedValues['enter_full_name'] ?? 'Enter your full name';
  String get pleaseEnterName =>
      _localizedValues['please_enter_name'] ?? 'Please enter your name';
  String get nameMinLength =>
      _localizedValues['name_min_length'] ??
      'Name must be at least 2 characters';
  String get pleaseEnterValidEmailAddress =>
      _localizedValues['please_enter_valid_email_address'] ??
      'Please enter a valid email address';
  String get createStrongPassword =>
      _localizedValues['create_strong_password'] ?? 'Create a strong password';
  String get pleaseEnterAPassword =>
      _localizedValues['please_enter_a_password'] ?? 'Please enter a password';
  String get confirmYourPassword =>
      _localizedValues['confirm_your_password'] ?? 'Confirm your password';
  String get pleaseConfirmPassword =>
      _localizedValues['please_confirm_password'] ??
      'Please confirm your password';
  String get passwordsDoNotMatch =>
      _localizedValues['passwords_do_not_match'] ?? 'Passwords do not match';
  String get iAgreeToThe =>
      _localizedValues['i_agree_to_the'] ?? 'I agree to the ';
  String get termsAndConditions =>
      _localizedValues['terms_and_conditions'] ?? 'Terms and Conditions';
  String get andThe => _localizedValues['and_the'] ?? ' and ';
  String get agreeToTermsError =>
      _localizedValues['agree_to_terms_error'] ??
      'Please agree to the Terms and Conditions';
  String get signingUp => _localizedValues['signing_up'] ?? 'Signing up...';

  // Email Verification Screen translations
  String get verifyYourEmail =>
      _localizedValues['verify_your_email'] ?? 'Verify Your Email';
  String get weSentVerificationLink =>
      _localizedValues['we_sent_verification_link'] ??
      "We've sent a verification link to:";
  String get verificationInstructions =>
      _localizedValues['verification_instructions'] ??
      "💡 Click the link in your email to verify your account. Once verified, you'll be automatically redirected to continue.";
  String get checkingVerificationStatus =>
      _localizedValues['checking_verification_status'] ??
      'Checking verification status...';
  String get iAlreadyVerified =>
      _localizedValues['i_already_verified'] ?? 'I Already Verified';
  String get didntReceiveEmail =>
      _localizedValues['didnt_receive_email'] ?? "Didn't receive the email?";
  String get resendVerificationEmail =>
      _localizedValues['resend_verification_email'] ??
      'Resend Verification Email';
  String get useADifferentEmail =>
      _localizedValues['use_a_different_email'] ?? 'Use a Different Email';
  String get checkSpamFolder =>
      _localizedValues['check_spam_folder'] ??
      '📧 Check your spam folder if you don\'t see it';
  String get emailVerifiedSuccessfully =>
      _localizedValues['email_verified_successfully'] ??
      'Email verified successfully!';
  String get emailNotVerifiedYet =>
      _localizedValues['email_not_verified_yet'] ??
      'Email not verified yet. Please check your inbox.';
  String get verificationEmailSent =>
      _localizedValues['verification_email_sent'] ??
      'Verification email sent! Check your inbox.';
  String get failedToSendVerificationEmail =>
      _localizedValues['failed_to_send_verification_email'] ??
      'Failed to send email';
  String pleaseWaitSeconds(int seconds) =>
      _localizedValues['please_wait_seconds']
          ?.replaceAll('{seconds}', seconds.toString()) ??
      'Please wait $seconds seconds before resending';
  String get checkStatusNow =>
      _localizedValues['check_status_now'] ?? 'Check Status Now';
  String get sending => _localizedValues['sending'] ?? 'Sending...';
  String get verificationHelpText =>
      _localizedValues['verification_help_text'] ??
      '• Check your spam folder\n• Make sure the email address is correct\n• Wait a few minutes and try resending';

  // Phone Auth Screen translations
  String get signUpWithPhone =>
      _localizedValues['sign_up_with_phone'] ?? 'Sign Up with Phone';
  String get signInWithPhone =>
      _localizedValues['sign_in_with_phone'] ?? 'Sign In with Phone';
  String get welcomeBack => _localizedValues['welcome_back'] ?? 'Welcome Back';
  String get enterPhoneToGetStarted =>
      _localizedValues['enter_phone_to_get_started'] ??
      'Enter your phone number to get started';
  String get enterPhoneToContinue =>
      _localizedValues['enter_phone_to_continue'] ??
      'Enter your phone number to continue';
  String get phoneNumber => _localizedValues['phone_number'] ?? 'Phone Number';
  String get pleaseEnterPhoneNumber =>
      _localizedValues['please_enter_phone_number'] ??
      'Please enter your phone number';
  String get phoneMinDigits =>
      _localizedValues['phone_min_digits'] ??
      'Phone number must be at least 9 digits';
  String get agreeToTermsConditions =>
      _localizedValues['agree_to_terms_conditions'] ??
      'Please agree to the Terms & Conditions';
  String get sendOtp => _localizedValues['send_otp'] ?? 'Send OTP';
  String get failedToSendOtp =>
      _localizedValues['failed_to_send_otp'] ??
      'Failed to send OTP. Please try again.';
  String get anErrorOccurred =>
      _localizedValues['an_error_occurred'] ??
      'An error occurred. Please try again.';
  String get smsVerificationCode =>
      _localizedValues['sms_verification_code'] ??
      'We will send you a 6-digit verification code via SMS';
  String get selectCountry =>
      _localizedValues['select_country'] ?? 'Select Country';
  String get searchCountry =>
      _localizedValues['search_country'] ?? 'Search country...';
  String get noCountriesFound =>
      _localizedValues['no_countries_found'] ?? 'No countries found';

  // OTP Verification Screen translations
  String get verifyPhoneNumber =>
      _localizedValues['verify_phone_number'] ?? 'Verify Phone Number';
  String get enterVerificationCode =>
      _localizedValues['enter_verification_code'] ?? 'Enter Verification Code';
  String weSentCodeTo(String phoneNumber) =>
      _localizedValues['we_sent_code_to']
          ?.replaceAll('{phoneNumber}', phoneNumber) ??
      'We sent a code to $phoneNumber';
  String get pleaseEnterValid6DigitCode =>
      _localizedValues['please_enter_valid_6_digit_code'] ??
      'Please enter a valid 6-digit code';
  String get phoneVerifiedSuccessfully =>
      _localizedValues['phone_verified_successfully'] ??
      'Phone number verified successfully!';
  String get invalidOtpCode =>
      _localizedValues['invalid_otp_code'] ??
      'Invalid OTP code. Please try again.';
  String get verificationFailed =>
      _localizedValues['verification_failed'] ??
      'Verification failed. Please try again.';
  String get otpResentSuccessfully =>
      _localizedValues['otp_resent_successfully'] ?? 'OTP resent successfully!';
  String get failedToResendOtp =>
      _localizedValues['failed_to_resend_otp'] ??
      'Failed to resend OTP. Please try again.';
  String get verify => _localizedValues['verify'] ?? 'Verify';
  String get didntReceiveCode =>
      _localizedValues['didnt_receive_code'] ?? "Didn't receive the code?";
  String resendCodeIn(int seconds) =>
      _localizedValues['resend_code_in']
          ?.replaceAll('{seconds}', seconds.toString()) ??
      'Resend code in $seconds seconds';
  String get resend => _localizedValues['resend'] ?? 'Resend';
  String get changePhoneNumber =>
      _localizedValues['change_phone_number'] ?? 'Change Phone Number';
  String get otpTips => _localizedValues['otp_tips'] ?? 'Tips:';
  String get otpHelpText =>
      _localizedValues['otp_help_text'] ??
      '• Make sure you have a stable network connection\n• Check your SMS inbox for the code\n• The code expires in 10 minutes';

  // Two-Factor Verification Screen translations
  String get twoFactorAuthentication =>
      _localizedValues['two_factor_authentication'] ??
      'Two-Factor Authentication';
  String get enterBackupCode =>
      _localizedValues['enter_backup_code'] ?? 'Enter Backup Code';
  String get backupCodeDescription =>
      _localizedValues['backup_code_description'] ??
      'Enter one of your backup codes to verify your identity.';
  String get totpCodeDescription =>
      _localizedValues['totp_code_description'] ??
      'Enter the 6-digit code from your authenticator app.';
  String get pleaseEnterBackupCode =>
      _localizedValues['please_enter_backup_code'] ??
      'Please enter a backup code';
  String get pleaseEnterComplete6DigitCode =>
      _localizedValues['please_enter_complete_6_digit_code'] ??
      'Please enter a complete 6-digit code';
  String get useAuthenticatorAppCodeInstead =>
      _localizedValues['use_authenticator_app_code_instead'] ??
      'Use authenticator app code instead';
  String get useBackupCodeInstead =>
      _localizedValues['use_backup_code_instead'] ?? 'Use backup code instead';
  String get needHelp => _localizedValues['need_help'] ?? 'Need help?';
  String get backupCodeHelpText =>
      _localizedValues['backup_code_help_text'] ??
      'Backup codes are 8-digit codes that were provided when you enabled 2FA. Each code can only be used once.';
  String get totpCodeHelpText =>
      _localizedValues['totp_code_help_text'] ??
      'Open your authenticator app (Google Authenticator, Authy, etc.) and enter the 6-digit code shown for FLAIRE.';
  String get anErrorOccurredPleaseTryAgain =>
      _localizedValues['an_error_occurred_please_try_again'] ??
      'An error occurred. Please try again.';

  // Age Gate Screen translations
  String get verifyYourAge =>
      _localizedValues['verify_your_age'] ?? 'Verify Your Age';
  String get weCareAboutYourSafety =>
      _localizedValues['we_care_about_your_safety'] ??
      'We care about your safety';
  String get howOldAreYou =>
      _localizedValues['how_old_are_you'] ?? 'How old are you?';
  String get coppaCompliance =>
      _localizedValues['coppa_compliance'] ??
      'To comply with child protection laws (COPPA), we need to know your age.';
  String get selectYourBirthday =>
      _localizedValues['select_your_birthday'] ?? 'Select your birthday';
  String get yourPrivacy => _localizedValues['your_privacy'] ?? 'Your Privacy';
  String get privacyBirthdayInfo =>
      _localizedValues['privacy_birthday_info'] ??
      '• We only use your birthday to verify your age\n• Your birthdate is kept private and secure\n• Users under 13 need parental permission';
  String get continueButton =>
      _localizedValues['continue_button'] ?? 'Continue';

  // Study Screen translations
  String get quickStart => _localizedValues['quick_start'] ?? 'Quick Start';
  String get quickStartDescription =>
      _localizedValues['quick_start_description'] ??
      'Start a study session with AI-generated flashcards tailored to your learning style.';
  String get startStudySession =>
      _localizedValues['start_study_session'] ?? 'Start Study Session';
  String get studySubjects =>
      _localizedValues['study_subjects'] ?? 'Study Subjects';
  String get noStudyMaterials =>
      _localizedValues['no_study_materials'] ?? 'No Study Materials';
  String get uploadDocumentsPrompt =>
      _localizedValues['upload_documents_prompt'] ??
      'Upload documents to create personalized study sessions';
  String get uploadDocument =>
      _localizedValues['upload_document'] ?? 'Upload Document';
  String get recentSessions =>
      _localizedValues['recent_sessions'] ?? 'Recent Sessions';
  String get selectStudySubject =>
      _localizedValues['select_study_subject'] ?? 'Select Study Subject';
  String get noCoursesAvailable =>
      _localizedValues['no_courses_available'] ??
      'No courses available. Please upload a document first.';
  String get chapters => _localizedValues['chapters'] ?? 'chapters';
  String get failedToStartSession =>
      _localizedValues['failed_to_start_session'] ??
      'Failed to start study session';

  // Marketplace Screen translations
  String get myWishlist => _localizedValues['my_wishlist'] ?? 'My Wishlist';
  String get myUnlockedNotes =>
      _localizedValues['my_unlocked_notes'] ?? 'My Unlocked Notes';
  String get shoppingCart =>
      _localizedValues['shopping_cart'] ?? 'Shopping Cart';
  String get browse => _localizedValues['browse'] ?? 'Browse';
  String get trendingHot => _localizedValues['trending_hot'] ?? 'Trending 🔥';
  String get searchMarketplace =>
      _localizedValues['search_marketplace'] ?? 'Search notes, decks...';
  String get allTypes => _localizedValues['all_types'] ?? 'All';
  String get notes => _localizedValues['notes'] ?? 'Notes';
  String get decks => _localizedValues['decks'] ?? 'Decks';
  String get advancedFilters =>
      _localizedValues['advanced_filters'] ?? 'Advanced Filters';
  String get clearFilters =>
      _localizedValues['clear_filters'] ?? 'Clear Filters';
  String get noItemsFound =>
      _localizedValues['no_items_found'] ?? 'No items found';
  String get tryDifferentFilters =>
      _localizedValues['try_different_filters'] ?? 'Try adjusting your filters';

  // Review Screen translations
  String get reviewFailedQuestions =>
      _localizedValues['review_failed_questions'] ?? 'Review Failed Questions';
  String get noFailedQuestions =>
      _localizedValues['no_failed_questions'] ?? 'No Failed Questions';
  String get noFailedQuestionsMessage =>
      _localizedValues['no_failed_questions_message'] ??
      'Great job! You haven\'t failed any questions yet. Keep up the excellent work!';
  String get takePracticeExam =>
      _localizedValues['take_practice_exam'] ?? 'Take Practice Exam';
  String get reviewAtLeastOne =>
      _localizedValues['review_at_least_one'] ??
      'Please review at least one question before completing';
  String reviewCompleted(int count) =>
      _localizedValues['review_completed']
          ?.replaceAll('{count}', count.toString()) ??
      'Review completed! You reviewed $count questions.';
  String get failedToCompleteReview =>
      _localizedValues['failed_to_complete_review'] ??
      'Failed to complete review';

  // Profile Screen translations
  String get studyStatistics =>
      _localizedValues['study_statistics'] ?? 'Study Statistics';
  String get studyStreak => _localizedValues['study_streak'] ?? 'Study Streak';
  String get totalXP => _localizedValues['total_xp'] ?? 'Total XP';
  String get cardsStudied =>
      _localizedValues['cards_studied'] ?? 'Cards Studied';
  String get examsTaken => _localizedValues['exams_taken'] ?? 'Exams Taken';
  String get quickActions =>
      _localizedValues['quick_actions'] ?? 'Quick Actions';
  String get studyStats => _localizedValues['study_stats'] ?? 'Study Stats';
  String get battleStatistics =>
      _localizedValues['battle_statistics'] ?? 'Battle Statistics';
  String get privacySettings =>
      _localizedValues['privacy_settings'] ?? 'Privacy Settings';
  String get helpSupport =>
      _localizedValues['help_support'] ?? 'Help & Support';
  String get helpAndSupport =>
      _localizedValues['help_and_support'] ?? 'Help & Support';
  String get faq => _localizedValues['faq'] ?? 'FAQ';
  String get guides => _localizedValues['guides'] ?? 'Guides';
  String get contact => _localizedValues['contact'] ?? 'Contact';
  String get getInTouch => _localizedValues['get_in_touch'] ?? 'Get in Touch';
  String get emailSupport =>
      _localizedValues['email_support'] ?? 'Email Support';
  String get liveChat => _localizedValues['live_chat'] ?? 'Live Chat';
  String get communityForum =>
      _localizedValues['community_forum'] ?? 'Community Forum';
  String get submitSupportTicket =>
      _localizedValues['submit_support_ticket'] ?? 'Submit Support Ticket';
  String get rateFlaire => _localizedValues['rate_flaire'] ?? 'Rate Flaire';
  String get appInformation =>
      _localizedValues['app_information'] ?? 'App Information';
  String get signOut => _localizedValues['sign_out'] ?? 'Sign Out';
  String get failedToLoadProfile =>
      _localizedValues['failed_to_load_profile'] ?? 'Failed to load profile';
  String get pleaseTryAgainLater =>
      _localizedValues['please_try_again_later'] ?? 'Please try again later';
  String get retry => _localizedValues['retry'] ?? 'Retry';
  String get areYouSureSignOut =>
      _localizedValues['are_you_sure_sign_out'] ??
      'Are you sure you want to sign out?';

  // Chat Screen translations
  String get messageCopied =>
      _localizedValues['message_copied'] ?? 'Message copied to clipboard';
  String get clearChat => _localizedValues['clear_chat'] ?? 'Clear Chat';
  String get clearChatConfirm =>
      _localizedValues['clear_chat_confirm'] ??
      'Are you sure you want to clear all messages? This action cannot be undone.';
  String get clear => _localizedValues['clear'] ?? 'Clear';
  String get attachFile => _localizedValues['attach_file'] ?? 'Attach File';
  String get gallery => _localizedValues['gallery'] ?? 'Gallery';
  String get camera => _localizedValues['camera'] ?? 'Camera';
  String get document => _localizedValues['document'] ?? 'Document';
  String get voiceNote => _localizedValues['voice_note'] ?? 'Voice Note';
  String get exportChat => _localizedValues['export_chat'] ?? 'Export Chat';
  String get exportAsText =>
      _localizedValues['export_as_text'] ?? 'Export as Text';
  String get saveAsText =>
      _localizedValues['save_as_text'] ?? 'Save chat as plain text file';
  String get exportAsPDF =>
      _localizedValues['export_as_pdf'] ?? 'Export as PDF';
  String get saveAsPDF =>
      _localizedValues['save_as_pdf'] ?? 'Save chat as PDF document';
  String get shareChat => _localizedValues['share_chat'] ?? 'Share Chat';
  String get shareViaOther =>
      _localizedValues['share_via_other'] ?? 'Share chat via other apps';
  String get voiceRecording =>
      _localizedValues['voice_recording'] ?? 'Voice Recording';
  String get recordingPaused =>
      _localizedValues['recording_paused'] ?? 'Recording Paused';
  String get recording => _localizedValues['recording'] ?? 'Recording...';
  String get tapToStartRecording =>
      _localizedValues['tap_to_start_recording'] ?? 'Tap to start recording';
  String get startRecording =>
      _localizedValues['start_recording'] ?? 'Start Recording';
  String get voiceMessageSent =>
      _localizedValues['voice_message_sent'] ?? 'Voice message sent!';
  String get pdfExportedSuccess =>
      _localizedValues['pdf_exported_success'] ?? 'PDF exported successfully!';
  String get noMessagesToExport =>
      _localizedValues['no_messages_to_export'] ?? 'No messages to export';
  String get microphonePermissionRequired =>
      _localizedValues['microphone_permission_required'] ??
      'Microphone permission is required for voice recording';

  // Exams Screen translations
  String get practice => _localizedValues['practice'] ?? 'Practice';
  String get upcoming => _localizedValues['upcoming'] ?? 'Upcoming';
  String get history => _localizedValues['history'] ?? 'History';
  String get quickPractice =>
      _localizedValues['quick_practice'] ?? 'Quick Practice';
  String get quickPracticeDescription =>
      _localizedValues['quick_practice_description'] ??
      'Take a practice exam to test your knowledge and improve your skills.';
  String get generatePracticeExam =>
      _localizedValues['generate_practice_exam'] ?? 'Generate Practice Exam';
  String get subjectBasedExams =>
      _localizedValues['subject_based_exams'] ?? 'Subject-based Exams';
  String get uploadDocumentsToCreate =>
      _localizedValues['upload_documents_to_create'] ??
      'Upload documents to create subject-based exams';
  String get noUpcomingExams =>
      _localizedValues['no_upcoming_exams'] ?? 'No Upcoming Exams';
  String get generateExamsToImprove =>
      _localizedValues['generate_exams_to_improve'] ??
      'Generate practice exams to improve your skills';
  String get noExamHistory =>
      _localizedValues['no_exam_history'] ?? 'No Exam History';
  String get takeFirstExam =>
      _localizedValues['take_first_exam'] ??
      'Take your first exam to see your progress here';
  String get takePracticeExamButton =>
      _localizedValues['take_practice_exam_button'] ?? 'Take Practice Exam';
  String get failedToGenerateExam =>
      _localizedValues['failed_to_generate_exam'] ??
      'Failed to generate practice exam';
  String get failedToStartExam =>
      _localizedValues['failed_to_start_exam'] ?? 'Failed to start exam';

  // Analytics Screen translations
  String get overview => _localizedValues['overview'] ?? 'Overview';
  String get performance => _localizedValues['performance'] ?? 'Performance';
  String get insights => _localizedValues['insights'] ?? 'Insights';
  String get studyRecommendations =>
      _localizedValues['study_recommendations'] ?? 'Study Recommendations';
  String get goalProgress =>
      _localizedValues['goal_progress'] ?? 'Goal Progress';

  // Onboarding Screen translations
  String get personalizeYourLearning =>
      _localizedValues['personalize_your_learning'] ??
      'Let\'s Personalize Your Learning';
  String get answerQuestionsForStudyPlan =>
      _localizedValues['answer_questions_for_study_plan'] ??
      'Answer these questions to create your optimal study plan';
  String get question => _localizedValues['question'] ?? 'Question';
  String get createProfile =>
      _localizedValues['create_profile'] ?? 'Create Profile';
  String get pleaseSignInToContinue =>
      _localizedValues['please_sign_in_to_continue'] ??
      'Please sign in to continue';
  String get creatingYourLearningProfile =>
      _localizedValues['creating_your_learning_profile'] ??
      'Creating Your Learning Profile';
  String get aiAnalyzingResponses =>
      _localizedValues['ai_analyzing_responses'] ??
      'AI is analyzing your responses...';

  // Splash Screen translations
  String get aiPoweredStudyPlatform =>
      _localizedValues['ai_powered_study_platform'] ??
      'AI-Powered Study Platform';
  String get version => _localizedValues['version'] ?? 'Version';

  // Notification Settings translations
  String get notificationSettingsSaved =>
      _localizedValues['notification_settings_saved'] ??
      'Notification settings saved successfully!';
  String get errorSavingSettings =>
      _localizedValues['error_saving_settings'] ?? 'Error saving settings';

  // Documents Screen translations
  String get documents => _localizedValues['documents'] ?? 'Documents';
  String get quickUpload => _localizedValues['quick_upload'] ?? 'Quick Upload';
  String get quickUploadDescription =>
      _localizedValues['quick_upload_description'] ??
      'Upload documents to create personalized study materials and courses.';
  String get moreOptions => _localizedValues['more_options'] ?? 'More Options';
  String get recentUploads =>
      _localizedValues['recent_uploads'] ?? 'Recent Uploads';
  String get myCourses => _localizedValues['my_courses'] ?? 'My Courses';
  String get noDocumentsYet =>
      _localizedValues['no_documents_yet'] ?? 'No Documents Yet';
  String get uploadFirstDocument =>
      _localizedValues['upload_first_document'] ??
      'Upload your first document to start creating personalized study materials';
  String get uploadOptions =>
      _localizedValues['upload_options'] ?? 'Upload Options';
  String get takePhoto => _localizedValues['take_photo'] ?? 'Take Photo';
  String get captureDocumentWithCamera =>
      _localizedValues['capture_document_with_camera'] ??
      'Capture document with camera';
  String get chooseFromGallery =>
      _localizedValues['choose_from_gallery'] ?? 'Choose from Gallery';
  String get selectFromDeviceStorage =>
      _localizedValues['select_from_device_storage'] ??
      'Select from device storage';
  String get uploadFromCloud =>
      _localizedValues['upload_from_cloud'] ?? 'Upload from Cloud';
  String get importFromCloudServices =>
      _localizedValues['import_from_cloud_services'] ??
      'Import from Google Drive, Dropbox';

  // Document Upload Screen translations
  String get uploadDocumentsEnhanceLearning =>
      _localizedValues['upload_documents_enhance_learning'] ??
      'Upload documents to enhance your learning. Supported formats below.';
  String get noSubjectsFound =>
      _localizedValues['no_subjects_found'] ??
      'No subjects found. Create a subject first.';
  String get refresh => _localizedValues['refresh'] ?? 'Refresh';
  String get selectSubjectForDocument =>
      _localizedValues['select_subject_for_document'] ??
      'Select a subject for this document';
  String get uploadInstructions =>
      _localizedValues['upload_instructions'] ?? 'Upload Instructions';
  String get uploadInstructionsDescription =>
      _localizedValues['upload_instructions_description'] ??
      'Upload your study materials to create personalized flashcards, practice exams, and study sessions.';
  String get supportedFormats =>
      _localizedValues['supported_formats'] ?? 'Supported Formats';
  String get pdf => _localizedValues['pdf'] ?? 'PDF';
  String get portableDocumentFormat =>
      _localizedValues['portable_document_format'] ??
      'Portable Document Format';
  String get docx => _localizedValues['docx'] ?? 'DOCX';
  String get microsoftWord =>
      _localizedValues['microsoft_word'] ?? 'Microsoft Word';
  String get txt => _localizedValues['txt'] ?? 'TXT';
  String get plainText => _localizedValues['plain_text'] ?? 'Plain Text';
  String get md => _localizedValues['md'] ?? 'MD';
  String get markdown => _localizedValues['markdown'] ?? 'Markdown';
  String get uploadTips => _localizedValues['upload_tips'] ?? 'Upload Tips';
  String get uploadTip1 =>
      _localizedValues['upload_tip_1'] ??
      '• Use clear, high-quality documents for better text extraction';
  String get uploadTip2 =>
      _localizedValues['upload_tip_2'] ??
      '• Organize content with headings and bullet points';
  String get uploadTip3 =>
      _localizedValues['upload_tip_3'] ??
      '• Keep file size under 10MB for faster processing';
  String get uploadTip4 =>
      _localizedValues['upload_tip_4'] ??
      '• Ensure text is selectable (not scanned images)';
  String get pleaseSelectSubject =>
      _localizedValues['please_select_subject'] ??
      'Please select a subject for this document';
  String get userNotLoggedIn =>
      _localizedValues['user_not_logged_in'] ?? 'User not logged in';
  String get preparingUpload =>
      _localizedValues['preparing_upload'] ?? 'Preparing upload...';
  String get uploadingFile =>
      _localizedValues['uploading_file'] ?? 'Uploading file...';
  String get processingDocument =>
      _localizedValues['processing_document'] ?? 'Processing document...';
  String get extractingTextGeneratingFlashcards =>
      _localizedValues['extracting_text_generating_flashcards'] ??
      'Extracting text and generating flashcards...';
  String get processingComplete =>
      _localizedValues['processing_complete'] ?? 'Processing complete!';
  String documentUploadedSuccessfully(int count) =>
      _localizedValues['document_uploaded_successfully']
          ?.replaceAll('{count}', count.toString()) ??
      'Document uploaded and $count flashcard(s) saved successfully!';
  String get uploadFailed =>
      _localizedValues['upload_failed'] ?? 'Upload failed';

  // Flashcard Preview Screen translations
  String get reviewFlashcards =>
      _localizedValues['review_flashcards'] ?? 'Review Flashcards';
  String get deleteSelected =>
      _localizedValues['delete_selected'] ?? 'Delete Selected';
  String get selectCards => _localizedValues['select_cards'] ?? 'Select Cards';
  String generatedFrom(String name) =>
      _localizedValues['generated_from']?.replaceAll('{name}', name) ??
      'Generated from: $name';
  String get totalCards => _localizedValues['total_cards'] ?? 'Total Cards';
  String get selected => _localizedValues['selected'] ?? 'Selected';
  String get topics => _localizedValues['topics'] ?? 'Topics';
  String get noQuestion => _localizedValues['no_question'] ?? 'No question';
  String get noAnswer => _localizedValues['no_answer'] ?? 'No answer';
  String get difficulty => _localizedValues['difficulty'] ?? 'Difficulty';
  String get veryEasy => _localizedValues['very_easy'] ?? 'Very Easy';
  String get easy => _localizedValues['easy'] ?? 'Easy';
  String get medium => _localizedValues['medium'] ?? 'Medium';
  String get hard => _localizedValues['hard'] ?? 'Hard';
  String get veryHard => _localizedValues['very_hard'] ?? 'Very Hard';
  String get noFlashcardsToReview =>
      _localizedValues['no_flashcards_to_review'] ?? 'No flashcards to review';
  String get goBack => _localizedValues['go_back'] ?? 'Go Back';
  String get discardAll => _localizedValues['discard_all'] ?? 'Discard All';
  String saveCardsCount(int count) =>
      _localizedValues['save_cards_count']
          ?.replaceAll('{count}', count.toString()) ??
      'Save $count Cards';
  String get saving => _localizedValues['saving'] ?? 'Saving...';
  String get deleteFlashcard =>
      _localizedValues['delete_flashcard'] ?? 'Delete Flashcard';
  String get confirmDeleteFlashcard =>
      _localizedValues['confirm_delete_flashcard'] ??
      'Are you sure you want to delete this flashcard?';
  String get flashcardDeleted =>
      _localizedValues['flashcard_deleted'] ?? 'Flashcard deleted';
  String get deleteSelectedCards =>
      _localizedValues['delete_selected_cards'] ?? 'Delete Selected Cards';
  String confirmDeleteMultipleFlashcards(int count) =>
      _localizedValues['confirm_delete_multiple_flashcards']
          ?.replaceAll('{count}', count.toString()) ??
      'Are you sure you want to delete $count flashcard(s)?';
  String get discardAllFlashcards =>
      _localizedValues['discard_all_flashcards'] ?? 'Discard All Flashcards';
  String get confirmDiscardAll =>
      _localizedValues['confirm_discard_all'] ??
      'Are you sure you want to discard all generated flashcards? This action cannot be undone.';
  String get discard => _localizedValues['discard'] ?? 'Discard';
  String get noFlashcardsToSave =>
      _localizedValues['no_flashcards_to_save'] ?? 'No flashcards to save';
  String get general => _localizedValues['general'] ?? 'General';
  String errorSavingFlashcards(String error) =>
      _localizedValues['error_saving_flashcards']
          ?.replaceAll('{error}', error) ??
      'Error saving flashcards: $error';
  String get deckCreated => _localizedValues['deck_created'] ?? 'Deck Created!';
  String get publishToMarketplace =>
      _localizedValues['publish_to_marketplace'] ?? 'Publish to Marketplace';
  String publishToMarketplaceQuestion(String name) =>
      _localizedValues['publish_to_marketplace_question']
          ?.replaceAll('{name}', name) ??
      'Would you like to publish "$name" to the marketplace?';
  String get maybeLater => _localizedValues['maybe_later'] ?? 'Maybe Later';
  String flashcardDeckGenerated(String name) =>
      _localizedValues['flashcard_deck_generated']
          ?.replaceAll('{name}', name) ??
      'Flashcard deck generated from "$name"';
  String get editFlashcard =>
      _localizedValues['edit_flashcard'] ?? 'Edit Flashcard';
  String get enterQuestion =>
      _localizedValues['enter_question'] ?? 'Enter question';
  String get enterAnswer => _localizedValues['enter_answer'] ?? 'Enter answer';
  String get topic => _localizedValues['topic'] ?? 'Topic';
  String get enterTopic => _localizedValues['enter_topic'] ?? 'Enter topic';
  String get flashcardUpdated =>
      _localizedValues['flashcard_updated'] ?? 'Flashcard updated';

  // Chat Settings Screen translations
  String get chatSettings =>
      _localizedValues['chat_settings'] ?? 'Chat Settings';
  String get customizeChatExperience =>
      _localizedValues['customize_chat_experience'] ??
      'Customize your chat experience with personalized settings';
  String get soundNotifications =>
      _localizedValues['sound_notifications'] ?? 'Sound Notifications';
  String get playSoundWhenReceiving =>
      _localizedValues['play_sound_when_receiving'] ??
      'Play sound when receiving messages';
  String get vibration => _localizedValues['vibration'] ?? 'Vibration';
  String get vibrateWhenReceiving =>
      _localizedValues['vibrate_when_receiving'] ??
      'Vibrate when receiving messages';
  String get typingIndicator =>
      _localizedValues['typing_indicator'] ?? 'Typing Indicator';
  String get showWhenAiTyping =>
      _localizedValues['show_when_ai_typing'] ?? 'Show when AI is typing';
  String get display => _localizedValues['display'] ?? 'Display';
  String get useDarkTheme =>
      _localizedValues['use_dark_theme'] ?? 'Use dark theme for chat';
  String get fontSize => _localizedValues['font_size'] ?? 'Font Size';
  String get small => _localizedValues['small'] ?? 'Small';
  String get large => _localizedValues['large'] ?? 'Large';
  String get extraLarge => _localizedValues['extra_large'] ?? 'Extra Large';
  String get privacy => _localizedValues['privacy'] ?? 'Privacy';
  String get readReceipts =>
      _localizedValues['read_receipts'] ?? 'Read Receipts';
  String get showWhenMessagesRead =>
      _localizedValues['show_when_messages_read'] ??
      'Show when messages are read';
  String get clearChatHistory =>
      _localizedValues['clear_chat_history'] ?? 'Clear Chat History';
  String get deleteAllChatMessages =>
      _localizedValues['delete_all_chat_messages'] ??
      'Delete all chat messages';
  String get exportChatData =>
      _localizedValues['export_chat_data'] ?? 'Export Chat Data';
  String get downloadChatHistory =>
      _localizedValues['download_chat_history'] ?? 'Download your chat history';
  String get dataAndStorage =>
      _localizedValues['data_and_storage'] ?? 'Data & Storage';
  String get autoSaveMessages =>
      _localizedValues['auto_save_messages'] ?? 'Auto-save Messages';
  String get automaticallySaveChatHistory =>
      _localizedValues['automatically_save_chat_history'] ??
      'Automatically save chat history';
  String get storageUsage =>
      _localizedValues['storage_usage'] ?? 'Storage Usage';
  String get manageChatStorage =>
      _localizedValues['manage_chat_storage'] ?? 'Manage chat storage';
  String get backupSettings =>
      _localizedValues['backup_settings'] ?? 'Backup Settings';
  String get configureChatBackup =>
      _localizedValues['configure_chat_backup'] ?? 'Configure chat backup';
  String get saveSettings =>
      _localizedValues['save_settings'] ?? 'Save Settings';
  String get resetToDefaults =>
      _localizedValues['reset_to_defaults'] ?? 'Reset to Defaults';
  String get chatSettingsSaved =>
      _localizedValues['chat_settings_saved'] ??
      'Chat settings saved successfully!';

  // Voice Note Player Screen
  String get editVoiceNote =>
      _localizedValues['edit_voice_note'] ?? 'Edit Voice Note';
  String get deleteVoiceNote =>
      _localizedValues['delete_voice_note'] ?? 'Delete Voice Note';
  String get publicLabel => _localizedValues['public'] ?? 'Public';
  String get voiceNoteDeletedSuccessfully =>
      _localizedValues['voice_note_deleted_successfully'] ??
      'Voice note deleted successfully';
  String get errorDeletingVoiceNote =>
      _localizedValues['error_deleting_voice_note'] ??
      'Error deleting voice note';
  String get errorSavingChanges =>
      _localizedValues['error_saving_changes'] ?? 'Error saving changes';
  String get errorUpdatingBookmark =>
      _localizedValues['error_updating_bookmark'] ?? 'Error updating bookmark';
  String get noNextVoiceNote =>
      _localizedValues['no_next_voice_note'] ?? 'No next voice note';
  String get noPreviousVoiceNote =>
      _localizedValues['no_previous_voice_note'] ?? 'No previous voice note';

  // Voice Notes Screen
  String get voiceNotes => _localizedValues['voice_notes'] ?? 'Voice Notes';
  String get play => _localizedValues['play'] ?? 'Play';
  String get bookmark => _localizedValues['bookmark'] ?? 'Bookmark';
  String get chooseFile => _localizedValues['choose_file'] ?? 'Choose File';
  String get fromLibrary => _localizedValues['from_library'] ?? 'From Library';
  String get recordVoiceNote =>
      _localizedValues['record_voice_note'] ?? 'Record Voice Note';
  String get audioLibrary =>
      _localizedValues['audio_library'] ?? 'Audio Library';
  String get selectAudioCategory =>
      _localizedValues['select_audio_category'] ??
      'Select an audio category to browse available content:';
  String get availableAudioContent =>
      _localizedValues['available_audio_content'] ?? 'Available audio content:';
  String get mathematics => _localizedValues['mathematics'] ?? 'Mathematics';
  String get physics => _localizedValues['physics'] ?? 'Physics';
  String get chemistry => _localizedValues['chemistry'] ?? 'Chemistry';
  String downloading(String title) =>
      _localizedValues['downloading']?.replaceAll('{title}', title) ??
      'Downloading $title...';
  String libraryTitle(String category) =>
      _localizedValues['library_title']?.replaceAll('{category}', category) ??
      '$category Library';
  String get errorPickingAudioFile =>
      _localizedValues['error_picking_audio_file'] ??
      'Error picking audio file';

  // Voice Notes Screen - Additional
  String get uploadAudioFile =>
      _localizedValues['upload_audio_file'] ?? 'Upload Audio File';
  String get uploadAudioFileDescription =>
      _localizedValues['upload_audio_file_description'] ??
      'Upload audio files from your device to create voice notes';
  String get accessPreRecordedLectures =>
      _localizedValues['access_pre_recorded_lectures'] ??
      'Access pre-recorded lectures and study materials';
  String get noPublicNotes =>
      _localizedValues['no_public_notes'] ?? 'No Public Notes';
  String get shareVoiceNotesPublicly =>
      _localizedValues['share_voice_notes_publicly'] ??
      'Share your voice notes publicly to help other students learn';
  String get noVoiceNotes =>
      _localizedValues['no_voice_notes'] ?? 'No Voice Notes';
  String get startCreatingVoiceNotes =>
      _localizedValues['start_creating_voice_notes'] ??
      'Start creating voice notes to enhance your learning';
  String deleteVoiceNoteConfirmation(String title) =>
      _localizedValues['delete_voice_note_confirmation']
          ?.replaceAll('{title}', title) ??
      'Are you sure you want to delete "$title"?';
  String get voiceNoteDeleted =>
      _localizedValues['voice_note_deleted'] ??
      'Voice note deleted successfully';
  String get errorDeletingVoiceNoteGeneric =>
      _localizedValues['error_deleting_voice_note_generic'] ??
      'Error deleting voice note';
  String get removedFromBookmarks =>
      _localizedValues['removed_from_bookmarks'] ?? 'Removed from bookmarks';
  String get addedToBookmarks =>
      _localizedValues['added_to_bookmarks'] ?? 'Added to bookmarks';
  String sharingTitle(String title) =>
      _localizedValues['sharing_title']?.replaceAll('{title}', title) ??
      'Sharing $title';
  String editingTitle(String title) =>
      _localizedValues['editing_title']?.replaceAll('{title}', title) ??
      'Editing $title';
  String get selectAudioCategoryDescription =>
      _localizedValues['select_audio_category_description'] ??
      'Select an audio category to browse available content:';
  String get basicConcepts =>
      _localizedValues['basic_concepts'] ?? 'Basic Concepts';
  String introductionTo(String subject) =>
      _localizedValues['introduction_to']?.replaceAll('{subject}', subject) ??
      'Introduction to $subject';
  String get advancedTopics =>
      _localizedValues['advanced_topics'] ?? 'Advanced Topics';
  String complexConcepts(String subject) =>
      _localizedValues['complex_concepts']?.replaceAll('{subject}', subject) ??
      'Complex $subject concepts';
  String get problemSolving =>
      _localizedValues['problem_solving'] ?? 'Problem Solving';
  String problemExamples(String subject) =>
      _localizedValues['problem_examples']?.replaceAll('{subject}', subject) ??
      '$subject problem examples';
  String get mathematicsLectures =>
      _localizedValues['mathematics_lectures'] ?? 'Mathematics Lectures';
  String get audioLectures =>
      _localizedValues['audio_lectures'] ?? '50+ audio lectures';
  String get physicsConcepts =>
      _localizedValues['physics_concepts'] ?? 'Physics Concepts';
  String get conceptExplanations =>
      _localizedValues['concept_explanations'] ?? '30+ concept explanations';
  String get chemistryReactions =>
      _localizedValues['chemistry_reactions'] ?? 'Chemistry Reactions';
  String get reactionExplanations =>
      _localizedValues['reaction_explanations'] ?? '25+ reaction explanations';
  String get biologyTopics =>
      _localizedValues['biology_topics'] ?? 'Biology Topics';
  String get topicDiscussions =>
      _localizedValues['topic_discussions'] ?? '40+ topic discussions';

  // Voice Notes Screen - Empty States
  String get noVoiceNotesYet =>
      _localizedValues['no_voice_notes_yet'] ?? 'No Voice Notes Yet';
  String get recordFirstVoiceNote =>
      _localizedValues['record_first_voice_note'] ??
      'Record your first voice note to get started with audio learning';
  String get noBookmarkedNotes =>
      _localizedValues['no_bookmarked_notes'] ?? 'No Bookmarked Notes';
  String get bookmarkFavoriteNotes =>
      _localizedValues['bookmark_favorite_notes'] ??
      'Bookmark your favorite voice notes to access them quickly';

  // Create Voice Note Screen
  String get createVoiceNote =>
      _localizedValues['create_voice_note'] ?? 'Create Voice Note';
  String get preparingVoiceNote =>
      _localizedValues['preparing_voice_note'] ?? 'Preparing voice note...';
  String get recordOrUploadAudioNote =>
      _localizedValues['record_or_upload_audio_note'] ??
      'Record or upload an audio note, then add details before saving.';
  String get audioRecording =>
      _localizedValues['audio_recording'] ?? 'Audio Recording';
  String get recordNewVoiceNoteOrUpload =>
      _localizedValues['record_new_voice_note_or_upload'] ??
      'Record a new voice note or upload an audio file';
  String get record => _localizedValues['record'] ?? 'Record';
  String get upload => _localizedValues['upload'] ?? 'Upload';
  String get audioFileReady =>
      _localizedValues['audio_file_ready'] ?? 'Audio File Ready';
  String get removeAudio => _localizedValues['remove_audio'] ?? 'Remove Audio';
  String get voiceNoteDetails =>
      _localizedValues['voice_note_details'] ?? 'Voice Note Details';
  String get title => _localizedValues['title'] ?? 'Title';
  String get pleaseEnterTitle =>
      _localizedValues['please_enter_title'] ?? 'Please enter a title';
  String get descriptionOptional =>
      _localizedValues['description_optional'] ?? 'Description (Optional)';
  String get voiceNoteType =>
      _localizedValues['voice_note_type'] ?? 'Voice Note Type';
  String get type => _localizedValues['type'] ?? 'Type';
  String get studyNote => _localizedValues['study_note'] ?? 'Study Note';
  String get reminder => _localizedValues['reminder'] ?? 'Reminder';
  String get lecture => _localizedValues['lecture'] ?? 'Lecture';
  String get summaryType => _localizedValues['summary_type'] ?? 'Summary';
  String get subject => _localizedValues['subject'] ?? 'Subject';
  String get message => _localizedValues['message'] ?? 'Message';
  String get tags => _localizedValues['tags'] ?? 'Tags';
  String get tagsHelperText =>
      _localizedValues['tags_helper_text'] ??
      'Add tags to help organize your voice notes (comma-separated)';
  String get tagsHint =>
      _localizedValues['tags_hint'] ?? 'e.g., math, algebra, homework';
  String get makePublic => _localizedValues['make_public'] ?? 'Make Public';
  String get makePublicDescription =>
      _localizedValues['make_public_description'] ??
      'Allow other students to discover and use this voice note';
  String get saveVoiceNote =>
      _localizedValues['save_voice_note'] ?? 'Save Voice Note';
  String get pleaseRecordOrUploadAudio =>
      _localizedValues['please_record_or_upload_audio'] ??
      'Please record or upload an audio file';
  String get voiceNoteCreatedSuccessfully =>
      _localizedValues['voice_note_created_successfully'] ??
      'Voice note created successfully!';
  String get errorCreatingVoiceNote =>
      _localizedValues['error_creating_voice_note'] ??
      'Error creating voice note';
  String get duration => _localizedValues['duration'] ?? 'Duration';

  // Battle Statistics Screen
  String get shareStatistics =>
      _localizedValues['share_statistics'] ?? 'Share Statistics';
  String get totalBattles =>
      _localizedValues['total_battles'] ?? 'Total Battles';
  String get winRate => _localizedValues['win_rate'] ?? 'Win Rate';
  String get longestStreak =>
      _localizedValues['longest_streak'] ?? 'Longest Streak';
  String get avgAccuracy => _localizedValues['avg_accuracy'] ?? 'Avg Accuracy';
  String get perfectGames =>
      _localizedValues['perfect_games'] ?? 'Perfect Games';
  String get battleRecord =>
      _localizedValues['battle_record'] ?? 'Battle Record';
  String get wins => _localizedValues['wins'] ?? 'Wins';
  String get losses => _localizedValues['losses'] ?? 'Losses';
  String get draws => _localizedValues['draws'] ?? 'Draws';
  String get performanceBySubject =>
      _localizedValues['performance_by_subject'] ?? 'Performance by Subject';
  String get battles => _localizedValues['battles'] ?? 'battles';
  String get trends => _localizedValues['trends'] ?? 'Trends';
  String get winRateTrend =>
      _localizedValues['win_rate_trend'] ?? 'Win Rate Trend';
  String get accuracyTrend =>
      _localizedValues['accuracy_trend'] ?? 'Accuracy Trend';
  String get subjectComparison =>
      _localizedValues['subject_comparison'] ?? 'Subject Comparison';
  String get scoreDistribution =>
      _localizedValues['score_distribution'] ?? 'Score Distribution';
  String get noAchievementsYet =>
      _localizedValues['no_achievements_yet'] ?? 'No achievements yet';
  String get playBattlesToUnlockAchievements =>
      _localizedValues['play_battles_to_unlock_achievements'] ??
      'Play battles to unlock achievements!';
  String get unlocked => _localizedValues['unlocked'] ?? 'Unlocked';
  String get locked => _localizedValues['locked'] ?? 'Locked';
  String get unknownError =>
      _localizedValues['unknown_error'] ?? 'Unknown error';
  String get creatingScreenshot =>
      _localizedValues['creating_screenshot'] ?? 'Creating screenshot...';
  String get failedToCaptureScreenshot =>
      _localizedValues['failed_to_capture_screenshot'] ??
      'Failed to capture screenshot';
  String get statisticsSharedSuccessfully =>
      _localizedValues['statistics_shared_successfully'] ??
      'Statistics shared successfully!';
  String get failedToShare =>
      _localizedValues['failed_to_share'] ?? 'Failed to share';
  String get failedToLoadStatistics =>
      _localizedValues['failed_to_load_statistics'] ??
      'Failed to load statistics';
  String get pleaseSignInToViewStatistics =>
      _localizedValues['please_sign_in_to_view_statistics'] ??
      'Please sign in to view statistics';

  // Battle Replay Screen
  String get battleReplay =>
      _localizedValues['battle_replay'] ?? 'Battle Replay';
  String get loadingReplay =>
      _localizedValues['loading_replay'] ?? 'Loading replay...';
  String get errorLoadingReplay =>
      _localizedValues['error_loading_replay'] ?? 'Error Loading Replay';
  String get userNotAuthenticated =>
      _localizedValues['user_not_authenticated'] ?? 'User not authenticated';
  String get yourTime => _localizedValues['your_time'] ?? 'Your Time';
  String get opponentTime =>
      _localizedValues['opponent_time'] ?? 'Opponent Time';
  String get points => _localizedValues['points'] ?? 'Points';
  String get showExplanation =>
      _localizedValues['show_explanation'] ?? 'Show Explanation';
  String get hideExplanation =>
      _localizedValues['hide_explanation'] ?? 'Hide Explanation';
  String get explanation => _localizedValues['explanation'] ?? 'Explanation';
  String get you => _localizedValues['you'] ?? 'You';
  String get opp => _localizedValues['opp'] ?? 'Opp';
  String questionOf(int current, int total) =>
      _localizedValues['question_of']
          ?.replaceAll('{current}', current.toString())
          .replaceAll('{total}', total.toString()) ??
      'Question $current of $total';

  // Pricing Page
  String get premium => _localizedValues['premium'] ?? 'PREMIUM';
  String get unlockYourFullLearningPotential =>
      _localizedValues['unlock_your_full_learning_potential'] ??
      'Unlock Your Full\nLearning Potential';
  String get choosePerfectPlan =>
      _localizedValues['choose_perfect_plan'] ??
      'Choose the perfect plan for your educational journey';
  String get noPaymentsRequired =>
      _localizedValues['no_payments_required'] ??
      'No payments required • Free premium access for testing';
  String get sevenDayFreeTrial =>
      _localizedValues['seven_day_free_trial'] ?? '7-Day Free Trial';
  String get experienceAllPremiumFeatures =>
      _localizedValues['experience_all_premium_features'] ??
      'Experience all premium features risk-free!';
  String get mostPopular => _localizedValues['most_popular'] ?? 'MOST POPULAR';
  String get current => _localizedValues['current'] ?? 'CURRENT';
  String get month => _localizedValues['month'] ?? 'month';
  String get months => _localizedValues['months'] ?? 'months';
  String get withoutDiscount =>
      _localizedValues['without_discount'] ?? 'without discount';
  String get subscribe => _localizedValues['subscribe'] ?? 'Subscribe';
  String get getStarted => _localizedValues['get_started'] ?? 'Get Started';
  String get startFreeTrial =>
      _localizedValues['start_free_trial'] ?? 'Start Free Trial';
  String get compareFeatures =>
      _localizedValues['compare_features'] ?? 'Compare Features';
  String get frequentlyAskedQuestions =>
      _localizedValues['frequently_asked_questions'] ??
      'Frequently Asked Questions';
  String get faqCancelAnytime =>
      _localizedValues['faq_cancel_anytime'] ??
      'Can I cancel my subscription anytime?';
  String get faqCancelAnytimeAnswer =>
      _localizedValues['faq_cancel_anytime_answer'] ??
      'Yes, you can cancel your subscription at any time. Your access will continue until the end of your billing period.';
  String get faqTrialQuestion =>
      _localizedValues['faq_trial_question'] ??
      'What happens after the free trial?';
  String get faqTrialAnswer =>
      _localizedValues['faq_trial_answer'] ??
      'After your 7-day free trial, you\'ll be automatically charged unless you cancel before the trial ends.';
  String get faqPaymentMethods =>
      _localizedValues['faq_payment_methods'] ??
      'What payment methods do you accept?';
  String get faqPaymentMethodsAnswer =>
      _localizedValues['faq_payment_methods_answer'] ??
      'We accept credit/debit cards through Stripe and mobile money through Flutterwave.';
  String get processingPayment =>
      _localizedValues['processing_payment'] ?? 'Processing payment...';
  String get subscriptionSuccessful =>
      _localizedValues['subscription_successful'] ?? 'Subscription successful!';
  String get paymentFailed =>
      _localizedValues['payment_failed'] ?? 'Payment failed';
  String get currentPlan => _localizedValues['current_plan'] ?? 'Current Plan';
  String get subscribeNow =>
      _localizedValues['subscribe_now'] ?? 'Subscribe Now';
  String get allPlansInclude =>
      _localizedValues['all_plans_include'] ?? 'All Plans Include';
  String get aiPoweredStudyAssistant =>
      _localizedValues['ai_powered_study_assistant'] ??
      'AI-Powered Study Assistant';
  String get advancedLearningAnalytics =>
      _localizedValues['advanced_learning_analytics'] ??
      'Advanced Learning Analytics';
  String get prioritySupport =>
      _localizedValues['priority_support'] ?? '24/7 Priority Support';
  String get crossDeviceSync =>
      _localizedValues['cross_device_sync'] ?? 'Cross-Device Sync';
  String get secureAndPrivate =>
      _localizedValues['secure_and_private'] ?? 'Secure & Private';
  String get goodToKnow => _localizedValues['good_to_know'] ?? 'Good to Know';
  String get cancelAnytime =>
      _localizedValues['cancel_anytime'] ??
      'Cancel anytime, no questions asked';
  String get moneyBackGuarantee =>
      _localizedValues['money_back_guarantee'] ?? '7-day money-back guarantee';
  String get instantAccess =>
      _localizedValues['instant_access'] ?? 'Instant access to all features';
  String get noHiddenFees =>
      _localizedValues['no_hidden_fees'] ?? 'No hidden fees or charges';
  String get initializingPayment =>
      _localizedValues['initializing_payment'] ?? 'Initializing payment...';
  String get creatingTestSubscription =>
      _localizedValues['creating_test_subscription'] ??
      'Creating test subscription...';
  String get testAccessGranted =>
      _localizedValues['test_access_granted'] ?? 'Test Access Granted!';
  String get testingModeFreePremium =>
      _localizedValues['testing_mode_free_premium'] ??
      '🧪 Testing Mode: FREE Premium Access';
  String get noChargesApplied =>
      _localizedValues['no_charges_applied'] ??
      'No charges applied. This is a test subscription for development.';
  String get subscriptionActivated =>
      _localizedValues['subscription_activated'] ??
      'Your subscription has been activated!';
  String get plan => _localizedValues['plan'] ?? 'Plan';
  String get amount => _localizedValues['amount'] ?? 'Amount';
  String get expires => _localizedValues['expires'] ?? 'Expires';
  String get fullAccessToPremiumFeatures =>
      _localizedValues['full_access_to_premium_features'] ??
      'You now have full access to all premium features!';
  String get couldNotProcessPayment =>
      _localizedValues['could_not_process_payment'] ??
      'We couldn\'t process your payment.';
  String get checkPaymentDetails =>
      _localizedValues['check_payment_details'] ??
      'Please check your payment details and try again.';
  String get activatingFreeTrial =>
      _localizedValues['activating_free_trial'] ?? 'Activating free trial...';
  String get freeTrialActivated =>
      _localizedValues['free_trial_activated'] ??
      'Your free trial has been activated!';
  String get trialEnds => _localizedValues['trial_ends'] ?? 'Trial ends';
  String get testingModeNoCharges =>
      _localizedValues['testing_mode_no_charges'] ??
      'TESTING MODE: No charges applied';
  String get comingSoon => _localizedValues['coming_soon'] ?? 'Coming Soon';
  String get flutterwaveBeingConfigured =>
      _localizedValues['flutterwave_being_configured'] ??
      'Flutterwave payments are being configured.';
  String get useStripeOrContactSupport =>
      _localizedValues['use_stripe_or_contact_support'] ??
      'Please use Stripe for now or contact support.';
  String get paymentError =>
      _localizedValues['payment_error'] ?? 'Payment Error';
  String get unableToInitializePayment =>
      _localizedValues['unable_to_initialize_payment'] ??
      'Unable to initialize payment.';
  String get tryAgainOrContactSupport =>
      _localizedValues['try_again_or_contact_support'] ??
      'Please try again or contact support.';
  String get securePaymentsVia =>
      _localizedValues['secure_payments_via'] ?? 'Secure payments via';
  String get free => _localizedValues['free'] ?? 'FREE';

  // Notification Test Screen (Developer)
  String get notificationTests =>
      _localizedValues['notification_tests'] ?? 'Notification Tests';

  // Premium AI Chat Screen
  String get flaireAiAssistant =>
      _localizedValues['flaire_ai_assistant'] ?? 'FLAIRE AI Assistant';
  String get newConversation =>
      _localizedValues['new_conversation'] ?? 'New Conversation';
  String get online => _localizedValues['online'] ?? 'Online';
  String get askMeAnything =>
      _localizedValues['ask_me_anything'] ?? 'Ask me anything...';
  String get messageCopiedToClipboard =>
      _localizedValues['message_copied_to_clipboard'] ??
      'Message copied to clipboard';
  String get flaireAiConversation =>
      _localizedValues['flaire_ai_conversation'] ?? 'FLAIRE AI Conversation';
  String get generatingImageWithImagen =>
      _localizedValues['generating_image_with_imagen'] ??
      'Generating image with Imagen 3...';
  String get generatingVideoWithVeo =>
      _localizedValues['generating_video_with_veo'] ??
      'Generating video with Veo 2...';
  String get imageGenerationFailed =>
      _localizedValues['image_generation_failed'] ?? 'Image generation failed';
  String get videoGenerationFailed =>
      _localizedValues['video_generation_failed'] ?? 'Video generation failed';
  String get videoGeneratedSuccessfully =>
      _localizedValues['video_generated_successfully'] ??
      'Video generated successfully!';
  String get generatedImage =>
      _localizedValues['generated_image'] ?? 'Generated Image';
  String get generatedVideo =>
      _localizedValues['generated_video'] ?? 'Generated Video';
  String get view => _localizedValues['view'] ?? 'View';
  String get generatedWithFlaireAi =>
      _localizedValues['generated_with_flaire_ai'] ??
      'Generated with FLAIRE AI';
  String get failedToSaveImage =>
      _localizedValues['failed_to_save_image'] ?? 'Failed to save image';
  String get failedToSaveVideo =>
      _localizedValues['failed_to_save_video'] ?? 'Failed to save video';
  String get failedToLoadImage =>
      _localizedValues['failed_to_load_image'] ?? 'Failed to load image';
  String get sendEmailViaGmail =>
      _localizedValues['send_email_via_gmail'] ?? 'Send Email via Gmail';
  String get to => _localizedValues['to'] ?? 'To';
  String get recipientEmail =>
      _localizedValues['recipient_email'] ?? 'recipient@example.com';
  String get pleaseFillInAllFields =>
      _localizedValues['please_fill_in_all_fields'] ??
      'Please fill in all fields';
  String get gmailAuthenticationFailed =>
      _localizedValues['gmail_authentication_failed'] ??
      'Gmail authentication failed. Please sign in with your Google account.';
  String get emailSentSuccessfully =>
      _localizedValues['email_sent_successfully'] ?? 'Email sent successfully!';
  String get failedToSendEmail =>
      _localizedValues['failed_to_send_email'] ?? 'Failed to send email';
  String get showLocation =>
      _localizedValues['show_location'] ?? 'Show Location';
  String get enterAddressOrCoordinates =>
      _localizedValues['enter_address_or_coordinates'] ??
      'Enter an address, place name, or coordinates (lat,long):';
  String get coordinatesHint =>
      _localizedValues['coordinates_hint'] ??
      'e.g. 37.7749,-122.4194 or Golden Gate Bridge';
  String get show => _localizedValues['show'] ?? 'Show';
  String get ok => _localizedValues['ok'] ?? 'OK';
  String get couldNotOpenGoogleMaps =>
      _localizedValues['could_not_open_google_maps'] ??
      'Could not open Google Maps';
  String get generatingInBackground =>
      _localizedValues['generating_in_background'] ?? 'Generating';
  String get inBackground =>
      _localizedValues['in_background'] ?? 'in background...';
  String get thisMayTakeMinutes =>
      _localizedValues['this_may_take_minutes'] ??
      'This may take 2-10 minutes. Please wait...';
  String get progressLabel => _localizedValues['progress_label'] ?? 'Progress';
  String get estimatedTimeRemaining =>
      _localizedValues['estimated_time_remaining'] ??
      'Estimated time remaining';
  String get welcomeAiAssistant =>
      _localizedValues['welcome_ai_assistant'] ??
      'Hello! I\'m your FLAIRE AI assistant. I can help you with:';
  String get aiCapabilities =>
      _localizedValues['ai_capabilities'] ??
      '🎨 Generate images and videos\n🌐 Search the internet\n📧 Manage your Gmail\n🗺️ Find locations on Google Maps\n🎙️ Voice conversations';
  String get howCanIAssist =>
      _localizedValues['how_can_i_assist'] ?? 'How can I assist you today?';

  // English translations
  static const Map<String, String> _english = {
    'app_name': 'FLAIRE',
    'welcome': 'Welcome',
    'login': 'Login',
    'signup': 'Sign Up',
    'email': 'Email',
    'password': 'Password',
    'forgot_password': 'Forgot Password?',
    'reset_password': 'Reset Password',
    'check_your_email': 'Check Your Email',
    'send_reset_link': 'Send Reset Link',
    'password_reset_description':
        "Don't worry! Enter your email address and we'll send you a link to reset your password.",
    'password_reset_sent_description':
        "We've sent a password reset link to your email address. Please check your inbox and follow the instructions to reset your password.",
    'resend_email': 'Resend Email',
    'remember_your_password': 'Remember your password?',
    'check_email_and_reset_password':
        'Please check your email and follow the instructions to reset your password.',
    'confirm_password': 'Confirm Password',
    'display_name': 'Display Name',
    'logout': 'Logout',
    'dashboard': 'Dashboard',
    'study': 'Study',
    'exams': 'Exams',
    'review': 'Review',
    'analytics': 'Analytics',
    'chat': 'Chat',
    'settings': 'Settings',
    'profile': 'Profile',
    'flashcards': 'Flashcards',
    'ai_tutor': 'AI Tutor',
    'study_session': 'Study Session',
    'practice_quiz': 'Practice Quiz',
    'progress_tracking': 'Progress Tracking',
    'achievements': 'Achievements',
    'leaderboard': 'Leaderboard',
    'badges': 'Badges',
    'streak': 'Streak',
    'xp_points': 'XP Points',
    'friends': 'Friends',
    'study_groups': 'Study Groups',
    'challenges': 'Challenges',
    'invite_friends': 'Invite Friends',
    'save': 'Save',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'edit': 'Edit',
    'share': 'Share',
    'send': 'Send',
    'next': 'Next',
    'back': 'Back',
    'finish': 'Finish',
    'skip': 'Skip',
    'loading': 'Loading...',
    'error': 'Error',
    'success': 'Success',
    'no_data_available': 'No data available',
    'try_again': 'Try Again',
    // Marketplace
    'marketplace': 'Marketplace',
    'buy_notes': 'Buy Notes',
    'sell_notes': 'Sell Notes',
    'my_earnings': 'My Earnings',
    'publish_note': 'Publish Note',
    'note_title': 'Note Title',
    'note_description': 'Description',
    'price_in_lp': 'Price (LP)',
    'upload_file': 'Upload File',
    'select_subject': 'Select Subject',
    'trending': 'Trending',
    'recent': 'Recent',
    'top_rated': 'Top Rated',
    'my_purchases': 'My Purchases',
    'unlock_note': 'Unlock Note',
    'note_details': 'Note Details',
    'seller_info': 'Seller Info',
    'purchase_success': 'Purchase Successful!',
    'insufficient_balance': 'Insufficient Balance',
    // Common UI
    'search': 'Search',
    'filter': 'Filter',
    'sort': 'Sort',
    'apply': 'Apply',
    'reset': 'Reset',
    'close': 'Close',
    'confirm': 'Confirm',
    'view_all': 'View All',
    'select_language': 'Select Language',
    'language_changed': 'Language changed successfully',
    'dark_mode': 'Dark Mode',
    'light_mode': 'Light Mode',
    'notifications': 'Notifications',
    // Settings Screen
    'customize_experience': 'Customize your experience',
    'appearance': 'Appearance',
    'study_preferences': 'Study Preferences',
    'study_reminders': 'Study Reminders',
    'set_daily_reminders': 'Set daily study reminders',
    'session_duration': 'Session Duration',
    'default_session_length': 'Default study session length',
    'sound_effects': 'Sound Effects',
    'enable_disable_sounds': 'Enable/disable study sounds',
    'visual_content_preferences': 'Visual Content Preferences',
    'diagram_preferences': 'Diagram Preferences',
    'customize_diagram_style':
        'Customize diagram style, complexity, and colors',
    'cache_management': 'Cache Management',
    'view_cached_diagrams': 'View cached diagrams and storage usage',
    'marketplace_notifications': 'Marketplace Notifications',
    'customize_marketplace_alerts': 'Customize marketplace alerts',
    'email_digests': 'Email Digests',
    'manage_email_notifications': 'Manage email notification summaries',
    'privacy_security': 'Privacy & Security',
    'connected_devices': 'Connected Devices',
    'manage_devices': 'Manage your logged-in devices',
    'privacy_policy': 'Privacy Policy',
    'read_privacy_policy': 'Read our privacy policy',
    'data_security': 'Data Security',
    'manage_data_security': 'Manage your data security',
    'data_backup': 'Data Backup',
    'backup_restore': 'Backup and restore your data',
    'support_help': 'Support & Help',
    'help_center': 'Help Center',
    'get_help_support': 'Get help and support',
    'send_feedback': 'Send Feedback',
    'share_thoughts': 'Share your thoughts with us',
    'about': 'About',
    'app_version_info': 'App version and information',
    'advanced_features': 'Advanced Features',
    'gesture_controls': 'Gesture Controls',
    'customize_gestures': 'Customize swipe and tap gestures',
    'accessibility': 'Accessibility',
    'accessibility_options': 'Screen reader, high contrast, and more',
    'language': 'Language',
    'language_translation': 'Language & Translation',
    'multi_language_support': 'Multi-language support and learning',
    'gamification': 'Gamification',
    'skill_trees': 'Skill Trees',
    'track_progress': 'Track your learning progress',
    'ai_features': 'AI Features',
    'automated_insights': 'Automated Insights',
    'ai_generated_insights': 'AI-generated learning insights',
    'adaptive_difficulty': 'Adaptive Difficulty',
    'auto_adjust_difficulty': 'Auto-adjusting learning difficulty',
    'learning_paths': 'Learning Paths',
    'personalized_journeys': 'Personalized learning journeys',
    'account': 'Account',
    'sign_out_account': 'Sign out of your account',
    'podcast': 'Podcast',
    'home': 'Home',
    // Dashboard
    'error_loading_dashboard': 'Error loading dashboard',
    'testing_mode': 'Testing Mode',
    'payments_disabled': 'Payments are disabled for testing',
    'view_earnings': 'View Earnings',
    'publish': 'Publish',
    'my_quick_stats': 'My Quick Stats',
    'total_study_time': 'Total Study Time',
    'cards_reviewed': 'Cards Reviewed',
    'accuracy': 'Accuracy',
    'current_streak': 'Current Streak',
    'days': 'days',
    'hours': 'hours',
    'minutes': 'minutes',
    // Auth Screen
    'welcome_to_flaire': 'Welcome to Flaire',
    'ai_study_companion': 'Your AI-powered study companion',
    'enter_email': 'Enter your email address',
    'enter_password': 'Enter your password',
    'please_enter_email': 'Please enter your email',
    'please_enter_valid_email': 'Please enter a valid email',
    'please_enter_password': 'Please enter your password',
    'password_min_length': 'Password must be at least 6 characters',
    'password_min_length_8': 'Password must be at least 8 characters',
    'password_must_contain':
        'Password must contain uppercase, number, and special character',
    'remember_me': 'Remember me',
    'sign_in': 'Sign In',
    'or_text': 'OR',
    'continue_with_google': 'Continue with Google',
    'continue_with_apple': 'Continue with Apple',
    'continue_with_phone': 'Continue with Phone',
    'signing_in': 'Signing in...',
    'or_continue_with': 'Or continue with',
    'dont_have_account': "Don't have an account? ",
    'already_have_account': 'Already have an account?',
    'create_account': 'Create Account',
    'sign_in_with_google': 'Sign in with Google',
    'sign_in_with_apple': 'Sign in with Apple',
    // Signup Screen
    'join_flaire': 'Join Flaire',
    'create_account_subtitle':
        'Create your account to start your AI-powered learning journey',
    'full_name': 'Full Name',
    'enter_full_name': 'Enter your full name',
    'please_enter_name': 'Please enter your name',
    'name_min_length': 'Name must be at least 2 characters',
    'please_enter_valid_email_address': 'Please enter a valid email address',
    'create_strong_password': 'Create a strong password',
    'please_enter_a_password': 'Please enter a password',
    'confirm_your_password': 'Confirm your password',
    'please_confirm_password': 'Please confirm your password',
    'passwords_do_not_match': 'Passwords do not match',
    'i_agree_to_the': 'I agree to the ',
    'terms_and_conditions': 'Terms and Conditions',
    'and_the': ' and ',
    'agree_to_terms_error': 'Please agree to the Terms and Conditions',
    'signing_up': 'Signing up...',
    // Email Verification Screen
    'verify_your_email': 'Verify Your Email',
    'we_sent_verification_link': "We've sent a verification link to:",
    'verification_instructions':
        "💡 Click the link in your email to verify your account. Once verified, you'll be automatically redirected to continue.",
    'checking_verification_status': 'Checking verification status...',
    'i_already_verified': 'I Already Verified',
    'didnt_receive_email': "Didn't receive the email?",
    'resend_verification_email': 'Resend Verification Email',
    'use_a_different_email': 'Use a Different Email',
    'check_spam_folder': "📧 Check your spam folder if you don't see it",
    'email_verified_successfully': 'Email verified successfully!',
    'email_not_verified_yet':
        'Email not verified yet. Please check your inbox.',
    'verification_email_sent': 'Verification email sent! Check your inbox.',
    'failed_to_send_verification_email': 'Failed to send email',
    'please_wait_seconds': 'Please wait {seconds} seconds before resending',
    'check_status_now': 'Check Status Now',
    'sending': 'Sending...',
    'verification_help_text':
        '• Check your spam folder\n• Make sure the email address is correct\n• Wait a few minutes and try resending',
    // Phone Auth Screen
    'sign_up_with_phone': 'Sign Up with Phone',
    'sign_in_with_phone': 'Sign In with Phone',
    'welcome_back': 'Welcome Back',
    'enter_phone_to_get_started': 'Enter your phone number to get started',
    'enter_phone_to_continue': 'Enter your phone number to continue',
    'phone_number': 'Phone Number',
    'please_enter_phone_number': 'Please enter your phone number',
    'phone_min_digits': 'Phone number must be at least 9 digits',
    'agree_to_terms_conditions': 'Please agree to the Terms & Conditions',
    'send_otp': 'Send OTP',
    'failed_to_send_otp': 'Failed to send OTP. Please try again.',
    'an_error_occurred': 'An error occurred. Please try again.',
    'sms_verification_code':
        'We will send you a 6-digit verification code via SMS',
    'select_country': 'Select Country',
    'search_country': 'Search country...',
    'no_countries_found': 'No countries found',
    // OTP Verification Screen
    'verify_phone_number': 'Verify Phone Number',
    'enter_verification_code': 'Enter Verification Code',
    'we_sent_code_to': 'We sent a code to {phoneNumber}',
    'please_enter_valid_6_digit_code': 'Please enter a valid 6-digit code',
    'phone_verified_successfully': 'Phone number verified successfully!',
    'invalid_otp_code': 'Invalid OTP code. Please try again.',
    'verification_failed': 'Verification failed. Please try again.',
    'otp_resent_successfully': 'OTP resent successfully!',
    'failed_to_resend_otp': 'Failed to resend OTP. Please try again.',
    'verify': 'Verify',
    'didnt_receive_code': "Didn't receive the code?",
    'resend_code_in': 'Resend code in {seconds} seconds',
    'resend': 'Resend',
    'change_phone_number': 'Change Phone Number',
    'otp_tips': 'Tips:',
    'otp_help_text':
        '• Make sure you have a stable network connection\n• Check your SMS inbox for the code\n• The code expires in 10 minutes',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'Two-Factor Authentication',
    'enter_backup_code': 'Enter Backup Code',
    'backup_code_description':
        'Enter one of your backup codes to verify your identity.',
    'totp_code_description':
        'Enter the 6-digit code from your authenticator app.',
    'please_enter_backup_code': 'Please enter a backup code',
    'please_enter_complete_6_digit_code':
        'Please enter a complete 6-digit code',
    'use_authenticator_app_code_instead': 'Use authenticator app code instead',
    'use_backup_code_instead': 'Use backup code instead',
    'need_help': 'Need help?',
    'backup_code_help_text':
        'Backup codes are 8-digit codes that were provided when you enabled 2FA. Each code can only be used once.',
    'totp_code_help_text':
        'Open your authenticator app (Google Authenticator, Authy, etc.) and enter the 6-digit code shown for FLAIRE.',
    'an_error_occurred_please_try_again':
        'An error occurred. Please try again.',
    // Age Gate Screen
    'verify_your_age': 'Verify Your Age',
    'we_care_about_your_safety': 'We care about your safety',
    'how_old_are_you': 'How old are you?',
    'coppa_compliance':
        'To comply with child protection laws (COPPA), we need to know your age.',
    'select_your_birthday': 'Select your birthday',
    'your_privacy': 'Your Privacy',
    'privacy_birthday_info':
        '• We only use your birthday to verify your age\n• Your birthdate is kept private and secure\n• Users under 13 need parental permission',
    'continue_button': 'Continue',
    // Study Screen
    'quick_start': 'Quick Start',
    'quick_start_description':
        'Start a study session with AI-generated flashcards tailored to your learning style.',
    'start_study_session': 'Start Study Session',
    'study_subjects': 'Study Subjects',
    'no_study_materials': 'No Study Materials',
    'upload_documents_prompt':
        'Upload documents to create personalized study sessions',
    'upload_document': 'Upload Document',
    'recent_sessions': 'Recent Sessions',
    'select_study_subject': 'Select Study Subject',
    'no_courses_available':
        'No courses available. Please upload a document first.',
    'chapters': 'chapters',
    'failed_to_start_session': 'Failed to start study session',
    // Marketplace Screen
    'my_wishlist': 'My Wishlist',
    'my_unlocked_notes': 'My Unlocked Notes',
    'shopping_cart': 'Shopping Cart',
    'browse': 'Browse',
    'trending_hot': 'Trending 🔥',
    'search_marketplace': 'Search notes, decks...',
    'all_types': 'All',
    'notes': 'Notes',
    'decks': 'Decks',
    'advanced_filters': 'Advanced Filters',
    'clear_filters': 'Clear Filters',
    'no_items_found': 'No items found',
    'try_different_filters': 'Try adjusting your filters',
    // Review Screen
    'review_failed_questions': 'Review Failed Questions',
    'no_failed_questions': 'No Failed Questions',
    'no_failed_questions_message':
        'Great job! You haven\'t failed any questions yet. Keep up the excellent work!',
    'take_practice_exam': 'Take Practice Exam',
    'review_at_least_one':
        'Please review at least one question before completing',
    'review_completed': 'Review completed! You reviewed {count} questions.',
    'failed_to_complete_review': 'Failed to complete review',
    // Profile Screen
    'study_statistics': 'Study Statistics',
    'study_streak': 'Study Streak',
    'total_xp': 'Total XP',
    'cards_studied': 'Cards Studied',
    'exams_taken': 'Exams Taken',
    'quick_actions': 'Quick Actions',
    'study_stats': 'Study Stats',
    'battle_statistics': 'Battle Statistics',
    'privacy_settings': 'Privacy Settings',
    'help_support': 'Help & Support',
    'help_and_support': 'Help & Support',
    'faq': 'FAQ',
    'guides': 'Guides',
    'contact': 'Contact',
    'get_in_touch': 'Get in Touch',
    'email_support': 'Email Support',
    'live_chat': 'Live Chat',
    'community_forum': 'Community Forum',
    'submit_support_ticket': 'Submit Support Ticket',
    'rate_flaire': 'Rate Flaire',
    'app_information': 'App Information',
    'sign_out': 'Sign Out',
    'failed_to_load_profile': 'Failed to load profile',
    'please_try_again_later': 'Please try again later',
    'are_you_sure_sign_out': 'Are you sure you want to sign out?',
    // Chat Screen
    'message_copied': 'Message copied to clipboard',
    'clear_chat': 'Clear Chat',
    'clear_chat_confirm':
        'Are you sure you want to clear all messages? This action cannot be undone.',
    'clear': 'Clear',
    'attach_file': 'Attach File',
    'gallery': 'Gallery',
    'camera': 'Camera',
    'document': 'Document',
    'voice_note': 'Voice Note',
    'export_chat': 'Export Chat',
    'export_as_text': 'Export as Text',
    'save_as_text': 'Save chat as plain text file',
    'export_as_pdf': 'Export as PDF',
    'save_as_pdf': 'Save chat as PDF document',
    'share_chat': 'Share Chat',
    'share_via_other': 'Share chat via other apps',
    'voice_recording': 'Voice Recording',
    'recording_paused': 'Recording Paused',
    'recording': 'Recording...',
    'tap_to_start_recording': 'Tap to start recording',
    'start_recording': 'Start Recording',
    'voice_message_sent': 'Voice message sent!',
    'pdf_exported_success': 'PDF exported successfully!',
    'no_messages_to_export': 'No messages to export',
    'microphone_permission_required':
        'Microphone permission is required for voice recording',
    // Exams Screen
    'practice': 'Practice',
    'upcoming': 'Upcoming',
    'history': 'History',
    'quick_practice': 'Quick Practice',
    'quick_practice_description':
        'Take a practice exam to test your knowledge and improve your skills.',
    'generate_practice_exam': 'Generate Practice Exam',
    'subject_based_exams': 'Subject-based Exams',
    'upload_documents_to_create':
        'Upload documents to create subject-based exams',
    'no_upcoming_exams': 'No Upcoming Exams',
    'generate_exams_to_improve':
        'Generate practice exams to improve your skills',
    'no_exam_history': 'No Exam History',
    'take_first_exam': 'Take your first exam to see your progress here',
    'take_practice_exam_button': 'Take Practice Exam',
    'failed_to_generate_exam': 'Failed to generate practice exam',
    'failed_to_start_exam': 'Failed to start exam',
    // Analytics Screen
    'overview': 'Overview',
    'performance': 'Performance',
    'insights': 'Insights',
    'study_recommendations': 'Study Recommendations',
    'goal_progress': 'Goal Progress',
    // Onboarding Screen
    'personalize_your_learning': 'Let\'s Personalize Your Learning',
    'answer_questions_for_study_plan':
        'Answer these questions to create your optimal study plan',
    'question': 'Question',
    'create_profile': 'Create Profile',
    'please_sign_in_to_continue': 'Please sign in to continue',
    'creating_your_learning_profile': 'Creating Your Learning Profile',
    'ai_analyzing_responses': 'AI is analyzing your responses...',
    // Splash Screen
    'ai_powered_study_platform': 'AI-Powered Study Platform',
    'version': 'Version',
    // Notification Settings
    'notification_settings_saved': 'Notification settings saved successfully!',
    'error_saving_settings': 'Error saving settings',
    // Documents Screen
    'documents': 'Documents',
    'quick_upload': 'Quick Upload',
    'quick_upload_description':
        'Upload documents to create personalized study materials and courses.',
    'more_options': 'More Options',
    'recent_uploads': 'Recent Uploads',
    'my_courses': 'My Courses',
    'no_documents_yet': 'No Documents Yet',
    'upload_first_document':
        'Upload your first document to start creating personalized study materials',
    'upload_options': 'Upload Options',
    'take_photo': 'Take Photo',
    'capture_document_with_camera': 'Capture document with camera',
    'choose_from_gallery': 'Choose from Gallery',
    'select_from_device_storage': 'Select from device storage',
    'upload_from_cloud': 'Upload from Cloud',
    'import_from_cloud_services': 'Import from Google Drive, Dropbox',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'Upload documents to enhance your learning. Supported formats below.',
    'no_subjects_found': 'No subjects found. Create a subject first.',
    'refresh': 'Refresh',
    'select_subject_for_document': 'Select a subject for this document',
    'upload_instructions': 'Upload Instructions',
    'upload_instructions_description':
        'Upload your study materials to create personalized flashcards, practice exams, and study sessions.',
    'supported_formats': 'Supported Formats',
    'pdf': 'PDF',
    'portable_document_format': 'Portable Document Format',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'Plain Text',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'Upload Tips',
    'upload_tip_1':
        '• Use clear, high-quality documents for better text extraction',
    'upload_tip_2': '• Organize content with headings and bullet points',
    'upload_tip_3': '• Keep file size under 10MB for faster processing',
    'upload_tip_4': '• Ensure text is selectable (not scanned images)',
    'please_select_subject': 'Please select a subject for this document',
    'user_not_logged_in': 'User not logged in',
    'preparing_upload': 'Preparing upload...',
    'uploading_file': 'Uploading file...',
    'processing_document': 'Processing document...',
    'extracting_text_generating_flashcards':
        'Extracting text and generating flashcards...',
    'processing_complete': 'Processing complete!',
    'document_uploaded_successfully':
        'Document uploaded and {count} flashcard(s) saved successfully!',
    'upload_failed': 'Upload failed',

    // Flashcard Preview Screen
    'review_flashcards': 'Review Flashcards',
    'delete_selected': 'Delete Selected',
    'select_cards': 'Select Cards',
    'generated_from': 'Generated from: {name}',
    'total_cards': 'Total Cards',
    'selected': 'Selected',
    'topics': 'Topics',
    'no_question': 'No question',
    'no_answer': 'No answer',
    'difficulty': 'Difficulty',
    'very_easy': 'Very Easy',
    'easy': 'Easy',
    'medium': 'Medium',
    'hard': 'Hard',
    'very_hard': 'Very Hard',
    'no_flashcards_to_review': 'No flashcards to review',
    'go_back': 'Go Back',
    'discard_all': 'Discard All',
    'save_cards_count': 'Save {count} Cards',
    'saving': 'Saving...',
    'delete_flashcard': 'Delete Flashcard',
    'confirm_delete_flashcard':
        'Are you sure you want to delete this flashcard?',
    'flashcard_deleted': 'Flashcard deleted',
    'delete_selected_cards': 'Delete Selected Cards',
    'confirm_delete_multiple_flashcards':
        'Are you sure you want to delete {count} flashcard(s)?',
    'discard_all_flashcards': 'Discard All Flashcards',
    'confirm_discard_all':
        'Are you sure you want to discard all generated flashcards? This action cannot be undone.',
    'discard': 'Discard',
    'no_flashcards_to_save': 'No flashcards to save',
    'general': 'General',
    'error_saving_flashcards': 'Error saving flashcards: {error}',
    'deck_created': 'Deck Created!',
    'publish_to_marketplace': 'Publish to Marketplace',
    'publish_to_marketplace_question':
        'Would you like to publish "{name}" to the marketplace?',
    'maybe_later': 'Maybe Later',
    'flashcard_deck_generated': 'Flashcard deck generated from "{name}"',
    'edit_flashcard': 'Edit Flashcard',
    'enter_question': 'Enter question',
    'enter_answer': 'Enter answer',
    'topic': 'Topic',
    'enter_topic': 'Enter topic',
    'flashcard_updated': 'Flashcard updated',

    // Chat Settings Screen
    'chat_settings': 'Chat Settings',
    'customize_chat_experience':
        'Customize your chat experience with personalized settings',
    'sound_notifications': 'Sound Notifications',
    'play_sound_when_receiving': 'Play sound when receiving messages',
    'vibration': 'Vibration',
    'vibrate_when_receiving': 'Vibrate when receiving messages',
    'typing_indicator': 'Typing Indicator',
    'show_when_ai_typing': 'Show when AI is typing',
    'display': 'Display',
    'use_dark_theme': 'Use dark theme for chat',
    'font_size': 'Font Size',
    'small': 'Small',
    'large': 'Large',
    'extra_large': 'Extra Large',
    'privacy': 'Privacy',
    'read_receipts': 'Read Receipts',
    'show_when_messages_read': 'Show when messages are read',
    'clear_chat_history': 'Clear Chat History',
    'delete_all_chat_messages': 'Delete all chat messages',
    'export_chat_data': 'Export Chat Data',
    'download_chat_history': 'Download your chat history',
    'data_and_storage': 'Data & Storage',
    'auto_save_messages': 'Auto-save Messages',
    'automatically_save_chat_history': 'Automatically save chat history',
    'storage_usage': 'Storage Usage',
    'manage_chat_storage': 'Manage chat storage',
    'backup_settings': 'Backup Settings',
    'configure_chat_backup': 'Configure chat backup',
    'save_settings': 'Save Settings',
    'reset_to_defaults': 'Reset to Defaults',
    'chat_settings_saved': 'Chat settings saved successfully!',
    // Voice Note Player Screen
    'edit_voice_note': 'Edit Voice Note',
    'delete_voice_note': 'Delete Voice Note',
    'public': 'Public',
    'voice_note_deleted_successfully': 'Voice note deleted successfully',
    'error_deleting_voice_note': 'Error deleting voice note',
    'error_saving_changes': 'Error saving changes',
    'error_updating_bookmark': 'Error updating bookmark',
    'no_next_voice_note': 'No next voice note',
    'no_previous_voice_note': 'No previous voice note',
    // Voice Notes Screen
    'voice_notes': 'Voice Notes',
    'play': 'Play',
    'bookmark': 'Bookmark',
    'choose_file': 'Choose File',
    'from_library': 'From Library',
    'record_voice_note': 'Record Voice Note',
    'audio_library': 'Audio Library',
    'select_audio_category':
        'Select an audio category to browse available content:',
    'available_audio_content': 'Available audio content:',
    'mathematics': 'Mathematics',
    'physics': 'Physics',
    'chemistry': 'Chemistry',
    'downloading': 'Downloading {title}...',
    'library_title': '{category} Library',
    'error_picking_audio_file': 'Error picking audio file',
    'upload_audio_file': 'Upload Audio File',
    'upload_audio_file_description':
        'Upload audio files from your device to create voice notes',
    'access_pre_recorded_lectures':
        'Access pre-recorded lectures and study materials',
    'no_public_notes': 'No Public Notes',
    'share_voice_notes_publicly':
        'Share your voice notes publicly to help other students learn',
    'no_voice_notes': 'No Voice Notes',
    'start_creating_voice_notes':
        'Start creating voice notes to enhance your learning',
    'delete_voice_note_confirmation':
        'Are you sure you want to delete "{title}"?',
    'voice_note_deleted': 'Voice note deleted successfully',
    'error_deleting_voice_note_generic': 'Error deleting voice note',
    'removed_from_bookmarks': 'Removed from bookmarks',
    'added_to_bookmarks': 'Added to bookmarks',
    'sharing_title': 'Sharing {title}',
    'editing_title': 'Editing {title}',
    'select_audio_category_description':
        'Select an audio category to browse available content:',
    'basic_concepts': 'Basic Concepts',
    'introduction_to': 'Introduction to {subject}',
    'advanced_topics': 'Advanced Topics',
    'complex_concepts': 'Complex {subject} concepts',
    'problem_solving': 'Problem Solving',
    'problem_examples': '{subject} problem examples',
    'mathematics_lectures': 'Mathematics Lectures',
    'audio_lectures': '50+ audio lectures',
    'physics_concepts': 'Physics Concepts',
    'concept_explanations': '30+ concept explanations',
    'chemistry_reactions': 'Chemistry Reactions',
    'reaction_explanations': '25+ reaction explanations',
    'biology_topics': 'Biology Topics',
    'topic_discussions': '40+ topic discussions',
    'no_voice_notes_yet': 'No Voice Notes Yet',
    'record_first_voice_note':
        'Record your first voice note to get started with audio learning',
    'no_bookmarked_notes': 'No Bookmarked Notes',
    'bookmark_favorite_notes':
        'Bookmark your favorite voice notes to access them quickly',
    'download': 'Download',
    'create_voice_note': 'Create Voice Note',
    'preparing_voice_note': 'Preparing voice note...',
    'record_or_upload_audio_note':
        'Record or upload an audio note, then add details before saving.',
    'audio_recording': 'Audio Recording',
    'record_new_voice_note_or_upload':
        'Record a new voice note or upload an audio file',
    'record': 'Record',
    'upload': 'Upload',
    'audio_file_ready': 'Audio File Ready',
    'remove_audio': 'Remove Audio',
    'voice_note_details': 'Voice Note Details',
    'title': 'Title',
    'please_enter_title': 'Please enter a title',
    'description_optional': 'Description (Optional)',
    'voice_note_type': 'Voice Note Type',
    'type': 'Type',
    'study_note': 'Study Note',
    'reminder': 'Reminder',
    'lecture': 'Lecture',
    'summary_type': 'Summary',
    'subject': 'Subject',
    'message': 'Message',
    'tags': 'Tags',
    'tags_helper_text':
        'Add tags to help organize your voice notes (comma-separated)',
    'tags_hint': 'e.g., math, algebra, homework',
    'make_public': 'Make Public',
    'make_public_description':
        'Allow other students to discover and use this voice note',
    'save_voice_note': 'Save Voice Note',
    'please_record_or_upload_audio': 'Please record or upload an audio file',
    'voice_note_created_successfully': 'Voice note created successfully!',
    'error_creating_voice_note': 'Error creating voice note',
    'duration': 'Duration',
    'share_statistics': 'Share Statistics',
    'total_battles': 'Total Battles',
    'win_rate': 'Win Rate',
    'longest_streak': 'Longest Streak',
    'avg_accuracy': 'Avg Accuracy',
    'perfect_games': 'Perfect Games',
    'battle_record': 'Battle Record',
    'wins': 'Wins',
    'losses': 'Losses',
    'draws': 'Draws',
    'performance_by_subject': 'Performance by Subject',
    'battles': 'battles',
    'trends': 'Trends',
    'win_rate_trend': 'Win Rate Trend',
    'accuracy_trend': 'Accuracy Trend',
    'subject_comparison': 'Subject Comparison',
    'score_distribution': 'Score Distribution',
    'no_achievements_yet': 'No achievements yet',
    'play_battles_to_unlock_achievements':
        'Play battles to unlock achievements!',
    'unlocked': 'Unlocked',
    'locked': 'Locked',
    'unknown_error': 'Unknown error',
    'creating_screenshot': 'Creating screenshot...',
    'failed_to_capture_screenshot': 'Failed to capture screenshot',
    'statistics_shared_successfully': 'Statistics shared successfully!',
    'failed_to_share': 'Failed to share',
    'failed_to_load_statistics': 'Failed to load statistics',
    'please_sign_in_to_view_statistics': 'Please sign in to view statistics',
    // Battle Replay
    'battle_replay': 'Battle Replay',
    'loading_replay': 'Loading replay...',
    'error_loading_replay': 'Error Loading Replay',
    'user_not_authenticated': 'User not authenticated',
    'your_time': 'Your Time',
    'opponent_time': 'Opponent Time',
    'points': 'Points',
    'show_explanation': 'Show Explanation',
    'hide_explanation': 'Hide Explanation',
    'explanation': 'Explanation',
    'you': 'You',
    'opp': 'Opp',
    'question_of': 'Question {current} of {total}',

    // Pricing Page
    'premium': 'PREMIUM',
    'unlock_your_full_learning_potential':
        'Unlock Your Full\nLearning Potential',
    'choose_perfect_plan':
        'Choose the perfect plan for your educational journey',
    'no_payments_required':
        'No payments required • Free premium access for testing',
    'seven_day_free_trial': '7-Day Free Trial',
    'experience_all_premium_features':
        'Experience all premium features risk-free!',
    'most_popular': 'MOST POPULAR',
    'current': 'CURRENT',
    'month': 'month',
    'months': 'months',
    'without_discount': 'without discount',
    'subscribe': 'Subscribe',
    'get_started': 'Get Started',
    'start_free_trial': 'Start Free Trial',
    'compare_features': 'Compare Features',
    'frequently_asked_questions': 'Frequently Asked Questions',
    'faq_cancel_anytime': 'Can I cancel my subscription anytime?',
    'faq_cancel_anytime_answer':
        'Yes, you can cancel your subscription at any time. Your access will continue until the end of your billing period.',
    'faq_trial_question': 'What happens after the free trial?',
    'faq_trial_answer':
        'After your 7-day free trial, you\'ll be automatically charged unless you cancel before the trial ends.',
    'faq_payment_methods': 'What payment methods do you accept?',
    'faq_payment_methods_answer':
        'We accept credit/debit cards through Stripe and mobile money through Flutterwave.',
    'processing_payment': 'Processing payment...',
    'subscription_successful': 'Subscription successful!',
    'payment_failed': 'Payment failed',
    'current_plan': 'Current Plan',
    'subscribe_now': 'Subscribe Now',
    'all_plans_include': 'All Plans Include',
    'ai_powered_study_assistant': 'AI-Powered Study Assistant',
    'advanced_learning_analytics': 'Advanced Learning Analytics',
    'priority_support': '24/7 Priority Support',
    'cross_device_sync': 'Cross-Device Sync',
    'secure_and_private': 'Secure & Private',
    'good_to_know': 'Good to Know',
    'cancel_anytime': 'Cancel anytime, no questions asked',
    'money_back_guarantee': '7-day money-back guarantee',
    'instant_access': 'Instant access to all features',
    'no_hidden_fees': 'No hidden fees or charges',
    'initializing_payment': 'Initializing payment...',
    'creating_test_subscription': 'Creating test subscription...',
    'test_access_granted': 'Test Access Granted!',
    'testing_mode_free_premium': '🧪 Testing Mode: FREE Premium Access',
    'no_charges_applied':
        'No charges applied. This is a test subscription for development.',
    'subscription_activated': 'Your subscription has been activated!',
    'plan': 'Plan',
    'amount': 'Amount',
    'expires': 'Expires',
    'full_access_to_premium_features':
        'You now have full access to all premium features!',
    'could_not_process_payment': 'We couldn\'t process your payment.',
    'check_payment_details': 'Please check your payment details and try again.',
    'activating_free_trial': 'Activating free trial...',
    'free_trial_activated': 'Your free trial has been activated!',
    'trial_ends': 'Trial ends',
    'testing_mode_no_charges': 'TESTING MODE: No charges applied',
    'coming_soon': 'Coming Soon',
    'flutterwave_being_configured':
        'Flutterwave payments are being configured.',
    'use_stripe_or_contact_support':
        'Please use Stripe for now or contact support.',
    'payment_error': 'Payment Error',
    'unable_to_initialize_payment': 'Unable to initialize payment.',
    'try_again_or_contact_support': 'Please try again or contact support.',
    'secure_payments_via': 'Secure payments via',
    'free': 'FREE',
    'notification_tests': 'Notification Tests',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'FLAIRE AI Assistant',
    'new_conversation': 'New Conversation',
    'online': 'Online',
    'ask_me_anything': 'Ask me anything...',
    'message_copied_to_clipboard': 'Message copied to clipboard',
    'flaire_ai_conversation': 'FLAIRE AI Conversation',
    'generating_image_with_imagen': 'Generating image with Imagen 3...',
    'generating_video_with_veo': 'Generating video with Veo 2...',
    'image_generation_failed': 'Image generation failed',
    'video_generation_failed': 'Video generation failed',
    'video_generated_successfully': 'Video generated successfully!',
    'generated_image': 'Generated Image',
    'generated_video': 'Generated Video',
    'view': 'View',
    'generated_with_flaire_ai': 'Generated with FLAIRE AI',
    'failed_to_save_image': 'Failed to save image',
    'failed_to_save_video': 'Failed to save video',
    'failed_to_load_image': 'Failed to load image',
    'send_email_via_gmail': 'Send Email via Gmail',
    'to': 'To',
    'recipient_email': 'recipient@example.com',
    'please_fill_in_all_fields': 'Please fill in all fields',
    'gmail_authentication_failed':
        'Gmail authentication failed. Please sign in with your Google account.',
    'email_sent_successfully': 'Email sent successfully!',
    'failed_to_send_email': 'Failed to send email',
    'show_location': 'Show Location',
    'enter_address_or_coordinates':
        'Enter an address, place name, or coordinates (lat,long):',
    'coordinates_hint': 'e.g. 37.7749,-122.4194 or Golden Gate Bridge',
    'show': 'Show',
    'ok': 'OK',
    'could_not_open_google_maps': 'Could not open Google Maps',
    'generating_in_background': 'Generating',
    'in_background': 'in background...',
    'this_may_take_minutes': 'This may take 2-10 minutes. Please wait...',
    'progress_label': 'Progress',
    'estimated_time_remaining': 'Estimated time remaining',
    'welcome_ai_assistant':
        'Hello! I\'m your FLAIRE AI assistant. I can help you with:',
    'ai_capabilities':
        '🎨 Generate images and videos\n🌐 Search the internet\n📧 Manage your Gmail\n🗺️ Find locations on Google Maps\n🎙️ Voice conversations',
    'how_can_i_assist': 'How can I assist you today?',
  };

  // Spanish translations
  static const Map<String, String> _spanish = {
    'app_name': 'FLAIRE',
    'welcome': 'Bienvenido',
    'login': 'Iniciar sesión',
    'signup': 'Registrarse',
    'email': 'Correo electrónico',
    'password': 'Contraseña',
    'forgot_password': '¿Olvidaste tu contraseña?',
    'reset_password': 'Restablecer Contraseña',
    'check_your_email': 'Revisa tu Correo',
    'send_reset_link': 'Enviar Enlace de Restablecimiento',
    'password_reset_description':
        '¡No te preocupes! Ingresa tu correo electrónico y te enviaremos un enlace para restablecer tu contraseña.',
    'password_reset_sent_description':
        'Hemos enviado un enlace para restablecer tu contraseña a tu correo electrónico. Por favor revisa tu bandeja de entrada y sigue las instrucciones para restablecer tu contraseña.',
    'resend_email': 'Reenviar Correo',
    'remember_your_password': '¿Recuerdas tu contraseña?',
    'check_email_and_reset_password':
        'Por favor revisa tu correo electrónico y sigue las instrucciones para restablecer tu contraseña.',
    'confirm_password': 'Confirmar contraseña',
    'display_name': 'Nombre para mostrar',
    'logout': 'Cerrar sesión',
    'dashboard': 'Panel',
    'study': 'Estudiar',
    'exams': 'Exámenes',
    'review': 'Revisar',
    'analytics': 'Analíticas',
    'chat': 'Chat',
    'settings': 'Configuración',
    'profile': 'Perfil',
    'flashcards': 'Tarjetas de estudio',
    'ai_tutor': 'Tutor IA',
    'study_session': 'Sesión de estudio',
    'practice_quiz': 'Prueba de práctica',
    'progress_tracking': 'Seguimiento de progreso',
    'achievements': 'Logros',
    'leaderboard': 'Tabla de clasificación',
    'badges': 'Insignias',
    'streak': 'Racha',
    'xp_points': 'Puntos XP',
    'friends': 'Amigos',
    'study_groups': 'Grupos de estudio',
    'challenges': 'Desafíos',
    'invite_friends': 'Invitar amigos',
    'save': 'Guardar',
    'cancel': 'Cancelar',
    'delete': 'Eliminar',
    'edit': 'Editar',
    'share': 'Compartir',
    'send': 'Enviar',
    'next': 'Siguiente',
    'back': 'Atrás',
    'finish': 'Finalizar',
    'skip': 'Saltar',
    'loading': 'Cargando...',
    'error': 'Error',
    'success': 'Éxito',
    'no_data_available': 'No hay datos disponibles',
    'try_again': 'Intentar de nuevo',
    // Marketplace
    'marketplace': 'Mercado',
    'buy_notes': 'Comprar Apuntes',
    'sell_notes': 'Vender Apuntes',
    'my_earnings': 'Mis Ganancias',
    'publish_note': 'Publicar Apunte',
    'note_title': 'Título del Apunte',
    'note_description': 'Descripción',
    'price_in_lp': 'Precio (LP)',
    'upload_file': 'Subir Archivo',
    'select_subject': 'Seleccionar Materia',
    'trending': 'Tendencias',
    'recent': 'Reciente',
    'top_rated': 'Mejor Valorados',
    'my_purchases': 'Mis Compras',
    'unlock_note': 'Desbloquear Apunte',
    'note_details': 'Detalles del Apunte',
    'seller_info': 'Info del Vendedor',
    'purchase_success': '¡Compra Exitosa!',
    'insufficient_balance': 'Saldo Insuficiente',
    // Common UI
    'search': 'Buscar',
    'filter': 'Filtrar',
    'sort': 'Ordenar',
    'apply': 'Aplicar',
    'reset': 'Restablecer',
    'close': 'Cerrar',
    'confirm': 'Confirmar',
    'view_all': 'Ver Todo',
    'select_language': 'Seleccionar Idioma',
    'language_changed': 'Idioma cambiado exitosamente',
    'dark_mode': 'Modo Oscuro',
    'light_mode': 'Modo Claro',
    'notifications': 'Notificaciones',
    // Settings Screen
    'customize_experience': 'Personaliza tu experiencia',
    'appearance': 'Apariencia',
    'study_preferences': 'Preferencias de Estudio',
    'study_reminders': 'Recordatorios de Estudio',
    'set_daily_reminders': 'Establecer recordatorios diarios',
    'session_duration': 'Duración de Sesión',
    'default_session_length': 'Duración predeterminada de sesión',
    'sound_effects': 'Efectos de Sonido',
    'enable_disable_sounds': 'Habilitar/deshabilitar sonidos',
    'visual_content_preferences': 'Preferencias de Contenido Visual',
    'diagram_preferences': 'Preferencias de Diagramas',
    'customize_diagram_style': 'Personaliza estilo y colores de diagramas',
    'cache_management': 'Gestión de Caché',
    'view_cached_diagrams': 'Ver diagramas en caché y uso de almacenamiento',
    'marketplace_notifications': 'Notificaciones del Mercado',
    'customize_marketplace_alerts': 'Personaliza alertas del mercado',
    'email_digests': 'Resúmenes por Email',
    'manage_email_notifications': 'Gestionar resúmenes de notificaciones',
    'privacy_security': 'Privacidad y Seguridad',
    'connected_devices': 'Dispositivos Conectados',
    'manage_devices': 'Gestionar tus dispositivos',
    'privacy_policy': 'Política de Privacidad',
    'read_privacy_policy': 'Leer nuestra política de privacidad',
    'data_security': 'Seguridad de Datos',
    'manage_data_security': 'Gestionar la seguridad de tus datos',
    'data_backup': 'Copia de Seguridad',
    'backup_restore': 'Hacer copia y restaurar datos',
    'support_help': 'Soporte y Ayuda',
    'help_center': 'Centro de Ayuda',
    'get_help_support': 'Obtener ayuda y soporte',
    'send_feedback': 'Enviar Comentarios',
    'share_thoughts': 'Comparte tus opiniones con nosotros',
    'about': 'Acerca de',
    'app_version_info': 'Versión e información de la app',
    'advanced_features': 'Funciones Avanzadas',
    'gesture_controls': 'Controles por Gestos',
    'customize_gestures': 'Personaliza gestos de deslizar y tocar',
    'accessibility': 'Accesibilidad',
    'accessibility_options': 'Lector de pantalla, alto contraste y más',
    'language': 'Idioma',
    'language_translation': 'Idioma y Traducción',
    'multi_language_support': 'Soporte multiidioma y aprendizaje',
    'gamification': 'Gamificación',
    'skill_trees': 'Árboles de Habilidades',
    'track_progress': 'Seguir tu progreso de aprendizaje',
    'ai_features': 'Funciones de IA',
    'automated_insights': 'Insights Automatizados',
    'ai_generated_insights': 'Insights de aprendizaje generados por IA',
    'adaptive_difficulty': 'Dificultad Adaptativa',
    'auto_adjust_difficulty': 'Dificultad de aprendizaje autoajustable',
    'learning_paths': 'Rutas de Aprendizaje',
    'personalized_journeys': 'Rutas de aprendizaje personalizadas',
    'account': 'Cuenta',
    'sign_out_account': 'Cerrar sesión de tu cuenta',
    'podcast': 'Podcast',
    'home': 'Inicio',
    // Dashboard
    'error_loading_dashboard': 'Error al cargar el panel',
    'testing_mode': 'Modo de Prueba',
    'payments_disabled': 'Los pagos están deshabilitados para pruebas',
    'view_earnings': 'Ver Ganancias',
    'publish': 'Publicar',
    'my_quick_stats': 'Mis Estadísticas Rápidas',
    'total_study_time': 'Tiempo Total de Estudio',
    'cards_reviewed': 'Tarjetas Revisadas',
    'accuracy': 'Precisión',
    'current_streak': 'Racha Actual',
    'days': 'días',
    'hours': 'horas',
    'minutes': 'minutos',
    // Auth Screen
    'welcome_to_flaire': 'Bienvenido a Flaire',
    'ai_study_companion': 'Tu compañero de estudio con IA',
    'enter_email': 'Ingresa tu correo electrónico',
    'enter_password': 'Ingresa tu contraseña',
    'please_enter_email': 'Por favor ingresa tu correo',
    'please_enter_valid_email': 'Por favor ingresa un correo válido',
    'please_enter_password': 'Por favor ingresa tu contraseña',
    'password_min_length': 'La contraseña debe tener al menos 6 caracteres',
    'password_min_length_8': 'La contraseña debe tener al menos 8 caracteres',
    'password_must_contain':
        'La contraseña debe contener mayúsculas, números y caracteres especiales',
    'remember_me': 'Recuérdame',
    'sign_in': 'Iniciar Sesión',
    'or_text': 'O',
    'continue_with_google': 'Continuar con Google',
    'continue_with_apple': 'Continuar con Apple',
    'continue_with_phone': 'Continuar con Teléfono',
    'signing_in': 'Iniciando sesión...',
    'or_continue_with': 'O continuar con',
    'dont_have_account': '¿No tienes cuenta? ',
    'already_have_account': '¿Ya tienes cuenta?',
    'create_account': 'Crear Cuenta',
    'sign_in_with_google': 'Iniciar sesión con Google',
    'sign_in_with_apple': 'Iniciar sesión con Apple',
    // Signup Screen
    'join_flaire': 'Únete a Flaire',
    'create_account_subtitle':
        'Crea tu cuenta para comenzar tu viaje de aprendizaje con IA',
    'full_name': 'Nombre Completo',
    'enter_full_name': 'Ingresa tu nombre completo',
    'please_enter_name': 'Por favor ingresa tu nombre',
    'name_min_length': 'El nombre debe tener al menos 2 caracteres',
    'please_enter_valid_email_address': 'Por favor ingresa un correo válido',
    'create_strong_password': 'Crea una contraseña segura',
    'please_enter_a_password': 'Por favor ingresa una contraseña',
    'confirm_your_password': 'Confirma tu contraseña',
    'please_confirm_password': 'Por favor confirma tu contraseña',
    'passwords_do_not_match': 'Las contraseñas no coinciden',
    'i_agree_to_the': 'Acepto los ',
    'terms_and_conditions': 'Términos y Condiciones',
    'and_the': ' y ',
    'agree_to_terms_error': 'Por favor acepta los Términos y Condiciones',
    'signing_up': 'Registrando...',
    // Email Verification Screen
    'verify_your_email': 'Verifica tu Correo',
    'we_sent_verification_link': 'Hemos enviado un enlace de verificación a:',
    'verification_instructions':
        '💡 Haz clic en el enlace de tu correo para verificar tu cuenta. Una vez verificado, serás redirigido automáticamente.',
    'checking_verification_status': 'Verificando estado...',
    'i_already_verified': 'Ya Verifiqué',
    'didnt_receive_email': '¿No recibiste el correo?',
    'resend_verification_email': 'Reenviar Correo de Verificación',
    'use_a_different_email': 'Usar un Correo Diferente',
    'check_spam_folder': '📧 Revisa tu carpeta de spam si no lo ves',
    'email_verified_successfully': '¡Correo verificado exitosamente!',
    'email_not_verified_yet':
        'El correo aún no está verificado. Por favor revisa tu bandeja de entrada.',
    'verification_email_sent':
        '¡Correo de verificación enviado! Revisa tu bandeja de entrada.',
    'failed_to_send_verification_email': 'Error al enviar el correo',
    'please_wait_seconds':
        'Por favor espera {seconds} segundos antes de reenviar',
    'check_status_now': 'Verificar Estado Ahora',
    'sending': 'Enviando...',
    'verification_help_text':
        '• Revisa tu carpeta de spam\n• Asegúrate de que la dirección de correo sea correcta\n• Espera unos minutos e intenta reenviar',
    // Phone Auth Screen
    'sign_up_with_phone': 'Registrarse con Teléfono',
    'sign_in_with_phone': 'Iniciar Sesión con Teléfono',
    'welcome_back': 'Bienvenido de Nuevo',
    'enter_phone_to_get_started': 'Ingresa tu número de teléfono para comenzar',
    'enter_phone_to_continue': 'Ingresa tu número de teléfono para continuar',
    'phone_number': 'Número de Teléfono',
    'please_enter_phone_number': 'Por favor ingresa tu número de teléfono',
    'phone_min_digits': 'El número de teléfono debe tener al menos 9 dígitos',
    'agree_to_terms_conditions': 'Por favor acepta los Términos y Condiciones',
    'send_otp': 'Enviar OTP',
    'failed_to_send_otp': 'Error al enviar OTP. Por favor intenta de nuevo.',
    'an_error_occurred': 'Ocurrió un error. Por favor intenta de nuevo.',
    'sms_verification_code':
        'Te enviaremos un código de verificación de 6 dígitos por SMS',
    'select_country': 'Seleccionar País',
    'search_country': 'Buscar país...',
    'no_countries_found': 'No se encontraron países',
    // OTP Verification Screen
    'verify_phone_number': 'Verificar Número de Teléfono',
    'enter_verification_code': 'Ingresa el Código de Verificación',
    'we_sent_code_to': 'Enviamos un código a {phoneNumber}',
    'please_enter_valid_6_digit_code':
        'Por favor ingresa un código válido de 6 dígitos',
    'phone_verified_successfully':
        '¡Número de teléfono verificado exitosamente!',
    'invalid_otp_code': 'Código OTP inválido. Por favor intenta de nuevo.',
    'verification_failed': 'Verificación fallida. Por favor intenta de nuevo.',
    'otp_resent_successfully': '¡OTP reenviado exitosamente!',
    'failed_to_resend_otp':
        'Error al reenviar OTP. Por favor intenta de nuevo.',
    'verify': 'Verificar',
    'didnt_receive_code': '¿No recibiste el código?',
    'resend_code_in': 'Reenviar código en {seconds} segundos',
    'resend': 'Reenviar',
    'change_phone_number': 'Cambiar Número de Teléfono',
    'otp_tips': 'Consejos:',
    'otp_help_text':
        '• Asegúrate de tener una conexión de red estable\n• Revisa tu bandeja de SMS para el código\n• El código expira en 10 minutos',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'Autenticación de Dos Factores',
    'enter_backup_code': 'Ingresa Código de Respaldo',
    'backup_code_description':
        'Ingresa uno de tus códigos de respaldo para verificar tu identidad.',
    'totp_code_description':
        'Ingresa el código de 6 dígitos de tu aplicación autenticadora.',
    'please_enter_backup_code': 'Por favor ingresa un código de respaldo',
    'please_enter_complete_6_digit_code':
        'Por favor ingresa un código de 6 dígitos completo',
    'use_authenticator_app_code_instead':
        'Usar código de aplicación autenticadora en su lugar',
    'use_backup_code_instead': 'Usar código de respaldo en su lugar',
    'need_help': '¿Necesitas ayuda?',
    'backup_code_help_text':
        'Los códigos de respaldo son códigos de 8 dígitos que se proporcionaron cuando activaste 2FA. Cada código solo puede usarse una vez.',
    'totp_code_help_text':
        'Abre tu aplicación autenticadora (Google Authenticator, Authy, etc.) e ingresa el código de 6 dígitos mostrado para FLAIRE.',
    'an_error_occurred_please_try_again':
        'Ocurrió un error. Por favor intenta de nuevo.',
    // Age Gate Screen
    'verify_your_age': 'Verifica Tu Edad',
    'we_care_about_your_safety': 'Nos preocupamos por tu seguridad',
    'how_old_are_you': '¿Cuántos años tienes?',
    'coppa_compliance':
        'Para cumplir con las leyes de protección infantil (COPPA), necesitamos saber tu edad.',
    'select_your_birthday': 'Selecciona tu fecha de nacimiento',
    'your_privacy': 'Tu Privacidad',
    'privacy_birthday_info':
        '• Solo usamos tu fecha de nacimiento para verificar tu edad\n• Tu fecha de nacimiento se mantiene privada y segura\n• Los usuarios menores de 13 años necesitan permiso de los padres',
    'continue_button': 'Continuar',
    // Study Screen
    'quick_start': 'Inicio Rápido',
    'quick_start_description':
        'Comienza una sesión de estudio con tarjetas generadas por IA adaptadas a tu estilo de aprendizaje.',
    'start_study_session': 'Iniciar Sesión de Estudio',
    'study_subjects': 'Materias de Estudio',
    'no_study_materials': 'Sin Materiales de Estudio',
    'upload_documents_prompt':
        'Sube documentos para crear sesiones de estudio personalizadas',
    'upload_document': 'Subir Documento',
    'recent_sessions': 'Sesiones Recientes',
    'select_study_subject': 'Seleccionar Materia de Estudio',
    'no_courses_available':
        'No hay cursos disponibles. Por favor sube un documento primero.',
    'chapters': 'capítulos',
    'failed_to_start_session': 'Error al iniciar sesión de estudio',
    // Marketplace Screen
    'my_wishlist': 'Mi Lista de Deseos',
    'my_unlocked_notes': 'Mis Notas Desbloqueadas',
    'shopping_cart': 'Carrito de Compras',
    'browse': 'Explorar',
    'trending_hot': 'Tendencias 🔥',
    'search_marketplace': 'Buscar notas, mazos...',
    'all_types': 'Todos',
    'notes': 'Notas',
    'decks': 'Mazos',
    'advanced_filters': 'Filtros Avanzados',
    'clear_filters': 'Limpiar Filtros',
    'no_items_found': 'No se encontraron elementos',
    'try_different_filters': 'Intenta ajustar tus filtros',
    // Review Screen
    'review_failed_questions': 'Revisar Preguntas Fallidas',
    'no_failed_questions': 'Sin Preguntas Fallidas',
    'no_failed_questions_message':
        '¡Excelente trabajo! Aún no has fallado ninguna pregunta. ¡Sigue así!',
    'take_practice_exam': 'Tomar Examen de Práctica',
    'review_at_least_one':
        'Por favor revisa al menos una pregunta antes de completar',
    'review_completed': '¡Revisión completada! Revisaste {count} preguntas.',
    'failed_to_complete_review': 'Error al completar la revisión',
    // Profile Screen
    'study_statistics': 'Estadísticas de Estudio',
    'study_streak': 'Racha de Estudio',
    'total_xp': 'XP Total',
    'cards_studied': 'Tarjetas Estudiadas',
    'exams_taken': 'Exámenes Realizados',
    'quick_actions': 'Acciones Rápidas',
    'study_stats': 'Estadísticas de Estudio',
    'battle_statistics': 'Estadísticas de Batalla',
    'privacy_settings': 'Configuración de Privacidad',
    'help_support': 'Ayuda y Soporte',
    'help_and_support': 'Ayuda y Soporte',
    'faq': 'Preguntas Frecuentes',
    'guides': 'Guías',
    'contact': 'Contacto',
    'get_in_touch': 'Ponte en Contacto',
    'email_support': 'Soporte por Email',
    'live_chat': 'Chat en Vivo',
    'community_forum': 'Foro Comunitario',
    'submit_support_ticket': 'Enviar Ticket de Soporte',
    'rate_flaire': 'Calificar Flaire',
    'app_information': 'Información de la App',
    'sign_out': 'Cerrar Sesión',
    'failed_to_load_profile': 'Error al cargar el perfil',
    'please_try_again_later': 'Por favor, inténtalo de nuevo más tarde',
    'are_you_sure_sign_out': '¿Estás seguro de que deseas cerrar sesión?',
    // Chat Screen
    'message_copied': 'Mensaje copiado al portapapeles',
    'clear_chat': 'Borrar Chat',
    'clear_chat_confirm':
        '¿Estás seguro de que deseas borrar todos los mensajes? Esta acción no se puede deshacer.',
    'clear': 'Borrar',
    'attach_file': 'Adjuntar Archivo',
    'gallery': 'Galería',
    'camera': 'Cámara',
    'document': 'Documento',
    'voice_note': 'Nota de Voz',
    'export_chat': 'Exportar Chat',
    'export_as_text': 'Exportar como Texto',
    'save_as_text': 'Guardar chat como archivo de texto',
    'export_as_pdf': 'Exportar como PDF',
    'save_as_pdf': 'Guardar chat como documento PDF',
    'share_chat': 'Compartir Chat',
    'share_via_other': 'Compartir chat a través de otras aplicaciones',
    'voice_recording': 'Grabación de Voz',
    'recording_paused': 'Grabación Pausada',
    'recording': 'Grabando...',
    'tap_to_start_recording': 'Toca para empezar a grabar',
    'start_recording': 'Iniciar Grabación',
    'voice_message_sent': '¡Mensaje de voz enviado!',
    'pdf_exported_success': '¡PDF exportado exitosamente!',
    'no_messages_to_export': 'No hay mensajes para exportar',
    'microphone_permission_required':
        'Se requiere permiso de micrófono para grabar voz',
    // Exams Screen
    'practice': 'Práctica',
    'upcoming': 'Próximos',
    'history': 'Historial',
    'quick_practice': 'Práctica Rápida',
    'quick_practice_description':
        'Realiza un examen de práctica para probar tus conocimientos y mejorar tus habilidades.',
    'generate_practice_exam': 'Generar Examen de Práctica',
    'subject_based_exams': 'Exámenes por Materia',
    'upload_documents_to_create':
        'Sube documentos para crear exámenes por materia',
    'no_upcoming_exams': 'Sin Exámenes Próximos',
    'generate_exams_to_improve':
        'Genera exámenes de práctica para mejorar tus habilidades',
    'no_exam_history': 'Sin Historial de Exámenes',
    'take_first_exam': 'Realiza tu primer examen para ver tu progreso aquí',
    'take_practice_exam_button': 'Realizar Examen de Práctica',
    'failed_to_generate_exam': 'Error al generar examen de práctica',
    'failed_to_start_exam': 'Error al iniciar examen',
    // Analytics Screen
    'overview': 'Resumen',
    'performance': 'Rendimiento',
    'insights': 'Perspectivas',
    'study_recommendations': 'Recomendaciones de Estudio',
    'goal_progress': 'Progreso de Metas',
    // Onboarding Screen
    'personalize_your_learning': 'Personalicemos tu Aprendizaje',
    'answer_questions_for_study_plan':
        'Responde estas preguntas para crear tu plan de estudio óptimo',
    'question': 'Pregunta',
    'create_profile': 'Crear Perfil',
    'please_sign_in_to_continue': 'Por favor inicia sesión para continuar',
    'creating_your_learning_profile': 'Creando tu Perfil de Aprendizaje',
    'ai_analyzing_responses': 'La IA está analizando tus respuestas...',
    // Splash Screen
    'ai_powered_study_platform': 'Plataforma de Estudio con IA',
    'version': 'Versión',
    // Notification Settings
    'notification_settings_saved':
        '¡Configuración de notificaciones guardada exitosamente!',
    'error_saving_settings': 'Error al guardar configuración',
    // Documents Screen
    'documents': 'Documentos',
    'quick_upload': 'Carga Rápida',
    'quick_upload_description':
        'Sube documentos para crear materiales de estudio personalizados y cursos.',
    'more_options': 'Más Opciones',
    'recent_uploads': 'Cargas Recientes',
    'my_courses': 'Mis Cursos',
    'no_documents_yet': 'Sin Documentos Aún',
    'upload_first_document':
        'Sube tu primer documento para empezar a crear materiales de estudio personalizados',
    'upload_options': 'Opciones de Carga',
    'take_photo': 'Tomar Foto',
    'capture_document_with_camera': 'Capturar documento con cámara',
    'choose_from_gallery': 'Elegir de Galería',
    'select_from_device_storage':
        'Seleccionar del almacenamiento del dispositivo',
    'upload_from_cloud': 'Subir desde la Nube',
    'import_from_cloud_services': 'Importar desde Google Drive, Dropbox',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'Sube documentos para mejorar tu aprendizaje. Formatos soportados abajo.',
    'no_subjects_found':
        'No se encontraron materias. Crea una materia primero.',
    'refresh': 'Actualizar',
    'select_subject_for_document': 'Selecciona una materia para este documento',
    'upload_instructions': 'Instrucciones de Carga',
    'upload_instructions_description':
        'Sube tus materiales de estudio para crear tarjetas de estudio personalizadas, exámenes de práctica y sesiones de estudio.',
    'supported_formats': 'Formatos Soportados',
    'pdf': 'PDF',
    'portable_document_format': 'Formato de Documento Portátil',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'Texto Plano',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'Consejos de Carga',
    'upload_tip_1':
        '• Usa documentos claros y de alta calidad para mejor extracción de texto',
    'upload_tip_2': '• Organiza el contenido con títulos y viñetas',
    'upload_tip_3':
        '• Mantén el tamaño del archivo por debajo de 10MB para procesamiento más rápido',
    'upload_tip_4':
        '• Asegúrate de que el texto sea seleccionable (no imágenes escaneadas)',
    'please_select_subject':
        'Por favor selecciona una materia para este documento',
    'user_not_logged_in': 'Usuario no ha iniciado sesión',
    'preparing_upload': 'Preparando carga...',
    'uploading_file': 'Subiendo archivo...',
    'processing_document': 'Procesando documento...',
    'extracting_text_generating_flashcards':
        'Extrayendo texto y generando tarjetas de estudio...',
    'processing_complete': '¡Procesamiento completo!',
    'document_uploaded_successfully':
        '¡Documento subido y {count} tarjeta(s) guardada(s) exitosamente!',
    'upload_failed': 'Carga fallida',

    // Flashcard Preview Screen
    'review_flashcards': 'Revisar Tarjetas',
    'delete_selected': 'Eliminar Seleccionadas',
    'select_cards': 'Seleccionar Tarjetas',
    'generated_from': 'Generado de: {name}',
    'total_cards': 'Total de Tarjetas',
    'selected': 'Seleccionado',
    'topics': 'Temas',
    'no_question': 'Sin pregunta',
    'no_answer': 'Sin respuesta',
    'difficulty': 'Dificultad',
    'very_easy': 'Muy Fácil',
    'easy': 'Fácil',
    'medium': 'Medio',
    'hard': 'Difícil',
    'very_hard': 'Muy Difícil',
    'no_flashcards_to_review': 'No hay tarjetas para revisar',
    'go_back': 'Volver',
    'discard_all': 'Descartar Todo',
    'save_cards_count': 'Guardar {count} Tarjetas',
    'saving': 'Guardando...',
    'delete_flashcard': 'Eliminar Tarjeta',
    'confirm_delete_flashcard':
        '¿Estás seguro de que quieres eliminar esta tarjeta?',
    'flashcard_deleted': 'Tarjeta eliminada',
    'delete_selected_cards': 'Eliminar Tarjetas Seleccionadas',
    'confirm_delete_multiple_flashcards':
        '¿Estás seguro de que quieres eliminar {count} tarjeta(s)?',
    'discard_all_flashcards': 'Descartar Todas las Tarjetas',
    'confirm_discard_all':
        '¿Estás seguro de que quieres descartar todas las tarjetas generadas? Esta acción no se puede deshacer.',
    'discard': 'Descartar',
    'no_flashcards_to_save': 'No hay tarjetas para guardar',
    'general': 'General',
    'error_saving_flashcards': 'Error al guardar tarjetas: {error}',
    'deck_created': '¡Mazo Creado!',
    'publish_to_marketplace': 'Publicar en Marketplace',
    'publish_to_marketplace_question':
        '¿Te gustaría publicar "{name}" en el marketplace?',
    'maybe_later': 'Quizás Después',
    'flashcard_deck_generated': 'Mazo de tarjetas generado de "{name}"',
    'edit_flashcard': 'Editar Tarjeta',
    'enter_question': 'Ingresa pregunta',
    'enter_answer': 'Ingresa respuesta',
    'topic': 'Tema',
    'enter_topic': 'Ingresa tema',
    'flashcard_updated': 'Tarjeta actualizada',

    // Chat Settings Screen
    'chat_settings': 'Configuración de Chat',
    'customize_chat_experience':
        'Personaliza tu experiencia de chat con ajustes personalizados',
    'sound_notifications': 'Notificaciones de Sonido',
    'play_sound_when_receiving': 'Reproducir sonido al recibir mensajes',
    'vibration': 'Vibración',
    'vibrate_when_receiving': 'Vibrar al recibir mensajes',
    'typing_indicator': 'Indicador de Escritura',
    'show_when_ai_typing': 'Mostrar cuando la IA está escribiendo',
    'display': 'Pantalla',
    'use_dark_theme': 'Usar tema oscuro para el chat',
    'font_size': 'Tamaño de Fuente',
    'small': 'Pequeño',
    'large': 'Grande',
    'extra_large': 'Extra Grande',
    'privacy': 'Privacidad',
    'read_receipts': 'Confirmaciones de Lectura',
    'show_when_messages_read': 'Mostrar cuando los mensajes son leídos',
    'clear_chat_history': 'Borrar Historial de Chat',
    'delete_all_chat_messages': 'Eliminar todos los mensajes del chat',
    'export_chat_data': 'Exportar Datos del Chat',
    'download_chat_history': 'Descargar tu historial de chat',
    'data_and_storage': 'Datos y Almacenamiento',
    'auto_save_messages': 'Guardar Mensajes Automáticamente',
    'automatically_save_chat_history':
        'Guardar automáticamente el historial del chat',
    'storage_usage': 'Uso de Almacenamiento',
    'manage_chat_storage': 'Administrar almacenamiento del chat',
    'backup_settings': 'Configuración de Respaldo',
    'configure_chat_backup': 'Configurar respaldo del chat',
    'save_settings': 'Guardar Configuración',
    'reset_to_defaults': 'Restablecer Valores Predeterminados',
    'chat_settings_saved': '¡Configuración de chat guardada exitosamente!',
    // Voice Note Player Screen
    'edit_voice_note': 'Editar Nota de Voz',
    'delete_voice_note': 'Eliminar Nota de Voz',
    'public': 'Público',
    'voice_note_deleted_successfully': 'Nota de voz eliminada exitosamente',
    'error_deleting_voice_note': 'Error al eliminar la nota de voz',
    'error_saving_changes': 'Error al guardar los cambios',
    'error_updating_bookmark': 'Error al actualizar el marcador',
    'no_next_voice_note': 'No hay siguiente nota de voz',
    'no_previous_voice_note': 'No hay nota de voz anterior',
    // Voice Notes Screen
    'voice_notes': 'Notas de Voz',
    'play': 'Reproducir',
    'bookmark': 'Marcador',
    'choose_file': 'Elegir Archivo',
    'from_library': 'De la Biblioteca',
    'record_voice_note': 'Grabar Nota de Voz',
    'audio_library': 'Biblioteca de Audio',
    'select_audio_category':
        'Selecciona una categoría de audio para explorar el contenido disponible:',
    'available_audio_content': 'Contenido de audio disponible:',
    'mathematics': 'Matemáticas',
    'physics': 'Física',
    'chemistry': 'Química',
    'downloading': 'Descargando {title}...',
    'library_title': 'Biblioteca de {category}',
    'error_picking_audio_file': 'Error al seleccionar archivo de audio',
    'upload_audio_file': 'Subir Archivo de Audio',
    'upload_audio_file_description':
        'Sube archivos de audio desde tu dispositivo para crear notas de voz',
    'access_pre_recorded_lectures':
        'Accede a conferencias pregrabadas y materiales de estudio',
    'no_public_notes': 'Sin Notas Públicas',
    'share_voice_notes_publicly':
        'Comparte tus notas de voz públicamente para ayudar a otros estudiantes',
    'no_voice_notes': 'Sin Notas de Voz',
    'start_creating_voice_notes':
        'Comienza a crear notas de voz para mejorar tu aprendizaje',
    'delete_voice_note_confirmation':
        '¿Estás seguro de que quieres eliminar "{title}"?',
    'voice_note_deleted': 'Nota de voz eliminada exitosamente',
    'error_deleting_voice_note_generic': 'Error al eliminar nota de voz',
    'removed_from_bookmarks': 'Eliminado de marcadores',
    'added_to_bookmarks': 'Añadido a marcadores',
    'sharing_title': 'Compartiendo {title}',
    'editing_title': 'Editando {title}',
    'select_audio_category_description':
        'Selecciona una categoría de audio para explorar contenido:',
    'basic_concepts': 'Conceptos Básicos',
    'introduction_to': 'Introducción a {subject}',
    'advanced_topics': 'Temas Avanzados',
    'complex_concepts': 'Conceptos complejos de {subject}',
    'problem_solving': 'Resolución de Problemas',
    'problem_examples': 'Ejemplos de problemas de {subject}',
    'mathematics_lectures': 'Conferencias de Matemáticas',
    'audio_lectures': '50+ conferencias de audio',
    'physics_concepts': 'Conceptos de Física',
    'concept_explanations': '30+ explicaciones de conceptos',
    'chemistry_reactions': 'Reacciones de Química',
    'reaction_explanations': '25+ explicaciones de reacciones',
    'biology_topics': 'Temas de Biología',
    'topic_discussions': '40+ discusiones de temas',
    'no_voice_notes_yet': 'Sin Notas de Voz Aún',
    'record_first_voice_note':
        'Graba tu primera nota de voz para comenzar con el aprendizaje de audio',
    'no_bookmarked_notes': 'Sin Notas Marcadas',
    'bookmark_favorite_notes':
        'Marca tus notas de voz favoritas para acceder a ellas rápidamente',
    'download': 'Descargar',
    'create_voice_note': 'Crear Nota de Voz',
    'preparing_voice_note': 'Preparando nota de voz...',
    'record_or_upload_audio_note':
        'Graba o sube una nota de audio, luego agrega detalles antes de guardar.',
    'audio_recording': 'Grabación de Audio',
    'record_new_voice_note_or_upload':
        'Graba una nueva nota de voz o sube un archivo de audio',
    'record': 'Grabar',
    'upload': 'Subir',
    'audio_file_ready': 'Archivo de Audio Listo',
    'remove_audio': 'Eliminar Audio',
    'voice_note_details': 'Detalles de Nota de Voz',
    'title': 'Título',
    'please_enter_title': 'Por favor ingresa un título',
    'description_optional': 'Descripción (Opcional)',
    'voice_note_type': 'Tipo de Nota de Voz',
    'type': 'Tipo',
    'study_note': 'Nota de Estudio',
    'reminder': 'Recordatorio',
    'lecture': 'Lectura',
    'summary_type': 'Resumen',
    'subject': 'Materia',
    'message': 'Mensaje',
    'tags': 'Etiquetas',
    'tags_helper_text':
        'Agrega etiquetas para organizar tus notas de voz (separadas por coma)',
    'tags_hint': 'ej., matemáticas, álgebra, tarea',
    'make_public': 'Hacer Público',
    'make_public_description':
        'Permitir que otros estudiantes descubran y usen esta nota de voz',
    'save_voice_note': 'Guardar Nota de Voz',
    'please_record_or_upload_audio':
        'Por favor graba o sube un archivo de audio',
    'voice_note_created_successfully': '¡Nota de voz creada exitosamente!',
    'error_creating_voice_note': 'Error al crear nota de voz',
    'duration': 'Duración',
    'share_statistics': 'Compartir Estadísticas',
    'total_battles': 'Batallas Totales',
    'win_rate': 'Tasa de Victoria',
    'longest_streak': 'Racha Más Larga',
    'avg_accuracy': 'Precisión Promedio',
    'perfect_games': 'Juegos Perfectos',
    'battle_record': 'Récord de Batalla',
    'wins': 'Victorias',
    'losses': 'Derrotas',
    'draws': 'Empates',
    'performance_by_subject': 'Rendimiento por Materia',
    'battles': 'batallas',
    'trends': 'Tendencias',
    'win_rate_trend': 'Tendencia de Victorias',
    'accuracy_trend': 'Tendencia de Precisión',
    'subject_comparison': 'Comparación de Materias',
    'score_distribution': 'Distribución de Puntuación',
    'no_achievements_yet': 'Sin logros aún',
    'play_battles_to_unlock_achievements':
        '¡Juega batallas para desbloquear logros!',
    'unlocked': 'Desbloqueado',
    'locked': 'Bloqueado',
    'unknown_error': 'Error desconocido',
    'creating_screenshot': 'Creando captura de pantalla...',
    'failed_to_capture_screenshot': 'Error al capturar pantalla',
    'statistics_shared_successfully': '¡Estadísticas compartidas exitosamente!',
    'failed_to_share': 'Error al compartir',
    'failed_to_load_statistics': 'Error al cargar estadísticas',
    'please_sign_in_to_view_statistics': 'Inicia sesión para ver estadísticas',
    // Battle Replay
    'battle_replay': 'Repetición de Batalla',
    'loading_replay': 'Cargando repetición...',
    'error_loading_replay': 'Error al Cargar Repetición',
    'user_not_authenticated': 'Usuario no autenticado',
    'your_time': 'Tu Tiempo',
    'opponent_time': 'Tiempo del Oponente',
    'points': 'Puntos',
    'show_explanation': 'Mostrar Explicación',
    'hide_explanation': 'Ocultar Explicación',
    'explanation': 'Explicación',
    'you': 'Tú',
    'opp': 'Opp',
    'question_of': 'Pregunta {current} de {total}',

    // Pricing Page
    'premium': 'PREMIUM',
    'unlock_your_full_learning_potential':
        'Desbloquea Tu Potencial\nde Aprendizaje Completo',
    'choose_perfect_plan': 'Elige el plan perfecto para tu viaje educativo',
    'no_payments_required':
        'No se requieren pagos • Acceso premium gratuito para pruebas',
    'seven_day_free_trial': 'Prueba Gratuita de 7 Días',
    'experience_all_premium_features':
        '¡Experimenta todas las funciones premium sin riesgo!',
    'most_popular': 'MÁS POPULAR',
    'current': 'ACTUAL',
    'month': 'mes',
    'months': 'meses',
    'without_discount': 'sin descuento',
    'subscribe': 'Suscribirse',
    'get_started': 'Comenzar',
    'start_free_trial': 'Iniciar Prueba Gratuita',
    'compare_features': 'Comparar Características',
    'frequently_asked_questions': 'Preguntas Frecuentes',
    'faq_cancel_anytime':
        '¿Puedo cancelar mi suscripción en cualquier momento?',
    'faq_cancel_anytime_answer':
        'Sí, puedes cancelar tu suscripción en cualquier momento. Tu acceso continuará hasta el final de tu período de facturación.',
    'faq_trial_question': '¿Qué sucede después de la prueba gratuita?',
    'faq_trial_answer':
        'Después de tu prueba gratuita de 7 días, se te cobrará automáticamente a menos que canceles antes de que termine la prueba.',
    'faq_payment_methods': '¿Qué métodos de pago aceptan?',
    'faq_payment_methods_answer':
        'Aceptamos tarjetas de crédito/débito a través de Stripe y dinero móvil a través de Flutterwave.',
    'processing_payment': 'Procesando pago...',
    'subscription_successful': '¡Suscripción exitosa!',
    'payment_failed': 'Pago fallido',
    'current_plan': 'Plan Actual',
    'subscribe_now': 'Suscribirse Ahora',
    'all_plans_include': 'Todos los Planes Incluyen',
    'ai_powered_study_assistant': 'Asistente de Estudio con IA',
    'advanced_learning_analytics': 'Análisis de Aprendizaje Avanzado',
    'priority_support': 'Soporte Prioritario 24/7',
    'cross_device_sync': 'Sincronización Entre Dispositivos',
    'secure_and_private': 'Seguro y Privado',
    'good_to_know': 'Bueno Saber',
    'cancel_anytime': 'Cancela en cualquier momento, sin preguntas',
    'money_back_guarantee': 'Garantía de devolución de 7 días',
    'instant_access': 'Acceso instantáneo a todas las funciones',
    'no_hidden_fees': 'Sin tarifas o cargos ocultos',
    'initializing_payment': 'Inicializando pago...',
    'creating_test_subscription': 'Creando suscripción de prueba...',
    'test_access_granted': '¡Acceso de Prueba Concedido!',
    'testing_mode_free_premium': '🧪 Modo de Prueba: Acceso Premium GRATIS',
    'no_charges_applied':
        'No se aplicaron cargos. Esta es una suscripción de prueba para desarrollo.',
    'subscription_activated': '¡Tu suscripción ha sido activada!',
    'plan': 'Plan',
    'amount': 'Monto',
    'expires': 'Expira',
    'full_access_to_premium_features':
        '¡Ahora tienes acceso completo a todas las funciones premium!',
    'could_not_process_payment': 'No pudimos procesar tu pago.',
    'check_payment_details':
        'Por favor verifica los detalles de pago e intenta de nuevo.',
    'activating_free_trial': 'Activando prueba gratuita...',
    'free_trial_activated': '¡Tu prueba gratuita ha sido activada!',
    'trial_ends': 'La prueba termina',
    'testing_mode_no_charges': 'MODO DE PRUEBA: Sin cargos aplicados',
    'coming_soon': 'Próximamente',
    'flutterwave_being_configured':
        'Los pagos de Flutterwave están siendo configurados.',
    'use_stripe_or_contact_support':
        'Por favor usa Stripe por ahora o contacta soporte.',
    'payment_error': 'Error de Pago',
    'unable_to_initialize_payment': 'No se puede inicializar el pago.',
    'try_again_or_contact_support':
        'Por favor intenta de nuevo o contacta soporte.',
    'secure_payments_via': 'Pagos seguros a través de',
    'free': 'GRATIS',
    'notification_tests': 'Pruebas de Notificación',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'Asistente FLAIRE AI',
    'new_conversation': 'Nueva Conversación',
    'online': 'En línea',
    'ask_me_anything': 'Pregúntame lo que quieras...',
    'message_copied_to_clipboard': 'Mensaje copiado al portapapeles',
    'flaire_ai_conversation': 'Conversación FLAIRE AI',
    'generating_image_with_imagen': 'Generando imagen con Imagen 3...',
    'generating_video_with_veo': 'Generando video con Veo 2...',
    'image_generation_failed': 'Error al generar imagen',
    'video_generation_failed': 'Error al generar video',
    'video_generated_successfully': '¡Video generado exitosamente!',
    'generated_image': 'Imagen Generada',
    'generated_video': 'Video Generado',
    'view': 'Ver',
    'generated_with_flaire_ai': 'Generado con FLAIRE AI',
    'failed_to_save_image': 'Error al guardar imagen',
    'failed_to_save_video': 'Error al guardar video',
    'failed_to_load_image': 'Error al cargar imagen',
    'send_email_via_gmail': 'Enviar Correo por Gmail',
    'to': 'Para',
    'recipient_email': 'destinatario@ejemplo.com',
    'please_fill_in_all_fields': 'Por favor completa todos los campos',
    'gmail_authentication_failed':
        'Error de autenticación de Gmail. Por favor inicia sesión con tu cuenta de Google.',
    'email_sent_successfully': '¡Correo enviado exitosamente!',
    'failed_to_send_email': 'Error al enviar correo',
    'show_location': 'Mostrar Ubicación',
    'enter_address_or_coordinates':
        'Ingresa una dirección, nombre de lugar o coordenadas (lat,long):',
    'coordinates_hint': 'ej. 37.7749,-122.4194 o Golden Gate Bridge',
    'show': 'Mostrar',
    'ok': 'OK',
    'could_not_open_google_maps': 'No se pudo abrir Google Maps',
    'generating_in_background': 'Generando',
    'in_background': 'en segundo plano...',
    'this_may_take_minutes':
        'Esto puede tomar 2-10 minutos. Por favor espera...',
    'progress_label': 'Progreso',
    'estimated_time_remaining': 'Tiempo estimado restante',
    'welcome_ai_assistant':
        '¡Hola! Soy tu asistente FLAIRE AI. Puedo ayudarte con:',
    'ai_capabilities':
        '🎨 Generar imágenes y videos\n🌐 Buscar en internet\n📧 Administrar tu Gmail\n🗺️ Encontrar ubicaciones en Google Maps\n🎙️ Conversaciones por voz',
    'how_can_i_assist': '¿Cómo puedo asistirte hoy?',
  };

  // French translations
  static const Map<String, String> _french = {
    'app_name': 'FLAIRE',
    'welcome': 'Bienvenue',
    'login': 'Se connecter',
    'signup': 'S\'inscrire',
    'email': 'Email',
    'password': 'Mot de passe',
    'forgot_password': 'Mot de passe oublié?',
    'reset_password': 'Réinitialiser le Mot de Passe',
    'check_your_email': 'Vérifiez Votre Email',
    'send_reset_link': 'Envoyer le Lien de Réinitialisation',
    'password_reset_description':
        'Ne vous inquiétez pas! Entrez votre adresse email et nous vous enverrons un lien pour réinitialiser votre mot de passe.',
    'password_reset_sent_description':
        'Nous avons envoyé un lien de réinitialisation de mot de passe à votre adresse email. Veuillez vérifier votre boîte de réception et suivre les instructions pour réinitialiser votre mot de passe.',
    'resend_email': 'Renvoyer l\'Email',
    'remember_your_password': 'Vous vous souvenez de votre mot de passe?',
    'check_email_and_reset_password':
        'Veuillez vérifier votre email et suivre les instructions pour réinitialiser votre mot de passe.',
    'confirm_password': 'Confirmer le mot de passe',
    'display_name': 'Nom d\'affichage',
    'logout': 'Se déconnecter',
    'dashboard': 'Tableau de bord',
    'study': 'Étudier',
    'exams': 'Examens',
    'review': 'Réviser',
    'analytics': 'Analytique',
    'chat': 'Chat',
    'settings': 'Paramètres',
    'profile': 'Profil',
    'flashcards': 'Cartes mémoire',
    'ai_tutor': 'Tuteur IA',
    'study_session': 'Session d\'étude',
    'practice_quiz': 'Quiz de pratique',
    'progress_tracking': 'Suivi des progrès',
    'achievements': 'Réalisations',
    'leaderboard': 'Classement',
    'badges': 'Badges',
    'streak': 'Série',
    'xp_points': 'Points XP',
    'friends': 'Amis',
    'study_groups': 'Groupes d\'étude',
    'challenges': 'Défis',
    'invite_friends': 'Inviter des amis',
    'save': 'Enregistrer',
    'cancel': 'Annuler',
    'delete': 'Supprimer',
    'edit': 'Modifier',
    'share': 'Partager',
    'send': 'Envoyer',
    'next': 'Suivant',
    'back': 'Retour',
    'finish': 'Terminer',
    'skip': 'Passer',
    'loading': 'Chargement...',
    'error': 'Erreur',
    'success': 'Succès',
    'no_data_available': 'Aucune donnée disponible',
    'try_again': 'Réessayer',
    // Marketplace
    'marketplace': 'Marché',
    'buy_notes': 'Acheter des Notes',
    'sell_notes': 'Vendre des Notes',
    'my_earnings': 'Mes Gains',
    'publish_note': 'Publier une Note',
    'note_title': 'Titre de la Note',
    'note_description': 'Description',
    'price_in_lp': 'Prix (LP)',
    'upload_file': 'Télécharger un Fichier',
    'select_subject': 'Sélectionner une Matière',
    'trending': 'Tendances',
    'recent': 'Récent',
    'top_rated': 'Mieux Notées',
    'my_purchases': 'Mes Achats',
    'unlock_note': 'Débloquer la Note',
    'note_details': 'Détails de la Note',
    'seller_info': 'Info Vendeur',
    'purchase_success': 'Achat Réussi!',
    'insufficient_balance': 'Solde Insuffisant',
    // Common UI
    'search': 'Rechercher',
    'filter': 'Filtrer',
    'sort': 'Trier',
    'apply': 'Appliquer',
    'reset': 'Réinitialiser',
    'close': 'Fermer',
    'confirm': 'Confirmer',
    'view_all': 'Voir Tout',
    'select_language': 'Sélectionner la Langue',
    'language_changed': 'Langue changée avec succès',
    'dark_mode': 'Mode Sombre',
    'light_mode': 'Mode Clair',
    'notifications': 'Notifications',
    // Settings Screen
    'customize_experience': 'Personnalisez votre expérience',
    'appearance': 'Apparence',
    'study_preferences': 'Préférences d\'étude',
    'study_reminders': 'Rappels d\'étude',
    'set_daily_reminders': 'Définir des rappels quotidiens',
    'session_duration': 'Durée de session',
    'default_session_length': 'Durée de session par défaut',
    'sound_effects': 'Effets sonores',
    'enable_disable_sounds': 'Activer/désactiver les sons',
    'visual_content_preferences': 'Préférences de contenu visuel',
    'diagram_preferences': 'Préférences de diagrammes',
    'customize_diagram_style': 'Personnaliser le style des diagrammes',
    'cache_management': 'Gestion du cache',
    'view_cached_diagrams': 'Voir les diagrammes en cache',
    'marketplace_notifications': 'Notifications du marché',
    'customize_marketplace_alerts': 'Personnaliser les alertes du marché',
    'email_digests': 'Résumés par email',
    'manage_email_notifications': 'Gérer les notifications par email',
    'privacy_security': 'Confidentialité et Sécurité',
    'connected_devices': 'Appareils connectés',
    'manage_devices': 'Gérer vos appareils connectés',
    'privacy_policy': 'Politique de confidentialité',
    'read_privacy_policy': 'Lire notre politique de confidentialité',
    'data_security': 'Sécurité des données',
    'manage_data_security': 'Gérer la sécurité de vos données',
    'data_backup': 'Sauvegarde de données',
    'backup_restore': 'Sauvegarder et restaurer vos données',
    'support_help': 'Support et Aide',
    'help_center': 'Centre d\'aide',
    'get_help_support': 'Obtenir de l\'aide et du support',
    'send_feedback': 'Envoyer des commentaires',
    'share_thoughts': 'Partagez vos impressions',
    'about': 'À propos',
    'app_version_info': 'Version et informations de l\'app',
    'advanced_features': 'Fonctionnalités avancées',
    'gesture_controls': 'Contrôles gestuels',
    'customize_gestures': 'Personnaliser les gestes de balayage',
    'accessibility': 'Accessibilité',
    'accessibility_options': 'Lecteur d\'écran, contraste élevé, etc.',
    'language': 'Langue',
    'language_translation': 'Langue et Traduction',
    'multi_language_support': 'Support multilingue et apprentissage',
    'gamification': 'Gamification',
    'skill_trees': 'Arbres de compétences',
    'track_progress': 'Suivre vos progrès d\'apprentissage',
    'ai_features': 'Fonctionnalités IA',
    'automated_insights': 'Aperçus automatisés',
    'ai_generated_insights': 'Aperçus d\'apprentissage générés par IA',
    'adaptive_difficulty': 'Difficulté adaptative',
    'auto_adjust_difficulty': 'Difficulté d\'apprentissage auto-ajustable',
    'learning_paths': 'Parcours d\'apprentissage',
    'personalized_journeys': 'Parcours d\'apprentissage personnalisés',
    'account': 'Compte',
    'sign_out_account': 'Se déconnecter de votre compte',
    'podcast': 'Podcast',
    'home': 'Accueil',
    // Dashboard
    'error_loading_dashboard': 'Erreur lors du chargement du tableau de bord',
    'testing_mode': 'Mode Test',
    'payments_disabled': 'Les paiements sont désactivés pour les tests',
    'view_earnings': 'Voir les Gains',
    'publish': 'Publier',
    'my_quick_stats': 'Mes Statistiques Rapides',
    'total_study_time': 'Temps d\'Étude Total',
    'cards_reviewed': 'Cartes Révisées',
    'accuracy': 'Précision',
    'current_streak': 'Série Actuelle',
    'days': 'jours',
    'hours': 'heures',
    'minutes': 'minutes',
    // Auth Screen
    'welcome_to_flaire': 'Bienvenue sur Flaire',
    'ai_study_companion': 'Votre compagnon d\'étude propulsé par l\'IA',
    'enter_email': 'Entrez votre adresse e-mail',
    'enter_password': 'Entrez votre mot de passe',
    'please_enter_email': 'Veuillez entrer votre e-mail',
    'please_enter_valid_email': 'Veuillez entrer un e-mail valide',
    'please_enter_password': 'Veuillez entrer votre mot de passe',
    'password_min_length':
        'Le mot de passe doit contenir au moins 6 caractères',
    'password_min_length_8':
        'Le mot de passe doit contenir au moins 8 caractères',
    'password_must_contain':
        'Le mot de passe doit contenir une majuscule, un chiffre et un caractère spécial',
    'remember_me': 'Se souvenir de moi',
    'sign_in': 'Se Connecter',
    'or_text': 'OU',
    'continue_with_google': 'Continuer avec Google',
    'continue_with_apple': 'Continuer avec Apple',
    'continue_with_phone': 'Continuer avec Téléphone',
    'signing_in': 'Connexion en cours...',
    'or_continue_with': 'Ou continuer avec',
    'dont_have_account': 'Vous n\'avez pas de compte? ',
    'already_have_account': 'Vous avez déjà un compte?',
    'create_account': 'Créer un Compte',
    'sign_in_with_google': 'Se connecter avec Google',
    'sign_in_with_apple': 'Se connecter avec Apple',
    // Signup Screen
    'join_flaire': 'Rejoignez Flaire',
    'create_account_subtitle':
        'Créez votre compte pour commencer votre voyage d\'apprentissage avec l\'IA',
    'full_name': 'Nom Complet',
    'enter_full_name': 'Entrez votre nom complet',
    'please_enter_name': 'Veuillez entrer votre nom',
    'name_min_length': 'Le nom doit contenir au moins 2 caractères',
    'please_enter_valid_email_address':
        'Veuillez entrer une adresse e-mail valide',
    'create_strong_password': 'Créez un mot de passe fort',
    'please_enter_a_password': 'Veuillez entrer un mot de passe',
    'confirm_your_password': 'Confirmez votre mot de passe',
    'please_confirm_password': 'Veuillez confirmer votre mot de passe',
    'passwords_do_not_match': 'Les mots de passe ne correspondent pas',
    'i_agree_to_the': 'J\'accepte les ',
    'terms_and_conditions': 'Conditions Générales',
    'and_the': ' et ',
    'agree_to_terms_error': 'Veuillez accepter les Conditions Générales',
    'signing_up': 'Inscription en cours...',
    // Email Verification Screen
    'verify_your_email': 'Vérifiez Votre Email',
    'we_sent_verification_link': 'Nous avons envoyé un lien de vérification à:',
    'verification_instructions':
        '💡 Cliquez sur le lien dans votre email pour vérifier votre compte. Une fois vérifié, vous serez automatiquement redirigé.',
    'checking_verification_status': 'Vérification du statut...',
    'i_already_verified': 'J\'ai Déjà Vérifié',
    'didnt_receive_email': 'Vous n\'avez pas reçu l\'email?',
    'resend_verification_email': 'Renvoyer l\'Email de Vérification',
    'use_a_different_email': 'Utiliser un Email Différent',
    'check_spam_folder':
        '📧 Vérifiez votre dossier spam si vous ne le voyez pas',
    'email_verified_successfully': 'Email vérifié avec succès!',
    'email_not_verified_yet':
        'Email pas encore vérifié. Veuillez vérifier votre boîte de réception.',
    'verification_email_sent':
        'Email de vérification envoyé! Vérifiez votre boîte de réception.',
    'failed_to_send_verification_email': 'Échec de l\'envoi de l\'email',
    'please_wait_seconds':
        'Veuillez attendre {seconds} secondes avant de renvoyer',
    'check_status_now': 'Vérifier le Statut Maintenant',
    'sending': 'Envoi en cours...',
    'verification_help_text':
        '• Vérifiez votre dossier spam\n• Assurez-vous que l\'adresse email est correcte\n• Attendez quelques minutes et réessayez',
    // Phone Auth Screen
    'sign_up_with_phone': 'S\'inscrire avec Téléphone',
    'sign_in_with_phone': 'Se Connecter avec Téléphone',
    'welcome_back': 'Bon Retour',
    'enter_phone_to_get_started':
        'Entrez votre numéro de téléphone pour commencer',
    'enter_phone_to_continue':
        'Entrez votre numéro de téléphone pour continuer',
    'phone_number': 'Numéro de Téléphone',
    'please_enter_phone_number': 'Veuillez entrer votre numéro de téléphone',
    'phone_min_digits': 'Le numéro doit contenir au moins 9 chiffres',
    'agree_to_terms_conditions': 'Veuillez accepter les Conditions Générales',
    'send_otp': 'Envoyer OTP',
    'failed_to_send_otp': 'Échec de l\'envoi du OTP. Veuillez réessayer.',
    'an_error_occurred': 'Une erreur s\'est produite. Veuillez réessayer.',
    'sms_verification_code':
        'Nous vous enverrons un code de vérification à 6 chiffres par SMS',
    'select_country': 'Sélectionner un Pays',
    'search_country': 'Rechercher un pays...',
    'no_countries_found': 'Aucun pays trouvé',
    // OTP Verification Screen
    'verify_phone_number': 'Vérifier le Numéro de Téléphone',
    'enter_verification_code': 'Entrez le Code de Vérification',
    'we_sent_code_to': 'Nous avons envoyé un code à {phoneNumber}',
    'please_enter_valid_6_digit_code':
        'Veuillez entrer un code valide à 6 chiffres',
    'phone_verified_successfully': 'Numéro de téléphone vérifié avec succès!',
    'invalid_otp_code': 'Code OTP invalide. Veuillez réessayer.',
    'verification_failed': 'Échec de la vérification. Veuillez réessayer.',
    'otp_resent_successfully': 'OTP renvoyé avec succès!',
    'failed_to_resend_otp': 'Échec du renvoi de l\'OTP. Veuillez réessayer.',
    'verify': 'Vérifier',
    'didnt_receive_code': 'Vous n\'avez pas reçu le code?',
    'resend_code_in': 'Renvoyer le code dans {seconds} secondes',
    'resend': 'Renvoyer',
    'change_phone_number': 'Changer de Numéro de Téléphone',
    'otp_tips': 'Conseils:',
    'otp_help_text':
        '• Assurez-vous d\'avoir une connexion réseau stable\n• Vérifiez votre boîte SMS pour le code\n• Le code expire dans 10 minutes',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'Authentification à Deux Facteurs',
    'enter_backup_code': 'Entrer le Code de Secours',
    'backup_code_description':
        'Entrez l\'un de vos codes de secours pour vérifier votre identité.',
    'totp_code_description':
        'Entrez le code à 6 chiffres de votre application d\'authentification.',
    'please_enter_backup_code': 'Veuillez entrer un code de secours',
    'please_enter_complete_6_digit_code':
        'Veuillez entrer un code complet à 6 chiffres',
    'use_authenticator_app_code_instead':
        'Utiliser le code de l\'application d\'authentification à la place',
    'use_backup_code_instead': 'Utiliser le code de secours à la place',
    'need_help': 'Besoin d\'aide?',
    'backup_code_help_text':
        'Les codes de secours sont des codes à 8 chiffres qui vous ont été fournis lors de l\'activation de la 2FA. Chaque code ne peut être utilisé qu\'une seule fois.',
    'totp_code_help_text':
        'Ouvrez votre application d\'authentification (Google Authenticator, Authy, etc.) et entrez le code à 6 chiffres affiché pour FLAIRE.',
    'an_error_occurred_please_try_again':
        'Une erreur s\'est produite. Veuillez réessayer.',
    // Age Gate Screen
    'verify_your_age': 'Vérifiez Votre Âge',
    'we_care_about_your_safety': 'Nous nous soucions de votre sécurité',
    'how_old_are_you': 'Quel âge avez-vous?',
    'coppa_compliance':
        'Pour respecter les lois sur la protection des enfants (COPPA), nous devons connaître votre âge.',
    'select_your_birthday': 'Sélectionnez votre date de naissance',
    'your_privacy': 'Votre Vie Privée',
    'privacy_birthday_info':
        '• Nous n\'utilisons votre date de naissance que pour vérifier votre âge\n• Votre date de naissance est gardée privée et sécurisée\n• Les utilisateurs de moins de 13 ans ont besoin de la permission des parents',
    'continue_button': 'Continuer',
    // Study Screen
    'quick_start': 'Démarrage Rapide',
    'quick_start_description':
        'Commencez une session d\'étude avec des flashcards générées par IA adaptées à votre style d\'apprentissage.',
    'start_study_session': 'Démarrer une Session d\'Étude',
    'study_subjects': 'Matières d\'Étude',
    'no_study_materials': 'Aucun Matériel d\'Étude',
    'upload_documents_prompt':
        'Téléchargez des documents pour créer des sessions d\'étude personnalisées',
    'upload_document': 'Télécharger un Document',
    'recent_sessions': 'Sessions Récentes',
    'select_study_subject': 'Sélectionner une Matière d\'Étude',
    'no_courses_available':
        'Aucun cours disponible. Veuillez d\'abord télécharger un document.',
    'chapters': 'chapitres',
    'failed_to_start_session': 'Échec du démarrage de la session d\'étude',
    // Marketplace Screen
    'my_wishlist': 'Ma Liste de Souhaits',
    'my_unlocked_notes': 'Mes Notes Débloquées',
    'shopping_cart': 'Panier',
    'browse': 'Parcourir',
    'trending_hot': 'Tendances 🔥',
    'search_marketplace': 'Rechercher des notes, des decks...',
    'all_types': 'Tous',
    'notes': 'Notes',
    'decks': 'Decks',
    'advanced_filters': 'Filtres Avancés',
    'clear_filters': 'Effacer les Filtres',
    'no_items_found': 'Aucun élément trouvé',
    'try_different_filters': 'Essayez d\'ajuster vos filtres',
    // Review Screen
    'review_failed_questions': 'Réviser les Questions Échouées',
    'no_failed_questions': 'Aucune Question Échouée',
    'no_failed_questions_message':
        'Excellent travail! Vous n\'avez encore échoué à aucune question. Continuez comme ça!',
    'take_practice_exam': 'Passer un Examen de Pratique',
    'review_at_least_one':
        'Veuillez réviser au moins une question avant de terminer',
    'review_completed':
        'Révision terminée! Vous avez révisé {count} questions.',
    'failed_to_complete_review': 'Échec de la révision',
    // Profile Screen
    'study_statistics': 'Statistiques d\'Étude',
    'study_streak': 'Série d\'Étude',
    'total_xp': 'XP Total',
    'cards_studied': 'Cartes Étudiées',
    'exams_taken': 'Examens Passés',
    'quick_actions': 'Actions Rapides',
    'study_stats': 'Statistiques d\'Étude',
    'battle_statistics': 'Statistiques de Combat',
    'privacy_settings': 'Paramètres de Confidentialité',
    'help_support': 'Aide et Support',
    'help_and_support': 'Aide et Support',
    'faq': 'FAQ',
    'guides': 'Guides',
    'contact': 'Contact',
    'get_in_touch': 'Entrer en Contact',
    'email_support': 'Support Email',
    'live_chat': 'Chat en Direct',
    'community_forum': 'Forum Communautaire',
    'submit_support_ticket': 'Soumettre un Ticket',
    'rate_flaire': 'Noter Flaire',
    'app_information': 'Informations de l\'App',
    'sign_out': 'Déconnexion',
    'failed_to_load_profile': 'Échec du chargement du profil',
    'please_try_again_later': 'Veuillez réessayer plus tard',
    'are_you_sure_sign_out': 'Êtes-vous sûr de vouloir vous déconnecter?',
    // Chat Screen
    'message_copied': 'Message copié dans le presse-papiers',
    'clear_chat': 'Effacer le Chat',
    'clear_chat_confirm':
        'Êtes-vous sûr de vouloir effacer tous les messages? Cette action est irréversible.',
    'clear': 'Effacer',
    'attach_file': 'Joindre un Fichier',
    'gallery': 'Galerie',
    'camera': 'Appareil Photo',
    'document': 'Document',
    'voice_note': 'Note Vocale',
    'export_chat': 'Exporter le Chat',
    'export_as_text': 'Exporter en Texte',
    'save_as_text': 'Enregistrer le chat en fichier texte',
    'export_as_pdf': 'Exporter en PDF',
    'save_as_pdf': 'Enregistrer le chat en document PDF',
    'share_chat': 'Partager le Chat',
    'share_via_other': 'Partager le chat via d\'autres applications',
    'voice_recording': 'Enregistrement Vocal',
    'recording_paused': 'Enregistrement en Pause',
    'recording': 'Enregistrement...',
    'tap_to_start_recording': 'Appuyez pour démarrer l\'enregistrement',
    'start_recording': 'Démarrer l\'Enregistrement',
    'voice_message_sent': 'Message vocal envoyé!',
    'pdf_exported_success': 'PDF exporté avec succès!',
    'no_messages_to_export': 'Aucun message à exporter',
    'microphone_permission_required':
        'L\'autorisation du microphone est requise pour l\'enregistrement vocal',
    // Exams Screen
    'practice': 'Pratique',
    'upcoming': 'À venir',
    'history': 'Historique',
    'quick_practice': 'Pratique Rapide',
    'quick_practice_description':
        'Passez un examen de pratique pour tester vos connaissances et améliorer vos compétences.',
    'generate_practice_exam': 'Générer un Examen de Pratique',
    'subject_based_exams': 'Examens par Matière',
    'upload_documents_to_create':
        'Téléchargez des documents pour créer des examens par matière',
    'no_upcoming_exams': 'Aucun Examen à Venir',
    'generate_exams_to_improve':
        'Générez des examens de pratique pour améliorer vos compétences',
    'no_exam_history': 'Aucun Historique d\'Examen',
    'take_first_exam':
        'Passez votre premier examen pour voir votre progression ici',
    'take_practice_exam_button': 'Passer un Examen de Pratique',
    'failed_to_generate_exam': 'Échec de la génération de l\'examen',
    'failed_to_start_exam': 'Échec du démarrage de l\'examen',
    // Analytics Screen
    'overview': 'Aperçu',
    'performance': 'Performance',
    'insights': 'Perspectives',
    'study_recommendations': 'Recommandations d\'Étude',
    'goal_progress': 'Progression des Objectifs',
    // Onboarding Screen
    'personalize_your_learning': 'Personnalisons Votre Apprentissage',
    'answer_questions_for_study_plan':
        'Répondez à ces questions pour créer votre plan d\'étude optimal',
    'question': 'Question',
    'create_profile': 'Créer un Profil',
    'please_sign_in_to_continue': 'Veuillez vous connecter pour continuer',
    'creating_your_learning_profile':
        'Création de Votre Profil d\'Apprentissage',
    'ai_analyzing_responses': 'L\'IA analyse vos réponses...',
    // Splash Screen
    'ai_powered_study_platform': 'Plateforme d\'Étude Alimentée par l\'IA',
    'version': 'Version',
    // Notification Settings
    'notification_settings_saved':
        'Paramètres de notification enregistrés avec succès!',
    'error_saving_settings': 'Erreur lors de l\'enregistrement des paramètres',
    // Documents Screen
    'documents': 'Documents',
    'quick_upload': 'Téléchargement Rapide',
    'quick_upload_description':
        'Téléchargez des documents pour créer des matériaux d\'étude personnalisés et des cours.',
    'more_options': 'Plus d\'Options',
    'recent_uploads': 'Téléchargements Récents',
    'my_courses': 'Mes Cours',
    'no_documents_yet': 'Aucun Document Pour l\'Instant',
    'upload_first_document':
        'Téléchargez votre premier document pour commencer à créer des matériaux d\'étude personnalisés',
    'upload_options': 'Options de Téléchargement',
    'take_photo': 'Prendre une Photo',
    'capture_document_with_camera':
        'Capturer un document avec l\'appareil photo',
    'choose_from_gallery': 'Choisir dans la Galerie',
    'select_from_device_storage':
        'Sélectionner depuis le stockage de l\'appareil',
    'upload_from_cloud': 'Télécharger depuis le Cloud',
    'import_from_cloud_services': 'Importer depuis Google Drive, Dropbox',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'Téléchargez des documents pour améliorer votre apprentissage. Formats pris en charge ci-dessous.',
    'no_subjects_found': 'Aucune matière trouvée. Créez d\'abord une matière.',
    'refresh': 'Actualiser',
    'select_subject_for_document': 'Sélectionner une matière pour ce document',
    'upload_instructions': 'Instructions de Téléchargement',
    'upload_instructions_description':
        'Téléchargez vos supports d\'étude pour créer des cartes mémoire personnalisées, des examens pratiques et des sessions d\'étude.',
    'supported_formats': 'Formats Pris en Charge',
    'pdf': 'PDF',
    'portable_document_format': 'Format de Document Portable',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'Texte Brut',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'Conseils de Téléchargement',
    'upload_tip_1':
        '• Utilisez des documents clairs et de haute qualité pour une meilleure extraction de texte',
    'upload_tip_2': '• Organisez le contenu avec des titres et des puces',
    'upload_tip_3':
        '• Gardez la taille du fichier inférieure à 10 Mo pour un traitement plus rapide',
    'upload_tip_4':
        '• Assurez-vous que le texte est sélectionnable (pas d\'images numérisées)',
    'please_select_subject':
        'Veuillez sélectionner une matière pour ce document',
    'user_not_logged_in': 'Utilisateur non connecté',
    'preparing_upload': 'Préparation du téléchargement...',
    'uploading_file': 'Téléchargement du fichier...',
    'processing_document': 'Traitement du document...',
    'extracting_text_generating_flashcards':
        'Extraction du texte et génération des cartes mémoire...',
    'processing_complete': 'Traitement terminé !',
    'document_uploaded_successfully':
        'Document téléchargé et {count} carte(s) enregistrée(s) avec succès !',
    'upload_failed': 'Échec du téléchargement',

    // Flashcard Preview Screen
    'review_flashcards': 'Réviser les Cartes',
    'delete_selected': 'Supprimer la Sélection',
    'select_cards': 'Sélectionner des Cartes',
    'generated_from': 'Généré à partir de : {name}',
    'total_cards': 'Total des Cartes',
    'selected': 'Sélectionné',
    'topics': 'Sujets',
    'no_question': 'Pas de question',
    'no_answer': 'Pas de réponse',
    'difficulty': 'Difficulté',
    'very_easy': 'Très Facile',
    'easy': 'Facile',
    'medium': 'Moyen',
    'hard': 'Difficile',
    'very_hard': 'Très Difficile',
    'no_flashcards_to_review': 'Aucune carte à réviser',
    'go_back': 'Retour',
    'discard_all': 'Tout Supprimer',
    'save_cards_count': 'Enregistrer {count} Cartes',
    'saving': 'Enregistrement...',
    'delete_flashcard': 'Supprimer la Carte',
    'confirm_delete_flashcard':
        'Êtes-vous sûr de vouloir supprimer cette carte ?',
    'flashcard_deleted': 'Carte supprimée',
    'delete_selected_cards': 'Supprimer les Cartes Sélectionnées',
    'confirm_delete_multiple_flashcards':
        'Êtes-vous sûr de vouloir supprimer {count} carte(s) ?',
    'discard_all_flashcards': 'Supprimer Toutes les Cartes',
    'confirm_discard_all':
        'Êtes-vous sûr de vouloir supprimer toutes les cartes générées ? Cette action est irréversible.',
    'discard': 'Supprimer',
    'no_flashcards_to_save': 'Aucune carte à enregistrer',
    'general': 'Général',
    'error_saving_flashcards':
        'Erreur lors de l\'enregistrement des cartes : {error}',
    'deck_created': 'Deck Créé !',
    'publish_to_marketplace': 'Publier sur le Marketplace',
    'publish_to_marketplace_question':
        'Souhaitez-vous publier "{name}" sur le marketplace ?',
    'maybe_later': 'Peut-être Plus Tard',
    'flashcard_deck_generated': 'Deck de cartes généré à partir de "{name}"',
    'edit_flashcard': 'Modifier la Carte',
    'enter_question': 'Entrez la question',
    'enter_answer': 'Entrez la réponse',
    'topic': 'Sujet',
    'enter_topic': 'Entrez le sujet',
    'flashcard_updated': 'Carte mise à jour',
    // Chat Settings Screen
    'chat_settings': 'Paramètres de Chat',
    'customize_chat_experience':
        'Personnalisez votre expérience de chat avec des paramètres personnalisés',
    'sound_notifications': 'Notifications Sonores',
    'play_sound_when_receiving':
        'Jouer un son lors de la réception de messages',
    'vibration': 'Vibration',
    'vibrate_when_receiving': 'Vibrer lors de la réception de messages',
    'typing_indicator': 'Indicateur de Saisie',
    'show_when_ai_typing': 'Afficher quand l\'IA répond',
    'display': 'Affichage',
    'use_dark_theme_for_chat': 'Utiliser le thème sombre pour le chat',
    'font_size': 'Taille de Police',
    'extra_large': 'Très Grand',
    'privacy': 'Confidentialité',
    'read_receipts': 'Accusés de Lecture',
    'show_when_messages_read': 'Afficher quand les messages sont lus',
    'clear_chat_history': 'Effacer l\'Historique du Chat',
    'delete_all_chat_messages':
        'Supprimer tous les messages et conversations du chat',
    'export_chat_data': 'Exporter les Données du Chat',
    'download_chat_history':
        'Télécharger l\'historique du chat comme fichier texte',
    'data_and_storage': 'Données et Stockage',
    'auto_save_messages': 'Sauvegarde Automatique des Messages',
    'automatically_save_chat':
        'Sauvegarder automatiquement l\'historique du chat',
    'storage_usage': 'Utilisation du Stockage',
    'manage_chat_storage': 'Gérer le stockage du chat et les fichiers en cache',
    'backup_settings': 'Paramètres de Sauvegarde',
    'configure_cloud_backup': 'Configurer les options de sauvegarde cloud',
    'save_settings': 'Enregistrer les Paramètres',
    'reset_to_defaults': 'Réinitialiser aux Valeurs par Défaut',
    'chat_settings_saved': 'Paramètres du chat sauvegardés avec succès',
    // Voice Note Player Screen
    'edit_voice_note': 'Modifier la Note Vocale',
    'delete_voice_note': 'Supprimer la Note Vocale',
    'public': 'Public',
    'voice_note_deleted_successfully': 'Note vocale supprimée avec succès',
    'error_deleting_voice_note':
        'Erreur lors de la suppression de la note vocale',
    'error_saving_changes': 'Erreur lors de la sauvegarde des modifications',
    'error_updating_bookmark': 'Erreur lors de la mise à jour du signet',
    'no_next_voice_note': 'Pas de note vocale suivante',
    'no_previous_voice_note': 'Pas de note vocale précédente',
    // Voice Notes Screen
    'voice_notes': 'Notes Vocales',
    'play': 'Lire',
    'bookmark': 'Signet',
    'choose_file': 'Choisir un Fichier',
    'from_library': 'De la Bibliothèque',
    'record_voice_note': 'Enregistrer une Note Vocale',
    'audio_library': 'Bibliothèque Audio',
    'select_audio_category':
        'Sélectionnez une catégorie audio pour parcourir le contenu disponible:',
    'available_audio_content': 'Contenu audio disponible:',
    'mathematics': 'Mathématiques',
    'physics': 'Physique',
    'chemistry': 'Chimie',
    'downloading': 'Téléchargement de {title}...',
    'library_title': 'Bibliothèque {category}',
    'error_picking_audio_file': 'Erreur lors de la sélection du fichier audio',
    'upload_audio_file': 'Télécharger un Fichier Audio',
    'upload_audio_file_description':
        'Téléchargez des fichiers audio depuis votre appareil pour créer des notes vocales',
    'access_pre_recorded_lectures':
        'Accédez aux cours préenregistrés et aux supports d\'étude',
    'no_public_notes': 'Pas de Notes Publiques',
    'share_voice_notes_publicly':
        'Partagez vos notes vocales publiquement pour aider d\'autres étudiants',
    'no_voice_notes': 'Pas de Notes Vocales',
    'start_creating_voice_notes':
        'Commencez à créer des notes vocales pour améliorer votre apprentissage',
    'delete_voice_note_confirmation':
        'Êtes-vous sûr de vouloir supprimer "{title}"?',
    'voice_note_deleted': 'Note vocale supprimée avec succès',
    'error_deleting_voice_note_generic':
        'Erreur lors de la suppression de la note vocale',
    'removed_from_bookmarks': 'Retiré des signets',
    'added_to_bookmarks': 'Ajouté aux signets',
    'sharing_title': 'Partage de {title}',
    'editing_title': 'Modification de {title}',
    'select_audio_category_description':
        'Sélectionnez une catégorie audio pour parcourir le contenu:',
    'basic_concepts': 'Concepts de Base',
    'introduction_to': 'Introduction à {subject}',
    'advanced_topics': 'Sujets Avancés',
    'complex_concepts': 'Concepts complexes de {subject}',
    'problem_solving': 'Résolution de Problèmes',
    'problem_examples': 'Exemples de problèmes de {subject}',
    'mathematics_lectures': 'Cours de Mathématiques',
    'audio_lectures': '50+ cours audio',
    'physics_concepts': 'Concepts de Physique',
    'concept_explanations': '30+ explications de concepts',
    'chemistry_reactions': 'Réactions Chimiques',
    'reaction_explanations': '25+ explications de réactions',
    'biology_topics': 'Sujets de Biologie',
    'topic_discussions': '40+ discussions de sujets',
    'no_voice_notes_yet': 'Pas encore de Notes Vocales',
    'record_first_voice_note':
        'Enregistrez votre première note vocale pour commencer l\'apprentissage audio',
    'no_bookmarked_notes': 'Pas de Notes en Signet',
    'bookmark_favorite_notes':
        'Ajoutez vos notes vocales favorites en signet pour y accéder rapidement',
    'download': 'Télécharger',
    'create_voice_note': 'Créer une Note Vocale',
    'preparing_voice_note': 'Préparation de la note vocale...',
    'record_or_upload_audio_note':
        'Enregistrez ou téléchargez une note audio, puis ajoutez des détails avant d\'enregistrer.',
    'audio_recording': 'Enregistrement Audio',
    'record_new_voice_note_or_upload':
        'Enregistrez une nouvelle note vocale ou téléchargez un fichier audio',
    'record': 'Enregistrer',
    'upload': 'Téléverser',
    'audio_file_ready': 'Fichier Audio Prêt',
    'remove_audio': 'Supprimer Audio',
    'voice_note_details': 'Détails de la Note Vocale',
    'title': 'Titre',
    'please_enter_title': 'Veuillez entrer un titre',
    'description_optional': 'Description (Optionnel)',
    'voice_note_type': 'Type de Note Vocale',
    'type': 'Type',
    'study_note': 'Note d\'Étude',
    'reminder': 'Rappel',
    'lecture': 'Cours',
    'summary_type': 'Résumé',
    'subject': 'Matière',
    'message': 'Message',
    'tags': 'Tags',
    'tags_helper_text':
        'Ajoutez des tags pour organiser vos notes vocales (séparés par des virgules)',
    'tags_hint': 'ex., maths, algèbre, devoirs',
    'make_public': 'Rendre Public',
    'make_public_description':
        'Permettre aux autres étudiants de découvrir et d\'utiliser cette note vocale',
    'save_voice_note': 'Enregistrer la Note Vocale',
    'please_record_or_upload_audio':
        'Veuillez enregistrer ou téléverser un fichier audio',
    'voice_note_created_successfully': 'Note vocale créée avec succès !',
    'error_creating_voice_note': 'Erreur lors de la création de la note vocale',
    'duration': 'Durée',
    'share_statistics': 'Partager les Statistiques',
    'total_battles': 'Batailles Totales',
    'win_rate': 'Taux de Victoire',
    'longest_streak': 'Plus Longue Série',
    'avg_accuracy': 'Précision Moyenne',
    'perfect_games': 'Parties Parfaites',
    'battle_record': 'Bilan de Bataille',
    'wins': 'Victoires',
    'losses': 'Défaites',
    'draws': 'Égalités',
    'performance_by_subject': 'Performance par Matière',
    'battles': 'batailles',
    'trends': 'Tendances',
    'win_rate_trend': 'Tendance du Taux de Victoire',
    'accuracy_trend': 'Tendance de Précision',
    'subject_comparison': 'Comparaison des Matières',
    'score_distribution': 'Distribution des Scores',
    'no_achievements_yet': 'Pas encore de succès',
    'play_battles_to_unlock_achievements':
        'Jouez des batailles pour débloquer des succès !',
    'unlocked': 'Débloqué',
    'locked': 'Verrouillé',
    'unknown_error': 'Erreur inconnue',
    'creating_screenshot': 'Création de la capture d\'écran...',
    'failed_to_capture_screenshot': 'Échec de la capture d\'écran',
    'statistics_shared_successfully': 'Statistiques partagées avec succès !',
    'failed_to_share': 'Échec du partage',
    'failed_to_load_statistics': 'Échec du chargement des statistiques',
    'please_sign_in_to_view_statistics':
        'Veuillez vous connecter pour voir les statistiques',
    // Battle Replay
    'battle_replay': 'Replay de Bataille',
    'loading_replay': 'Chargement du replay...',
    'error_loading_replay': 'Erreur de Chargement du Replay',
    'user_not_authenticated': 'Utilisateur non authentifié',
    'your_time': 'Votre Temps',
    'opponent_time': 'Temps de l\'Adversaire',
    'points': 'Points',
    'show_explanation': 'Afficher l\'Explication',
    'hide_explanation': 'Masquer l\'Explication',
    'explanation': 'Explication',
    'you': 'Vous',
    'opp': 'Adv',
    'question_of': 'Question {current} sur {total}',

    // Pricing Page
    'premium': 'PREMIUM',
    'unlock_your_full_learning_potential':
        'Débloquez Votre Plein\nPotentiel d\'Apprentissage',
    'choose_perfect_plan':
        'Choisissez le plan parfait pour votre parcours éducatif',
    'no_payments_required':
        'Aucun paiement requis • Accès premium gratuit pour les tests',
    'seven_day_free_trial': 'Essai Gratuit de 7 Jours',
    'experience_all_premium_features':
        'Découvrez toutes les fonctionnalités premium sans risque !',
    'most_popular': 'LE PLUS POPULAIRE',
    'current': 'ACTUEL',
    'month': 'mois',
    'months': 'mois',
    'without_discount': 'sans réduction',
    'subscribe': 'S\'abonner',
    'get_started': 'Commencer',
    'start_free_trial': 'Démarrer l\'Essai Gratuit',
    'compare_features': 'Comparer les Fonctionnalités',
    'frequently_asked_questions': 'Questions Fréquemment Posées',
    'faq_cancel_anytime': 'Puis-je annuler mon abonnement à tout moment ?',
    'faq_cancel_anytime_answer':
        'Oui, vous pouvez annuler votre abonnement à tout moment. Votre accès continuera jusqu\'à la fin de votre période de facturation.',
    'faq_trial_question': 'Que se passe-t-il après l\'essai gratuit ?',
    'faq_trial_answer':
        'Après votre essai gratuit de 7 jours, vous serez automatiquement facturé sauf si vous annulez avant la fin de l\'essai.',
    'faq_payment_methods': 'Quels modes de paiement acceptez-vous ?',
    'faq_payment_methods_answer':
        'Nous acceptons les cartes de crédit/débit via Stripe et l\'argent mobile via Flutterwave.',
    'processing_payment': 'Traitement du paiement...',
    'subscription_successful': 'Abonnement réussi !',
    'payment_failed': 'Paiement échoué',
    'current_plan': 'Plan Actuel',
    'subscribe_now': 'S\'abonner Maintenant',
    'all_plans_include': 'Tous les Plans Incluent',
    'ai_powered_study_assistant': 'Assistant d\'Étude Alimenté par l\'IA',
    'advanced_learning_analytics': 'Analyses d\'Apprentissage Avancées',
    'priority_support': 'Support Prioritaire 24/7',
    'cross_device_sync': 'Synchronisation Multi-Appareils',
    'secure_and_private': 'Sécurisé et Privé',
    'good_to_know': 'Bon à Savoir',
    'cancel_anytime': 'Annulez à tout moment, sans question',
    'money_back_guarantee': 'Garantie de remboursement de 7 jours',
    'instant_access': 'Accès instantané à toutes les fonctionnalités',
    'no_hidden_fees': 'Aucun frais ou charges cachés',
    'initializing_payment': 'Initialisation du paiement...',
    'creating_test_subscription': 'Création d\'un abonnement test...',
    'test_access_granted': 'Accès Test Accordé !',
    'testing_mode_free_premium': '🧪 Mode Test : Accès Premium GRATUIT',
    'no_charges_applied':
        'Aucun frais appliqué. Il s\'agit d\'un abonnement test pour le développement.',
    'subscription_activated': 'Votre abonnement a été activé !',
    'plan': 'Plan',
    'amount': 'Montant',
    'expires': 'Expire',
    'full_access_to_premium_features':
        'Vous avez maintenant un accès complet à toutes les fonctionnalités premium !',
    'could_not_process_payment': 'Nous n\'avons pas pu traiter votre paiement.',
    'check_payment_details':
        'Veuillez vérifier vos informations de paiement et réessayer.',
    'activating_free_trial': 'Activation de l\'essai gratuit...',
    'free_trial_activated': 'Votre essai gratuit a été activé !',
    'trial_ends': 'L\'essai se termine',
    'testing_mode_no_charges': 'MODE TEST : Aucun frais appliqué',
    'coming_soon': 'Bientôt Disponible',
    'flutterwave_being_configured':
        'Les paiements Flutterwave sont en cours de configuration.',
    'use_stripe_or_contact_support':
        'Veuillez utiliser Stripe pour l\'instant ou contacter le support.',
    'payment_error': 'Erreur de Paiement',
    'unable_to_initialize_payment': 'Impossible d\'initialiser le paiement.',
    'try_again_or_contact_support':
        'Veuillez réessayer ou contacter le support.',
    'secure_payments_via': 'Paiements sécurisés via',
    'free': 'GRATUIT',
    'notification_tests': 'Tests de Notification',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'Assistant FLAIRE AI',
    'new_conversation': 'Nouvelle Conversation',
    'online': 'En ligne',
    'ask_me_anything': 'Demandez-moi n\'importe quoi...',
    'message_copied_to_clipboard': 'Message copié dans le presse-papiers',
    'flaire_ai_conversation': 'Conversation FLAIRE AI',
    'generating_image_with_imagen': 'Génération d\'image avec Imagen 3...',
    'generating_video_with_veo': 'Génération de vidéo avec Veo 2...',
    'image_generation_failed': 'Échec de la génération d\'image',
    'video_generation_failed': 'Échec de la génération vidéo',
    'video_generated_successfully': 'Vidéo générée avec succès!',
    'generated_image': 'Image Générée',
    'generated_video': 'Vidéo Générée',
    'view': 'Voir',
    'generated_with_flaire_ai': 'Généré avec FLAIRE AI',
    'failed_to_save_image': 'Échec de l\'enregistrement de l\'image',
    'failed_to_save_video': 'Échec de l\'enregistrement de la vidéo',
    'failed_to_load_image': 'Échec du chargement de l\'image',
    'send_email_via_gmail': 'Envoyer un Email via Gmail',
    'to': 'À',
    'recipient_email': 'destinataire@exemple.com',
    'please_fill_in_all_fields': 'Veuillez remplir tous les champs',
    'gmail_authentication_failed':
        'Échec de l\'authentification Gmail. Veuillez vous connecter avec votre compte Google.',
    'email_sent_successfully': 'Email envoyé avec succès!',
    'failed_to_send_email': 'Échec de l\'envoi de l\'email',
    'show_location': 'Afficher l\'Emplacement',
    'enter_address_or_coordinates':
        'Entrez une adresse, un nom de lieu ou des coordonnées (lat,long):',
    'coordinates_hint': 'ex. 37.7749,-122.4194 ou Golden Gate Bridge',
    'show': 'Afficher',
    'ok': 'OK',
    'could_not_open_google_maps': 'Impossible d\'ouvrir Google Maps',
    'generating_in_background': 'Génération',
    'in_background': 'en arrière-plan...',
    'this_may_take_minutes':
        'Cela peut prendre 2-10 minutes. Veuillez patienter...',
    'progress_label': 'Progression',
    'estimated_time_remaining': 'Temps restant estimé',
    'welcome_ai_assistant':
        'Bonjour! Je suis votre assistant FLAIRE AI. Je peux vous aider avec:',
    'ai_capabilities':
        '🎨 Générer des images et vidéos\n🌐 Rechercher sur internet\n📧 Gérer votre Gmail\n🗺️ Trouver des emplacements sur Google Maps\n🎙️ Conversations vocales',
    'how_can_i_assist': 'Comment puis-je vous aider aujourd\'hui?',
  };

  // German translations
  static const Map<String, String> _german = {
    'app_name': 'FLAIRE',
    'welcome': 'Willkommen',
    'login': 'Anmelden',
    'signup': 'Registrieren',
    'email': 'E-Mail',
    'password': 'Passwort',
    'forgot_password': 'Passwort vergessen?',
    'reset_password': 'Passwort Zurücksetzen',
    'check_your_email': 'Überprüfen Sie Ihre E-Mail',
    'send_reset_link': 'Link zum Zurücksetzen Senden',
    'password_reset_description':
        'Keine Sorge! Geben Sie Ihre E-Mail-Adresse ein und wir senden Ihnen einen Link zum Zurücksetzen Ihres Passworts.',
    'password_reset_sent_description':
        'Wir haben einen Link zum Zurücksetzen des Passworts an Ihre E-Mail-Adresse gesendet. Bitte überprüfen Sie Ihren Posteingang und folgen Sie den Anweisungen zum Zurücksetzen Ihres Passworts.',
    'resend_email': 'E-Mail Erneut Senden',
    'remember_your_password': 'Erinnern Sie sich an Ihr Passwort?',
    'check_email_and_reset_password':
        'Bitte überprüfen Sie Ihre E-Mail und folgen Sie den Anweisungen zum Zurücksetzen Ihres Passworts.',
    'confirm_password': 'Passwort bestätigen',
    'display_name': 'Anzeigename',
    'logout': 'Abmelden',
    'dashboard': 'Dashboard',
    'study': 'Lernen',
    'exams': 'Prüfungen',
    'review': 'Überprüfen',
    'analytics': 'Analytik',
    'chat': 'Chat',
    'settings': 'Einstellungen',
    'profile': 'Profil',
    'flashcards': 'Karteikarten',
    'ai_tutor': 'KI-Tutor',
    'study_session': 'Lernsitzung',
    'practice_quiz': 'Übungsquiz',
    'progress_tracking': 'Fortschrittsverfolgung',
    'achievements': 'Erfolge',
    'leaderboard': 'Bestenliste',
    'badges': 'Abzeichen',
    'streak': 'Serie',
    'xp_points': 'EP-Punkte',
    'friends': 'Freunde',
    'study_groups': 'Lerngruppen',
    'challenges': 'Herausforderungen',
    'invite_friends': 'Freunde einladen',
    'save': 'Speichern',
    'cancel': 'Abbrechen',
    'delete': 'Löschen',
    'edit': 'Bearbeiten',
    'share': 'Teilen',
    'send': 'Senden',
    'next': 'Weiter',
    'back': 'Zurück',
    'finish': 'Fertig',
    'skip': 'Überspringen',
    'loading': 'Lädt...',
    'error': 'Fehler',
    'success': 'Erfolg',
    'no_data_available': 'Keine Daten verfügbar',
    'try_again': 'Erneut versuchen',

    // Marketplace
    'marketplace': 'Marktplatz',
    'buy_notes': 'Notizen Kaufen',
    'sell_notes': 'Notizen Verkaufen',
    'my_earnings': 'Meine Einnahmen',
    'publish_note': 'Notiz Veröffentlichen',
    'note_title': 'Notiztitel',
    'note_description': 'Notizbeschreibung',
    'price_in_lp': 'Preis in LP',
    'upload_file': 'Datei Hochladen',
    'select_subject': 'Fach Auswählen',
    'trending': 'Trending',
    'recent': 'Neueste',
    'top_rated': 'Am Besten Bewertet',
    'my_purchases': 'Meine Käufe',
    'unlock_note': 'Notiz Entsperren',
    'note_details': 'Notizdetails',
    'seller_info': 'Verkäuferinformationen',
    'purchase_success': 'Kauf Erfolgreich',
    'insufficient_balance': 'Unzureichendes Guthaben',

    // Common UI
    'search': 'Suchen',
    'filter': 'Filtern',
    'sort': 'Sortieren',
    'apply': 'Anwenden',
    'reset': 'Zurücksetzen',
    'close': 'Schließen',
    'confirm': 'Bestätigen',
    'view_all': 'Alle Anzeigen',
    'select_language': 'Sprache Auswählen',
    'language_changed': 'Sprache erfolgreich geändert',
    'dark_mode': 'Dunkler Modus',
    'light_mode': 'Heller Modus',
    'notifications': 'Benachrichtigungen',
    // Settings Screen
    'customize_experience': 'Passen Sie Ihr Erlebnis an',
    'appearance': 'Erscheinungsbild',
    'study_preferences': 'Lerneinstellungen',
    'study_reminders': 'Lernerinnerungen',
    'set_daily_reminders': 'Tägliche Erinnerungen einstellen',
    'session_duration': 'Sitzungsdauer',
    'default_session_length': 'Standard-Sitzungsdauer',
    'sound_effects': 'Soundeffekte',
    'enable_disable_sounds': 'Sounds aktivieren/deaktivieren',
    'visual_content_preferences': 'Visuelle Inhaltseinstellungen',
    'diagram_preferences': 'Diagrammeinstellungen',
    'customize_diagram_style': 'Diagrammstil anpassen',
    'cache_management': 'Cache-Verwaltung',
    'view_cached_diagrams': 'Zwischengespeicherte Diagramme anzeigen',
    'marketplace_notifications': 'Marktplatz-Benachrichtigungen',
    'customize_marketplace_alerts': 'Marktplatz-Benachrichtigungen anpassen',
    'email_digests': 'E-Mail-Zusammenfassungen',
    'manage_email_notifications': 'E-Mail-Benachrichtigungen verwalten',
    'privacy_security': 'Datenschutz und Sicherheit',
    'connected_devices': 'Verbundene Geräte',
    'manage_devices': 'Ihre angemeldeten Geräte verwalten',
    'privacy_policy': 'Datenschutzrichtlinie',
    'read_privacy_policy': 'Unsere Datenschutzrichtlinie lesen',
    'data_security': 'Datensicherheit',
    'manage_data_security': 'Ihre Datensicherheit verwalten',
    'data_backup': 'Datensicherung',
    'backup_restore': 'Daten sichern und wiederherstellen',
    'support_help': 'Support und Hilfe',
    'help_center': 'Hilfezentrum',
    'get_help_support': 'Hilfe und Support erhalten',
    'send_feedback': 'Feedback senden',
    'share_thoughts': 'Teilen Sie uns Ihre Gedanken mit',
    'about': 'Über',
    'app_version_info': 'App-Version und Informationen',
    'advanced_features': 'Erweiterte Funktionen',
    'gesture_controls': 'Gestensteuerung',
    'customize_gestures': 'Wisch- und Tippgesten anpassen',
    'accessibility': 'Barrierefreiheit',
    'accessibility_options': 'Bildschirmleser, hoher Kontrast und mehr',
    'language': 'Sprache',
    'language_translation': 'Sprache und Übersetzung',
    'multi_language_support': 'Mehrsprachige Unterstützung und Lernen',
    'gamification': 'Gamifizierung',
    'skill_trees': 'Fähigkeitsbäume',
    'track_progress': 'Ihren Lernfortschritt verfolgen',
    'ai_features': 'KI-Funktionen',
    'automated_insights': 'Automatische Einblicke',
    'ai_generated_insights': 'KI-generierte Lerneinblicke',
    'adaptive_difficulty': 'Adaptive Schwierigkeit',
    'auto_adjust_difficulty': 'Automatisch anpassende Lernschwierigkeit',
    'learning_paths': 'Lernpfade',
    'personalized_journeys': 'Personalisierte Lernreisen',
    'account': 'Konto',
    'sign_out_account': 'Von Ihrem Konto abmelden',
    'podcast': 'Podcast',
    'home': 'Startseite',
    // Dashboard
    'error_loading_dashboard': 'Fehler beim Laden des Dashboards',
    'testing_mode': 'Testmodus',
    'payments_disabled': 'Zahlungen sind für Tests deaktiviert',
    'view_earnings': 'Einnahmen Anzeigen',
    'publish': 'Veröffentlichen',
    'my_quick_stats': 'Meine Schnellstatistiken',
    'total_study_time': 'Gesamte Lernzeit',
    'cards_reviewed': 'Überprüfte Karten',
    'accuracy': 'Genauigkeit',
    'current_streak': 'Aktuelle Serie',
    'days': 'Tage',
    'hours': 'Stunden',
    'minutes': 'Minuten',
    // Auth Screen
    'welcome_to_flaire': 'Willkommen bei Flaire',
    'ai_study_companion': 'Ihr KI-gestützter Lernbegleiter',
    'enter_email': 'Geben Sie Ihre E-Mail-Adresse ein',
    'enter_password': 'Geben Sie Ihr Passwort ein',
    'please_enter_email': 'Bitte geben Sie Ihre E-Mail ein',
    'please_enter_valid_email': 'Bitte geben Sie eine gültige E-Mail ein',
    'please_enter_password': 'Bitte geben Sie Ihr Passwort ein',
    'password_min_length': 'Passwort muss mindestens 6 Zeichen haben',
    'password_min_length_8': 'Passwort muss mindestens 8 Zeichen haben',
    'password_must_contain':
        'Passwort muss Großbuchstaben, Zahlen und Sonderzeichen enthalten',
    'remember_me': 'Angemeldet bleiben',
    'sign_in': 'Anmelden',
    'or_text': 'ODER',
    'continue_with_google': 'Weiter mit Google',
    'continue_with_apple': 'Weiter mit Apple',
    'continue_with_phone': 'Weiter mit Telefon',
    'signing_in': 'Anmeldung läuft...',
    'or_continue_with': 'Oder weiter mit',
    'dont_have_account': 'Kein Konto? ',
    'already_have_account': 'Bereits ein Konto?',
    'create_account': 'Konto Erstellen',
    'sign_in_with_google': 'Mit Google anmelden',
    'sign_in_with_apple': 'Mit Apple anmelden',
    // Signup Screen
    'join_flaire': 'Bei Flaire mitmachen',
    'create_account_subtitle':
        'Erstellen Sie Ihr Konto, um Ihre KI-gestützte Lernreise zu beginnen',
    'full_name': 'Vollständiger Name',
    'enter_full_name': 'Geben Sie Ihren vollständigen Namen ein',
    'please_enter_name': 'Bitte geben Sie Ihren Namen ein',
    'name_min_length': 'Name muss mindestens 2 Zeichen haben',
    'please_enter_valid_email_address':
        'Bitte geben Sie eine gültige E-Mail-Adresse ein',
    'create_strong_password': 'Erstellen Sie ein starkes Passwort',
    'please_enter_a_password': 'Bitte geben Sie ein Passwort ein',
    'confirm_your_password': 'Bestätigen Sie Ihr Passwort',
    'please_confirm_password': 'Bitte bestätigen Sie Ihr Passwort',
    'passwords_do_not_match': 'Passwörter stimmen nicht überein',
    'i_agree_to_the': 'Ich stimme den ',
    'terms_and_conditions': 'Geschäftsbedingungen',
    'and_the': ' und ',
    'agree_to_terms_error': 'Bitte stimmen Sie den Geschäftsbedingungen zu',
    'signing_up': 'Registrierung läuft...',
    // Email Verification Screen
    'verify_your_email': 'Verifizieren Sie Ihre E-Mail',
    'we_sent_verification_link':
        'Wir haben einen Verifizierungslink gesendet an:',
    'verification_instructions':
        '💡 Klicken Sie auf den Link in Ihrer E-Mail, um Ihr Konto zu verifizieren. Nach der Verifizierung werden Sie automatisch weitergeleitet.',
    'checking_verification_status': 'Überprüfe Verifizierungsstatus...',
    'i_already_verified': 'Ich Habe Bereits Verifiziert',
    'didnt_receive_email': 'E-Mail nicht erhalten?',
    'resend_verification_email': 'Verifizierungs-E-Mail Erneut Senden',
    'use_a_different_email': 'Eine Andere E-Mail Verwenden',
    'check_spam_folder':
        '📧 Überprüfen Sie Ihren Spam-Ordner, falls Sie sie nicht sehen',
    'email_verified_successfully': 'E-Mail erfolgreich verifiziert!',
    'email_not_verified_yet':
        'E-Mail noch nicht verifiziert. Bitte überprüfen Sie Ihren Posteingang.',
    'verification_email_sent':
        'Verifizierungs-E-Mail gesendet! Überprüfen Sie Ihren Posteingang.',
    'failed_to_send_verification_email': 'E-Mail konnte nicht gesendet werden',
    'please_wait_seconds':
        'Bitte warten Sie {seconds} Sekunden, bevor Sie erneut senden',
    'check_status_now': 'Status Jetzt Überprüfen',
    'sending': 'Wird gesendet...',
    'verification_help_text':
        '• Überprüfen Sie Ihren Spam-Ordner\n• Stellen Sie sicher, dass die E-Mail-Adresse korrekt ist\n• Warten Sie einige Minuten und versuchen Sie es erneut',
    // Phone Auth Screen
    'sign_up_with_phone': 'Mit Telefon Registrieren',
    'sign_in_with_phone': 'Mit Telefon Anmelden',
    'welcome_back': 'Willkommen Zurück',
    'enter_phone_to_get_started':
        'Geben Sie Ihre Telefonnummer ein, um zu beginnen',
    'enter_phone_to_continue':
        'Geben Sie Ihre Telefonnummer ein, um fortzufahren',
    'phone_number': 'Telefonnummer',
    'please_enter_phone_number': 'Bitte geben Sie Ihre Telefonnummer ein',
    'phone_min_digits': 'Die Telefonnummer muss mindestens 9 Ziffern haben',
    'agree_to_terms_conditions': 'Bitte stimmen Sie den AGB zu',
    'send_otp': 'OTP Senden',
    'failed_to_send_otp':
        'OTP konnte nicht gesendet werden. Bitte erneut versuchen.',
    'an_error_occurred': 'Ein Fehler ist aufgetreten. Bitte erneut versuchen.',
    'sms_verification_code':
        'Wir senden Ihnen einen 6-stelligen Bestätigungscode per SMS',
    'select_country': 'Land Auswählen',
    'search_country': 'Land suchen...',
    'no_countries_found': 'Keine Länder gefunden',
    // OTP Verification Screen
    'verify_phone_number': 'Telefonnummer Verifizieren',
    'enter_verification_code': 'Bestätigungscode Eingeben',
    'we_sent_code_to': 'Wir haben einen Code an {phoneNumber} gesendet',
    'please_enter_valid_6_digit_code':
        'Bitte geben Sie einen gültigen 6-stelligen Code ein',
    'phone_verified_successfully': 'Telefonnummer erfolgreich verifiziert!',
    'invalid_otp_code': 'Ungültiger OTP-Code. Bitte erneut versuchen.',
    'verification_failed':
        'Verifizierung fehlgeschlagen. Bitte erneut versuchen.',
    'otp_resent_successfully': 'OTP erfolgreich erneut gesendet!',
    'failed_to_resend_otp':
        'OTP konnte nicht erneut gesendet werden. Bitte erneut versuchen.',
    'verify': 'Verifizieren',
    'didnt_receive_code': 'Code nicht erhalten?',
    'resend_code_in': 'Code erneut senden in {seconds} Sekunden',
    'resend': 'Erneut senden',
    'change_phone_number': 'Telefonnummer Ändern',
    'otp_tips': 'Tipps:',
    'otp_help_text':
        '• Stellen Sie sicher, dass Sie eine stabile Netzwerkverbindung haben\n• Überprüfen Sie Ihren SMS-Posteingang auf den Code\n• Der Code läuft in 10 Minuten ab',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'Zwei-Faktor-Authentifizierung',
    'enter_backup_code': 'Backup-Code Eingeben',
    'backup_code_description':
        'Geben Sie einen Ihrer Backup-Codes ein, um Ihre Identität zu verifizieren.',
    'totp_code_description':
        'Geben Sie den 6-stelligen Code aus Ihrer Authentifizierungs-App ein.',
    'please_enter_backup_code': 'Bitte geben Sie einen Backup-Code ein',
    'please_enter_complete_6_digit_code':
        'Bitte geben Sie einen vollständigen 6-stelligen Code ein',
    'use_authenticator_app_code_instead':
        'Stattdessen Authentifizierungs-App-Code verwenden',
    'use_backup_code_instead': 'Stattdessen Backup-Code verwenden',
    'need_help': 'Brauchen Sie Hilfe?',
    'backup_code_help_text':
        'Backup-Codes sind 8-stellige Codes, die Ihnen bei der Aktivierung von 2FA bereitgestellt wurden. Jeder Code kann nur einmal verwendet werden.',
    'totp_code_help_text':
        'Öffnen Sie Ihre Authentifizierungs-App (Google Authenticator, Authy, etc.) und geben Sie den 6-stelligen Code für FLAIRE ein.',
    'an_error_occurred_please_try_again':
        'Ein Fehler ist aufgetreten. Bitte versuchen Sie es erneut.',
    // Age Gate Screen
    'verify_your_age': 'Bestätigen Sie Ihr Alter',
    'we_care_about_your_safety': 'Wir kümmern uns um Ihre Sicherheit',
    'how_old_are_you': 'Wie alt sind Sie?',
    'coppa_compliance':
        'Um die Kinderschutzgesetze (COPPA) einzuhalten, müssen wir Ihr Alter kennen.',
    'select_your_birthday': 'Wählen Sie Ihr Geburtsdatum',
    'your_privacy': 'Ihre Privatsphäre',
    'privacy_birthday_info':
        '• Wir verwenden Ihr Geburtsdatum nur zur Altersverifizierung\n• Ihr Geburtsdatum wird privat und sicher aufbewahrt\n• Nutzer unter 13 Jahren benötigen die Erlaubnis der Eltern',
    'continue_button': 'Weiter',
    // Study Screen
    'quick_start': 'Schnellstart',
    'quick_start_description':
        'Starten Sie eine Lernsitzung mit KI-generierten Lernkarten, die auf Ihren Lernstil zugeschnitten sind.',
    'start_study_session': 'Lernsitzung Starten',
    'study_subjects': 'Lernfächer',
    'no_study_materials': 'Keine Lernmaterialien',
    'upload_documents_prompt':
        'Laden Sie Dokumente hoch, um personalisierte Lernsitzungen zu erstellen',
    'upload_document': 'Dokument Hochladen',
    'recent_sessions': 'Letzte Sitzungen',
    'select_study_subject': 'Lernfach Auswählen',
    'no_courses_available':
        'Keine Kurse verfügbar. Bitte laden Sie zuerst ein Dokument hoch.',
    'chapters': 'Kapitel',
    'failed_to_start_session': 'Lernsitzung konnte nicht gestartet werden',
    // Marketplace
    'my_wishlist': 'Meine Wunschliste',
    'my_unlocked_notes': 'Meine Freigeschalteten Notizen',
    'shopping_cart': 'Warenkorb',
    'browse': 'Durchsuchen',
    'trending_hot': 'Im Trend 🔥',
    'search_marketplace': 'Notizen, Karteikarten suchen...',
    'all_types': 'Alle',
    'notes': 'Notizen',
    'decks': 'Karteikarten',
    'advanced_filters': 'Erweiterte Filter',
    'clear_filters': 'Filter Löschen',
    'no_items_found': 'Keine Elemente gefunden',
    'try_different_filters': 'Versuchen Sie, Ihre Filter anzupassen',
    // Review Screen
    'review_failed_questions': 'Fehlgeschlagene Fragen Überprüfen',
    'no_failed_questions': 'Keine Fehlgeschlagenen Fragen',
    'no_failed_questions_message':
        'Tolle Arbeit! Sie haben noch keine Frage falsch beantwortet. Weiter so!',
    'take_practice_exam': 'Übungsprüfung Ablegen',
    'review_at_least_one':
        'Bitte überprüfen Sie mindestens eine Frage vor dem Abschluss',
    'review_completed':
        'Überprüfung abgeschlossen! Sie haben {count} Fragen überprüft.',
    'failed_to_complete_review':
        'Überprüfung konnte nicht abgeschlossen werden',
    // Profile Screen
    'study_statistics': 'Lernstatistiken',
    'study_streak': 'Lernserie',
    'total_xp': 'Gesamt-XP',
    'cards_studied': 'Gelernte Karten',
    'exams_taken': 'Abgelegte Prüfungen',
    'quick_actions': 'Schnellaktionen',
    'study_stats': 'Lernstatistiken',
    'battle_statistics': 'Kampfstatistiken',
    'privacy_settings': 'Datenschutzeinstellungen',
    'help_support': 'Hilfe & Support',
    'help_and_support': 'Hilfe & Support',
    'faq': 'FAQ',
    'guides': 'Anleitungen',
    'contact': 'Kontakt',
    'get_in_touch': 'Kontaktieren Sie uns',
    'email_support': 'E-Mail-Support',
    'live_chat': 'Live-Chat',
    'community_forum': 'Community-Forum',
    'submit_support_ticket': 'Support-Ticket Einreichen',
    'rate_flaire': 'Flaire Bewerten',
    'app_information': 'App-Informationen',
    'sign_out': 'Abmelden',
    'failed_to_load_profile': 'Profil konnte nicht geladen werden',
    'please_try_again_later': 'Bitte versuchen Sie es später erneut',
    'are_you_sure_sign_out': 'Sind Sie sicher, dass Sie sich abmelden möchten?',
    // Chat Screen
    'message_copied': 'Nachricht in Zwischenablage kopiert',
    'clear_chat': 'Chat Löschen',
    'clear_chat_confirm':
        'Sind Sie sicher, dass Sie alle Nachrichten löschen möchten? Diese Aktion kann nicht rückgängig gemacht werden.',
    'clear': 'Löschen',
    'attach_file': 'Datei Anhängen',
    'gallery': 'Galerie',
    'camera': 'Kamera',
    'document': 'Dokument',
    'voice_note': 'Sprachnachricht',
    'export_chat': 'Chat Exportieren',
    'export_as_text': 'Als Text Exportieren',
    'save_as_text': 'Chat als Textdatei speichern',
    'export_as_pdf': 'Als PDF Exportieren',
    'save_as_pdf': 'Chat als PDF-Dokument speichern',
    'share_chat': 'Chat Teilen',
    'share_via_other': 'Chat über andere Apps teilen',
    'voice_recording': 'Sprachaufnahme',
    'recording_paused': 'Aufnahme Pausiert',
    'recording': 'Aufnahme...',
    'tap_to_start_recording': 'Tippen zum Starten der Aufnahme',
    'start_recording': 'Aufnahme Starten',
    'voice_message_sent': 'Sprachnachricht gesendet!',
    'pdf_exported_success': 'PDF erfolgreich exportiert!',
    'no_messages_to_export': 'Keine Nachrichten zum Exportieren',
    'microphone_permission_required':
        'Mikrofonberechtigung ist für die Sprachaufnahme erforderlich',
    // Exams Screen
    'practice': 'Übung',
    'upcoming': 'Bevorstehend',
    'history': 'Verlauf',
    'quick_practice': 'Schnellübung',
    'quick_practice_description':
        'Machen Sie eine Übungsprüfung, um Ihr Wissen zu testen und Ihre Fähigkeiten zu verbessern.',
    'generate_practice_exam': 'Übungsprüfung Generieren',
    'subject_based_exams': 'Fachbezogene Prüfungen',
    'upload_documents_to_create':
        'Laden Sie Dokumente hoch, um fachbezogene Prüfungen zu erstellen',
    'no_upcoming_exams': 'Keine Bevorstehenden Prüfungen',
    'generate_exams_to_improve':
        'Generieren Sie Übungsprüfungen, um Ihre Fähigkeiten zu verbessern',
    'no_exam_history': 'Kein Prüfungsverlauf',
    'take_first_exam':
        'Machen Sie Ihre erste Prüfung, um Ihren Fortschritt hier zu sehen',
    'take_practice_exam_button': 'Übungsprüfung Ablegen',
    'failed_to_generate_exam': 'Prüfung konnte nicht generiert werden',
    'failed_to_start_exam': 'Prüfung konnte nicht gestartet werden',
    // Analytics Screen
    'overview': 'Übersicht',
    'performance': 'Leistung',
    'insights': 'Einblicke',
    'study_recommendations': 'Lernempfehlungen',
    'goal_progress': 'Zielfortschritt',
    // Onboarding Screen
    'personalize_your_learning': 'Lassen Sie uns Ihr Lernen personalisieren',
    'answer_questions_for_study_plan':
        'Beantworten Sie diese Fragen, um Ihren optimalen Lernplan zu erstellen',
    'question': 'Frage',
    'create_profile': 'Profil erstellen',
    'please_sign_in_to_continue': 'Bitte melden Sie sich an, um fortzufahren',
    'creating_your_learning_profile': 'Ihr Lernprofil wird erstellt',
    'ai_analyzing_responses': 'KI analysiert Ihre Antworten...',
    // Splash Screen
    'ai_powered_study_platform': 'KI-gestützte Lernplattform',
    'version': 'Version',
    // Notification Settings
    'notification_settings_saved':
        'Benachrichtigungseinstellungen erfolgreich gespeichert!',
    'error_saving_settings': 'Fehler beim Speichern der Einstellungen',
    // Documents Screen
    'documents': 'Dokumente',
    'quick_upload': 'Schnell-Upload',
    'quick_upload_description':
        'Laden Sie Dokumente hoch, um personalisierte Lernmaterialien und Kurse zu erstellen.',
    'more_options': 'Weitere Optionen',
    'recent_uploads': 'Kürzlich Hochgeladen',
    'my_courses': 'Meine Kurse',
    'no_documents_yet': 'Noch Keine Dokumente',
    'upload_first_document':
        'Laden Sie Ihr erstes Dokument hoch, um personalisierte Lernmaterialien zu erstellen',
    'upload_options': 'Upload-Optionen',
    'take_photo': 'Foto Aufnehmen',
    'capture_document_with_camera': 'Dokument mit Kamera erfassen',
    'choose_from_gallery': 'Aus Galerie Wählen',
    'select_from_device_storage': 'Aus Gerätespeicher auswählen',
    'upload_from_cloud': 'Aus Cloud Hochladen',
    'import_from_cloud_services': 'Aus Google Drive, Dropbox importieren',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'Laden Sie Dokumente hoch, um Ihr Lernen zu verbessern. Unterstützte Formate unten.',
    'no_subjects_found':
        'Keine Fächer gefunden. Erstellen Sie zuerst ein Fach.',
    'refresh': 'Aktualisieren',
    'select_subject_for_document': 'Wählen Sie ein Fach für dieses Dokument',
    'upload_instructions': 'Upload-Anweisungen',
    'upload_instructions_description':
        'Laden Sie Ihre Lernmaterialien hoch, um personalisierte Karteikarten, Übungsprüfungen und Lernsitzungen zu erstellen.',
    'supported_formats': 'Unterstützte Formate',
    'pdf': 'PDF',
    'portable_document_format': 'Portables Dokumentformat',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'Klartext',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'Upload-Tipps',
    'upload_tip_1':
        '• Verwenden Sie klare, hochwertige Dokumente für bessere Textextraktion',
    'upload_tip_2':
        '• Organisieren Sie Inhalte mit Überschriften und Aufzählungspunkten',
    'upload_tip_3':
        '• Halten Sie die Dateigröße unter 10 MB für schnellere Verarbeitung',
    'upload_tip_4':
        '• Stellen Sie sicher, dass der Text auswählbar ist (keine gescannten Bilder)',
    'please_select_subject': 'Bitte wählen Sie ein Fach für dieses Dokument',
    'user_not_logged_in': 'Benutzer nicht angemeldet',
    'preparing_upload': 'Upload wird vorbereitet...',
    'uploading_file': 'Datei wird hochgeladen...',
    'processing_document': 'Dokument wird verarbeitet...',
    'extracting_text_generating_flashcards':
        'Text wird extrahiert und Karteikarten werden generiert...',
    'processing_complete': 'Verarbeitung abgeschlossen!',
    'document_uploaded_successfully':
        'Dokument hochgeladen und {count} Karteikarte(n) erfolgreich gespeichert!',
    'upload_failed': 'Upload fehlgeschlagen',

    // Flashcard Preview Screen
    'review_flashcards': 'Karteikarten Überprüfen',
    'delete_selected': 'Ausgewählte Löschen',
    'select_cards': 'Karten Auswählen',
    'generated_from': 'Generiert aus: {name}',
    'total_cards': 'Gesamtkarten',
    'selected': 'Ausgewählt',
    'topics': 'Themen',
    'no_question': 'Keine Frage',
    'no_answer': 'Keine Antwort',
    'difficulty': 'Schwierigkeit',
    'very_easy': 'Sehr Leicht',
    'easy': 'Leicht',
    'medium': 'Mittel',
    'hard': 'Schwer',
    'very_hard': 'Sehr Schwer',
    'no_flashcards_to_review': 'Keine Karteikarten zum Überprüfen',
    'go_back': 'Zurück',
    'discard_all': 'Alle Verwerfen',
    'save_cards_count': '{count} Karten Speichern',
    'saving': 'Wird gespeichert...',
    'delete_flashcard': 'Karteikarte Löschen',
    'confirm_delete_flashcard':
        'Sind Sie sicher, dass Sie diese Karteikarte löschen möchten?',
    'flashcard_deleted': 'Karteikarte gelöscht',
    'delete_selected_cards': 'Ausgewählte Karten Löschen',
    'confirm_delete_multiple_flashcards':
        'Sind Sie sicher, dass Sie {count} Karteikarte(n) löschen möchten?',
    'discard_all_flashcards': 'Alle Karteikarten Verwerfen',
    'confirm_discard_all':
        'Sind Sie sicher, dass Sie alle generierten Karteikarten verwerfen möchten? Diese Aktion kann nicht rückgängig gemacht werden.',
    'discard': 'Verwerfen',
    'no_flashcards_to_save': 'Keine Karteikarten zum Speichern',
    'general': 'Allgemein',
    'error_saving_flashcards':
        'Fehler beim Speichern der Karteikarten: {error}',
    'deck_created': 'Deck Erstellt!',
    'publish_to_marketplace': 'Im Marketplace Veröffentlichen',
    'publish_to_marketplace_question':
        'Möchten Sie "{name}" im Marketplace veröffentlichen?',
    'maybe_later': 'Vielleicht Später',
    'flashcard_deck_generated': 'Karteikarten-Deck generiert aus "{name}"',
    'edit_flashcard': 'Karteikarte Bearbeiten',
    'enter_question': 'Frage eingeben',
    'enter_answer': 'Antwort eingeben',
    'topic': 'Thema',
    'enter_topic': 'Thema eingeben',
    'flashcard_updated': 'Karteikarte aktualisiert',
    // Chat Settings Screen
    'chat_settings': 'Chat-Einstellungen',
    'customize_chat_experience':
        'Passen Sie Ihr Chat-Erlebnis mit personalisierten Einstellungen an',
    'sound_notifications': 'Ton-Benachrichtigungen',
    'play_sound_when_receiving': 'Ton abspielen beim Empfangen von Nachrichten',
    'vibration': 'Vibration',
    'vibrate_when_receiving': 'Vibrieren beim Empfangen von Nachrichten',
    'typing_indicator': 'Schreibanzeige',
    'show_when_ai_typing': 'Anzeigen, wenn KI schreibt',
    'display': 'Anzeige',
    'use_dark_theme_for_chat': 'Dunkles Design für Chat verwenden',
    'font_size': 'Schriftgröße',
    'extra_large': 'Extra Groß',
    'privacy': 'Datenschutz',
    'read_receipts': 'Lesebestätigungen',
    'show_when_messages_read': 'Anzeigen, wenn Nachrichten gelesen wurden',
    'clear_chat_history': 'Chat-Verlauf löschen',
    'delete_all_chat_messages': 'Alle Chat-Nachrichten und Gespräche löschen',
    'export_chat_data': 'Chat-Daten exportieren',
    'download_chat_history': 'Chat-Verlauf als Textdatei herunterladen',
    'data_and_storage': 'Daten und Speicher',
    'auto_save_messages': 'Nachrichten automatisch speichern',
    'automatically_save_chat': 'Chat-Verlauf automatisch speichern',
    'storage_usage': 'Speicherverbrauch',
    'manage_chat_storage': 'Chat-Speicher und Cache-Dateien verwalten',
    'backup_settings': 'Backup-Einstellungen',
    'configure_cloud_backup': 'Cloud-Backup-Optionen konfigurieren',
    'save_settings': 'Einstellungen speichern',
    'reset_to_defaults': 'Auf Standardwerte zurücksetzen',
    'chat_settings_saved': 'Chat-Einstellungen erfolgreich gespeichert',
    // Voice Note Player Screen
    'edit_voice_note': 'Sprachnotiz bearbeiten',
    'delete_voice_note': 'Sprachnotiz löschen',
    'public': 'Öffentlich',
    'voice_note_deleted_successfully': 'Sprachnotiz erfolgreich gelöscht',
    'error_deleting_voice_note': 'Fehler beim Löschen der Sprachnotiz',
    'error_saving_changes': 'Fehler beim Speichern der Änderungen',
    'error_updating_bookmark': 'Fehler beim Aktualisieren des Lesezeichens',
    'no_next_voice_note': 'Keine nächste Sprachnotiz',
    'no_previous_voice_note': 'Keine vorherige Sprachnotiz',
    // Voice Notes Screen
    'voice_notes': 'Sprachnotizen',
    'play': 'Abspielen',
    'bookmark': 'Lesezeichen',
    'choose_file': 'Datei Wählen',
    'from_library': 'Aus der Bibliothek',
    'record_voice_note': 'Sprachnotiz Aufnehmen',
    'audio_library': 'Audio-Bibliothek',
    'select_audio_category':
        'Wählen Sie eine Audio-Kategorie, um verfügbare Inhalte zu durchsuchen:',
    'available_audio_content': 'Verfügbare Audio-Inhalte:',
    'mathematics': 'Mathematik',
    'physics': 'Physik',
    'chemistry': 'Chemie',
    'downloading': '{title} wird heruntergeladen...',
    'library_title': '{category}-Bibliothek',
    'error_picking_audio_file': 'Fehler beim Auswählen der Audiodatei',
    'upload_audio_file': 'Audiodatei Hochladen',
    'upload_audio_file_description':
        'Laden Sie Audiodateien von Ihrem Gerät hoch, um Sprachnotizen zu erstellen',
    'access_pre_recorded_lectures':
        'Zugriff auf voraufgezeichnete Vorlesungen und Lernmaterialien',
    'no_public_notes': 'Keine Öffentlichen Notizen',
    'share_voice_notes_publicly':
        'Teilen Sie Ihre Sprachnotizen öffentlich, um anderen Studenten zu helfen',
    'no_voice_notes': 'Keine Sprachnotizen',
    'start_creating_voice_notes':
        'Beginnen Sie mit dem Erstellen von Sprachnotizen, um Ihr Lernen zu verbessern',
    'delete_voice_note_confirmation': 'Möchten Sie "{title}" wirklich löschen?',
    'voice_note_deleted': 'Sprachnotiz erfolgreich gelöscht',
    'error_deleting_voice_note_generic': 'Fehler beim Löschen der Sprachnotiz',
    'removed_from_bookmarks': 'Aus Lesezeichen entfernt',
    'added_to_bookmarks': 'Zu Lesezeichen hinzugefügt',
    'sharing_title': '{title} wird geteilt',
    'editing_title': '{title} wird bearbeitet',
    'select_audio_category_description':
        'Wählen Sie eine Audio-Kategorie, um Inhalte zu durchsuchen:',
    'basic_concepts': 'Grundkonzepte',
    'introduction_to': 'Einführung in {subject}',
    'advanced_topics': 'Fortgeschrittene Themen',
    'complex_concepts': 'Komplexe {subject}-Konzepte',
    'problem_solving': 'Problemlösung',
    'problem_examples': '{subject}-Problembeispiele',
    'mathematics_lectures': 'Mathematik-Vorlesungen',
    'audio_lectures': '50+ Audio-Vorlesungen',
    'physics_concepts': 'Physik-Konzepte',
    'concept_explanations': '30+ Konzepterklärungen',
    'chemistry_reactions': 'Chemische Reaktionen',
    'reaction_explanations': '25+ Reaktionserklärungen',
    'biology_topics': 'Biologie-Themen',
    'topic_discussions': '40+ Themendiskussionen',
    'no_voice_notes_yet': 'Noch keine Sprachnotizen',
    'record_first_voice_note':
        'Nehmen Sie Ihre erste Sprachnotiz auf, um mit dem Audio-Lernen zu beginnen',
    'no_bookmarked_notes': 'Keine markierten Notizen',
    'bookmark_favorite_notes':
        'Markieren Sie Ihre Lieblings-Sprachnotizen für schnellen Zugriff',
    'download': 'Herunterladen',
    'create_voice_note': 'Sprachnotiz Erstellen',
    'preparing_voice_note': 'Sprachnotiz wird vorbereitet...',
    'record_or_upload_audio_note':
        'Nehmen Sie eine Audionotiz auf oder laden Sie eine hoch, dann fügen Sie Details hinzu bevor Sie speichern.',
    'audio_recording': 'Audioaufnahme',
    'record_new_voice_note_or_upload':
        'Neue Sprachnotiz aufnehmen oder Audiodatei hochladen',
    'record': 'Aufnehmen',
    'upload': 'Hochladen',
    'audio_file_ready': 'Audiodatei Bereit',
    'remove_audio': 'Audio Entfernen',
    'voice_note_details': 'Sprachnotiz Details',
    'title': 'Titel',
    'please_enter_title': 'Bitte geben Sie einen Titel ein',
    'description_optional': 'Beschreibung (Optional)',
    'voice_note_type': 'Sprachnotiz Typ',
    'type': 'Typ',
    'study_note': 'Lernnotiz',
    'reminder': 'Erinnerung',
    'lecture': 'Vorlesung',
    'summary_type': 'Zusammenfassung',
    'subject': 'Fach',
    'message': 'Nachricht',
    'tags': 'Tags',
    'tags_helper_text':
        'Fügen Sie Tags hinzu, um Ihre Sprachnotizen zu organisieren (kommagetrennt)',
    'tags_hint': 'z.B., Mathe, Algebra, Hausaufgaben',
    'make_public': 'Öffentlich Machen',
    'make_public_description':
        'Erlauben Sie anderen Schülern, diese Sprachnotiz zu entdecken und zu nutzen',
    'save_voice_note': 'Sprachnotiz Speichern',
    'please_record_or_upload_audio':
        'Bitte nehmen Sie Audio auf oder laden Sie es hoch',
    'voice_note_created_successfully': 'Sprachnotiz erfolgreich erstellt!',
    'error_creating_voice_note': 'Fehler beim Erstellen der Sprachnotiz',
    'duration': 'Dauer',
    'share_statistics': 'Statistiken Teilen',
    'total_battles': 'Gesamte Kämpfe',
    'win_rate': 'Siegrate',
    'longest_streak': 'Längste Serie',
    'avg_accuracy': 'Durchschn. Genauigkeit',
    'perfect_games': 'Perfekte Spiele',
    'battle_record': 'Kampfbilanz',
    'wins': 'Siege',
    'losses': 'Niederlagen',
    'draws': 'Unentschieden',
    'performance_by_subject': 'Leistung nach Fach',
    'battles': 'Kämpfe',
    'trends': 'Trends',
    'win_rate_trend': 'Siegraten-Trend',
    'accuracy_trend': 'Genauigkeits-Trend',
    'subject_comparison': 'Fächervergleich',
    'score_distribution': 'Punkteverteilung',
    'no_achievements_yet': 'Noch keine Erfolge',
    'play_battles_to_unlock_achievements': 'Kämpfe, um Erfolge freizuschalten!',
    'unlocked': 'Freigeschaltet',
    'locked': 'Gesperrt',
    'unknown_error': 'Unbekannter Fehler',
    'creating_screenshot': 'Screenshot wird erstellt...',
    'failed_to_capture_screenshot': 'Screenshot fehlgeschlagen',
    'statistics_shared_successfully': 'Statistiken erfolgreich geteilt!',
    'failed_to_share': 'Teilen fehlgeschlagen',
    'failed_to_load_statistics': 'Statistiken konnten nicht geladen werden',
    'please_sign_in_to_view_statistics':
        'Melden Sie sich an, um Statistiken zu sehen',
    // Battle Replay
    'battle_replay': 'Kampf-Wiederholung',
    'loading_replay': 'Wiederholung wird geladen...',
    'error_loading_replay': 'Fehler beim Laden der Wiederholung',
    'user_not_authenticated': 'Benutzer nicht authentifiziert',
    'your_time': 'Deine Zeit',
    'opponent_time': 'Gegnerzeit',
    'points': 'Punkte',
    'show_explanation': 'Erklärung anzeigen',
    'hide_explanation': 'Erklärung ausblenden',
    'explanation': 'Erklärung',
    'you': 'Du',
    'opp': 'Geg',
    'question_of': 'Frage {current} von {total}',

    // Pricing Page
    'premium': 'PREMIUM',
    'unlock_your_full_learning_potential':
        'Entfessle Dein Volles\nLernpotenzial',
    'choose_perfect_plan': 'Wähle den perfekten Plan für deine Bildungsreise',
    'no_payments_required':
        'Keine Zahlung erforderlich • Kostenloser Premium-Zugang zum Testen',
    'seven_day_free_trial': '7-Tage Kostenlose Testversion',
    'experience_all_premium_features':
        'Erlebe alle Premium-Funktionen risikofrei!',
    'most_popular': 'AM BELIEBTESTEN',
    'current': 'AKTUELL',
    'month': 'Monat',
    'months': 'Monate',
    'without_discount': 'ohne Rabatt',
    'subscribe': 'Abonnieren',
    'get_started': 'Loslegen',
    'start_free_trial': 'Kostenlose Testversion Starten',
    'compare_features': 'Funktionen Vergleichen',
    'frequently_asked_questions': 'Häufig Gestellte Fragen',
    'faq_cancel_anytime': 'Kann ich mein Abonnement jederzeit kündigen?',
    'faq_cancel_anytime_answer':
        'Ja, du kannst dein Abonnement jederzeit kündigen. Dein Zugang bleibt bis zum Ende deines Abrechnungszeitraums bestehen.',
    'faq_trial_question': 'Was passiert nach der kostenlosen Testversion?',
    'faq_trial_answer':
        'Nach deiner 7-tägigen kostenlosen Testversion wirst du automatisch belastet, es sei denn, du kündigst vor Ablauf der Testversion.',
    'faq_payment_methods': 'Welche Zahlungsmethoden akzeptieren Sie?',
    'faq_payment_methods_answer':
        'Wir akzeptieren Kredit-/Debitkarten über Stripe und mobiles Geld über Flutterwave.',
    'processing_payment': 'Zahlung wird verarbeitet...',
    'subscription_successful': 'Abonnement erfolgreich!',
    'payment_failed': 'Zahlung fehlgeschlagen',
    'current_plan': 'Aktueller Plan',
    'subscribe_now': 'Jetzt Abonnieren',
    'all_plans_include': 'Alle Pläne Beinhalten',
    'ai_powered_study_assistant': 'KI-gestützter Lernassistent',
    'advanced_learning_analytics': 'Erweiterte Lernanalysen',
    'priority_support': '24/7 Prioritäts-Support',
    'cross_device_sync': 'Geräteübergreifende Synchronisierung',
    'secure_and_private': 'Sicher und Privat',
    'good_to_know': 'Gut zu Wissen',
    'cancel_anytime': 'Jederzeit kündigen, ohne Fragen',
    'money_back_guarantee': '7-Tage Geld-zurück-Garantie',
    'instant_access': 'Sofortiger Zugang zu allen Funktionen',
    'no_hidden_fees': 'Keine versteckten Gebühren oder Kosten',
    'initializing_payment': 'Zahlung wird initialisiert...',
    'creating_test_subscription': 'Test-Abonnement wird erstellt...',
    'test_access_granted': 'Testzugang Gewährt!',
    'testing_mode_free_premium': '🧪 Testmodus: KOSTENLOSER Premium-Zugang',
    'no_charges_applied':
        'Keine Gebühren erhoben. Dies ist ein Test-Abonnement für die Entwicklung.',
    'subscription_activated': 'Dein Abonnement wurde aktiviert!',
    'plan': 'Plan',
    'amount': 'Betrag',
    'expires': 'Läuft ab',
    'full_access_to_premium_features':
        'Du hast jetzt vollen Zugang zu allen Premium-Funktionen!',
    'could_not_process_payment': 'Wir konnten deine Zahlung nicht verarbeiten.',
    'check_payment_details':
        'Bitte überprüfe deine Zahlungsdetails und versuche es erneut.',
    'activating_free_trial': 'Kostenlose Testversion wird aktiviert...',
    'free_trial_activated': 'Deine kostenlose Testversion wurde aktiviert!',
    'trial_ends': 'Testversion endet',
    'testing_mode_no_charges': 'TESTMODUS: Keine Gebühren erhoben',
    'coming_soon': 'Demnächst Verfügbar',
    'flutterwave_being_configured':
        'Flutterwave-Zahlungen werden konfiguriert.',
    'use_stripe_or_contact_support':
        'Bitte verwende vorerst Stripe oder kontaktiere den Support.',
    'payment_error': 'Zahlungsfehler',
    'unable_to_initialize_payment': 'Zahlung kann nicht initialisiert werden.',
    'try_again_or_contact_support':
        'Bitte versuche es erneut oder kontaktiere den Support.',
    'secure_payments_via': 'Sichere Zahlungen über',
    'free': 'KOSTENLOS',
    'notification_tests': 'Benachrichtigungstests',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'FLAIRE AI Assistent',
    'new_conversation': 'Neue Unterhaltung',
    'online': 'Online',
    'ask_me_anything': 'Frag mich alles...',
    'message_copied_to_clipboard': 'Nachricht in die Zwischenablage kopiert',
    'flaire_ai_conversation': 'FLAIRE AI Unterhaltung',
    'generating_image_with_imagen': 'Bild wird mit Imagen 3 generiert...',
    'generating_video_with_veo': 'Video wird mit Veo 2 generiert...',
    'image_generation_failed': 'Bilderzeugung fehlgeschlagen',
    'video_generation_failed': 'Videoerzeugung fehlgeschlagen',
    'video_generated_successfully': 'Video erfolgreich generiert!',
    'generated_image': 'Generiertes Bild',
    'generated_video': 'Generiertes Video',
    'view': 'Anzeigen',
    'generated_with_flaire_ai': 'Generiert mit FLAIRE AI',
    'failed_to_save_image': 'Bild konnte nicht gespeichert werden',
    'failed_to_save_video': 'Video konnte nicht gespeichert werden',
    'failed_to_load_image': 'Bild konnte nicht geladen werden',
    'send_email_via_gmail': 'E-Mail über Gmail senden',
    'to': 'An',
    'recipient_email': 'empfaenger@beispiel.de',
    'please_fill_in_all_fields': 'Bitte alle Felder ausfüllen',
    'gmail_authentication_failed':
        'Gmail-Authentifizierung fehlgeschlagen. Bitte mit Google-Konto anmelden.',
    'email_sent_successfully': 'E-Mail erfolgreich gesendet!',
    'failed_to_send_email': 'E-Mail konnte nicht gesendet werden',
    'show_location': 'Standort Anzeigen',
    'enter_address_or_coordinates':
        'Adresse, Ortsname oder Koordinaten eingeben (lat,long):',
    'coordinates_hint': 'z.B. 37.7749,-122.4194 oder Golden Gate Bridge',
    'show': 'Anzeigen',
    'ok': 'OK',
    'could_not_open_google_maps': 'Google Maps konnte nicht geöffnet werden',
    'generating_in_background': 'Generierung',
    'in_background': 'im Hintergrund...',
    'this_may_take_minutes': 'Dies kann 2-10 Minuten dauern. Bitte warten...',
    'progress_label': 'Fortschritt',
    'estimated_time_remaining': 'Geschätzte Restzeit',
    'welcome_ai_assistant':
        'Hallo! Ich bin dein FLAIRE AI Assistent. Ich kann dir helfen mit:',
    'ai_capabilities':
        '🎨 Bilder und Videos generieren\n🌐 Im Internet suchen\n📧 Dein Gmail verwalten\n🗺️ Orte auf Google Maps finden\n🎙️ Sprachunterhaltungen',
    'how_can_i_assist': 'Wie kann ich dir heute helfen?',
  };

  // Chinese translations
  static const Map<String, String> _chinese = {
    'app_name': 'FLAIRE',
    'welcome': '欢迎',
    'login': '登录',
    'signup': '注册',
    'email': '电子邮件',
    'password': '密码',
    'forgot_password': '忘记密码？',
    'reset_password': '重置密码',
    'check_your_email': '查看您的邮箱',
    'send_reset_link': '发送重置链接',
    'password_reset_description': '别担心！输入您的电子邮件地址，我们将向您发送重置密码的链接。',
    'password_reset_sent_description':
        '我们已将密码重置链接发送到您的电子邮件地址。请检查您的收件箱并按照说明重置密码。',
    'resend_email': '重新发送邮件',
    'remember_your_password': '记得您的密码？',
    'check_email_and_reset_password': '请检查您的电子邮件并按照说明重置密码。',
    'confirm_password': '确认密码',
    'display_name': '显示名称',
    'logout': '登出',
    'dashboard': '仪表板',
    'study': '学习',
    'exams': '考试',
    'review': '复习',
    'analytics': '分析',
    'chat': '聊天',
    'settings': '设置',
    'profile': '个人资料',
    'flashcards': '抽认卡',
    'ai_tutor': 'AI导师',
    'study_session': '学习会话',
    'practice_quiz': '练习测验',
    'progress_tracking': '进度跟踪',
    'achievements': '成就',
    'leaderboard': '排行榜',
    'badges': '徽章',
    'streak': '连续',
    'xp_points': '经验值',
    'friends': '朋友',
    'study_groups': '学习小组',
    'challenges': '挑战',
    'invite_friends': '邀请朋友',
    'save': '保存',
    'cancel': '取消',
    'delete': '删除',
    'edit': '编辑',
    'share': '分享',
    'send': '发送',
    'next': '下一个',
    'back': '返回',
    'finish': '完成',
    'skip': '跳过',
    'loading': '加载中...',
    'error': '错误',
    'success': '成功',
    'no_data_available': '无可用数据',
    'try_again': '重试',

    // Marketplace
    'marketplace': '市场',
    'buy_notes': '购买笔记',
    'sell_notes': '出售笔记',
    'my_earnings': '我的收入',
    'publish_note': '发布笔记',
    'note_title': '笔记标题',
    'note_description': '笔记描述',
    'price_in_lp': 'LP价格',
    'upload_file': '上传文件',
    'select_subject': '选择科目',
    'trending': '热门',
    'recent': '最新',
    'top_rated': '最高评分',
    'my_purchases': '我的购买',
    'unlock_note': '解锁笔记',
    'note_details': '笔记详情',
    'seller_info': '卖家信息',
    'purchase_success': '购买成功',
    'insufficient_balance': '余额不足',

    // Common UI
    'search': '搜索',
    'filter': '筛选',
    'sort': '排序',
    'apply': '应用',
    'reset': '重置',
    'close': '关闭',
    'confirm': '确认',
    'view_all': '查看全部',
    'select_language': '选择语言',
    'language_changed': '语言已成功更改',
    'dark_mode': '深色模式',
    'light_mode': '浅色模式',
    'notifications': '通知',
    // Settings Screen
    'customize_experience': '自定义您的体验',
    'appearance': '外观',
    'study_preferences': '学习偏好',
    'study_reminders': '学习提醒',
    'set_daily_reminders': '设置每日学习提醒',
    'session_duration': '会话时长',
    'default_session_length': '默认学习时长',
    'sound_effects': '音效',
    'enable_disable_sounds': '启用/禁用学习音效',
    'visual_content_preferences': '视觉内容偏好',
    'diagram_preferences': '图表偏好',
    'customize_diagram_style': '自定义图表风格和颜色',
    'cache_management': '缓存管理',
    'view_cached_diagrams': '查看缓存的图表和存储使用情况',
    'marketplace_notifications': '市场通知',
    'customize_marketplace_alerts': '自定义市场提醒',
    'email_digests': '邮件摘要',
    'manage_email_notifications': '管理邮件通知摘要',
    'privacy_security': '隐私与安全',
    'connected_devices': '已连接设备',
    'manage_devices': '管理已登录的设备',
    'privacy_policy': '隐私政策',
    'read_privacy_policy': '阅读我们的隐私政策',
    'data_security': '数据安全',
    'manage_data_security': '管理您的数据安全',
    'data_backup': '数据备份',
    'backup_restore': '备份和恢复您的数据',
    'support_help': '支持与帮助',
    'help_center': '帮助中心',
    'get_help_support': '获取帮助和支持',
    'send_feedback': '发送反馈',
    'share_thoughts': '与我们分享您的想法',
    'about': '关于',
    'app_version_info': '应用版本和信息',
    'advanced_features': '高级功能',
    'gesture_controls': '手势控制',
    'customize_gestures': '自定义滑动和点击手势',
    'accessibility': '无障碍功能',
    'accessibility_options': '屏幕阅读器、高对比度等',
    'language': '语言',
    'language_translation': '语言和翻译',
    'multi_language_support': '多语言支持和学习',
    'gamification': '游戏化',
    'skill_trees': '技能树',
    'track_progress': '跟踪您的学习进度',
    'ai_features': 'AI功能',
    'automated_insights': '自动洞察',
    'ai_generated_insights': 'AI生成的学习洞察',
    'adaptive_difficulty': '自适应难度',
    'auto_adjust_difficulty': '自动调整学习难度',
    'learning_paths': '学习路径',
    'personalized_journeys': '个性化学习之旅',
    'account': '账户',
    'sign_out_account': '退出您的账户',
    'podcast': '播客',
    'home': '首页',
    // Dashboard
    'error_loading_dashboard': '加载仪表板时出错',
    'testing_mode': '测试模式',
    'payments_disabled': '支付功能已禁用以供测试',
    'view_earnings': '查看收益',
    'publish': '发布',
    'my_quick_stats': '我的快速统计',
    'total_study_time': '总学习时间',
    'cards_reviewed': '已复习卡片',
    'accuracy': '准确率',
    'current_streak': '当前连续天数',
    'days': '天',
    'hours': '小时',
    'minutes': '分钟',
    // Auth Screen
    'welcome_to_flaire': '欢迎使用Flaire',
    'ai_study_companion': '您的AI学习伙伴',
    'enter_email': '请输入您的电子邮件地址',
    'enter_password': '请输入您的密码',
    'please_enter_email': '请输入您的电子邮件',
    'please_enter_valid_email': '请输入有效的电子邮件',
    'please_enter_password': '请输入您的密码',
    'password_min_length': '密码必须至少6个字符',
    'password_min_length_8': '密码必须至少8个字符',
    'password_must_contain': '密码必须包含大写字母、数字和特殊字符',
    'remember_me': '记住我',
    'sign_in': '登录',
    'or_text': '或',
    'continue_with_google': '使用Google继续',
    'continue_with_apple': '使用Apple继续',
    'continue_with_phone': '使用手机继续',
    'signing_in': '正在登录...',
    'or_continue_with': '或使用以下方式继续',
    'dont_have_account': '没有账户？',
    'already_have_account': '已有账户？',
    'create_account': '创建账户',
    'sign_in_with_google': '使用Google登录',
    'sign_in_with_apple': '使用Apple登录',
    // Signup Screen
    'join_flaire': '加入Flaire',
    'create_account_subtitle': '创建您的账户，开始AI学习之旅',
    'full_name': '全名',
    'enter_full_name': '请输入您的全名',
    'please_enter_name': '请输入您的姓名',
    'name_min_length': '姓名至少需要2个字符',
    'please_enter_valid_email_address': '请输入有效的电子邮件地址',
    'create_strong_password': '创建一个强密码',
    'please_enter_a_password': '请输入密码',
    'confirm_your_password': '确认您的密码',
    'please_confirm_password': '请确认您的密码',
    'passwords_do_not_match': '密码不匹配',
    'i_agree_to_the': '我同意',
    'terms_and_conditions': '条款和条件',
    'and_the': '和',
    'agree_to_terms_error': '请同意条款和条件',
    'signing_up': '正在注册...',
    // Email Verification Screen
    'verify_your_email': '验证您的邮箱',
    'we_sent_verification_link': '我们已向以下地址发送验证链接：',
    'verification_instructions': '💡 点击邮件中的链接验证您的账户。验证后，您将自动跳转继续。',
    'checking_verification_status': '正在检查验证状态...',
    'i_already_verified': '我已验证',
    'didnt_receive_email': '没有收到邮件？',
    'resend_verification_email': '重新发送验证邮件',
    'use_a_different_email': '使用其他邮箱',
    'check_spam_folder': '📧 如果没看到，请检查垃圾邮件文件夹',
    'email_verified_successfully': '邮箱验证成功！',
    'email_not_verified_yet': '邮箱尚未验证，请检查收件箱。',
    'verification_email_sent': '验证邮件已发送！请检查收件箱。',
    'failed_to_send_verification_email': '发送邮件失败',
    'please_wait_seconds': '请等待{seconds}秒后重新发送',
    'check_status_now': '立即检查状态',
    'sending': '发送中...',
    'verification_help_text': '• 检查垃圾邮件文件夹\n• 确保邮箱地址正确\n• 等待几分钟后重试',
    // Phone Auth Screen
    'sign_up_with_phone': '使用手机注册',
    'sign_in_with_phone': '使用手机登录',
    'welcome_back': '欢迎回来',
    'enter_phone_to_get_started': '输入您的手机号码开始',
    'enter_phone_to_continue': '输入您的手机号码继续',
    'phone_number': '手机号码',
    'please_enter_phone_number': '请输入您的手机号码',
    'phone_min_digits': '手机号码至少需要9位数字',
    'agree_to_terms_conditions': '请同意条款和条件',
    'send_otp': '发送验证码',
    'failed_to_send_otp': '发送验证码失败，请重试。',
    'an_error_occurred': '发生错误，请重试。',
    'sms_verification_code': '我们将通过短信向您发送6位验证码',
    'select_country': '选择国家',
    'search_country': '搜索国家...',
    'no_countries_found': '未找到国家',
    // OTP Verification Screen
    'verify_phone_number': '验证电话号码',
    'enter_verification_code': '输入验证码',
    'we_sent_code_to': '我们已向 {phoneNumber} 发送了验证码',
    'please_enter_valid_6_digit_code': '请输入有效的6位数验证码',
    'phone_verified_successfully': '电话号码验证成功！',
    'invalid_otp_code': 'OTP验证码无效，请重试。',
    'verification_failed': '验证失败，请重试。',
    'otp_resent_successfully': 'OTP已成功重新发送！',
    'failed_to_resend_otp': '重新发送OTP失败，请重试。',
    'verify': '验证',
    'didnt_receive_code': '没有收到验证码？',
    'resend_code_in': '在 {seconds} 秒后重新发送',
    'resend': '重新发送',
    'change_phone_number': '更改电话号码',
    'otp_tips': '提示：',
    'otp_help_text': '• 请确保您有稳定的网络连接\n• 检查您的短信收件箱中的验证码\n• 验证码将在10分钟后过期',
    // Two-Factor Verification Screen
    'two_factor_authentication': '双因素认证',
    'enter_backup_code': '输入备用码',
    'backup_code_description': '输入您的一个备用码以验证您的身份。',
    'totp_code_description': '输入您的身份验证应用中的6位数验证码。',
    'please_enter_backup_code': '请输入备用码',
    'please_enter_complete_6_digit_code': '请输入完整的6位数验证码',
    'use_authenticator_app_code_instead': '改用身份验证应用验证码',
    'use_backup_code_instead': '改用备用码',
    'need_help': '需要帮助？',
    'backup_code_help_text': '备用码是您启用双因素认证时提供的8位数代码。每个代码只能使用一次。',
    'totp_code_help_text':
        '打开您的身份验证应用（Google Authenticator、Authy等），输入显示的FLAIRE 6位数验证码。',
    'an_error_occurred_please_try_again': '发生错误，请重试。',
    // Age Gate Screen
    'verify_your_age': '验证您的年龄',
    'we_care_about_your_safety': '我们关心您的安全',
    'how_old_are_you': '您多大了？',
    'coppa_compliance': '为了遵守儿童保护法（COPPA），我们需要知道您的年龄。',
    'select_your_birthday': '选择您的生日',
    'your_privacy': '您的隐私',
    'privacy_birthday_info':
        '• 我们仅使用您的生日来验证您的年龄\n• 您的生日日期是保密和安全的\n• 13岁以下的用户需要家长许可',
    'continue_button': '继续',
    // Study Screen
    'quick_start': '快速开始',
    'quick_start_description': '开始一个学习会话，使用根据您的学习风格定制的AI生成的闪卡。',
    'start_study_session': '开始学习会话',
    'study_subjects': '学习科目',
    'no_study_materials': '没有学习资料',
    'upload_documents_prompt': '上传文档以创建个性化学习会话',
    'upload_document': '上传文档',
    'recent_sessions': '最近的会话',
    'select_study_subject': '选择学习科目',
    'no_courses_available': '没有可用的课程。请先上传文档。',
    'chapters': '章节',
    'failed_to_start_session': '无法开始学习会话',
    // Marketplace
    'my_wishlist': '我的愿望清单',
    'my_unlocked_notes': '我的已解锁笔记',
    'shopping_cart': '购物车',
    'browse': '浏览',
    'trending_hot': '热门 🔥',
    'search_marketplace': '搜索笔记、卡组...',
    'all_types': '全部',
    'notes': '笔记',
    'decks': '卡组',
    'advanced_filters': '高级筛选',
    'clear_filters': '清除筛选',
    'no_items_found': '未找到项目',
    'try_different_filters': '尝试调整您的筛选条件',
    // Review Screen
    'review_failed_questions': '复习错题',
    'no_failed_questions': '没有错题',
    'no_failed_questions_message': '做得好！您还没有答错任何题目。继续保持！',
    'take_practice_exam': '参加练习考试',
    'review_at_least_one': '请在完成前至少复习一道题',
    'review_completed': '复习完成！您复习了 {count} 道题目。',
    'failed_to_complete_review': '无法完成复习',
    // Profile Screen
    'study_statistics': '学习统计',
    'study_streak': '连续学习',
    'total_xp': '总经验值',
    'cards_studied': '已学卡片',
    'exams_taken': '已考试次数',
    'quick_actions': '快捷操作',
    'study_stats': '学习统计',
    'battle_statistics': '对战统计',
    'privacy_settings': '隐私设置',
    'help_support': '帮助与支持',
    'help_and_support': '帮助与支持',
    'faq': '常见问题',
    'guides': '指南',
    'contact': '联系我们',
    'get_in_touch': '取得联系',
    'email_support': '电子邮件支持',
    'live_chat': '在线聊天',
    'community_forum': '社区论坛',
    'submit_support_ticket': '提交支持工单',
    'rate_flaire': '评价 Flaire',
    'app_information': '应用信息',
    'sign_out': '退出登录',
    'failed_to_load_profile': '加载个人资料失败',
    'please_try_again_later': '请稍后重试',
    'are_you_sure_sign_out': '确定要退出登录吗？',
    // Chat Screen
    'message_copied': '消息已复制到剪贴板',
    'clear_chat': '清除聊天',
    'clear_chat_confirm': '确定要清除所有消息吗？此操作无法撤销。',
    'clear': '清除',
    'attach_file': '附加文件',
    'gallery': '相册',
    'camera': '相机',
    'document': '文档',
    'voice_note': '语音备忘',
    'export_chat': '导出聊天',
    'export_as_text': '导出为文本',
    'save_as_text': '将聊天保存为纯文本文件',
    'export_as_pdf': '导出为PDF',
    'save_as_pdf': '将聊天保存为PDF文档',
    'share_chat': '分享聊天',
    'share_via_other': '通过其他应用分享聊天',
    'voice_recording': '语音录制',
    'recording_paused': '录制已暂停',
    'recording': '录制中...',
    'tap_to_start_recording': '点击开始录制',
    'start_recording': '开始录制',
    'voice_message_sent': '语音消息已发送！',
    'pdf_exported_success': 'PDF导出成功！',
    'no_messages_to_export': '没有消息可导出',
    'microphone_permission_required': '语音录制需要麦克风权限',
    // Exams Screen
    'practice': '练习',
    'upcoming': '即将到来',
    'history': '历史',
    'quick_practice': '快速练习',
    'quick_practice_description': '参加练习考试来测试你的知识并提高技能。',
    'generate_practice_exam': '生成练习考试',
    'subject_based_exams': '按学科的考试',
    'upload_documents_to_create': '上传文档来创建按学科的考试',
    'no_upcoming_exams': '没有即将到来的考试',
    'generate_exams_to_improve': '生成练习考试来提高你的技能',
    'no_exam_history': '没有考试历史',
    'take_first_exam': '参加你的第一次考试来查看这里的进度',
    'take_practice_exam_button': '参加练习考试',
    'failed_to_generate_exam': '无法生成练习考试',
    'failed_to_start_exam': '无法开始考试',
    // Analytics Screen
    'overview': '概览',
    'performance': '表现',
    'insights': '洞察',
    'study_recommendations': '学习建议',
    'goal_progress': '目标进度',
    // Onboarding Screen
    'personalize_your_learning': '让我们个性化您的学习',
    'answer_questions_for_study_plan': '回答这些问题以创建您的最佳学习计划',
    'question': '问题',
    'create_profile': '创建个人资料',
    'please_sign_in_to_continue': '请登录以继续',
    'creating_your_learning_profile': '正在创建您的学习档案',
    'ai_analyzing_responses': 'AI正在分析您的回答...',
    // Splash Screen
    'ai_powered_study_platform': 'AI驱动的学习平台',
    'version': '版本',
    // Notification Settings
    'notification_settings_saved': '通知设置保存成功！',
    'error_saving_settings': '保存设置时出错',
    // Documents Screen
    'documents': '文档',
    'quick_upload': '快速上传',
    'quick_upload_description': '上传文档以创建个性化学习材料和课程。',
    'more_options': '更多选项',
    'recent_uploads': '最近上传',
    'my_courses': '我的课程',
    'no_documents_yet': '暂无文档',
    'upload_first_document': '上传您的第一个文档以开始创建个性化学习材料',
    'upload_options': '上传选项',
    'take_photo': '拍照',
    'capture_document_with_camera': '使用相机拍摄文档',
    'choose_from_gallery': '从相册选择',
    'select_from_device_storage': '从设备存储中选择',
    'upload_from_cloud': '从云端上传',
    'import_from_cloud_services': '从Google Drive、Dropbox导入',

    // Document Upload Screen
    'upload_documents_enhance_learning': '上传文档以增强您的学习。支持的格式如下。',
    'no_subjects_found': '未找到科目。请先创建一个科目。',
    'refresh': '刷新',
    'select_subject_for_document': '为此文档选择一个科目',
    'upload_instructions': '上传说明',
    'upload_instructions_description': '上传您的学习材料以创建个性化闪卡、练习考试和学习会话。',
    'supported_formats': '支持的格式',
    'pdf': 'PDF',
    'portable_document_format': '便携式文档格式',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': '纯文本',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': '上传提示',
    'upload_tip_1': '• 使用清晰、高质量的文档以获得更好的文本提取效果',
    'upload_tip_2': '• 使用标题和项目符号组织内容',
    'upload_tip_3': '• 将文件大小保持在10MB以下以加快处理速度',
    'upload_tip_4': '• 确保文本可选择（而非扫描图像）',
    'please_select_subject': '请为此文档选择一个科目',
    'user_not_logged_in': '用户未登录',
    'preparing_upload': '准备上传中...',
    'uploading_file': '文件上传中...',
    'processing_document': '文档处理中...',
    'extracting_text_generating_flashcards': '提取文本并生成闪卡中...',
    'processing_complete': '处理完成！',
    'document_uploaded_successfully': '文档已上传，{count}张闪卡已成功保存！',
    'upload_failed': '上传失败',

    // Flashcard Preview Screen
    'review_flashcards': '复习闪卡',
    'delete_selected': '删除所选',
    'select_cards': '选择卡片',
    'generated_from': '生成自：{name}',
    'total_cards': '卡片总数',
    'selected': '已选择',
    'topics': '主题',
    'no_question': '无问题',
    'no_answer': '无答案',
    'difficulty': '难度',
    'very_easy': '非常简单',
    'easy': '简单',
    'medium': '中等',
    'hard': '困难',
    'very_hard': '非常困难',
    'no_flashcards_to_review': '没有闪卡可供复习',
    'go_back': '返回',
    'discard_all': '全部丢弃',
    'save_cards_count': '保存{count}张卡片',
    'saving': '保存中...',
    'delete_flashcard': '删除闪卡',
    'confirm_delete_flashcard': '您确定要删除这张闪卡吗？',
    'flashcard_deleted': '闪卡已删除',
    'delete_selected_cards': '删除所选卡片',
    'confirm_delete_multiple_flashcards': '您确定要删除{count}张闪卡吗？',
    'discard_all_flashcards': '丢弃所有闪卡',
    'confirm_discard_all': '您确定要丢弃所有生成的闪卡吗？此操作无法撤销。',
    'discard': '丢弃',
    'no_flashcards_to_save': '没有闪卡可保存',
    'general': '通用',
    'error_saving_flashcards': '保存闪卡时出错：{error}',
    'deck_created': '卡组已创建！',
    'publish_to_marketplace': '发布到市场',
    'publish_to_marketplace_question': '您想将"{name}"发布到市场吗？',
    'maybe_later': '以后再说',
    'flashcard_deck_generated': '从"{name}"生成的闪卡组',
    'edit_flashcard': '编辑闪卡',
    'enter_question': '输入问题',
    'enter_answer': '输入答案',
    'topic': '主题',
    'enter_topic': '输入主题',
    'flashcard_updated': '闪卡已更新',
    // Chat Settings Screen
    'chat_settings': '聊天设置',
    'customize_chat_experience': '使用个性化设置自定义您的聊天体验',
    'sound_notifications': '声音通知',
    'play_sound_when_receiving': '收到消息时播放声音',
    'vibration': '振动',
    'vibrate_when_receiving': '收到消息时振动',
    'typing_indicator': '输入指示器',
    'show_when_ai_typing': '显示AI正在输入',
    'display': '显示',
    'use_dark_theme_for_chat': '为聊天使用深色主题',
    'font_size': '字体大小',
    'extra_large': '超大',
    'privacy': '隐私',
    'read_receipts': '已读回执',
    'show_when_messages_read': '显示消息已读状态',
    'clear_chat_history': '清除聊天记录',
    'delete_all_chat_messages': '删除所有聊天消息和对话',
    'export_chat_data': '导出聊天数据',
    'download_chat_history': '下载聊天记录为文本文件',
    'data_and_storage': '数据和存储',
    'auto_save_messages': '自动保存消息',
    'automatically_save_chat': '自动保存聊天记录',
    'storage_usage': '存储使用情况',
    'manage_chat_storage': '管理聊天存储和缓存文件',
    'backup_settings': '备份设置',
    'configure_cloud_backup': '配置云端备份选项',
    'save_settings': '保存设置',
    'reset_to_defaults': '重置为默认值',
    'chat_settings_saved': '聊天设置保存成功',
    // Voice Note Player Screen
    'edit_voice_note': '编辑语音笔记',
    'delete_voice_note': '删除语音笔记',
    'public': '公开',
    'voice_note_deleted_successfully': '语音笔记删除成功',
    'error_deleting_voice_note': '删除语音笔记时出错',
    'error_saving_changes': '保存更改时出错',
    'error_updating_bookmark': '更新书签时出错',
    'no_next_voice_note': '没有下一条语音笔记',
    'no_previous_voice_note': '没有上一条语音笔记',
    // Voice Notes Screen
    'voice_notes': '语音笔记',
    'play': '播放',
    'bookmark': '书签',
    'choose_file': '选择文件',
    'from_library': '从库中选择',
    'record_voice_note': '录制语音笔记',
    'audio_library': '音频库',
    'select_audio_category': '选择一个音频类别以浏览可用内容:',
    'available_audio_content': '可用音频内容:',
    'mathematics': '数学',
    'physics': '物理',
    'chemistry': '化学',
    'downloading': '正在下载 {title}...',
    'library_title': '{category}库',
    'error_picking_audio_file': '选择音频文件时出错',
    'upload_audio_file': '上传音频文件',
    'upload_audio_file_description': '从您的设备上传音频文件以创建语音笔记',
    'access_pre_recorded_lectures': '访问预先录制的讲座和学习材料',
    'no_public_notes': '没有公开笔记',
    'share_voice_notes_publicly': '公开分享您的语音笔记以帮助其他学生',
    'no_voice_notes': '没有语音笔记',
    'start_creating_voice_notes': '开始创建语音笔记以提高您的学习效果',
    'delete_voice_note_confirmation': '您确定要删除"{title}"吗？',
    'voice_note_deleted': '语音笔记删除成功',
    'error_deleting_voice_note_generic': '删除语音笔记时出错',
    'removed_from_bookmarks': '已从书签中移除',
    'added_to_bookmarks': '已添加到书签',
    'sharing_title': '正在分享 {title}',
    'editing_title': '正在编辑 {title}',
    'select_audio_category_description': '选择一个音频类别以浏览内容:',
    'basic_concepts': '基础概念',
    'introduction_to': '{subject}入门',
    'advanced_topics': '高级主题',
    'complex_concepts': '{subject}复杂概念',
    'problem_solving': '问题解决',
    'problem_examples': '{subject}问题示例',
    'mathematics_lectures': '数学讲座',
    'audio_lectures': '50+音频讲座',
    'physics_concepts': '物理概念',
    'concept_explanations': '30+概念解释',
    'chemistry_reactions': '化学反应',
    'reaction_explanations': '25+反应解释',
    'biology_topics': '生物主题',
    'topic_discussions': '40+主题讨论',
    'no_voice_notes_yet': '还没有语音笔记',
    'record_first_voice_note': '录制您的第一个语音笔记以开始音频学习',
    'no_bookmarked_notes': '没有收藏的笔记',
    'bookmark_favorite_notes': '收藏您喜欢的语音笔记以便快速访问',
    'download': '下载',
    'create_voice_note': '创建语音笔记',
    'preparing_voice_note': '正在准备语音笔记...',
    'record_or_upload_audio_note': '录制或上传音频笔记，然后在保存前添加详情。',
    'audio_recording': '音频录制',
    'record_new_voice_note_or_upload': '录制新的语音笔记或上传音频文件',
    'record': '录制',
    'upload': '上传',
    'audio_file_ready': '音频文件已准备好',
    'remove_audio': '移除音频',
    'voice_note_details': '语音笔记详情',
    'title': '标题',
    'please_enter_title': '请输入标题',
    'description_optional': '描述（可选）',
    'voice_note_type': '语音笔记类型',
    'type': '类型',
    'study_note': '学习笔记',
    'reminder': '提醒',
    'lecture': '讲座',
    'summary_type': '摘要',
    'subject': '科目',
    'message': '消息',
    'tags': '标签',
    'tags_helper_text': '添加标签以帮助整理您的语音笔记（用逗号分隔）',
    'tags_hint': '例如：数学、代数、作业',
    'make_public': '设为公开',
    'make_public_description': '允许其他学生发现并使用此语音笔记',
    'save_voice_note': '保存语音笔记',
    'please_record_or_upload_audio': '请录制或上传音频文件',
    'voice_note_created_successfully': '语音笔记创建成功！',
    'error_creating_voice_note': '创建语音笔记时出错',
    'duration': '时长',
    'share_statistics': '分享统计',
    'total_battles': '总战斗次数',
    'win_rate': '胜率',
    'longest_streak': '最长连胜',
    'avg_accuracy': '平均准确率',
    'perfect_games': '完美游戏',
    'battle_record': '战斗记录',
    'wins': '胜利',
    'losses': '失败',
    'draws': '平局',
    'performance_by_subject': '各科目表现',
    'battles': '场战斗',
    'trends': '趋势',
    'win_rate_trend': '胜率趋势',
    'accuracy_trend': '准确率趋势',
    'subject_comparison': '科目比较',
    'score_distribution': '分数分布',
    'no_achievements_yet': '暂无成就',
    'play_battles_to_unlock_achievements': '参与战斗以解锁成就！',
    'unlocked': '已解锁',
    'locked': '已锁定',
    'unknown_error': '未知错误',
    'creating_screenshot': '正在创建截图...',
    'failed_to_capture_screenshot': '截图失败',
    'statistics_shared_successfully': '统计数据分享成功！',
    'failed_to_share': '分享失败',
    'failed_to_load_statistics': '加载统计数据失败',
    'please_sign_in_to_view_statistics': '请登录以查看统计数据',
    // Battle Replay
    'battle_replay': '战斗回放',
    'loading_replay': '正在加载回放...',
    'error_loading_replay': '加载回放错误',
    'user_not_authenticated': '用户未认证',
    'your_time': '你的时间',
    'opponent_time': '对手时间',
    'points': '分数',
    'show_explanation': '显示解释',
    'hide_explanation': '隐藏解释',
    'explanation': '解释',
    'you': '你',
    'opp': '对',
    'question_of': '第 {current} 题，共 {total} 题',

    // Pricing Page
    'premium': '高级版',
    'unlock_your_full_learning_potential': '释放你的全部\n学习潜能',
    'choose_perfect_plan': '为你的教育之旅选择完美的计划',
    'no_payments_required': '无需付款 • 免费测试高级功能',
    'seven_day_free_trial': '7天免费试用',
    'experience_all_premium_features': '零风险体验所有高级功能！',
    'most_popular': '最受欢迎',
    'current': '当前',
    'month': '月',
    'months': '个月',
    'without_discount': '无折扣',
    'subscribe': '订阅',
    'get_started': '开始使用',
    'start_free_trial': '开始免费试用',
    'compare_features': '比较功能',
    'frequently_asked_questions': '常见问题',
    'faq_cancel_anytime': '我可以随时取消订阅吗？',
    'faq_cancel_anytime_answer': '是的，您可以随时取消订阅。您的访问权限将持续到计费周期结束。',
    'faq_trial_question': '免费试用结束后会怎样？',
    'faq_trial_answer': '7天免费试用结束后，除非您在试用期结束前取消，否则将自动收费。',
    'faq_payment_methods': '您接受哪些支付方式？',
    'faq_payment_methods_answer': '我们通过Stripe接受信用卡/借记卡，通过Flutterwave接受移动支付。',
    'processing_payment': '正在处理付款...',
    'subscription_successful': '订阅成功！',
    'payment_failed': '付款失败',
    'current_plan': '当前套餐',
    'subscribe_now': '立即订阅',
    'all_plans_include': '所有套餐包含',
    'ai_powered_study_assistant': 'AI驱动的学习助手',
    'advanced_learning_analytics': '高级学习分析',
    'priority_support': '24/7优先支持',
    'cross_device_sync': '跨设备同步',
    'secure_and_private': '安全且私密',
    'good_to_know': '须知',
    'cancel_anytime': '随时取消，无需理由',
    'money_back_guarantee': '7天退款保证',
    'instant_access': '即时访问所有功能',
    'no_hidden_fees': '无隐藏费用或收费',
    'initializing_payment': '正在初始化付款...',
    'creating_test_subscription': '正在创建测试订阅...',
    'test_access_granted': '测试访问已授权！',
    'testing_mode_free_premium': '🧪 测试模式：免费高级访问',
    'no_charges_applied': '未收取费用。这是用于开发的测试订阅。',
    'subscription_activated': '您的订阅已激活！',
    'plan': '套餐',
    'amount': '金额',
    'expires': '到期',
    'full_access_to_premium_features': '您现在可以完全访问所有高级功能！',
    'could_not_process_payment': '我们无法处理您的付款。',
    'check_payment_details': '请检查您的付款详情并重试。',
    'activating_free_trial': '正在激活免费试用...',
    'free_trial_activated': '您的免费试用已激活！',
    'trial_ends': '试用结束',
    'testing_mode_no_charges': '测试模式：未收取费用',
    'coming_soon': '即将推出',
    'flutterwave_being_configured': 'Flutterwave支付正在配置中。',
    'use_stripe_or_contact_support': '请暂时使用Stripe或联系支持。',
    'payment_error': '付款错误',
    'unable_to_initialize_payment': '无法初始化付款。',
    'try_again_or_contact_support': '请重试或联系支持。',
    'secure_payments_via': '安全支付通过',
    'free': '免费',
    'notification_tests': '通知测试',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'FLAIRE AI助手',
    'new_conversation': '新对话',
    'online': '在线',
    'ask_me_anything': '有什么问题尽管问我...',
    'message_copied_to_clipboard': '消息已复制到剪贴板',
    'flaire_ai_conversation': 'FLAIRE AI对话',
    'generating_image_with_imagen': '正在使用Imagen 3生成图像...',
    'generating_video_with_veo': '正在使用Veo 2生成视频...',
    'image_generation_failed': '图像生成失败',
    'video_generation_failed': '视频生成失败',
    'video_generated_successfully': '视频生成成功！',
    'generated_image': '生成的图像',
    'generated_video': '生成的视频',
    'view': '查看',
    'generated_with_flaire_ai': '由FLAIRE AI生成',
    'failed_to_save_image': '保存图像失败',
    'failed_to_save_video': '保存视频失败',
    'failed_to_load_image': '加载图像失败',
    'send_email_via_gmail': '通过Gmail发送邮件',
    'to': '收件人',
    'recipient_email': 'recipient@example.com',
    'please_fill_in_all_fields': '请填写所有字段',
    'gmail_authentication_failed': 'Gmail认证失败。请使用您的Google账户登录。',
    'email_sent_successfully': '邮件发送成功！',
    'failed_to_send_email': '邮件发送失败',
    'show_location': '显示位置',
    'enter_address_or_coordinates': '输入地址、地名或坐标（纬度,经度）：',
    'coordinates_hint': '例如 37.7749,-122.4194 或 金门大桥',
    'show': '显示',
    'ok': '确定',
    'could_not_open_google_maps': '无法打开Google地图',
    'generating_in_background': '正在生成',
    'in_background': '在后台...',
    'this_may_take_minutes': '这可能需要2-10分钟。请稍候...',
    'progress_label': '进度',
    'estimated_time_remaining': '预计剩余时间',
    'welcome_ai_assistant': '你好！我是你的FLAIRE AI助手。我可以帮助你：',
    'ai_capabilities':
        '🎨 生成图像和视频\n🌐 搜索互联网\n📧 管理你的Gmail\n🗺️ 在Google地图上查找位置\n🎙️ 语音对话',
    'how_can_i_assist': '今天我能帮你什么？',
  };

  // Japanese translations
  static const Map<String, String> _japanese = {
    'app_name': 'FLAIRE',
    'welcome': 'ようこそ',
    'login': 'ログイン',
    'signup': 'サインアップ',
    'email': 'メール',
    'password': 'パスワード',
    'forgot_password': 'パスワードをお忘れですか？',
    'reset_password': 'パスワードをリセット',
    'check_your_email': 'メールを確認してください',
    'send_reset_link': 'リセットリンクを送信',
    'password_reset_description':
        'ご心配なく！メールアドレスを入力してください。パスワードリセット用のリンクをお送りします。',
    'password_reset_sent_description':
        'パスワードリセットリンクをメールアドレスに送信しました。受信トレイを確認し、指示に従ってパスワードをリセットしてください。',
    'resend_email': 'メールを再送信',
    'remember_your_password': 'パスワードを覚えていますか？',
    'check_email_and_reset_password': 'メールを確認し、指示に従ってパスワードをリセットしてください。',
    'confirm_password': 'パスワード確認',
    'display_name': '表示名',
    'logout': 'ログアウト',
    'dashboard': 'ダッシュボード',
    'study': '勉強',
    'exams': '試験',
    'review': '復習',
    'analytics': '分析',
    'chat': 'チャット',
    'settings': '設定',
    'profile': 'プロフィール',
    'flashcards': 'フラッシュカード',
    'ai_tutor': 'AIチューター',
    'study_session': '学習セッション',
    'practice_quiz': '練習クイズ',
    'progress_tracking': '進捗追跡',
    'achievements': '実績',
    'leaderboard': 'リーダーボード',
    'badges': 'バッジ',
    'streak': '連続記録',
    'xp_points': 'XPポイント',
    'friends': '友達',
    'study_groups': '学習グループ',
    'challenges': 'チャレンジ',
    'invite_friends': '友達を招待',
    'save': '保存',
    'cancel': 'キャンセル',
    'delete': '削除',
    'edit': '編集',
    'share': '共有',
    'send': '送信',
    'next': '次へ',
    'back': '戻る',
    'finish': '完了',
    'skip': 'スキップ',
    'loading': '読み込み中...',
    'error': 'エラー',
    'success': '成功',
    'no_data_available': 'データがありません',
    'try_again': '再試行',

    // Marketplace
    'marketplace': 'マーケットプレイス',
    'buy_notes': 'ノートを購入',
    'sell_notes': 'ノートを販売',
    'my_earnings': '収益',
    'publish_note': 'ノートを公開',
    'note_title': 'ノートタイトル',
    'note_description': 'ノートの説明',
    'price_in_lp': 'LP価格',
    'upload_file': 'ファイルをアップロード',
    'select_subject': '科目を選択',
    'trending': 'トレンド',
    'recent': '最新',
    'top_rated': '最高評価',
    'my_purchases': '購入履歴',
    'unlock_note': 'ノートをアンロック',
    'note_details': 'ノート詳細',
    'seller_info': '販売者情報',
    'purchase_success': '購入成功',
    'insufficient_balance': '残高不足',

    // Common UI
    'search': '検索',
    'filter': 'フィルター',
    'sort': '並べ替え',
    'apply': '適用',
    'reset': 'リセット',
    'close': '閉じる',
    'confirm': '確認',
    'view_all': 'すべて表示',
    'select_language': '言語を選択',
    'language_changed': '言語が正常に変更されました',
    'dark_mode': 'ダークモード',
    'light_mode': 'ライトモード',
    'notifications': '通知',
    // Settings Screen
    'customize_experience': '体験をカスタマイズ',
    'appearance': '外観',
    'study_preferences': '学習設定',
    'study_reminders': '学習リマインダー',
    'set_daily_reminders': '毎日のリマインダーを設定',
    'session_duration': 'セッション時間',
    'default_session_length': 'デフォルトの学習時間',
    'sound_effects': '効果音',
    'enable_disable_sounds': '効果音を有効/無効にする',
    'visual_content_preferences': 'ビジュアルコンテンツ設定',
    'diagram_preferences': '図表設定',
    'customize_diagram_style': '図表のスタイルと色をカスタマイズ',
    'cache_management': 'キャッシュ管理',
    'view_cached_diagrams': 'キャッシュされた図表とストレージ使用量を表示',
    'marketplace_notifications': 'マーケットプレイス通知',
    'customize_marketplace_alerts': 'マーケットプレイスアラートをカスタマイズ',
    'email_digests': 'メールダイジェスト',
    'manage_email_notifications': 'メール通知の概要を管理',
    'privacy_security': 'プライバシーとセキュリティ',
    'connected_devices': '接続されたデバイス',
    'manage_devices': 'ログインしているデバイスを管理',
    'privacy_policy': 'プライバシーポリシー',
    'read_privacy_policy': 'プライバシーポリシーを読む',
    'data_security': 'データセキュリティ',
    'manage_data_security': 'データセキュリティを管理',
    'data_backup': 'データバックアップ',
    'backup_restore': 'データのバックアップと復元',
    'support_help': 'サポートとヘルプ',
    'help_center': 'ヘルプセンター',
    'get_help_support': 'ヘルプとサポートを受ける',
    'send_feedback': 'フィードバックを送信',
    'share_thoughts': 'ご意見をお聞かせください',
    'about': '概要',
    'app_version_info': 'アプリのバージョンと情報',
    'advanced_features': '高度な機能',
    'gesture_controls': 'ジェスチャー操作',
    'customize_gestures': 'スワイプとタップジェスチャーをカスタマイズ',
    'accessibility': 'アクセシビリティ',
    'accessibility_options': 'スクリーンリーダー、ハイコントラストなど',
    'language': '言語',
    'language_translation': '言語と翻訳',
    'multi_language_support': '多言語サポートと学習',
    'gamification': 'ゲーミフィケーション',
    'skill_trees': 'スキルツリー',
    'track_progress': '学習の進捗を追跡',
    'ai_features': 'AI機能',
    'automated_insights': '自動インサイト',
    'ai_generated_insights': 'AI生成の学習インサイト',
    'adaptive_difficulty': '適応型難易度',
    'auto_adjust_difficulty': '自動調整される学習難易度',
    'learning_paths': '学習パス',
    'personalized_journeys': 'パーソナライズされた学習旅行',
    'account': 'アカウント',
    'sign_out_account': 'アカウントからサインアウト',
    'podcast': 'ポッドキャスト',
    'home': 'ホーム',
    // Dashboard
    'error_loading_dashboard': 'ダッシュボードの読み込みエラー',
    'testing_mode': 'テストモード',
    'payments_disabled': '支払いはテスト用に無効になっています',
    'view_earnings': '収益を表示',
    'publish': '公開',
    'my_quick_stats': 'クイック統計',
    'total_study_time': '総学習時間',
    'cards_reviewed': 'レビュー済みカード',
    'accuracy': '正確率',
    'current_streak': '現在の連続記録',
    'days': '日',
    'hours': '時間',
    'minutes': '分',
    // Auth Screen
    'welcome_to_flaire': 'Flaireへようこそ',
    'ai_study_companion': 'AI搭載の学習パートナー',
    'enter_email': 'メールアドレスを入力してください',
    'enter_password': 'パスワードを入力してください',
    'please_enter_email': 'メールアドレスを入力してください',
    'please_enter_valid_email': '有効なメールアドレスを入力してください',
    'please_enter_password': 'パスワードを入力してください',
    'password_min_length': 'パスワードは6文字以上必要です',
    'password_min_length_8': 'パスワードは8文字以上必要です',
    'password_must_contain': 'パスワードには大文字、数字、特殊文字を含める必要があります',
    'remember_me': 'ログイン状態を保持',
    'sign_in': 'サインイン',
    'or_text': 'または',
    'continue_with_google': 'Googleで続ける',
    'continue_with_apple': 'Appleで続ける',
    'continue_with_phone': '電話番号で続ける',
    'signing_in': 'サインイン中...',
    'or_continue_with': 'または以下で続ける',
    'dont_have_account': 'アカウントをお持ちでない方は',
    'already_have_account': 'すでにアカウントをお持ちの方は',
    'create_account': 'アカウント作成',
    'sign_in_with_google': 'Googleでサインイン',
    'sign_in_with_apple': 'Appleでサインイン',
    // Signup Screen
    'join_flaire': 'Flaireに参加',
    'create_account_subtitle': 'アカウントを作成して、AI学習の旅を始めましょう',
    'full_name': '氏名',
    'enter_full_name': '氏名を入力してください',
    'please_enter_name': '名前を入力してください',
    'name_min_length': '名前は2文字以上必要です',
    'please_enter_valid_email_address': '有効なメールアドレスを入力してください',
    'create_strong_password': '強力なパスワードを作成',
    'please_enter_a_password': 'パスワードを入力してください',
    'confirm_your_password': 'パスワードを確認',
    'please_confirm_password': 'パスワードを確認してください',
    'passwords_do_not_match': 'パスワードが一致しません',
    'i_agree_to_the': '私は同意します ',
    'terms_and_conditions': '利用規約',
    'and_the': ' と ',
    'agree_to_terms_error': '利用規約に同意してください',
    'signing_up': '登録中...',
    // Email Verification Screen
    'verify_your_email': 'メールアドレスを確認',
    'we_sent_verification_link': '確認リンクを送信しました：',
    'verification_instructions':
        '💡 メールのリンクをクリックしてアカウントを確認してください。確認後、自動的にリダイレクトされます。',
    'checking_verification_status': '確認状況をチェック中...',
    'i_already_verified': '確認済み',
    'didnt_receive_email': 'メールが届きませんでしたか？',
    'resend_verification_email': '確認メールを再送信',
    'use_a_different_email': '別のメールアドレスを使用',
    'check_spam_folder': '📧 見つからない場合は迷惑メールフォルダを確認してください',
    'email_verified_successfully': 'メールの確認が完了しました！',
    'email_not_verified_yet': 'メールはまだ確認されていません。受信トレイを確認してください。',
    'verification_email_sent': '確認メールを送信しました！受信トレイを確認してください。',
    'failed_to_send_verification_email': 'メールの送信に失敗しました',
    'please_wait_seconds': '再送信まで{seconds}秒お待ちください',
    'check_status_now': '今すぐ状態を確認',
    'sending': '送信中...',
    'verification_help_text': '• 迷惑メールフォルダを確認\n• メールアドレスが正しいか確認\n• 数分待ってから再試行',
    // Phone Auth Screen
    'sign_up_with_phone': '電話で登録',
    'sign_in_with_phone': '電話でサインイン',
    'welcome_back': 'お帰りなさい',
    'enter_phone_to_get_started': '電話番号を入力して開始',
    'enter_phone_to_continue': '電話番号を入力して続行',
    'phone_number': '電話番号',
    'please_enter_phone_number': '電話番号を入力してください',
    'phone_min_digits': '電話番号は9桁以上必要です',
    'agree_to_terms_conditions': '利用規約に同意してください',
    'send_otp': 'OTPを送信',
    'failed_to_send_otp': 'OTPの送信に失敗しました。もう一度お試しください。',
    'an_error_occurred': 'エラーが発生しました。もう一度お試しください。',
    'sms_verification_code': 'SMSで6桁の確認コードを送信します',
    'select_country': '国を選択',
    'search_country': '国を検索...',
    'no_countries_found': '国が見つかりません',
    // OTP Verification Screen
    'verify_phone_number': '電話番号を確認',
    'enter_verification_code': '確認コードを入力',
    'we_sent_code_to': '{phoneNumber}にコードを送信しました',
    'please_enter_valid_6_digit_code': '有効な6桁のコードを入力してください',
    'phone_verified_successfully': '電話番号が正常に確認されました！',
    'invalid_otp_code': '無効なOTPコードです。もう一度お試しください。',
    'verification_failed': '確認に失敗しました。もう一度お試しください。',
    'otp_resent_successfully': 'OTPが正常に再送信されました！',
    'failed_to_resend_otp': 'OTPの再送信に失敗しました。もう一度お試しください。',
    'verify': '確認',
    'didnt_receive_code': 'コードが届きませんか？',
    'resend_code_in': '{seconds}秒後に再送信',
    'resend': '再送信',
    'change_phone_number': '電話番号を変更',
    'otp_tips': 'ヒント：',
    'otp_help_text':
        '• 安定したネットワーク接続を確認してください\n• SMSの受信トレイでコードを確認してください\n• コードは10分で期限切れになります',
    // Two-Factor Verification Screen
    'two_factor_authentication': '二要素認証',
    'enter_backup_code': 'バックアップコードを入力',
    'backup_code_description': 'バックアップコードの1つを入力して本人確認を行ってください。',
    'totp_code_description': '認証アプリの6桁のコードを入力してください。',
    'please_enter_backup_code': 'バックアップコードを入力してください',
    'please_enter_complete_6_digit_code': '完全な6桁のコードを入力してください',
    'use_authenticator_app_code_instead': '代わりに認証アプリのコードを使用',
    'use_backup_code_instead': '代わりにバックアップコードを使用',
    'need_help': 'ヘルプが必要ですか？',
    'backup_code_help_text':
        'バックアップコードは、2FAを有効にしたときに提供された8桁のコードです。各コードは一度しか使用できません。',
    'totp_code_help_text':
        '認証アプリ（Google Authenticator、Authyなど）を開いて、FLAIREに表示される6桁のコードを入力してください。',
    'an_error_occurred_please_try_again': 'エラーが発生しました。もう一度お試しください。',
    // Age Gate Screen
    'verify_your_age': '年齢を確認',
    'we_care_about_your_safety': 'あなたの安全を大切にしています',
    'how_old_are_you': '何歳ですか？',
    'coppa_compliance': '児童保護法（COPPA）に準拠するため、年齢を確認する必要があります。',
    'select_your_birthday': '誕生日を選択',
    'your_privacy': 'あなたのプライバシー',
    'privacy_birthday_info':
        '• 誕生日は年齢確認にのみ使用されます\n• 生年月日は非公開で安全に保管されます\n• 13歳未満のユーザーは保護者の許可が必要です',
    'continue_button': '続ける',
    // Study Screen
    'quick_start': 'クイックスタート',
    'quick_start_description': 'あなたの学習スタイルに合わせたAI生成のフラッシュカードで学習セッションを始めましょう。',
    'start_study_session': '学習セッションを開始',
    'study_subjects': '学習科目',
    'no_study_materials': '学習教材なし',
    'upload_documents_prompt': 'パーソナライズされた学習セッションを作成するにはドキュメントをアップロードしてください',
    'upload_document': 'ドキュメントをアップロード',
    'recent_sessions': '最近のセッション',
    'select_study_subject': '学習科目を選択',
    'no_courses_available': '利用可能なコースがありません。まずドキュメントをアップロードしてください。',
    'chapters': '章',
    'failed_to_start_session': '学習セッションの開始に失敗しました',
    // Marketplace
    'my_wishlist': 'マイウィッシュリスト',
    'my_unlocked_notes': 'アンロック済みノート',
    'shopping_cart': 'ショッピングカート',
    'browse': '閲覧',
    'trending_hot': 'トレンド 🔥',
    'search_marketplace': 'ノート、デッキを検索...',
    'all_types': 'すべて',
    'notes': 'ノート',
    'decks': 'デッキ',
    'advanced_filters': '詳細フィルター',
    'clear_filters': 'フィルターをクリア',
    'no_items_found': 'アイテムが見つかりません',
    'try_different_filters': 'フィルターを調整してみてください',
    // Review Screen
    'review_failed_questions': '間違えた問題を復習',
    'no_failed_questions': '間違えた問題なし',
    'no_failed_questions_message': 'よくできました！まだ間違えた問題はありません。この調子で頑張りましょう！',
    'take_practice_exam': '練習試験を受ける',
    'review_at_least_one': '完了前に少なくとも1つの問題を復習してください',
    'review_completed': '復習完了！{count}問を復習しました。',
    'failed_to_complete_review': '復習を完了できませんでした',
    // Profile Screen
    'study_statistics': '学習統計',
    'study_streak': '学習連続日数',
    'total_xp': '合計XP',
    'cards_studied': '学習済みカード',
    'exams_taken': '受験回数',
    'quick_actions': 'クイックアクション',
    'study_stats': '学習統計',
    'battle_statistics': 'バトル統計',
    'privacy_settings': 'プライバシー設定',
    'help_support': 'ヘルプとサポート',
    'help_and_support': 'ヘルプとサポート',
    'faq': 'よくある質問',
    'guides': 'ガイド',
    'contact': 'お問い合わせ',
    'get_in_touch': 'お問い合わせ',
    'email_support': 'メールサポート',
    'live_chat': 'ライブチャット',
    'community_forum': 'コミュニティフォーラム',
    'submit_support_ticket': 'サポートチケットを送信',
    'rate_flaire': 'Flaireを評価',
    'app_information': 'アプリ情報',
    'sign_out': 'ログアウト',
    'failed_to_load_profile': 'プロフィールの読み込みに失敗しました',
    'please_try_again_later': '後でもう一度お試しください',
    'are_you_sure_sign_out': 'ログアウトしてもよろしいですか？',
    // Chat Screen
    'message_copied': 'メッセージがクリップボードにコピーされました',
    'clear_chat': 'チャットを消去',
    'clear_chat_confirm': 'すべてのメッセージを消去してもよろしいですか？この操作は元に戻せません。',
    'clear': '消去',
    'attach_file': 'ファイルを添付',
    'gallery': 'ギャラリー',
    'camera': 'カメラ',
    'document': 'ドキュメント',
    'voice_note': '音声メモ',
    'export_chat': 'チャットをエクスポート',
    'export_as_text': 'テキストとしてエクスポート',
    'save_as_text': 'チャットをテキストファイルとして保存',
    'export_as_pdf': 'PDFとしてエクスポート',
    'save_as_pdf': 'チャットをPDFドキュメントとして保存',
    'share_chat': 'チャットを共有',
    'share_via_other': '他のアプリでチャットを共有',
    'voice_recording': '音声録音',
    'recording_paused': '録音一時停止中',
    'recording': '録音中...',
    'tap_to_start_recording': 'タップして録音を開始',
    'start_recording': '録音を開始',
    'voice_message_sent': '音声メッセージを送信しました！',
    'pdf_exported_success': 'PDFのエクスポートに成功しました！',
    'no_messages_to_export': 'エクスポートするメッセージがありません',
    'microphone_permission_required': '音声録音にはマイクの許可が必要です',
    // Exams Screen
    'practice': '練習',
    'upcoming': '予定',
    'history': '履歴',
    'quick_practice': 'クイック練習',
    'quick_practice_description': '練習試験を受けて、知識をテストしてスキルを向上させましょう。',
    'generate_practice_exam': '練習試験を生成',
    'subject_based_exams': '科目別試験',
    'upload_documents_to_create': 'ドキュメントをアップロードして科目別試験を作成',
    'no_upcoming_exams': '予定の試験はありません',
    'generate_exams_to_improve': '練習試験を生成してスキルを向上させましょう',
    'no_exam_history': '試験履歴がありません',
    'take_first_exam': '最初の試験を受けてここで進捗を確認しましょう',
    'take_practice_exam_button': '練習試験を受ける',
    'failed_to_generate_exam': '練習試験の生成に失敗しました',
    'failed_to_start_exam': '試験の開始に失敗しました',
    // Analytics Screen
    'overview': '概要',
    'performance': 'パフォーマンス',
    'insights': 'インサイト',
    'study_recommendations': '学習の推奨',
    'goal_progress': '目標の進捗',
    // Onboarding Screen
    'personalize_your_learning': '学習をパーソナライズしましょう',
    'answer_questions_for_study_plan': 'これらの質問に答えて、最適な学習プランを作成しましょう',
    'question': '質問',
    'create_profile': 'プロフィールを作成',
    'please_sign_in_to_continue': '続行するにはサインインしてください',
    'creating_your_learning_profile': '学習プロフィールを作成中',
    'ai_analyzing_responses': 'AIがあなたの回答を分析しています...',
    // Splash Screen
    'ai_powered_study_platform': 'AI搭載学習プラットフォーム',
    'version': 'バージョン',
    // Notification Settings
    'notification_settings_saved': '通知設定が正常に保存されました！',
    'error_saving_settings': '設定の保存中にエラーが発生しました',
    // Documents Screen
    'documents': 'ドキュメント',
    'quick_upload': 'クイックアップロード',
    'quick_upload_description': 'ドキュメントをアップロードして、パーソナライズされた学習教材とコースを作成します。',
    'more_options': 'その他のオプション',
    'recent_uploads': '最近のアップロード',
    'my_courses': 'マイコース',
    'no_documents_yet': 'ドキュメントがありません',
    'upload_first_document': '最初のドキュメントをアップロードして、パーソナライズされた学習教材の作成を開始しましょう',
    'upload_options': 'アップロードオプション',
    'take_photo': '写真を撮る',
    'capture_document_with_camera': 'カメラでドキュメントをキャプチャ',
    'choose_from_gallery': 'ギャラリーから選択',
    'select_from_device_storage': 'デバイスストレージから選択',
    'upload_from_cloud': 'クラウドからアップロード',
    'import_from_cloud_services': 'Google Drive、Dropboxからインポート',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'ドキュメントをアップロードして学習を強化しましょう。対応フォーマットは以下の通りです。',
    'no_subjects_found': '科目が見つかりません。まず科目を作成してください。',
    'refresh': '更新',
    'select_subject_for_document': 'このドキュメントの科目を選択してください',
    'upload_instructions': 'アップロード手順',
    'upload_instructions_description':
        '学習資料をアップロードして、パーソナライズされたフラッシュカード、練習問題、学習セッションを作成しましょう。',
    'supported_formats': '対応フォーマット',
    'pdf': 'PDF',
    'portable_document_format': 'ポータブルドキュメントフォーマット',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'プレーンテキスト',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'アップロードのヒント',
    'upload_tip_1': '• より良いテキスト抽出のために、鮮明で高品質なドキュメントを使用してください',
    'upload_tip_2': '• 見出しと箇条書きでコンテンツを整理してください',
    'upload_tip_3': '• より速い処理のために、ファイルサイズを10MB以下に抑えてください',
    'upload_tip_4': '• テキストが選択可能であることを確認してください（スキャン画像ではなく）',
    'please_select_subject': 'このドキュメントの科目を選択してください',
    'user_not_logged_in': 'ユーザーがログインしていません',
    'preparing_upload': 'アップロード準備中...',
    'uploading_file': 'ファイルアップロード中...',
    'processing_document': 'ドキュメント処理中...',
    'extracting_text_generating_flashcards': 'テキスト抽出とフラッシュカード生成中...',
    'processing_complete': '処理完了！',
    'document_uploaded_successfully':
        'ドキュメントがアップロードされ、{count}枚のフラッシュカードが正常に保存されました！',
    'upload_failed': 'アップロード失敗',

    // Flashcard Preview Screen
    'review_flashcards': 'フラッシュカードを確認',
    'delete_selected': '選択を削除',
    'select_cards': 'カードを選択',
    'generated_from': '{name}から生成',
    'total_cards': '合計カード数',
    'selected': '選択済み',
    'topics': 'トピック',
    'no_question': '質問なし',
    'no_answer': '答えなし',
    'difficulty': '難易度',
    'very_easy': 'とても簡単',
    'easy': '簡単',
    'medium': '普通',
    'hard': '難しい',
    'very_hard': 'とても難しい',
    'no_flashcards_to_review': '確認するフラッシュカードがありません',
    'go_back': '戻る',
    'discard_all': 'すべて破棄',
    'save_cards_count': '{count}枚のカードを保存',
    'saving': '保存中...',
    'delete_flashcard': 'フラッシュカードを削除',
    'confirm_delete_flashcard': 'このフラッシュカードを削除してもよろしいですか？',
    'flashcard_deleted': 'フラッシュカードが削除されました',
    'delete_selected_cards': '選択したカードを削除',
    'confirm_delete_multiple_flashcards': '{count}枚のフラッシュカードを削除してもよろしいですか？',
    'discard_all_flashcards': 'すべてのフラッシュカードを破棄',
    'confirm_discard_all': '生成されたすべてのフラッシュカードを破棄してもよろしいですか？この操作は元に戻せません。',
    'discard': '破棄',
    'no_flashcards_to_save': '保存するフラッシュカードがありません',
    'general': '一般',
    'error_saving_flashcards': 'フラッシュカードの保存中にエラーが発生しました：{error}',
    'deck_created': 'デッキが作成されました！',
    'publish_to_marketplace': 'マーケットプレイスに公開',
    'publish_to_marketplace_question': '"{name}"をマーケットプレイスに公開しますか？',
    'maybe_later': 'また後で',
    'flashcard_deck_generated': '"{name}"から生成されたフラッシュカードデッキ',
    'edit_flashcard': 'フラッシュカードを編集',
    'enter_question': '質問を入力',
    'enter_answer': '答えを入力',
    'topic': 'トピック',
    'enter_topic': 'トピックを入力',
    'flashcard_updated': 'フラッシュカードが更新されました',
    // Chat Settings Screen
    'chat_settings': 'チャット設定',
    'customize_chat_experience': 'カスタマイズされた設定でチャット体験をパーソナライズ',
    'sound_notifications': 'サウンド通知',
    'play_sound_when_receiving': 'メッセージ受信時にサウンドを再生',
    'vibration': 'バイブレーション',
    'vibrate_when_receiving': 'メッセージ受信時に振動',
    'typing_indicator': '入力インジケーター',
    'show_when_ai_typing': 'AIが入力中に表示',
    'display': '表示',
    'use_dark_theme_for_chat': 'チャットにダークテーマを使用',
    'font_size': 'フォントサイズ',
    'extra_large': '特大',
    'privacy': 'プライバシー',
    'read_receipts': '既読確認',
    'show_when_messages_read': 'メッセージが読まれた時に表示',
    'clear_chat_history': 'チャット履歴を削除',
    'delete_all_chat_messages': 'すべてのチャットメッセージと会話を削除',
    'export_chat_data': 'チャットデータをエクスポート',
    'download_chat_history': 'チャット履歴をテキストファイルでダウンロード',
    'data_and_storage': 'データとストレージ',
    'auto_save_messages': 'メッセージの自動保存',
    'automatically_save_chat': 'チャット履歴を自動保存',
    'storage_usage': 'ストレージ使用量',
    'manage_chat_storage': 'チャットストレージとキャッシュファイルを管理',
    'backup_settings': 'バックアップ設定',
    'configure_cloud_backup': 'クラウドバックアップオプションを設定',
    'save_settings': '設定を保存',
    'reset_to_defaults': 'デフォルトに戻す',
    'chat_settings_saved': 'チャット設定が正常に保存されました',
    // Voice Note Player Screen
    'edit_voice_note': 'ボイスメモを編集',
    'delete_voice_note': 'ボイスメモを削除',
    'public': '公開',
    'voice_note_deleted_successfully': 'ボイスメモが正常に削除されました',
    'error_deleting_voice_note': 'ボイスメモの削除中にエラーが発生しました',
    'error_saving_changes': '変更の保存中にエラーが発生しました',
    'error_updating_bookmark': 'ブックマークの更新中にエラーが発生しました',
    'no_next_voice_note': '次のボイスメモはありません',
    'no_previous_voice_note': '前のボイスメモはありません',
    // Voice Notes Screen
    'voice_notes': 'ボイスメモ',
    'play': '再生',
    'bookmark': 'ブックマーク',
    'choose_file': 'ファイルを選択',
    'from_library': 'ライブラリから',
    'record_voice_note': 'ボイスメモを録音',
    'audio_library': 'オーディオライブラリ',
    'select_audio_category': 'オーディオカテゴリを選択して利用可能なコンテンツを閲覧:',
    'available_audio_content': '利用可能なオーディオコンテンツ:',
    'mathematics': '数学',
    'physics': '物理学',
    'chemistry': '化学',
    'downloading': '{title}をダウンロード中...',
    'library_title': '{category}ライブラリ',
    'error_picking_audio_file': 'オーディオファイルの選択中にエラーが発生しました',
    'upload_audio_file': 'オーディオファイルをアップロード',
    'upload_audio_file_description': 'デバイスからオーディオファイルをアップロードしてボイスメモを作成',
    'access_pre_recorded_lectures': '事前に録音された講義や学習教材にアクセス',
    'no_public_notes': '公開メモがありません',
    'share_voice_notes_publicly': 'ボイスメモを公開して他の学生を助けましょう',
    'no_voice_notes': 'ボイスメモがありません',
    'start_creating_voice_notes': 'ボイスメモの作成を開始して学習を向上させましょう',
    'delete_voice_note_confirmation': '「{title}」を削除してもよろしいですか？',
    'voice_note_deleted': 'ボイスメモが正常に削除されました',
    'error_deleting_voice_note_generic': 'ボイスメモの削除中にエラーが発生しました',
    'removed_from_bookmarks': 'ブックマークから削除されました',
    'added_to_bookmarks': 'ブックマークに追加されました',
    'sharing_title': '{title}を共有中',
    'editing_title': '{title}を編集中',
    'select_audio_category_description': 'オーディオカテゴリを選択してコンテンツを閲覧:',
    'basic_concepts': '基本概念',
    'introduction_to': '{subject}入門',
    'advanced_topics': '上級トピック',
    'complex_concepts': '{subject}の複雑な概念',
    'problem_solving': '問題解決',
    'problem_examples': '{subject}の問題例',
    'mathematics_lectures': '数学講義',
    'audio_lectures': '50以上のオーディオ講義',
    'physics_concepts': '物理学概念',
    'concept_explanations': '30以上の概念説明',
    'chemistry_reactions': '化学反応',
    'reaction_explanations': '25以上の反応説明',
    'biology_topics': '生物学トピック',
    'topic_discussions': '40以上のトピック議論',
    'no_voice_notes_yet': 'まだボイスメモがありません',
    'record_first_voice_note': '最初のボイスメモを録音してオーディオ学習を始めましょう',
    'no_bookmarked_notes': 'ブックマークされたノートがありません',
    'bookmark_favorite_notes': 'お気に入りのボイスメモをブックマークしてすばやくアクセス',
    'download': 'ダウンロード',
    'create_voice_note': 'ボイスメモを作成',
    'preparing_voice_note': 'ボイスメモを準備中...',
    'record_or_upload_audio_note': 'オーディオメモを録音またはアップロードし、保存前に詳細を追加してください。',
    'audio_recording': 'オーディオ録音',
    'record_new_voice_note_or_upload': '新しいボイスメモを録音するか、オーディオファイルをアップロード',
    'record': '録音',
    'upload': 'アップロード',
    'audio_file_ready': 'オーディオファイル準備完了',
    'remove_audio': 'オーディオを削除',
    'voice_note_details': 'ボイスメモの詳細',
    'title': 'タイトル',
    'please_enter_title': 'タイトルを入力してください',
    'description_optional': '説明（任意）',
    'voice_note_type': 'ボイスメモの種類',
    'type': '種類',
    'study_note': '学習ノート',
    'reminder': 'リマインダー',
    'lecture': '講義',
    'summary_type': '要約',
    'subject': '科目',
    'message': 'メッセージ',
    'tags': 'タグ',
    'tags_helper_text': 'タグを追加してボイスメモを整理（カンマ区切り）',
    'tags_hint': '例：数学、代数、宿題',
    'make_public': '公開する',
    'make_public_description': '他の学生がこのボイスメモを発見して使用できるようにする',
    'save_voice_note': 'ボイスメモを保存',
    'please_record_or_upload_audio': 'オーディオを録音またはアップロードしてください',
    'voice_note_created_successfully': 'ボイスメモが正常に作成されました！',
    'error_creating_voice_note': 'ボイスメモの作成エラー',
    'duration': '長さ',
    'share_statistics': '統計を共有',
    'total_battles': '総バトル数',
    'win_rate': '勝率',
    'longest_streak': '最長連勝',
    'avg_accuracy': '平均精度',
    'perfect_games': 'パーフェクトゲーム',
    'battle_record': 'バトル記録',
    'wins': '勝利',
    'losses': '敗北',
    'draws': '引き分け',
    'performance_by_subject': '科目別パフォーマンス',
    'battles': 'バトル',
    'trends': 'トレンド',
    'win_rate_trend': '勝率推移',
    'accuracy_trend': '精度推移',
    'subject_comparison': '科目比較',
    'score_distribution': 'スコア分布',
    'no_achievements_yet': 'まだ実績がありません',
    'play_battles_to_unlock_achievements': 'バトルで実績を解除しよう！',
    'unlocked': '解除済み',
    'locked': 'ロック中',
    'unknown_error': '不明なエラー',
    'creating_screenshot': 'スクリーンショットを作成中...',
    'failed_to_capture_screenshot': 'スクリーンショットの取得に失敗',
    'statistics_shared_successfully': '統計が正常に共有されました！',
    'failed_to_share': '共有に失敗',
    'failed_to_load_statistics': '統計の読み込みに失敗',
    'please_sign_in_to_view_statistics': 'サインインして統計を表示',
    // Battle Replay
    'battle_replay': 'バトルリプレイ',
    'loading_replay': 'リプレイを読み込み中...',
    'error_loading_replay': 'リプレイの読み込みエラー',
    'user_not_authenticated': 'ユーザーが認証されていません',
    'your_time': 'あなたの時間',
    'opponent_time': '相手の時間',
    'points': 'ポイント',
    'show_explanation': '解説を表示',
    'hide_explanation': '解説を隠す',
    'explanation': '解説',
    'you': 'あなた',
    'opp': '相手',
    'question_of': '問題 {current} / {total}',

    // Pricing Page
    'premium': 'プレミアム',
    'unlock_your_full_learning_potential': '学習の可能性を\n最大限に引き出す',
    'choose_perfect_plan': '教育の旅に最適なプランを選択',
    'no_payments_required': '支払い不要 • テスト用の無料プレミアムアクセス',
    'seven_day_free_trial': '7日間無料トライアル',
    'experience_all_premium_features': 'すべてのプレミアム機能をリスクなく体験！',
    'most_popular': '最も人気',
    'current': '現在',
    'month': '月',
    'months': 'ヶ月',
    'without_discount': '割引なし',
    'subscribe': '購読する',
    'get_started': '始める',
    'start_free_trial': '無料トライアルを開始',
    'compare_features': '機能を比較',
    'frequently_asked_questions': 'よくある質問',
    'faq_cancel_anytime': 'いつでも購読をキャンセルできますか？',
    'faq_cancel_anytime_answer': 'はい、いつでも購読をキャンセルできます。アクセスは請求期間の終了まで継続されます。',
    'faq_trial_question': '無料トライアル後はどうなりますか？',
    'faq_trial_answer': '7日間の無料トライアル後、トライアル終了前にキャンセルしない限り、自動的に課金されます。',
    'faq_payment_methods': 'どのような支払い方法を受け付けていますか？',
    'faq_payment_methods_answer':
        'Stripeを通じてクレジット/デビットカード、Flutterwaveを通じてモバイルマネーを受け付けています。',
    'processing_payment': '支払い処理中...',
    'subscription_successful': '購読成功！',
    'payment_failed': '支払い失敗',
    'current_plan': '現在のプラン',
    'subscribe_now': '今すぐ購読',
    'all_plans_include': 'すべてのプランに含まれる',
    'ai_powered_study_assistant': 'AI搭載学習アシスタント',
    'advanced_learning_analytics': '高度な学習分析',
    'priority_support': '24時間年中無休の優先サポート',
    'cross_device_sync': 'クロスデバイス同期',
    'secure_and_private': '安全でプライベート',
    'good_to_know': '知っておくと良いこと',
    'cancel_anytime': 'いつでもキャンセル可能、質問なし',
    'money_back_guarantee': '7日間返金保証',
    'instant_access': 'すべての機能に即座にアクセス',
    'no_hidden_fees': '隠れた手数料や料金なし',
    'initializing_payment': '支払いを初期化中...',
    'creating_test_subscription': 'テスト購読を作成中...',
    'test_access_granted': 'テストアクセスが許可されました！',
    'testing_mode_free_premium': '🧪 テストモード：無料プレミアムアクセス',
    'no_charges_applied': '料金は適用されません。これは開発用のテスト購読です。',
    'subscription_activated': '購読が有効になりました！',
    'plan': 'プラン',
    'amount': '金額',
    'expires': '有効期限',
    'full_access_to_premium_features': 'すべてのプレミアム機能に完全アクセスできるようになりました！',
    'could_not_process_payment': 'お支払いを処理できませんでした。',
    'check_payment_details': 'お支払い情報を確認して、もう一度お試しください。',
    'activating_free_trial': '無料トライアルを有効化中...',
    'free_trial_activated': '無料トライアルが有効になりました！',
    'trial_ends': 'トライアル終了',
    'testing_mode_no_charges': 'テストモード：料金なし',
    'coming_soon': '近日公開',
    'flutterwave_being_configured': 'Flutterwave決済は設定中です。',
    'use_stripe_or_contact_support': '今のところStripeを使用するか、サポートにお問い合わせください。',
    'payment_error': '支払いエラー',
    'unable_to_initialize_payment': '支払いを初期化できません。',
    'try_again_or_contact_support': 'もう一度試すか、サポートにお問い合わせください。',
    'secure_payments_via': '安全な支払い経由',
    'free': '無料',
    'notification_tests': '通知テスト',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'FLAIRE AIアシスタント',
    'new_conversation': '新しい会話',
    'online': 'オンライン',
    'ask_me_anything': '何でも聞いてください...',
    'message_copied_to_clipboard': 'メッセージがクリップボードにコピーされました',
    'flaire_ai_conversation': 'FLAIRE AI会話',
    'generating_image_with_imagen': 'Imagen 3で画像を生成中...',
    'generating_video_with_veo': 'Veo 2で動画を生成中...',
    'image_generation_failed': '画像生成に失敗しました',
    'video_generation_failed': '動画生成に失敗しました',
    'video_generated_successfully': '動画が正常に生成されました！',
    'generated_image': '生成された画像',
    'generated_video': '生成された動画',
    'view': '表示',
    'generated_with_flaire_ai': 'FLAIRE AIで生成',
    'failed_to_save_image': '画像の保存に失敗しました',
    'failed_to_save_video': '動画の保存に失敗しました',
    'failed_to_load_image': '画像の読み込みに失敗しました',
    'send_email_via_gmail': 'Gmail経由でメールを送信',
    'to': '宛先',
    'recipient_email': 'recipient@example.com',
    'please_fill_in_all_fields': 'すべてのフィールドに入力してください',
    'gmail_authentication_failed': 'Gmail認証に失敗しました。Googleアカウントでサインインしてください。',
    'email_sent_successfully': 'メールが正常に送信されました！',
    'failed_to_send_email': 'メールの送信に失敗しました',
    'show_location': '場所を表示',
    'enter_address_or_coordinates': '住所、場所名、または座標（緯度,経度）を入力：',
    'coordinates_hint': '例：37.7749,-122.4194 または ゴールデンゲートブリッジ',
    'show': '表示',
    'ok': 'OK',
    'could_not_open_google_maps': 'Googleマップを開けませんでした',
    'generating_in_background': '生成中',
    'in_background': 'バックグラウンドで...',
    'this_may_take_minutes': '2〜10分かかる場合があります。お待ちください...',
    'progress_label': '進捗',
    'estimated_time_remaining': '残り時間の目安',
    'welcome_ai_assistant': 'こんにちは！FLAIRE AIアシスタントです。以下のことでお手伝いできます：',
    'ai_capabilities':
        '🎨 画像と動画の生成\n🌐 インターネット検索\n📧 Gmailの管理\n🗺️ Googleマップで場所を検索\n🎙️ 音声会話',
    'how_can_i_assist': '今日は何をお手伝いしましょうか？',
  };

  // Portuguese translations
  static const Map<String, String> _portuguese = {
    'app_name': 'FLAIRE',
    'welcome': 'Bem-vindo',
    'login': 'Entrar',
    'signup': 'Cadastrar',
    'email': 'E-mail',
    'password': 'Senha',
    'forgot_password': 'Esqueceu a senha?',
    'reset_password': 'Redefinir Senha',
    'check_your_email': 'Verifique Seu E-mail',
    'send_reset_link': 'Enviar Link de Redefinição',
    'password_reset_description':
        'Não se preocupe! Digite seu endereço de e-mail e enviaremos um link para redefinir sua senha.',
    'password_reset_sent_description':
        'Enviamos um link de redefinição de senha para o seu endereço de e-mail. Por favor, verifique sua caixa de entrada e siga as instruções para redefinir sua senha.',
    'resend_email': 'Reenviar E-mail',
    'remember_your_password': 'Lembra da sua senha?',
    'check_email_and_reset_password':
        'Por favor, verifique seu e-mail e siga as instruções para redefinir sua senha.',
    'confirm_password': 'Confirmar senha',
    'display_name': 'Nome de exibição',
    'logout': 'Sair',
    'dashboard': 'Painel',
    'study': 'Estudar',
    'exams': 'Exames',
    'review': 'Revisar',
    'analytics': 'Análises',
    'chat': 'Chat',
    'settings': 'Configurações',
    'profile': 'Perfil',
    'flashcards': 'Flashcards',
    'ai_tutor': 'Tutor IA',
    'study_session': 'Sessão de estudo',
    'practice_quiz': 'Quiz de prática',
    'progress_tracking': 'Acompanhamento de progresso',
    'achievements': 'Conquistas',
    'leaderboard': 'Tabela de classificação',
    'badges': 'Medalhas',
    'streak': 'Sequência',
    'xp_points': 'Pontos XP',
    'friends': 'Amigos',
    'study_groups': 'Grupos de estudo',
    'challenges': 'Desafios',
    'invite_friends': 'Convidar amigos',
    'save': 'Salvar',
    'cancel': 'Cancelar',
    'delete': 'Excluir',
    'edit': 'Editar',
    'share': 'Compartilhar',
    'send': 'Enviar',
    'next': 'Próximo',
    'back': 'Voltar',
    'finish': 'Concluir',
    'skip': 'Pular',
    'loading': 'Carregando...',
    'error': 'Erro',
    'success': 'Sucesso',
    'no_data_available': 'Nenhum dado disponível',
    'try_again': 'Tentar novamente',

    // Marketplace
    'marketplace': 'Mercado',
    'buy_notes': 'Comprar Notas',
    'sell_notes': 'Vender Notas',
    'my_earnings': 'Meus Ganhos',
    'publish_note': 'Publicar Nota',
    'note_title': 'Título da Nota',
    'note_description': 'Descrição da Nota',
    'price_in_lp': 'Preço em LP',
    'upload_file': 'Enviar Arquivo',
    'select_subject': 'Selecionar Matéria',
    'trending': 'Em Alta',
    'recent': 'Recente',
    'top_rated': 'Melhor Avaliado',
    'my_purchases': 'Minhas Compras',
    'unlock_note': 'Desbloquear Nota',
    'note_details': 'Detalhes da Nota',
    'seller_info': 'Informações do Vendedor',
    'purchase_success': 'Compra Bem-Sucedida',
    'insufficient_balance': 'Saldo Insuficiente',

    // Common UI
    'search': 'Pesquisar',
    'filter': 'Filtrar',
    'sort': 'Ordenar',
    'apply': 'Aplicar',
    'reset': 'Redefinir',
    'close': 'Fechar',
    'confirm': 'Confirmar',
    'view_all': 'Ver Tudo',
    'select_language': 'Selecionar Idioma',
    'language_changed': 'Idioma alterado com sucesso',
    'dark_mode': 'Modo Escuro',
    'light_mode': 'Modo Claro',
    'notifications': 'Notificações',
    // Settings Screen
    'customize_experience': 'Personalize sua experiência',
    'appearance': 'Aparência',
    'study_preferences': 'Preferências de Estudo',
    'study_reminders': 'Lembretes de Estudo',
    'set_daily_reminders': 'Definir lembretes diários',
    'session_duration': 'Duração da Sessão',
    'default_session_length': 'Duração padrão da sessão',
    'sound_effects': 'Efeitos Sonoros',
    'enable_disable_sounds': 'Ativar/desativar sons de estudo',
    'visual_content_preferences': 'Preferências de Conteúdo Visual',
    'diagram_preferences': 'Preferências de Diagramas',
    'customize_diagram_style': 'Personalizar estilo e cores dos diagramas',
    'cache_management': 'Gerenciamento de Cache',
    'view_cached_diagrams': 'Ver diagramas em cache e uso de armazenamento',
    'marketplace_notifications': 'Notificações do Mercado',
    'customize_marketplace_alerts': 'Personalizar alertas do mercado',
    'email_digests': 'Resumos por E-mail',
    'manage_email_notifications':
        'Gerenciar resumos de notificações por e-mail',
    'privacy_security': 'Privacidade e Segurança',
    'connected_devices': 'Dispositivos Conectados',
    'manage_devices': 'Gerenciar seus dispositivos conectados',
    'privacy_policy': 'Política de Privacidade',
    'read_privacy_policy': 'Leia nossa política de privacidade',
    'data_security': 'Segurança de Dados',
    'manage_data_security': 'Gerenciar a segurança dos seus dados',
    'data_backup': 'Backup de Dados',
    'backup_restore': 'Backup e restaurar seus dados',
    'support_help': 'Suporte e Ajuda',
    'help_center': 'Central de Ajuda',
    'get_help_support': 'Obter ajuda e suporte',
    'send_feedback': 'Enviar Feedback',
    'share_thoughts': 'Compartilhe suas ideias conosco',
    'about': 'Sobre',
    'app_version_info': 'Versão e informações do aplicativo',
    'advanced_features': 'Recursos Avançados',
    'gesture_controls': 'Controles de Gestos',
    'customize_gestures': 'Personalizar gestos de deslizar e tocar',
    'accessibility': 'Acessibilidade',
    'accessibility_options': 'Leitor de tela, alto contraste e mais',
    'language': 'Idioma',
    'language_translation': 'Idioma e Tradução',
    'multi_language_support': 'Suporte a múltiplos idiomas e aprendizado',
    'gamification': 'Gamificação',
    'skill_trees': 'Árvores de Habilidades',
    'track_progress': 'Acompanhe seu progresso de aprendizado',
    'ai_features': 'Recursos de IA',
    'automated_insights': 'Insights Automatizados',
    'ai_generated_insights': 'Insights de aprendizado gerados por IA',
    'adaptive_difficulty': 'Dificuldade Adaptativa',
    'auto_adjust_difficulty': 'Dificuldade de aprendizado autoajustável',
    'learning_paths': 'Trilhas de Aprendizado',
    'personalized_journeys': 'Jornadas de aprendizado personalizadas',
    'account': 'Conta',
    'sign_out_account': 'Sair da sua conta',
    'podcast': 'Podcast',
    'home': 'Início',
    // Dashboard
    'error_loading_dashboard': 'Erro ao carregar o painel',
    'testing_mode': 'Modo de Teste',
    'payments_disabled': 'Os pagamentos estão desativados para testes',
    'view_earnings': 'Ver Ganhos',
    'publish': 'Publicar',
    'my_quick_stats': 'Minhas Estatísticas Rápidas',
    'total_study_time': 'Tempo Total de Estudo',
    'cards_reviewed': 'Cartões Revisados',
    'accuracy': 'Precisão',
    'current_streak': 'Sequência Atual',
    'days': 'dias',
    'hours': 'horas',
    'minutes': 'minutos',
    // Auth Screen
    'welcome_to_flaire': 'Bem-vindo ao Flaire',
    'ai_study_companion': 'Seu companheiro de estudo com IA',
    'enter_email': 'Digite seu endereço de e-mail',
    'enter_password': 'Digite sua senha',
    'please_enter_email': 'Por favor, digite seu e-mail',
    'please_enter_valid_email': 'Por favor, digite um e-mail válido',
    'please_enter_password': 'Por favor, digite sua senha',
    'password_min_length': 'A senha deve ter pelo menos 6 caracteres',
    'password_min_length_8': 'A senha deve ter pelo menos 8 caracteres',
    'password_must_contain':
        'A senha deve conter letras maiúsculas, números e caracteres especiais',
    'remember_me': 'Lembrar de mim',
    'sign_in': 'Entrar',
    'or_text': 'OU',
    'continue_with_google': 'Continuar com Google',
    'continue_with_apple': 'Continuar com Apple',
    'continue_with_phone': 'Continuar com Telefone',
    'signing_in': 'Entrando...',
    'or_continue_with': 'Ou continuar com',
    'dont_have_account': 'Não tem uma conta? ',
    'already_have_account': 'Já tem uma conta?',
    'create_account': 'Criar Conta',
    'sign_in_with_google': 'Entrar com Google',
    'sign_in_with_apple': 'Entrar com Apple',
    // Signup Screen
    'join_flaire': 'Junte-se ao Flaire',
    'create_account_subtitle':
        'Crie sua conta para começar sua jornada de aprendizado com IA',
    'full_name': 'Nome Completo',
    'enter_full_name': 'Digite seu nome completo',
    'please_enter_name': 'Por favor, digite seu nome',
    'name_min_length': 'O nome deve ter pelo menos 2 caracteres',
    'please_enter_valid_email_address':
        'Por favor, digite um endereço de e-mail válido',
    'create_strong_password': 'Crie uma senha forte',
    'please_enter_a_password': 'Por favor, digite uma senha',
    'confirm_your_password': 'Confirme sua senha',
    'please_confirm_password': 'Por favor, confirme sua senha',
    'passwords_do_not_match': 'As senhas não coincidem',
    'i_agree_to_the': 'Eu concordo com os ',
    'terms_and_conditions': 'Termos e Condições',
    'and_the': ' e ',
    'agree_to_terms_error': 'Por favor, aceite os Termos e Condições',
    'signing_up': 'Cadastrando...',
    // Email Verification Screen
    'verify_your_email': 'Verifique Seu E-mail',
    'we_sent_verification_link': 'Enviamos um link de verificação para:',
    'verification_instructions':
        '💡 Clique no link do seu e-mail para verificar sua conta. Após a verificação, você será redirecionado automaticamente.',
    'checking_verification_status': 'Verificando status...',
    'i_already_verified': 'Já Verifiquei',
    'didnt_receive_email': 'Não recebeu o e-mail?',
    'resend_verification_email': 'Reenviar E-mail de Verificação',
    'use_a_different_email': 'Usar um E-mail Diferente',
    'check_spam_folder': '📧 Verifique sua pasta de spam se não encontrar',
    'email_verified_successfully': 'E-mail verificado com sucesso!',
    'email_not_verified_yet':
        'E-mail ainda não verificado. Por favor, verifique sua caixa de entrada.',
    'verification_email_sent':
        'E-mail de verificação enviado! Verifique sua caixa de entrada.',
    'failed_to_send_verification_email': 'Falha ao enviar e-mail',
    'please_wait_seconds':
        'Por favor, aguarde {seconds} segundos antes de reenviar',
    'check_status_now': 'Verificar Status Agora',
    'sending': 'Enviando...',
    'verification_help_text':
        '• Verifique sua pasta de spam\n• Certifique-se de que o endereço de e-mail está correto\n• Aguarde alguns minutos e tente reenviar',
    // Phone Auth Screen
    'sign_up_with_phone': 'Cadastrar com Telefone',
    'sign_in_with_phone': 'Entrar com Telefone',
    'welcome_back': 'Bem-vindo de Volta',
    'enter_phone_to_get_started': 'Digite seu número de telefone para começar',
    'enter_phone_to_continue': 'Digite seu número de telefone para continuar',
    'phone_number': 'Número de Telefone',
    'please_enter_phone_number': 'Por favor, digite seu número de telefone',
    'phone_min_digits': 'O número de telefone deve ter pelo menos 9 dígitos',
    'agree_to_terms_conditions': 'Por favor, aceite os Termos e Condições',
    'send_otp': 'Enviar OTP',
    'failed_to_send_otp': 'Falha ao enviar OTP. Por favor, tente novamente.',
    'an_error_occurred': 'Ocorreu um erro. Por favor, tente novamente.',
    'sms_verification_code':
        'Enviaremos um código de verificação de 6 dígitos por SMS',
    'select_country': 'Selecionar País',
    'search_country': 'Buscar país...',
    'no_countries_found': 'Nenhum país encontrado',
    // OTP Verification Screen
    'verify_phone_number': 'Verificar Número de Telefone',
    'enter_verification_code': 'Digite o Código de Verificação',
    'we_sent_code_to': 'Enviamos um código para {phoneNumber}',
    'please_enter_valid_6_digit_code':
        'Por favor, digite um código válido de 6 dígitos',
    'phone_verified_successfully': 'Telefone verificado com sucesso!',
    'invalid_otp_code': 'Código OTP inválido. Por favor, tente novamente.',
    'verification_failed': 'Verificação falhou. Por favor, tente novamente.',
    'otp_resent_successfully': 'OTP reenviado com sucesso!',
    'failed_to_resend_otp':
        'Falha ao reenviar OTP. Por favor, tente novamente.',
    'verify': 'Verificar',
    'didnt_receive_code': 'Não recebeu o código?',
    'resend_code_in': 'Reenviar código em {seconds} segundos',
    'resend': 'Reenviar',
    'change_phone_number': 'Alterar Número de Telefone',
    'otp_tips': 'Dicas:',
    'otp_help_text':
        '• Certifique-se de ter uma conexão de rede estável\n• Verifique sua caixa de entrada de SMS para o código\n• O código expira em 10 minutos',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'Autenticação de Dois Fatores',
    'enter_backup_code': 'Inserir Código de Backup',
    'backup_code_description':
        'Insira um dos seus códigos de backup para verificar sua identidade.',
    'totp_code_description':
        'Insira o código de 6 dígitos do seu aplicativo autenticador.',
    'please_enter_backup_code': 'Por favor, insira um código de backup',
    'please_enter_complete_6_digit_code':
        'Por favor, insira um código de 6 dígitos completo',
    'use_authenticator_app_code_instead':
        'Usar código do aplicativo autenticador em vez disso',
    'use_backup_code_instead': 'Usar código de backup em vez disso',
    'need_help': 'Precisa de ajuda?',
    'backup_code_help_text':
        'Códigos de backup são códigos de 8 dígitos que foram fornecidos quando você ativou a 2FA. Cada código só pode ser usado uma vez.',
    'totp_code_help_text':
        'Abra seu aplicativo autenticador (Google Authenticator, Authy, etc.) e insira o código de 6 dígitos exibido para FLAIRE.',
    'an_error_occurred_please_try_again':
        'Ocorreu um erro. Por favor, tente novamente.',
    // Age Gate Screen
    'verify_your_age': 'Verifique Sua Idade',
    'we_care_about_your_safety': 'Nos preocupamos com sua segurança',
    'how_old_are_you': 'Quantos anos você tem?',
    'coppa_compliance':
        'Para cumprir as leis de proteção infantil (COPPA), precisamos saber sua idade.',
    'select_your_birthday': 'Selecione sua data de nascimento',
    'your_privacy': 'Sua Privacidade',
    'privacy_birthday_info':
        '• Usamos sua data de nascimento apenas para verificar sua idade\n• Sua data de nascimento é mantida privada e segura\n• Usuários com menos de 13 anos precisam de permissão dos pais',
    'continue_button': 'Continuar',
    // Study Screen
    'quick_start': 'Início Rápido',
    'quick_start_description':
        'Comece uma sessão de estudo com flashcards gerados por IA adaptados ao seu estilo de aprendizado.',
    'start_study_session': 'Iniciar Sessão de Estudo',
    'study_subjects': 'Matérias de Estudo',
    'no_study_materials': 'Sem Materiais de Estudo',
    'upload_documents_prompt':
        'Envie documentos para criar sessões de estudo personalizadas',
    'upload_document': 'Enviar Documento',
    'recent_sessions': 'Sessões Recentes',
    'select_study_subject': 'Selecionar Matéria de Estudo',
    'no_courses_available':
        'Nenhum curso disponível. Por favor, envie um documento primeiro.',
    'chapters': 'capítulos',
    'failed_to_start_session': 'Falha ao iniciar sessão de estudo',
    // Marketplace
    'my_wishlist': 'Minha Lista de Desejos',
    'my_unlocked_notes': 'Minhas Notas Desbloqueadas',
    'shopping_cart': 'Carrinho de Compras',
    'browse': 'Explorar',
    'trending_hot': 'Em Alta 🔥',
    'search_marketplace': 'Buscar notas, baralhos...',
    'all_types': 'Todos',
    'notes': 'Notas',
    'decks': 'Baralhos',
    'advanced_filters': 'Filtros Avançados',
    'clear_filters': 'Limpar Filtros',
    'no_items_found': 'Nenhum item encontrado',
    'try_different_filters': 'Tente ajustar seus filtros',
    // Review Screen
    'review_failed_questions': 'Revisar Questões Erradas',
    'no_failed_questions': 'Sem Questões Erradas',
    'no_failed_questions_message':
        'Ótimo trabalho! Você ainda não errou nenhuma questão. Continue assim!',
    'take_practice_exam': 'Fazer Exame de Prática',
    'review_at_least_one':
        'Por favor, revise pelo menos uma questão antes de concluir',
    'review_completed': 'Revisão concluída! Você revisou {count} questões.',
    'failed_to_complete_review': 'Falha ao concluir a revisão',
    // Profile Screen
    'study_statistics': 'Estatísticas de Estudo',
    'study_streak': 'Sequência de Estudo',
    'total_xp': 'XP Total',
    'cards_studied': 'Cartões Estudados',
    'exams_taken': 'Exames Realizados',
    'quick_actions': 'Ações Rápidas',
    'study_stats': 'Estatísticas de Estudo',
    'battle_statistics': 'Estatísticas de Batalha',
    'privacy_settings': 'Configurações de Privacidade',
    'help_support': 'Ajuda e Suporte',
    'help_and_support': 'Ajuda e Suporte',
    'faq': 'Perguntas Frequentes',
    'guides': 'Guias',
    'contact': 'Contato',
    'get_in_touch': 'Entre em Contato',
    'email_support': 'Suporte por Email',
    'live_chat': 'Chat ao Vivo',
    'community_forum': 'Fórum da Comunidade',
    'submit_support_ticket': 'Enviar Ticket de Suporte',
    'rate_flaire': 'Avaliar Flaire',
    'app_information': 'Informações do App',
    'sign_out': 'Sair',
    'failed_to_load_profile': 'Falha ao carregar perfil',
    'please_try_again_later': 'Por favor, tente novamente mais tarde',
    'are_you_sure_sign_out': 'Tem certeza de que deseja sair?',
    // Chat Screen
    'message_copied': 'Mensagem copiada para a área de transferência',
    'clear_chat': 'Limpar Chat',
    'clear_chat_confirm':
        'Tem certeza de que deseja limpar todas as mensagens? Esta ação não pode ser desfeita.',
    'clear': 'Limpar',
    'attach_file': 'Anexar Arquivo',
    'gallery': 'Galeria',
    'camera': 'Câmera',
    'document': 'Documento',
    'voice_note': 'Nota de Voz',
    'export_chat': 'Exportar Chat',
    'export_as_text': 'Exportar como Texto',
    'save_as_text': 'Salvar chat como arquivo de texto',
    'export_as_pdf': 'Exportar como PDF',
    'save_as_pdf': 'Salvar chat como documento PDF',
    'share_chat': 'Compartilhar Chat',
    'share_via_other': 'Compartilhar chat via outros aplicativos',
    'voice_recording': 'Gravação de Voz',
    'recording_paused': 'Gravação Pausada',
    'recording': 'Gravando...',
    'tap_to_start_recording': 'Toque para iniciar a gravação',
    'start_recording': 'Iniciar Gravação',
    'voice_message_sent': 'Mensagem de voz enviada!',
    'pdf_exported_success': 'PDF exportado com sucesso!',
    'no_messages_to_export': 'Nenhuma mensagem para exportar',
    'microphone_permission_required':
        'A permissão do microfone é necessária para gravação de voz',
    // Exams Screen
    'practice': 'Praticar',
    'upcoming': 'Próximos',
    'history': 'Histórico',
    'quick_practice': 'Prática Rápida',
    'quick_practice_description':
        'Faça um exame prático para testar seu conhecimento e melhorar suas habilidades.',
    'generate_practice_exam': 'Gerar Exame Prático',
    'subject_based_exams': 'Exames por Matéria',
    'upload_documents_to_create':
        'Envie documentos para criar exames por matéria',
    'no_upcoming_exams': 'Nenhum Exame Próximo',
    'generate_exams_to_improve':
        'Gere exames práticos para melhorar suas habilidades',
    'no_exam_history': 'Sem Histórico de Exames',
    'take_first_exam': 'Faça seu primeiro exame para ver seu progresso aqui',
    'take_practice_exam_button': 'Fazer Exame Prático',
    'failed_to_generate_exam': 'Falha ao gerar exame prático',
    'failed_to_start_exam': 'Falha ao iniciar exame',
    // Analytics Screen
    'overview': 'Visão Geral',
    'performance': 'Desempenho',
    'insights': 'Insights',
    'study_recommendations': 'Recomendações de Estudo',
    'goal_progress': 'Progresso das Metas',
    // Onboarding Screen
    'personalize_your_learning': 'Vamos Personalizar Seu Aprendizado',
    'answer_questions_for_study_plan':
        'Responda estas perguntas para criar seu plano de estudo ideal',
    'question': 'Pergunta',
    'create_profile': 'Criar Perfil',
    'please_sign_in_to_continue': 'Por favor, faça login para continuar',
    'creating_your_learning_profile': 'Criando Seu Perfil de Aprendizado',
    'ai_analyzing_responses': 'A IA está analisando suas respostas...',
    // Splash Screen
    'ai_powered_study_platform': 'Plataforma de Estudo com IA',
    'version': 'Versão',
    // Notification Settings
    'notification_settings_saved':
        'Configurações de notificação salvas com sucesso!',
    'error_saving_settings': 'Erro ao salvar configurações',
    // Documents Screen
    'documents': 'Documentos',
    'quick_upload': 'Upload Rápido',
    'quick_upload_description':
        'Envie documentos para criar materiais de estudo personalizados e cursos.',
    'more_options': 'Mais Opções',
    'recent_uploads': 'Uploads Recentes',
    'my_courses': 'Meus Cursos',
    'no_documents_yet': 'Nenhum Documento Ainda',
    'upload_first_document':
        'Envie seu primeiro documento para começar a criar materiais de estudo personalizados',
    'upload_options': 'Opções de Upload',
    'take_photo': 'Tirar Foto',
    'capture_document_with_camera': 'Capturar documento com câmera',
    'choose_from_gallery': 'Escolher da Galeria',
    'select_from_device_storage': 'Selecionar do armazenamento do dispositivo',
    'upload_from_cloud': 'Enviar da Nuvem',
    'import_from_cloud_services': 'Importar do Google Drive, Dropbox',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'Envie documentos para aprimorar seu aprendizado. Formatos suportados abaixo.',
    'no_subjects_found':
        'Nenhuma matéria encontrada. Crie uma matéria primeiro.',
    'refresh': 'Atualizar',
    'select_subject_for_document': 'Selecione uma matéria para este documento',
    'upload_instructions': 'Instruções de Upload',
    'upload_instructions_description':
        'Envie seus materiais de estudo para criar flashcards personalizados, exames práticos e sessões de estudo.',
    'supported_formats': 'Formatos Suportados',
    'pdf': 'PDF',
    'portable_document_format': 'Formato de Documento Portátil',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'Texto Simples',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'Dicas de Upload',
    'upload_tip_1':
        '• Use documentos claros e de alta qualidade para melhor extração de texto',
    'upload_tip_2': '• Organize o conteúdo com títulos e marcadores',
    'upload_tip_3':
        '• Mantenha o tamanho do arquivo abaixo de 10MB para processamento mais rápido',
    'upload_tip_4':
        '• Certifique-se de que o texto é selecionável (não imagens digitalizadas)',
    'please_select_subject':
        'Por favor, selecione uma matéria para este documento',
    'user_not_logged_in': 'Usuário não está conectado',
    'preparing_upload': 'Preparando upload...',
    'uploading_file': 'Enviando arquivo...',
    'processing_document': 'Processando documento...',
    'extracting_text_generating_flashcards':
        'Extraindo texto e gerando flashcards...',
    'processing_complete': 'Processamento concluído!',
    'document_uploaded_successfully':
        'Documento enviado e {count} flashcard(s) salvos com sucesso!',
    'upload_failed': 'Falha no upload',

    // Flashcard Preview Screen
    'review_flashcards': 'Revisar Flashcards',
    'delete_selected': 'Excluir Selecionados',
    'select_cards': 'Selecionar Cartões',
    'generated_from': 'Gerado de: {name}',
    'total_cards': 'Total de Cartões',
    'selected': 'Selecionado',
    'topics': 'Tópicos',
    'no_question': 'Sem pergunta',
    'no_answer': 'Sem resposta',
    'difficulty': 'Dificuldade',
    'very_easy': 'Muito Fácil',
    'easy': 'Fácil',
    'medium': 'Médio',
    'hard': 'Difícil',
    'very_hard': 'Muito Difícil',
    'no_flashcards_to_review': 'Nenhum flashcard para revisar',
    'go_back': 'Voltar',
    'discard_all': 'Descartar Tudo',
    'save_cards_count': 'Salvar {count} Cartões',
    'saving': 'Salvando...',
    'delete_flashcard': 'Excluir Flashcard',
    'confirm_delete_flashcard':
        'Tem certeza de que deseja excluir este flashcard?',
    'flashcard_deleted': 'Flashcard excluído',
    'delete_selected_cards': 'Excluir Cartões Selecionados',
    'confirm_delete_multiple_flashcards':
        'Tem certeza de que deseja excluir {count} flashcard(s)?',
    'discard_all_flashcards': 'Descartar Todos os Flashcards',
    'confirm_discard_all':
        'Tem certeza de que deseja descartar todos os flashcards gerados? Esta ação não pode ser desfeita.',
    'discard': 'Descartar',
    'no_flashcards_to_save': 'Nenhum flashcard para salvar',
    'general': 'Geral',
    'error_saving_flashcards': 'Erro ao salvar flashcards: {error}',
    'deck_created': 'Deck Criado!',
    'publish_to_marketplace': 'Publicar no Marketplace',
    'publish_to_marketplace_question':
        'Gostaria de publicar "{name}" no marketplace?',
    'maybe_later': 'Talvez Depois',
    'flashcard_deck_generated': 'Deck de flashcards gerado de "{name}"',
    'edit_flashcard': 'Editar Flashcard',
    'enter_question': 'Digite a pergunta',
    'enter_answer': 'Digite a resposta',
    'topic': 'Tópico',
    'enter_topic': 'Digite o tópico',
    'flashcard_updated': 'Flashcard atualizado',
    // Chat Settings Screen
    'chat_settings': 'Configurações de Chat',
    'customize_chat_experience':
        'Personalize sua experiência de chat com configurações personalizadas',
    'sound_notifications': 'Notificações Sonoras',
    'play_sound_when_receiving': 'Tocar som ao receber mensagens',
    'vibration': 'Vibração',
    'vibrate_when_receiving': 'Vibrar ao receber mensagens',
    'typing_indicator': 'Indicador de Digitação',
    'show_when_ai_typing': 'Mostrar quando a IA está digitando',
    'display': 'Exibição',
    'use_dark_theme_for_chat': 'Usar tema escuro para o chat',
    'font_size': 'Tamanho da Fonte',
    'extra_large': 'Extra Grande',
    'privacy': 'Privacidade',
    'read_receipts': 'Confirmação de Leitura',
    'show_when_messages_read': 'Mostrar quando as mensagens são lidas',
    'clear_chat_history': 'Limpar Histórico do Chat',
    'delete_all_chat_messages':
        'Excluir todas as mensagens e conversas do chat',
    'export_chat_data': 'Exportar Dados do Chat',
    'download_chat_history': 'Baixar histórico do chat como arquivo de texto',
    'data_and_storage': 'Dados e Armazenamento',
    'auto_save_messages': 'Salvar Mensagens Automaticamente',
    'automatically_save_chat': 'Salvar automaticamente o histórico do chat',
    'storage_usage': 'Uso de Armazenamento',
    'manage_chat_storage':
        'Gerenciar armazenamento do chat e arquivos em cache',
    'backup_settings': 'Configurações de Backup',
    'configure_cloud_backup': 'Configurar opções de backup na nuvem',
    'save_settings': 'Salvar Configurações',
    'reset_to_defaults': 'Restaurar Padrões',
    'chat_settings_saved': 'Configurações de chat salvas com sucesso',
    // Voice Note Player Screen
    'edit_voice_note': 'Editar Nota de Voz',
    'delete_voice_note': 'Excluir Nota de Voz',
    'public': 'Público',
    'voice_note_deleted_successfully': 'Nota de voz excluída com sucesso',
    'error_deleting_voice_note': 'Erro ao excluir nota de voz',
    'error_saving_changes': 'Erro ao salvar alterações',
    'error_updating_bookmark': 'Erro ao atualizar marcador',
    'no_next_voice_note': 'Não há próxima nota de voz',
    'no_previous_voice_note': 'Não há nota de voz anterior',
    // Voice Notes Screen
    'voice_notes': 'Notas de Voz',
    'play': 'Reproduzir',
    'bookmark': 'Marcador',
    'choose_file': 'Escolher Arquivo',
    'from_library': 'Da Biblioteca',
    'record_voice_note': 'Gravar Nota de Voz',
    'audio_library': 'Biblioteca de Áudio',
    'select_audio_category':
        'Selecione uma categoria de áudio para navegar pelo conteúdo disponível:',
    'available_audio_content': 'Conteúdo de áudio disponível:',
    'mathematics': 'Matemática',
    'physics': 'Física',
    'chemistry': 'Química',
    'downloading': 'Baixando {title}...',
    'library_title': 'Biblioteca de {category}',
    'error_picking_audio_file': 'Erro ao selecionar arquivo de áudio',
    'upload_audio_file': 'Enviar Arquivo de Áudio',
    'upload_audio_file_description':
        'Envie arquivos de áudio do seu dispositivo para criar notas de voz',
    'access_pre_recorded_lectures':
        'Acesse palestras pré-gravadas e materiais de estudo',
    'no_public_notes': 'Sem Notas Públicas',
    'share_voice_notes_publicly':
        'Compartilhe suas notas de voz publicamente para ajudar outros estudantes',
    'no_voice_notes': 'Sem Notas de Voz',
    'start_creating_voice_notes':
        'Comece a criar notas de voz para melhorar seu aprendizado',
    'delete_voice_note_confirmation':
        'Tem certeza de que deseja excluir "{title}"?',
    'voice_note_deleted': 'Nota de voz excluída com sucesso',
    'error_deleting_voice_note_generic': 'Erro ao excluir nota de voz',
    'removed_from_bookmarks': 'Removido dos marcadores',
    'added_to_bookmarks': 'Adicionado aos marcadores',
    'sharing_title': 'Compartilhando {title}',
    'editing_title': 'Editando {title}',
    'select_audio_category_description':
        'Selecione uma categoria de áudio para navegar pelo conteúdo:',
    'basic_concepts': 'Conceitos Básicos',
    'introduction_to': 'Introdução a {subject}',
    'advanced_topics': 'Tópicos Avançados',
    'complex_concepts': 'Conceitos complexos de {subject}',
    'problem_solving': 'Resolução de Problemas',
    'problem_examples': 'Exemplos de problemas de {subject}',
    'mathematics_lectures': 'Palestras de Matemática',
    'audio_lectures': '50+ palestras em áudio',
    'physics_concepts': 'Conceitos de Física',
    'concept_explanations': '30+ explicações de conceitos',
    'chemistry_reactions': 'Reações Químicas',
    'reaction_explanations': '25+ explicações de reações',
    'biology_topics': 'Tópicos de Biologia',
    'topic_discussions': '40+ discussões de tópicos',
    'no_voice_notes_yet': 'Ainda Sem Notas de Voz',
    'record_first_voice_note':
        'Grave sua primeira nota de voz para começar o aprendizado por áudio',
    'no_bookmarked_notes': 'Sem Notas Marcadas',
    'bookmark_favorite_notes':
        'Marque suas notas de voz favoritas para acessá-las rapidamente',
    'download': 'Baixar',
    'create_voice_note': 'Criar Nota de Voz',
    'preparing_voice_note': 'Preparando nota de voz...',
    'record_or_upload_audio_note':
        'Grave ou carregue uma nota de áudio, depois adicione detalhes antes de salvar.',
    'audio_recording': 'Gravação de Áudio',
    'record_new_voice_note_or_upload':
        'Grave uma nova nota de voz ou carregue um arquivo de áudio',
    'record': 'Gravar',
    'upload': 'Carregar',
    'audio_file_ready': 'Arquivo de Áudio Pronto',
    'remove_audio': 'Remover Áudio',
    'voice_note_details': 'Detalhes da Nota de Voz',
    'title': 'Título',
    'please_enter_title': 'Por favor, insira um título',
    'description_optional': 'Descrição (Opcional)',
    'voice_note_type': 'Tipo de Nota de Voz',
    'type': 'Tipo',
    'study_note': 'Nota de Estudo',
    'reminder': 'Lembrete',
    'lecture': 'Aula',
    'summary_type': 'Resumo',
    'subject': 'Matéria',
    'message': 'Mensagem',
    'tags': 'Tags',
    'tags_helper_text':
        'Adicione tags para organizar suas notas de voz (separadas por vírgula)',
    'tags_hint': 'ex., matemática, álgebra, lição de casa',
    'make_public': 'Tornar Público',
    'make_public_description':
        'Permitir que outros estudantes descubram e usem esta nota de voz',
    'save_voice_note': 'Salvar Nota de Voz',
    'please_record_or_upload_audio':
        'Por favor, grave ou carregue um arquivo de áudio',
    'voice_note_created_successfully': 'Nota de voz criada com sucesso!',
    'error_creating_voice_note': 'Erro ao criar nota de voz',
    'duration': 'Duração',
    'share_statistics': 'Compartilhar Estatísticas',
    'total_battles': 'Total de Batalhas',
    'win_rate': 'Taxa de Vitória',
    'longest_streak': 'Maior Sequência',
    'avg_accuracy': 'Precisão Média',
    'perfect_games': 'Jogos Perfeitos',
    'battle_record': 'Registro de Batalha',
    'wins': 'Vitórias',
    'losses': 'Derrotas',
    'draws': 'Empates',
    'performance_by_subject': 'Desempenho por Matéria',
    'battles': 'batalhas',
    'trends': 'Tendências',
    'win_rate_trend': 'Tendência de Vitórias',
    'accuracy_trend': 'Tendência de Precisão',
    'subject_comparison': 'Comparação de Matérias',
    'score_distribution': 'Distribuição de Pontos',
    'no_achievements_yet': 'Sem conquistas ainda',
    'play_battles_to_unlock_achievements':
        'Jogue batalhas para desbloquear conquistas!',
    'unlocked': 'Desbloqueado',
    'locked': 'Bloqueado',
    'unknown_error': 'Erro desconhecido',
    'creating_screenshot': 'Criando captura de tela...',
    'failed_to_capture_screenshot': 'Falha ao capturar tela',
    'statistics_shared_successfully':
        'Estatísticas compartilhadas com sucesso!',
    'failed_to_share': 'Falha ao compartilhar',
    'failed_to_load_statistics': 'Falha ao carregar estatísticas',
    'please_sign_in_to_view_statistics': 'Faça login para ver estatísticas',
    // Battle Replay
    'battle_replay': 'Replay da Batalha',
    'loading_replay': 'Carregando replay...',
    'error_loading_replay': 'Erro ao Carregar Replay',
    'user_not_authenticated': 'Usuário não autenticado',
    'your_time': 'Seu Tempo',
    'opponent_time': 'Tempo do Oponente',
    'points': 'Pontos',
    'show_explanation': 'Mostrar Explicação',
    'hide_explanation': 'Ocultar Explicação',
    'explanation': 'Explicação',
    'you': 'Você',
    'opp': 'Adv',
    'question_of': 'Questão {current} de {total}',

    // Pricing Page
    'premium': 'PREMIUM',
    'unlock_your_full_learning_potential':
        'Desbloqueie Todo o Seu\nPotencial de Aprendizado',
    'choose_perfect_plan':
        'Escolha o plano perfeito para sua jornada educacional',
    'no_payments_required':
        'Nenhum pagamento necessário • Acesso premium gratuito para testes',
    'seven_day_free_trial': 'Teste Grátis de 7 Dias',
    'experience_all_premium_features':
        'Experimente todas as funcionalidades premium sem risco!',
    'most_popular': 'MAIS POPULAR',
    'current': 'ATUAL',
    'month': 'mês',
    'months': 'meses',
    'without_discount': 'sem desconto',
    'subscribe': 'Assinar',
    'get_started': 'Começar',
    'start_free_trial': 'Iniciar Teste Grátis',
    'compare_features': 'Comparar Recursos',
    'frequently_asked_questions': 'Perguntas Frequentes',
    'faq_cancel_anytime': 'Posso cancelar minha assinatura a qualquer momento?',
    'faq_cancel_anytime_answer':
        'Sim, você pode cancelar sua assinatura a qualquer momento. Seu acesso continuará até o final do seu período de cobrança.',
    'faq_trial_question': 'O que acontece após o teste gratuito?',
    'faq_trial_answer':
        'Após seu teste gratuito de 7 dias, você será cobrado automaticamente, a menos que cancele antes do término do teste.',
    'faq_payment_methods': 'Quais métodos de pagamento vocês aceitam?',
    'faq_payment_methods_answer':
        'Aceitamos cartões de crédito/débito através do Stripe e dinheiro móvel através do Flutterwave.',
    'processing_payment': 'Processando pagamento...',
    'subscription_successful': 'Assinatura bem-sucedida!',
    'payment_failed': 'Pagamento falhou',
    'current_plan': 'Plano Atual',
    'subscribe_now': 'Assinar Agora',
    'all_plans_include': 'Todos os Planos Incluem',
    'ai_powered_study_assistant': 'Assistente de Estudo com IA',
    'advanced_learning_analytics': 'Análises de Aprendizado Avançadas',
    'priority_support': 'Suporte Prioritário 24/7',
    'cross_device_sync': 'Sincronização Entre Dispositivos',
    'secure_and_private': 'Seguro e Privado',
    'good_to_know': 'Bom Saber',
    'cancel_anytime': 'Cancele a qualquer momento, sem perguntas',
    'money_back_guarantee': 'Garantia de reembolso de 7 dias',
    'instant_access': 'Acesso instantâneo a todos os recursos',
    'no_hidden_fees': 'Sem taxas ou cobranças ocultas',
    'initializing_payment': 'Inicializando pagamento...',
    'creating_test_subscription': 'Criando assinatura de teste...',
    'test_access_granted': 'Acesso de Teste Concedido!',
    'testing_mode_free_premium': '🧪 Modo de Teste: Acesso Premium GRÁTIS',
    'no_charges_applied':
        'Nenhuma cobrança aplicada. Esta é uma assinatura de teste para desenvolvimento.',
    'subscription_activated': 'Sua assinatura foi ativada!',
    'plan': 'Plano',
    'amount': 'Valor',
    'expires': 'Expira',
    'full_access_to_premium_features':
        'Você agora tem acesso completo a todos os recursos premium!',
    'could_not_process_payment': 'Não conseguimos processar seu pagamento.',
    'check_payment_details':
        'Por favor, verifique seus dados de pagamento e tente novamente.',
    'activating_free_trial': 'Ativando teste grátis...',
    'free_trial_activated': 'Seu teste grátis foi ativado!',
    'trial_ends': 'O teste termina',
    'testing_mode_no_charges': 'MODO DE TESTE: Sem cobranças aplicadas',
    'coming_soon': 'Em Breve',
    'flutterwave_being_configured':
        'Pagamentos via Flutterwave estão sendo configurados.',
    'use_stripe_or_contact_support':
        'Por favor, use o Stripe por enquanto ou entre em contato com o suporte.',
    'payment_error': 'Erro de Pagamento',
    'unable_to_initialize_payment': 'Não é possível inicializar o pagamento.',
    'try_again_or_contact_support':
        'Por favor, tente novamente ou entre em contato com o suporte.',
    'secure_payments_via': 'Pagamentos seguros via',
    'free': 'GRÁTIS',
    'notification_tests': 'Testes de Notificação',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'Assistente FLAIRE AI',
    'new_conversation': 'Nova Conversa',
    'online': 'Online',
    'ask_me_anything': 'Pergunte-me qualquer coisa...',
    'message_copied_to_clipboard':
        'Mensagem copiada para a área de transferência',
    'flaire_ai_conversation': 'Conversa FLAIRE AI',
    'generating_image_with_imagen': 'Gerando imagem com Imagen 3...',
    'generating_video_with_veo': 'Gerando vídeo com Veo 2...',
    'image_generation_failed': 'Falha na geração de imagem',
    'video_generation_failed': 'Falha na geração de vídeo',
    'video_generated_successfully': 'Vídeo gerado com sucesso!',
    'generated_image': 'Imagem Gerada',
    'generated_video': 'Vídeo Gerado',
    'view': 'Ver',
    'generated_with_flaire_ai': 'Gerado com FLAIRE AI',
    'failed_to_save_image': 'Falha ao salvar imagem',
    'failed_to_save_video': 'Falha ao salvar vídeo',
    'failed_to_load_image': 'Falha ao carregar imagem',
    'send_email_via_gmail': 'Enviar E-mail via Gmail',
    'to': 'Para',
    'recipient_email': 'destinatario@exemplo.com',
    'please_fill_in_all_fields': 'Por favor, preencha todos os campos',
    'gmail_authentication_failed':
        'Falha na autenticação do Gmail. Por favor, faça login com sua conta Google.',
    'email_sent_successfully': 'E-mail enviado com sucesso!',
    'failed_to_send_email': 'Falha ao enviar e-mail',
    'show_location': 'Mostrar Localização',
    'enter_address_or_coordinates':
        'Digite um endereço, nome do local ou coordenadas (lat,long):',
    'coordinates_hint': 'ex. 37.7749,-122.4194 ou Golden Gate Bridge',
    'show': 'Mostrar',
    'ok': 'OK',
    'could_not_open_google_maps': 'Não foi possível abrir o Google Maps',
    'generating_in_background': 'Gerando',
    'in_background': 'em segundo plano...',
    'this_may_take_minutes':
        'Isso pode levar 2-10 minutos. Por favor, aguarde...',
    'progress_label': 'Progresso',
    'estimated_time_remaining': 'Tempo restante estimado',
    'welcome_ai_assistant':
        'Olá! Sou seu assistente FLAIRE AI. Posso ajudá-lo com:',
    'ai_capabilities':
        '🎨 Gerar imagens e vídeos\n🌐 Pesquisar na internet\n📧 Gerenciar seu Gmail\n🗺️ Encontrar locais no Google Maps\n🎙️ Conversas por voz',
    'how_can_i_assist': 'Como posso ajudá-lo hoje?',
  };

  // Arabic translations
  static const Map<String, String> _arabic = {
    'app_name': 'FLAIRE',
    'welcome': 'مرحباً',
    'login': 'تسجيل الدخول',
    'signup': 'التسجيل',
    'email': 'البريد الإلكتروني',
    'password': 'كلمة المرور',
    'forgot_password': 'هل نسيت كلمة المرور؟',
    'reset_password': 'إعادة تعيين كلمة المرور',
    'check_your_email': 'تحقق من بريدك الإلكتروني',
    'send_reset_link': 'إرسال رابط إعادة التعيين',
    'password_reset_description':
        'لا تقلق! أدخل عنوان بريدك الإلكتروني وسنرسل لك رابطاً لإعادة تعيين كلمة المرور.',
    'password_reset_sent_description':
        'لقد أرسلنا رابط إعادة تعيين كلمة المرور إلى عنوان بريدك الإلكتروني. يرجى التحقق من صندوق الوارد واتباع التعليمات لإعادة تعيين كلمة المرور.',
    'resend_email': 'إعادة إرسال البريد الإلكتروني',
    'remember_your_password': 'هل تتذكر كلمة المرور؟',
    'check_email_and_reset_password':
        'يرجى التحقق من بريدك الإلكتروني واتباع التعليمات لإعادة تعيين كلمة المرور.',
    'confirm_password': 'تأكيد كلمة المرور',
    'display_name': 'اسم العرض',
    'logout': 'تسجيل الخروج',
    'dashboard': 'لوحة التحكم',
    'study': 'دراسة',
    'exams': 'امتحانات',
    'review': 'مراجعة',
    'analytics': 'التحليلات',
    'chat': 'محادثة',
    'settings': 'الإعدادات',
    'profile': 'الملف الشخصي',
    'flashcards': 'البطاقات التعليمية',
    'ai_tutor': 'مدرس الذكاء الاصطناعي',
    'study_session': 'جلسة دراسية',
    'practice_quiz': 'اختبار تدريبي',
    'progress_tracking': 'تتبع التقدم',
    'achievements': 'الإنجازات',
    'leaderboard': 'لوحة المتصدرين',
    'badges': 'الشارات',
    'streak': 'السلسلة',
    'xp_points': 'نقاط الخبرة',
    'friends': 'الأصدقاء',
    'study_groups': 'مجموعات الدراسة',
    'challenges': 'التحديات',
    'invite_friends': 'دعوة الأصدقاء',
    'save': 'حفظ',
    'cancel': 'إلغاء',
    'delete': 'حذف',
    'edit': 'تعديل',
    'share': 'مشاركة',
    'send': 'إرسال',
    'next': 'التالي',
    'back': 'رجوع',
    'finish': 'إنهاء',
    'skip': 'تخطي',
    'loading': 'جارٍ التحميل...',
    'error': 'خطأ',
    'success': 'نجاح',
    'no_data_available': 'لا تتوفر بيانات',
    'try_again': 'حاول مرة أخرى',

    // Marketplace
    'marketplace': 'السوق',
    'buy_notes': 'شراء الملاحظات',
    'sell_notes': 'بيع الملاحظات',
    'my_earnings': 'أرباحي',
    'publish_note': 'نشر ملاحظة',
    'note_title': 'عنوان الملاحظة',
    'note_description': 'وصف الملاحظة',
    'price_in_lp': 'السعر بنقاط LP',
    'upload_file': 'تحميل ملف',
    'select_subject': 'اختر الموضوع',
    'trending': 'الرائج',
    'recent': 'الأحدث',
    'top_rated': 'الأعلى تقييماً',
    'my_purchases': 'مشترياتي',
    'unlock_note': 'فتح الملاحظة',
    'note_details': 'تفاصيل الملاحظة',
    'seller_info': 'معلومات البائع',
    'purchase_success': 'تمت عملية الشراء بنجاح',
    'insufficient_balance': 'رصيد غير كافٍ',

    // Common UI
    'search': 'بحث',
    'filter': 'تصفية',
    'sort': 'ترتيب',
    'apply': 'تطبيق',
    'reset': 'إعادة تعيين',
    'close': 'إغلاق',
    'confirm': 'تأكيد',
    'view_all': 'عرض الكل',
    'select_language': 'اختر اللغة',
    'language_changed': 'تم تغيير اللغة بنجاح',
    'dark_mode': 'الوضع الداكن',
    'light_mode': 'الوضع الفاتح',
    'notifications': 'الإشعارات',
    // Settings Screen
    'customize_experience': 'خصص تجربتك',
    'appearance': 'المظهر',
    'study_preferences': 'تفضيلات الدراسة',
    'study_reminders': 'تذكيرات الدراسة',
    'set_daily_reminders': 'تعيين تذكيرات يومية',
    'session_duration': 'مدة الجلسة',
    'default_session_length': 'مدة الجلسة الافتراضية',
    'sound_effects': 'المؤثرات الصوتية',
    'enable_disable_sounds': 'تفعيل/تعطيل الأصوات',
    'visual_content_preferences': 'تفضيلات المحتوى المرئي',
    'diagram_preferences': 'تفضيلات الرسوم البيانية',
    'customize_diagram_style': 'تخصيص نمط وألوان الرسوم البيانية',
    'cache_management': 'إدارة ذاكرة التخزين المؤقت',
    'view_cached_diagrams': 'عرض الرسوم البيانية المخزنة مؤقتًا',
    'marketplace_notifications': 'إشعارات السوق',
    'customize_marketplace_alerts': 'تخصيص تنبيهات السوق',
    'email_digests': 'ملخصات البريد الإلكتروني',
    'manage_email_notifications': 'إدارة ملخصات الإشعارات بالبريد',
    'privacy_security': 'الخصوصية والأمان',
    'connected_devices': 'الأجهزة المتصلة',
    'manage_devices': 'إدارة أجهزتك المسجلة',
    'privacy_policy': 'سياسة الخصوصية',
    'read_privacy_policy': 'اقرأ سياسة الخصوصية',
    'data_security': 'أمان البيانات',
    'manage_data_security': 'إدارة أمان بياناتك',
    'data_backup': 'النسخ الاحتياطي للبيانات',
    'backup_restore': 'نسخ احتياطي واستعادة البيانات',
    'support_help': 'الدعم والمساعدة',
    'help_center': 'مركز المساعدة',
    'get_help_support': 'الحصول على المساعدة والدعم',
    'send_feedback': 'إرسال ملاحظات',
    'share_thoughts': 'شاركنا أفكارك',
    'about': 'حول',
    'app_version_info': 'إصدار التطبيق ومعلوماته',
    'advanced_features': 'الميزات المتقدمة',
    'gesture_controls': 'التحكم بالإيماءات',
    'customize_gestures': 'تخصيص إيماءات السحب والنقر',
    'accessibility': 'إمكانية الوصول',
    'accessibility_options': 'قارئ الشاشة، التباين العالي، والمزيد',
    'language': 'اللغة',
    'language_translation': 'اللغة والترجمة',
    'multi_language_support': 'دعم متعدد اللغات والتعلم',
    'gamification': 'التلعيب',
    'skill_trees': 'أشجار المهارات',
    'track_progress': 'تتبع تقدمك في التعلم',
    'ai_features': 'ميزات الذكاء الاصطناعي',
    'automated_insights': 'رؤى آلية',
    'ai_generated_insights': 'رؤى تعليمية مولدة بالذكاء الاصطناعي',
    'adaptive_difficulty': 'صعوبة تكيفية',
    'auto_adjust_difficulty': 'صعوبة تعلم تتكيف تلقائيًا',
    'learning_paths': 'مسارات التعلم',
    'personalized_journeys': 'رحلات تعلم مخصصة',
    'account': 'الحساب',
    'sign_out_account': 'تسجيل الخروج من حسابك',
    'podcast': 'بودكاست',
    'home': 'الرئيسية',
    // Dashboard
    'error_loading_dashboard': 'خطأ في تحميل لوحة التحكم',
    'testing_mode': 'وضع الاختبار',
    'payments_disabled': 'المدفوعات معطلة للاختبار',
    'view_earnings': 'عرض الأرباح',
    'publish': 'نشر',
    'my_quick_stats': 'إحصائياتي السريعة',
    'total_study_time': 'إجمالي وقت الدراسة',
    'cards_reviewed': 'البطاقات المراجعة',
    'accuracy': 'الدقة',
    'current_streak': 'السلسلة الحالية',
    'days': 'أيام',
    'hours': 'ساعات',
    'minutes': 'دقائق',
    // Auth Screen
    'welcome_to_flaire': 'مرحباً بك في Flaire',
    'ai_study_companion': 'رفيقك في الدراسة المدعوم بالذكاء الاصطناعي',
    'enter_email': 'أدخل عنوان بريدك الإلكتروني',
    'enter_password': 'أدخل كلمة المرور',
    'please_enter_email': 'يرجى إدخال بريدك الإلكتروني',
    'please_enter_valid_email': 'يرجى إدخال بريد إلكتروني صالح',
    'please_enter_password': 'يرجى إدخال كلمة المرور',
    'password_min_length': 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل',
    'password_min_length_8': 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل',
    'password_must_contain':
        'يجب أن تحتوي كلمة المرور على أحرف كبيرة وأرقام ورموز خاصة',
    'remember_me': 'تذكرني',
    'sign_in': 'تسجيل الدخول',
    'or_text': 'أو',
    'continue_with_google': 'المتابعة مع Google',
    'continue_with_apple': 'المتابعة مع Apple',
    'continue_with_phone': 'المتابعة بالهاتف',
    'signing_in': 'جاري تسجيل الدخول...',
    'or_continue_with': 'أو المتابعة باستخدام',
    'dont_have_account': 'ليس لديك حساب؟ ',
    'already_have_account': 'لديك حساب بالفعل؟',
    'create_account': 'إنشاء حساب',
    'sign_in_with_google': 'تسجيل الدخول مع Google',
    'sign_in_with_apple': 'تسجيل الدخول مع Apple',
    // Signup Screen
    'join_flaire': 'انضم إلى Flaire',
    'create_account_subtitle': 'أنشئ حسابك لبدء رحلة التعلم بالذكاء الاصطناعي',
    'full_name': 'الاسم الكامل',
    'enter_full_name': 'أدخل اسمك الكامل',
    'please_enter_name': 'يرجى إدخال اسمك',
    'name_min_length': 'يجب أن يحتوي الاسم على حرفين على الأقل',
    'please_enter_valid_email_address': 'يرجى إدخال عنوان بريد إلكتروني صالح',
    'create_strong_password': 'أنشئ كلمة مرور قوية',
    'please_enter_a_password': 'يرجى إدخال كلمة المرور',
    'confirm_your_password': 'أكد كلمة المرور',
    'please_confirm_password': 'يرجى تأكيد كلمة المرور',
    'passwords_do_not_match': 'كلمات المرور غير متطابقة',
    'i_agree_to_the': 'أوافق على ',
    'terms_and_conditions': 'الشروط والأحكام',
    'and_the': ' و ',
    'agree_to_terms_error': 'يرجى الموافقة على الشروط والأحكام',
    'signing_up': 'جاري التسجيل...',
    // Email Verification Screen
    'verify_your_email': 'تحقق من بريدك الإلكتروني',
    'we_sent_verification_link': 'لقد أرسلنا رابط التحقق إلى',
    'verification_instructions':
        'يرجى النقر على الرابط في البريد الإلكتروني للتحقق من حسابك. تحقق من مجلد الرسائل غير المرغوب فيها إذا لم تره.',
    'checking_verification_status': 'جاري التحقق من الحالة...',
    'i_already_verified': 'لقد قمت بالتحقق بالفعل',
    'didnt_receive_email': 'لم تتلقَ البريد الإلكتروني؟',
    'resend_verification_email': 'إعادة إرسال بريد التحقق',
    'use_different_email': 'استخدم بريدًا إلكترونيًا مختلفًا',
    'check_spam_folder': 'تحقق من مجلد الرسائل غير المرغوب فيها',
    'email_verified_successfully': 'تم التحقق من البريد الإلكتروني بنجاح!',
    'email_not_verified_yet': 'لم يتم التحقق من البريد الإلكتروني بعد',
    'verification_email_sent': 'تم إرسال بريد التحقق',
    'failed_to_send_verification_email': 'فشل إرسال بريد التحقق',
    'please_wait_seconds': 'يرجى الانتظار {seconds} ثانية',
    'check_status_now': 'تحقق من الحالة الآن',
    'sending': 'جاري الإرسال...',
    'verification_help_text':
        '• تحقق من مجلد البريد العشوائي\n• تأكد من صحة عنوان البريد الإلكتروني\n• انتظر بضع دقائق وأعد المحاولة',
    // Phone Auth Screen
    'sign_up_with_phone': 'التسجيل بالهاتف',
    'sign_in_with_phone': 'تسجيل الدخول بالهاتف',
    'welcome_back': 'مرحبًا بعودتك',
    'enter_phone_to_get_started': 'أدخل رقم هاتفك للبدء',
    'enter_phone_to_continue': 'أدخل رقم هاتفك للمتابعة',
    'phone_number': 'رقم الهاتف',
    'please_enter_phone_number': 'يرجى إدخال رقم هاتفك',
    'phone_min_digits': 'يجب أن يتكون رقم الهاتف من 9 أرقام على الأقل',
    'agree_to_terms_conditions': 'يرجى الموافقة على الشروط والأحكام',
    'send_otp': 'إرسال رمز التحقق',
    'failed_to_send_otp': 'فشل إرسال رمز التحقق. يرجى المحاولة مرة أخرى.',
    'an_error_occurred': 'حدث خطأ. يرجى المحاولة مرة أخرى.',
    'sms_verification_code':
        'سنرسل لك رمز تحقق مكون من 6 أرقام عبر الرسائل القصيرة',
    'select_country': 'اختر الدولة',
    'search_country': 'ابحث عن دولة...',
    'no_countries_found': 'لم يتم العثور على دول',
    // OTP Verification Screen
    'verify_phone_number': 'التحقق من رقم الهاتف',
    'enter_verification_code': 'أدخل رمز التحقق',
    'we_sent_code_to': 'لقد أرسلنا رمزًا إلى {phoneNumber}',
    'please_enter_valid_6_digit_code': 'يرجى إدخال رمز صالح مكون من 6 أرقام',
    'phone_verified_successfully': 'تم التحقق من الهاتف بنجاح!',
    'invalid_otp_code': 'رمز OTP غير صالح. يرجى المحاولة مرة أخرى.',
    'verification_failed': 'فشل التحقق. يرجى المحاولة مرة أخرى.',
    'otp_resent_successfully': 'تم إعادة إرسال OTP بنجاح!',
    'failed_to_resend_otp': 'فشل إعادة إرسال OTP. يرجى المحاولة مرة أخرى.',
    'verify': 'تحقق',
    'didnt_receive_code': 'لم تستلم الرمز؟',
    'resend_code_in': 'إعادة إرسال الرمز خلال {seconds} ثانية',
    'resend': 'إعادة الإرسال',
    'change_phone_number': 'تغيير رقم الهاتف',
    'otp_tips': 'نصائح:',
    'otp_help_text':
        '• تأكد من وجود اتصال شبكة مستقر\n• تحقق من صندوق الرسائل النصية للرمز\n• تنتهي صلاحية الرمز خلال 10 دقائق',
    // Two-Factor Verification Screen
    'two_factor_authentication': 'المصادقة الثنائية',
    'enter_backup_code': 'أدخل رمز النسخ الاحتياطي',
    'backup_code_description': 'أدخل أحد رموز النسخ الاحتياطي للتحقق من هويتك.',
    'totp_code_description': 'أدخل الرمز المكون من 6 أرقام من تطبيق المصادقة.',
    'please_enter_backup_code': 'يرجى إدخال رمز النسخ الاحتياطي',
    'please_enter_complete_6_digit_code': 'يرجى إدخال رمز كامل مكون من 6 أرقام',
    'use_authenticator_app_code_instead':
        'استخدم رمز تطبيق المصادقة بدلاً من ذلك',
    'use_backup_code_instead': 'استخدم رمز النسخ الاحتياطي بدلاً من ذلك',
    'need_help': 'هل تحتاج مساعدة؟',
    'backup_code_help_text':
        'رموز النسخ الاحتياطي هي رموز مكونة من 8 أرقام تم تقديمها عند تمكين المصادقة الثنائية. يمكن استخدام كل رمز مرة واحدة فقط.',
    'totp_code_help_text':
        'افتح تطبيق المصادقة (Google Authenticator أو Authy وما إلى ذلك) وأدخل الرمز المكون من 6 أرقام المعروض لـ FLAIRE.',
    'an_error_occurred_please_try_again': 'حدث خطأ. يرجى المحاولة مرة أخرى.',
    // Age Gate Screen
    'verify_your_age': 'تحقق من عمرك',
    'we_care_about_your_safety': 'نحن نهتم بسلامتك',
    'how_old_are_you': 'كم عمرك؟',
    'coppa_compliance':
        'للامتثال لقوانين حماية الأطفال (COPPA)، نحتاج إلى معرفة عمرك.',
    'select_your_birthday': 'اختر تاريخ ميلادك',
    'your_privacy': 'خصوصيتك',
    'privacy_birthday_info':
        '• نستخدم تاريخ ميلادك فقط للتحقق من عمرك\n• تاريخ ميلادك خاص وآمن\n• يحتاج المستخدمون الذين تقل أعمارهم عن 13 عامًا إلى إذن الوالدين',
    'continue_button': 'متابعة',
    // Study Screen
    'quick_start': 'البدء السريع',
    'quick_start_description':
        'ابدأ جلسة دراسة مع بطاقات تعليمية مولدة بالذكاء الاصطناعي مصممة خصيصًا لأسلوب تعلمك.',
    'start_study_session': 'بدء جلسة الدراسة',
    'study_subjects': 'مواد الدراسة',
    'no_study_materials': 'لا توجد مواد دراسية',
    'upload_documents_prompt': 'ارفع المستندات لإنشاء جلسات دراسة مخصصة',
    'upload_document': 'رفع مستند',
    'recent_sessions': 'الجلسات الأخيرة',
    'select_study_subject': 'اختر مادة الدراسة',
    'no_courses_available': 'لا توجد دورات متاحة. يرجى رفع مستند أولاً.',
    'chapters': 'فصول',
    'failed_to_start_session': 'فشل في بدء جلسة الدراسة',
    // Marketplace
    'my_wishlist': 'قائمة أمنياتي',
    'my_unlocked_notes': 'ملاحظاتي المفتوحة',
    'shopping_cart': 'سلة التسوق',
    'browse': 'تصفح',
    'trending_hot': 'رائج 🔥',
    'search_marketplace': 'ابحث عن ملاحظات، مجموعات...',
    'all_types': 'الكل',
    'notes': 'ملاحظات',
    'decks': 'مجموعات',
    'advanced_filters': 'فلاتر متقدمة',
    'clear_filters': 'مسح الفلاتر',
    'no_items_found': 'لم يتم العثور على عناصر',
    'try_different_filters': 'حاول تعديل الفلاتر',
    // Review Screen
    'review_failed_questions': 'مراجعة الأسئلة الخاطئة',
    'no_failed_questions': 'لا توجد أسئلة خاطئة',
    'no_failed_questions_message':
        'عمل رائع! لم تخطئ في أي سؤال بعد. استمر هكذا!',
    'take_practice_exam': 'خوض اختبار تدريبي',
    'review_at_least_one': 'يرجى مراجعة سؤال واحد على الأقل قبل الإنهاء',
    'review_completed': 'اكتملت المراجعة! راجعت {count} سؤال.',
    'failed_to_complete_review': 'فشل في إكمال المراجعة',
    // Profile Screen
    'study_statistics': 'إحصائيات الدراسة',
    'study_streak': 'سلسلة الدراسة',
    'total_xp': 'إجمالي XP',
    'cards_studied': 'البطاقات المدروسة',
    'exams_taken': 'الاختبارات المؤداة',
    'quick_actions': 'إجراءات سريعة',
    'study_stats': 'إحصائيات الدراسة',
    'battle_statistics': 'إحصائيات المعركة',
    'privacy_settings': 'إعدادات الخصوصية',
    'help_support': 'المساعدة والدعم',
    'help_and_support': 'المساعدة والدعم',
    'faq': 'الأسئلة الشائعة',
    'guides': 'أدلة',
    'contact': 'اتصل بنا',
    'get_in_touch': 'تواصل معنا',
    'email_support': 'الدعم عبر البريد الإلكتروني',
    'live_chat': 'الدردشة المباشرة',
    'community_forum': 'منتدى المجتمع',
    'submit_support_ticket': 'إرسال تذكرة دعم',
    'rate_flaire': 'تقييم Flaire',
    'app_information': 'معلومات التطبيق',
    'sign_out': 'تسجيل الخروج',
    'failed_to_load_profile': 'فشل في تحميل الملف الشخصي',
    'please_try_again_later': 'يرجى المحاولة مرة أخرى لاحقاً',
    'are_you_sure_sign_out': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
    // Chat Screen
    'message_copied': 'تم نسخ الرسالة إلى الحافظة',
    'clear_chat': 'مسح المحادثة',
    'clear_chat_confirm':
        'هل أنت متأكد أنك تريد مسح جميع الرسائل؟ لا يمكن التراجع عن هذا الإجراء.',
    'clear': 'مسح',
    'attach_file': 'إرفاق ملف',
    'gallery': 'المعرض',
    'camera': 'الكاميرا',
    'document': 'مستند',
    'voice_note': 'رسالة صوتية',
    'export_chat': 'تصدير المحادثة',
    'export_as_text': 'تصدير كنص',
    'save_as_text': 'حفظ المحادثة كملف نصي',
    'export_as_pdf': 'تصدير كـ PDF',
    'save_as_pdf': 'حفظ المحادثة كمستند PDF',
    'share_chat': 'مشاركة المحادثة',
    'share_via_other': 'مشاركة المحادثة عبر تطبيقات أخرى',
    'voice_recording': 'تسجيل صوتي',
    'recording_paused': 'التسجيل متوقف مؤقتاً',
    'recording': 'جاري التسجيل...',
    'tap_to_start_recording': 'اضغط لبدء التسجيل',
    'start_recording': 'بدء التسجيل',
    'voice_message_sent': 'تم إرسال الرسالة الصوتية!',
    'pdf_exported_success': 'تم تصدير PDF بنجاح!',
    'no_messages_to_export': 'لا توجد رسائل للتصدير',
    'microphone_permission_required': 'إذن الميكروفون مطلوب للتسجيل الصوتي',
    // Exams Screen
    'practice': 'تمرين',
    'upcoming': 'القادمة',
    'history': 'السجل',
    'quick_practice': 'تمرين سريع',
    'quick_practice_description':
        'قم بإجراء اختبار تدريبي لاختبار معرفتك وتحسين مهاراتك.',
    'generate_practice_exam': 'إنشاء اختبار تدريبي',
    'subject_based_exams': 'اختبارات حسب المادة',
    'upload_documents_to_create': 'ارفع المستندات لإنشاء اختبارات حسب المادة',
    'no_upcoming_exams': 'لا توجد اختبارات قادمة',
    'generate_exams_to_improve': 'أنشئ اختبارات تدريبية لتحسين مهاراتك',
    'no_exam_history': 'لا يوجد سجل اختبارات',
    'take_first_exam': 'أجرِ اختبارك الأول لرؤية تقدمك هنا',
    'take_practice_exam_button': 'إجراء اختبار تدريبي',
    'failed_to_generate_exam': 'فشل في إنشاء اختبار تدريبي',
    'failed_to_start_exam': 'فشل في بدء الاختبار',
    // Analytics Screen
    'overview': 'نظرة عامة',
    'performance': 'الأداء',
    'insights': 'رؤى',
    'study_recommendations': 'توصيات الدراسة',
    'goal_progress': 'تقدم الأهداف',
    // Onboarding Screen
    'personalize_your_learning': 'دعنا نخصص تعلمك',
    'answer_questions_for_study_plan':
        'أجب عن هذه الأسئلة لإنشاء خطة دراستك المثالية',
    'question': 'سؤال',
    'create_profile': 'إنشاء ملف شخصي',
    'please_sign_in_to_continue': 'يرجى تسجيل الدخول للمتابعة',
    'creating_your_learning_profile': 'جاري إنشاء ملف التعلم الخاص بك',
    'ai_analyzing_responses': 'الذكاء الاصطناعي يحلل إجاباتك...',
    // Splash Screen
    'ai_powered_study_platform': 'منصة دراسة مدعومة بالذكاء الاصطناعي',
    'version': 'الإصدار',
    // Notification Settings
    'notification_settings_saved': 'تم حفظ إعدادات الإشعارات بنجاح!',
    'error_saving_settings': 'خطأ في حفظ الإعدادات',
    // Documents Screen
    'documents': 'المستندات',
    'quick_upload': 'رفع سريع',
    'quick_upload_description':
        'ارفع المستندات لإنشاء مواد دراسية مخصصة ودورات.',
    'more_options': 'المزيد من الخيارات',
    'recent_uploads': 'التحميلات الأخيرة',
    'my_courses': 'دوراتي',
    'no_documents_yet': 'لا توجد مستندات بعد',
    'upload_first_document':
        'ارفع مستندك الأول للبدء في إنشاء مواد دراسية مخصصة',
    'upload_options': 'خيارات الرفع',
    'take_photo': 'التقاط صورة',
    'capture_document_with_camera': 'التقاط مستند بالكاميرا',
    'choose_from_gallery': 'اختيار من المعرض',
    'select_from_device_storage': 'اختيار من تخزين الجهاز',
    'upload_from_cloud': 'الرفع من السحابة',
    'import_from_cloud_services': 'استيراد من Google Drive، Dropbox',

    // Document Upload Screen
    'upload_documents_enhance_learning':
        'ارفع المستندات لتعزيز تعلمك. الصيغ المدعومة أدناه.',
    'no_subjects_found': 'لم يتم العثور على مواد. أنشئ مادة أولاً.',
    'refresh': 'تحديث',
    'select_subject_for_document': 'اختر مادة لهذا المستند',
    'upload_instructions': 'تعليمات الرفع',
    'upload_instructions_description':
        'ارفع موادك الدراسية لإنشاء بطاقات تعليمية مخصصة واختبارات تدريبية وجلسات دراسية.',
    'supported_formats': 'الصيغ المدعومة',
    'pdf': 'PDF',
    'portable_document_format': 'صيغة المستند المحمول',
    'docx': 'DOCX',
    'microsoft_word': 'Microsoft Word',
    'txt': 'TXT',
    'plain_text': 'نص عادي',
    'md': 'MD',
    'markdown': 'Markdown',
    'upload_tips': 'نصائح الرفع',
    'upload_tip_1': '• استخدم مستندات واضحة وعالية الجودة لاستخراج نص أفضل',
    'upload_tip_2': '• نظم المحتوى بالعناوين والنقاط',
    'upload_tip_3': '• احتفظ بحجم الملف أقل من 10 ميجابايت لمعالجة أسرع',
    'upload_tip_4': '• تأكد من أن النص قابل للتحديد (وليس صور ممسوحة ضوئياً)',
    'please_select_subject': 'يرجى اختيار مادة لهذا المستند',
    'user_not_logged_in': 'المستخدم غير مسجل الدخول',
    'preparing_upload': 'جارٍ تحضير الرفع...',
    'uploading_file': 'جارٍ رفع الملف...',
    'processing_document': 'جارٍ معالجة المستند...',
    'extracting_text_generating_flashcards':
        'جارٍ استخراج النص وإنشاء البطاقات التعليمية...',
    'processing_complete': 'اكتملت المعالجة!',
    'document_uploaded_successfully':
        'تم رفع المستند وحفظ {count} بطاقة تعليمية بنجاح!',
    'upload_failed': 'فشل الرفع',

    // Flashcard Preview Screen
    'review_flashcards': 'مراجعة البطاقات التعليمية',
    'delete_selected': 'حذف المحدد',
    'select_cards': 'اختيار البطاقات',
    'generated_from': 'تم إنشاؤه من: {name}',
    'total_cards': 'إجمالي البطاقات',
    'selected': 'محدد',
    'topics': 'المواضيع',
    'no_question': 'لا يوجد سؤال',
    'no_answer': 'لا توجد إجابة',
    'difficulty': 'الصعوبة',
    'very_easy': 'سهل جداً',
    'easy': 'سهل',
    'medium': 'متوسط',
    'hard': 'صعب',
    'very_hard': 'صعب جداً',
    'no_flashcards_to_review': 'لا توجد بطاقات للمراجعة',
    'go_back': 'رجوع',
    'discard_all': 'تجاهل الكل',
    'save_cards_count': 'حفظ {count} بطاقات',
    'saving': 'جارٍ الحفظ...',
    'delete_flashcard': 'حذف البطاقة التعليمية',
    'confirm_delete_flashcard':
        'هل أنت متأكد أنك تريد حذف هذه البطاقة التعليمية؟',
    'flashcard_deleted': 'تم حذف البطاقة التعليمية',
    'delete_selected_cards': 'حذف البطاقات المحددة',
    'confirm_delete_multiple_flashcards':
        'هل أنت متأكد أنك تريد حذف {count} بطاقة(بطاقات)؟',
    'discard_all_flashcards': 'تجاهل جميع البطاقات التعليمية',
    'confirm_discard_all':
        'هل أنت متأكد أنك تريد تجاهل جميع البطاقات التعليمية المُنشأة؟ لا يمكن التراجع عن هذا الإجراء.',
    'discard': 'تجاهل',
    'no_flashcards_to_save': 'لا توجد بطاقات للحفظ',
    'general': 'عام',
    'error_saving_flashcards': 'خطأ في حفظ البطاقات التعليمية: {error}',
    'deck_created': 'تم إنشاء المجموعة!',
    'publish_to_marketplace': 'نشر في السوق',
    'publish_to_marketplace_question': 'هل ترغب في نشر "{name}" في السوق؟',
    'maybe_later': 'ربما لاحقاً',
    'flashcard_deck_generated': 'مجموعة بطاقات تعليمية تم إنشاؤها من "{name}"',
    'edit_flashcard': 'تعديل البطاقة التعليمية',
    'enter_question': 'أدخل السؤال',
    'enter_answer': 'أدخل الإجابة',
    'topic': 'الموضوع',
    'enter_topic': 'أدخل الموضوع',
    'flashcard_updated': 'تم تحديث البطاقة التعليمية',
    // Chat Settings Screen
    'chat_settings': 'إعدادات الدردشة',
    'customize_chat_experience': 'خصص تجربة الدردشة الخاصة بك بإعدادات مخصصة',
    'sound_notifications': 'إشعارات صوتية',
    'play_sound_when_receiving': 'تشغيل صوت عند استلام الرسائل',
    'vibration': 'الاهتزاز',
    'vibrate_when_receiving': 'الاهتزاز عند استلام الرسائل',
    'typing_indicator': 'مؤشر الكتابة',
    'show_when_ai_typing': 'إظهار عندما يكتب الذكاء الاصطناعي',
    'display': 'العرض',
    'use_dark_theme_for_chat': 'استخدام المظهر الداكن للدردشة',
    'font_size': 'حجم الخط',
    'extra_large': 'كبير جداً',
    'privacy': 'الخصوصية',
    'read_receipts': 'تأكيدات القراءة',
    'show_when_messages_read': 'إظهار عند قراءة الرسائل',
    'clear_chat_history': 'مسح سجل الدردشة',
    'delete_all_chat_messages': 'حذف جميع رسائل ومحادثات الدردشة',
    'export_chat_data': 'تصدير بيانات الدردشة',
    'download_chat_history': 'تحميل سجل الدردشة كملف نصي',
    'data_and_storage': 'البيانات والتخزين',
    'auto_save_messages': 'حفظ الرسائل تلقائياً',
    'automatically_save_chat': 'حفظ سجل الدردشة تلقائياً',
    'storage_usage': 'استخدام التخزين',
    'manage_chat_storage': 'إدارة تخزين الدردشة والملفات المؤقتة',
    'backup_settings': 'إعدادات النسخ الاحتياطي',
    'configure_cloud_backup': 'تكوين خيارات النسخ الاحتياطي السحابي',
    'save_settings': 'حفظ الإعدادات',
    'reset_to_defaults': 'إعادة التعيين إلى الافتراضي',
    'chat_settings_saved': 'تم حفظ إعدادات الدردشة بنجاح',
    // Voice Note Player Screen
    'edit_voice_note': 'تعديل الملاحظة الصوتية',
    'delete_voice_note': 'حذف الملاحظة الصوتية',
    'public': 'عام',
    'voice_note_deleted_successfully': 'تم حذف الملاحظة الصوتية بنجاح',
    'error_deleting_voice_note': 'خطأ في حذف الملاحظة الصوتية',
    'error_saving_changes': 'خطأ في حفظ التغييرات',
    'error_updating_bookmark': 'خطأ في تحديث الإشارة المرجعية',
    'no_next_voice_note': 'لا توجد ملاحظة صوتية تالية',
    'no_previous_voice_note': 'لا توجد ملاحظة صوتية سابقة',
    // Voice Notes Screen
    'voice_notes': 'الملاحظات الصوتية',
    'play': 'تشغيل',
    'bookmark': 'إشارة مرجعية',
    'choose_file': 'اختيار ملف',
    'from_library': 'من المكتبة',
    'record_voice_note': 'تسجيل ملاحظة صوتية',
    'audio_library': 'مكتبة الصوت',
    'select_audio_category': 'حدد فئة صوتية لتصفح المحتوى المتاح:',
    'available_audio_content': 'المحتوى الصوتي المتاح:',
    'mathematics': 'الرياضيات',
    'physics': 'الفيزياء',
    'chemistry': 'الكيمياء',
    'downloading': 'جاري تحميل {title}...',
    'library_title': 'مكتبة {category}',
    'error_picking_audio_file': 'خطأ في اختيار ملف الصوت',
    'upload_audio_file': 'رفع ملف صوتي',
    'upload_audio_file_description':
        'ارفع ملفات صوتية من جهازك لإنشاء ملاحظات صوتية',
    'access_pre_recorded_lectures':
        'الوصول إلى المحاضرات المسجلة مسبقاً ومواد الدراسة',
    'no_public_notes': 'لا توجد ملاحظات عامة',
    'share_voice_notes_publicly':
        'شارك ملاحظاتك الصوتية علنياً لمساعدة الطلاب الآخرين',
    'no_voice_notes': 'لا توجد ملاحظات صوتية',
    'start_creating_voice_notes': 'ابدأ في إنشاء ملاحظات صوتية لتحسين تعلمك',
    'delete_voice_note_confirmation': 'هل أنت متأكد أنك تريد حذف "{title}"؟',
    'voice_note_deleted': 'تم حذف الملاحظة الصوتية بنجاح',
    'error_deleting_voice_note_generic': 'خطأ في حذف الملاحظة الصوتية',
    'removed_from_bookmarks': 'تمت الإزالة من الإشارات المرجعية',
    'added_to_bookmarks': 'تمت الإضافة إلى الإشارات المرجعية',
    'sharing_title': 'مشاركة {title}',
    'editing_title': 'تعديل {title}',
    'select_audio_category_description': 'حدد فئة صوتية لتصفح المحتوى:',
    'basic_concepts': 'المفاهيم الأساسية',
    'introduction_to': 'مقدمة في {subject}',
    'advanced_topics': 'مواضيع متقدمة',
    'complex_concepts': 'مفاهيم {subject} المعقدة',
    'problem_solving': 'حل المشكلات',
    'problem_examples': 'أمثلة على مشاكل {subject}',
    'mathematics_lectures': 'محاضرات الرياضيات',
    'audio_lectures': '50+ محاضرة صوتية',
    'physics_concepts': 'مفاهيم الفيزياء',
    'concept_explanations': '30+ شرح للمفاهيم',
    'chemistry_reactions': 'التفاعلات الكيميائية',
    'reaction_explanations': '25+ شرح للتفاعلات',
    'biology_topics': 'مواضيع الأحياء',
    'topic_discussions': '40+ مناقشة للمواضيع',
    'no_voice_notes_yet': 'لا توجد ملاحظات صوتية بعد',
    'record_first_voice_note': 'سجل أول ملاحظة صوتية لك لبدء التعلم الصوتي',
    'no_bookmarked_notes': 'لا توجد ملاحظات مرجعية',
    'bookmark_favorite_notes':
        'ضع إشارة مرجعية على ملاحظاتك الصوتية المفضلة للوصول السريع',
    'download': 'تنزيل',
    'create_voice_note': 'إنشاء ملاحظة صوتية',
    'preparing_voice_note': 'جارٍ تحضير الملاحظة الصوتية...',
    'record_or_upload_audio_note':
        'سجل أو ارفع ملاحظة صوتية، ثم أضف التفاصيل قبل الحفظ.',
    'audio_recording': 'تسجيل صوتي',
    'record_new_voice_note_or_upload':
        'سجل ملاحظة صوتية جديدة أو ارفع ملف صوتي',
    'record': 'تسجيل',
    'upload': 'رفع',
    'audio_file_ready': 'ملف الصوت جاهز',
    'remove_audio': 'إزالة الصوت',
    'voice_note_details': 'تفاصيل الملاحظة الصوتية',
    'title': 'العنوان',
    'please_enter_title': 'يرجى إدخال عنوان',
    'description_optional': 'الوصف (اختياري)',
    'voice_note_type': 'نوع الملاحظة الصوتية',
    'type': 'النوع',
    'study_note': 'ملاحظة دراسية',
    'reminder': 'تذكير',
    'lecture': 'محاضرة',
    'summary_type': 'ملخص',
    'subject': 'المادة',
    'message': 'رسالة',
    'tags': 'العلامات',
    'tags_helper_text': 'أضف علامات لتنظيم ملاحظاتك الصوتية (مفصولة بفاصلة)',
    'tags_hint': 'مثال: رياضيات، جبر، واجب منزلي',
    'make_public': 'اجعله عاماً',
    'make_public_description':
        'السماح للطلاب الآخرين باكتشاف واستخدام هذه الملاحظة الصوتية',
    'save_voice_note': 'حفظ الملاحظة الصوتية',
    'please_record_or_upload_audio': 'يرجى تسجيل أو رفع ملف صوتي',
    'voice_note_created_successfully': 'تم إنشاء الملاحظة الصوتية بنجاح!',
    'error_creating_voice_note': 'خطأ في إنشاء الملاحظة الصوتية',
    'duration': 'المدة',
    'share_statistics': 'مشاركة الإحصائيات',
    'total_battles': 'إجمالي المعارك',
    'win_rate': 'معدل الفوز',
    'longest_streak': 'أطول سلسلة',
    'avg_accuracy': 'متوسط الدقة',
    'perfect_games': 'ألعاب مثالية',
    'battle_record': 'سجل المعركة',
    'wins': 'انتصارات',
    'losses': 'خسائر',
    'draws': 'تعادلات',
    'performance_by_subject': 'الأداء حسب المادة',
    'battles': 'معارك',
    'trends': 'الاتجاهات',
    'win_rate_trend': 'اتجاه معدل الفوز',
    'accuracy_trend': 'اتجاه الدقة',
    'subject_comparison': 'مقارنة المواد',
    'score_distribution': 'توزيع النقاط',
    'no_achievements_yet': 'لا توجد إنجازات بعد',
    'play_battles_to_unlock_achievements': 'العب المعارك لفتح الإنجازات!',
    'unlocked': 'مفتوح',
    'locked': 'مقفل',
    'unknown_error': 'خطأ غير معروف',
    'creating_screenshot': 'جاري إنشاء لقطة الشاشة...',
    'failed_to_capture_screenshot': 'فشل في التقاط الشاشة',
    'statistics_shared_successfully': 'تمت مشاركة الإحصائيات بنجاح!',
    'failed_to_share': 'فشل في المشاركة',
    'failed_to_load_statistics': 'فشل في تحميل الإحصائيات',
    'please_sign_in_to_view_statistics': 'يرجى تسجيل الدخول لعرض الإحصائيات',
    // Battle Replay
    'battle_replay': 'إعادة المعركة',
    'loading_replay': 'جاري تحميل الإعادة...',
    'error_loading_replay': 'خطأ في تحميل الإعادة',
    'user_not_authenticated': 'المستخدم غير مصادق',
    'your_time': 'وقتك',
    'opponent_time': 'وقت الخصم',
    'points': 'نقاط',
    'show_explanation': 'عرض الشرح',
    'hide_explanation': 'إخفاء الشرح',
    'explanation': 'الشرح',
    'you': 'أنت',
    'opp': 'خصم',
    'question_of': 'السؤال {current} من {total}',

    // Pricing Page
    'premium': 'مميز',
    'unlock_your_full_learning_potential':
        'أطلق العنان لإمكاناتك\nالتعليمية الكاملة',
    'choose_perfect_plan': 'اختر الخطة المثالية لرحلتك التعليمية',
    'no_payments_required': 'لا يلزم دفع • وصول مميز مجاني للاختبار',
    'seven_day_free_trial': 'تجربة مجانية لمدة 7 أيام',
    'experience_all_premium_features': 'جرب جميع الميزات المميزة بدون مخاطر!',
    'most_popular': 'الأكثر شعبية',
    'current': 'الحالي',
    'month': 'شهر',
    'months': 'أشهر',
    'without_discount': 'بدون خصم',
    'subscribe': 'اشترك',
    'get_started': 'ابدأ الآن',
    'start_free_trial': 'ابدأ التجربة المجانية',
    'compare_features': 'قارن الميزات',
    'frequently_asked_questions': 'الأسئلة الشائعة',
    'faq_cancel_anytime': 'هل يمكنني إلغاء اشتراكي في أي وقت؟',
    'faq_cancel_anytime_answer':
        'نعم، يمكنك إلغاء اشتراكك في أي وقت. سيستمر وصولك حتى نهاية فترة الفوترة الخاصة بك.',
    'faq_trial_question': 'ماذا يحدث بعد انتهاء الفترة التجريبية المجانية؟',
    'faq_trial_answer':
        'بعد انتهاء فترة التجربة المجانية لمدة 7 أيام، سيتم تحصيل الرسوم منك تلقائيًا ما لم تقم بالإلغاء قبل انتهاء الفترة التجريبية.',
    'faq_payment_methods': 'ما هي طرق الدفع التي تقبلونها؟',
    'faq_payment_methods_answer':
        'نقبل بطاقات الائتمان/الخصم عبر Stripe والأموال المحمولة عبر Flutterwave.',
    'processing_payment': 'جاري معالجة الدفع...',
    'subscription_successful': 'تم الاشتراك بنجاح!',
    'payment_failed': 'فشل الدفع',
    'current_plan': 'الخطة الحالية',
    'subscribe_now': 'اشترك الآن',
    'all_plans_include': 'جميع الخطط تشمل',
    'ai_powered_study_assistant': 'مساعد دراسة مدعوم بالذكاء الاصطناعي',
    'advanced_learning_analytics': 'تحليلات تعلم متقدمة',
    'priority_support': 'دعم ذو أولوية على مدار الساعة',
    'cross_device_sync': 'مزامنة عبر الأجهزة',
    'secure_and_private': 'آمن وخاص',
    'good_to_know': 'من الجيد معرفته',
    'cancel_anytime': 'إلغاء في أي وقت، بدون أسئلة',
    'money_back_guarantee': 'ضمان استرداد الأموال لمدة 7 أيام',
    'instant_access': 'وصول فوري لجميع الميزات',
    'no_hidden_fees': 'لا رسوم أو تكاليف مخفية',
    'initializing_payment': 'جاري تهيئة الدفع...',
    'creating_test_subscription': 'جاري إنشاء اشتراك تجريبي...',
    'test_access_granted': 'تم منح الوصول التجريبي!',
    'testing_mode_free_premium': '🧪 وضع الاختبار: وصول مميز مجاني',
    'no_charges_applied': 'لم يتم تطبيق أي رسوم. هذا اشتراك تجريبي للتطوير.',
    'subscription_activated': 'تم تفعيل اشتراكك!',
    'plan': 'الخطة',
    'amount': 'المبلغ',
    'expires': 'ينتهي',
    'full_access_to_premium_features':
        'لديك الآن وصول كامل لجميع الميزات المميزة!',
    'could_not_process_payment': 'لم نتمكن من معالجة دفعتك.',
    'check_payment_details': 'يرجى التحقق من تفاصيل الدفع والمحاولة مرة أخرى.',
    'activating_free_trial': 'جاري تفعيل التجربة المجانية...',
    'free_trial_activated': 'تم تفعيل تجربتك المجانية!',
    'trial_ends': 'تنتهي التجربة',
    'testing_mode_no_charges': 'وضع الاختبار: لم يتم تطبيق أي رسوم',
    'coming_soon': 'قريباً',
    'flutterwave_being_configured': 'جاري تكوين مدفوعات Flutterwave.',
    'use_stripe_or_contact_support':
        'يرجى استخدام Stripe حالياً أو الاتصال بالدعم.',
    'payment_error': 'خطأ في الدفع',
    'unable_to_initialize_payment': 'غير قادر على تهيئة الدفع.',
    'try_again_or_contact_support': 'يرجى المحاولة مرة أخرى أو الاتصال بالدعم.',
    'secure_payments_via': 'مدفوعات آمنة عبر',
    'free': 'مجاني',
    'notification_tests': 'اختبارات الإشعارات',
    // Premium AI Chat Screen
    'flaire_ai_assistant': 'مساعد FLAIRE AI',
    'new_conversation': 'محادثة جديدة',
    'online': 'متصل',
    'ask_me_anything': 'اسألني أي شيء...',
    'message_copied_to_clipboard': 'تم نسخ الرسالة إلى الحافظة',
    'flaire_ai_conversation': 'محادثة FLAIRE AI',
    'generating_image_with_imagen': 'جاري توليد الصورة باستخدام Imagen 3...',
    'generating_video_with_veo': 'جاري توليد الفيديو باستخدام Veo 2...',
    'image_generation_failed': 'فشل توليد الصورة',
    'video_generation_failed': 'فشل توليد الفيديو',
    'video_generated_successfully': 'تم توليد الفيديو بنجاح!',
    'generated_image': 'صورة مولدة',
    'generated_video': 'فيديو مولد',
    'view': 'عرض',
    'generated_with_flaire_ai': 'تم التوليد بواسطة FLAIRE AI',
    'failed_to_save_image': 'فشل حفظ الصورة',
    'failed_to_save_video': 'فشل حفظ الفيديو',
    'failed_to_load_image': 'فشل تحميل الصورة',
    'send_email_via_gmail': 'إرسال بريد إلكتروني عبر Gmail',
    'to': 'إلى',
    'recipient_email': 'recipient@example.com',
    'please_fill_in_all_fields': 'يرجى ملء جميع الحقول',
    'gmail_authentication_failed':
        'فشل مصادقة Gmail. يرجى تسجيل الدخول بحساب Google الخاص بك.',
    'email_sent_successfully': 'تم إرسال البريد الإلكتروني بنجاح!',
    'failed_to_send_email': 'فشل إرسال البريد الإلكتروني',
    'show_location': 'عرض الموقع',
    'enter_address_or_coordinates':
        'أدخل عنواناً أو اسم مكان أو إحداثيات (خط العرض، خط الطول):',
    'coordinates_hint': 'مثال: 37.7749,-122.4194 أو جسر البوابة الذهبية',
    'show': 'عرض',
    'ok': 'موافق',
    'could_not_open_google_maps': 'تعذر فتح خرائط Google',
    'generating_in_background': 'جاري التوليد',
    'in_background': 'في الخلفية...',
    'this_may_take_minutes': 'قد يستغرق هذا 2-10 دقائق. يرجى الانتظار...',
    'progress_label': 'التقدم',
    'estimated_time_remaining': 'الوقت المتبقي المقدر',
    'welcome_ai_assistant': 'مرحباً! أنا مساعدك FLAIRE AI. يمكنني مساعدتك في:',
    'ai_capabilities':
        '🎨 توليد الصور والفيديوهات\n🌐 البحث في الإنترنت\n📧 إدارة Gmail الخاص بك\n🗺️ البحث عن مواقع على خرائط Google\n🎙️ المحادثات الصوتية',
    'how_can_i_assist': 'كيف يمكنني مساعدتك اليوم؟',
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales
        .any((l) => l.languageCode == locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
