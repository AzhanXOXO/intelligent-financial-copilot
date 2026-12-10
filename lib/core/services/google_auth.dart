import 'package:google_sign_in/google_sign_in.dart';

import '../api/api_client.dart';

/// Shows Google's account chooser and returns an ID token for the server, or
/// null when the user closes the chooser.
typedef GoogleIdToken = Future<String?> Function(String serverClientId);

/// The real Google sign-in (Android Credential Manager).
Future<String?> googleIdToken(String serverClientId) async {
  final google = GoogleSignIn.instance;
  if (_initializedFor != serverClientId) {
    // initialize may only run once per app start.
    if (_initializedFor != null) {
      throw const ApiException('Restart the app to use the new Google setup.');
    }
    await google.initialize(serverClientId: serverClientId);
    _initializedFor = serverClientId;
  }
  try {
    final account = await google.authenticate();
    final token = account.authentication.idToken;
    // The app keeps its own session; forget the Google one so the account
    // chooser appears again next time.
    await google.signOut();
    if (token == null) {
      throw const ApiException('Google sign-in failed. Please try again.');
    }
    return token;
  } on GoogleSignInException catch (e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return null;
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        throw const ApiException(
          'Google sign-in is not set up correctly for this app.',
        );
      default:
        throw const ApiException('Google sign-in failed. Please try again.');
    }
  }
}

String? _initializedFor;
