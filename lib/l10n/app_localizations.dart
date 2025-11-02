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
