// Constantes de l'application AgriDigitale
class AppConstants {
  // Obfuscation de l'URL du serveur pour empêcher l'extraction statique de chaînes (reverse engineering)
  static const int _kXorMask = 0x5C;
  static const List<int> _rawBaseUrl = [
    52, 40, 40, 44, 47, 102, 115, 115, 61, 59, 46, 53, 56, 53, 59, 53, 40, 61, 48, 57, 113, 49, 51, 62, 53, 48, 57, 114, 51, 50, 46, 57, 50, 56, 57, 46, 114, 63, 51, 49, 115, 61, 44, 53
  ];
  static const List<int> _rawOrigin = [
    52, 40, 40, 44, 47, 102, 115, 115, 61, 59, 46, 53, 56, 53, 59, 53, 40, 61, 48, 57, 113, 49, 51, 62, 53, 48, 57, 114, 51, 50, 46, 57, 50, 56, 57, 46, 114, 63, 51, 49
  ];

  static String _deobfuscate(List<int> bytes) {
    return String.fromCharCodes(bytes.map((b) => b ^ _kXorMask));
  }

  /// URL de base de l'API (/api inclus) masquée dynamiquement
  static String get baseUrl => _deobfuscate(_rawBaseUrl);

  /// Origine racine du serveur (sans /api) masquée dynamiquement
  static String get serverOrigin => _deobfuscate(_rawOrigin);

  /// Politique de confidentialité servie par le backend
  static String get urlConfidentialite => '$serverOrigin/politique-de-confidentialite';

  /// Fiche de l'application sur Google Play (partage et notation)
  static const String urlPlayStore = 'https://play.google.com/store/apps/details?id=com.agridigitale.app';

  static const Duration timeoutDuration = Duration(seconds: 10);
 
  // Clés de stockage
  static const String jwtTokenKey = 'jwt_token';
  static const String themeModeKey = 'theme_mode';

  // Messages d'erreur
  static const String invalidEmail = 'E-mail invalide';
  static const String weakPassword = 'Minimum 6 caractères';
  static const String requiredField = 'Champ obligatoire';
  static const String loginError = 'E-mail ou mot de passe incorrect';
  static const String registerError = 'Cet e-mail est déjà utilisé';

  // Routes de l'API
  static const String apiAuthRegister = '/auth/inscription';
  static const String apiAuthLogin = '/auth/connexion';
  static const String apiAuthForgotPassword = '/auth/forgot-password';
  static const String apiAuthResetPassword = '/auth/reset-password';
  static const String apiAuthSendOtp = '/auth/send-otp';
  static const String apiAuthVerifyOtp = '/auth/verify-otp';
  static const String apiAuthDeleteAccount = '/auth/supprimer-compte';

  // Configuration de l'application
  static const String appName = 'AgriDigitale';
  static const String appTitle = 'AgriDigitale';
}