import 'package:flutter/material.dart';

import '../../../core/utils/utils.dart';
import '../../../data/model/user.dart';
import '../../../data/service/api/login_api.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginViewModel extends ChangeNotifier {

  final formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();
  static Future<void>? _googleInit;

  bool isLoading = false;
  bool isHomologacao = false;
  bool manterConectado = false;
  bool obscured = true;

  String email = "";
  String senha = "";

  Future<void> init(BuildContext context) async {
    await loadUser();
    await loadAmbiente();
    await loadConectado();

    notifyListeners();
  }

  Future<void> loadAmbiente() async {
    bool isProd = await Utils.getIsProd();

    isHomologacao = !isProd;
    notifyListeners();
  }

  Future<void> loadUser() async {
    User? user = await Utils.recuperarUser();

    if (user != null) {
      email = user.username ?? "";
      senha = user.password ?? "";

      emailController.text = email;
      passwordController.text = senha;
    }

    notifyListeners();
  }

  Future<void> loadConectado() async {
    manterConectado =
    await Utils.recuperarManterConectado();

    notifyListeners();
  }

  void toggleObscured() {
    obscured = !obscured;
    notifyListeners();
  }

  void changeManterConectado(bool value) {
    manterConectado = value;
    notifyListeners();
  }

  void changeEmail(String value) {
    email = value;
  }

  void changePassword(String value) {
    senha = value;
  }

  Future<void> login(BuildContext context) async {

    if (!formKey.currentState!.validate()) {
      return;
    }

    isLoading = true;
    notifyListeners();

    await LoginApi(context)
        .login(email, senha, manterConectado);

    isLoading = false;
    notifyListeners();
  }

  void changeAmbiente(bool value) {
    isHomologacao = value;
    notifyListeners();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    emailFocus.dispose();
    passwordFocus.dispose();

    super.dispose();
  }


  Future<void> loginGoogle(BuildContext context) async {
    if (isLoading) return;

    isLoading = true;
    notifyListeners();

    try {
      const clientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
      final google = GoogleSignIn.instance;

      await (_googleInit ??= google.initialize(
        serverClientId: clientId.isEmpty ? null : clientId,
      ));

      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (!context.mounted) return;

      if (idToken == null || idToken.isEmpty) {
        Utils.showDefaultSnackbar(context, 'O Google não retornou o token de login.');
        return;
      }

      await LoginApi(context).loginGoogle(idToken, manterConectado);
    } on GoogleSignInException catch (error) {
      if (context.mounted && error.code != GoogleSignInExceptionCode.canceled) {
        Utils.showDefaultSnackbar(context, 'Não foi possível entrar com o Google.');
      }
    } catch (_) {
      if (context.mounted) {
        Utils.showDefaultSnackbar(context, 'Não foi possível concluir o login.');
      }
    } finally {
      isLoading = false;
      if (context.mounted) notifyListeners();
    }
  }
}
