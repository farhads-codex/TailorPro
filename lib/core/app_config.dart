/// Build-time configuration. The Firebase key is passed by the build (GitHub secret FIREBASE_API_KEY),
/// so it is not stored in the public repository. Firebase keys are not passwords: the rules and sign-in protect the data.
class AppConfig {
  static const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: 'tailorpro-5a31b');
  static const int pinIterations = 150000;
}
