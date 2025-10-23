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

  // English translations
  static const Map<String, String> _english = {
    'app_name': 'FLAIRE',
    'welcome': 'Welcome',
    'login': 'Login',
    'signup': 'Sign Up',
    'email': 'Email',
    'password': 'Password',
    'forgot_password': 'Forgot Password?',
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
