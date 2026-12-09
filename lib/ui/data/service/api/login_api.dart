import 'package:controle_de_gastos_app/ui/core/configs/dio/configs.dart';
import 'package:controle_de_gastos_app/ui/data/model/login.dart';
import 'package:controle_de_gastos_app/ui/data/model/user.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/routes/app_routes.dart';
import '../../../core/utils/utils.dart';

class LoginApi {

BuildContext? _context;

LoginApi(BuildContext context){
  _context = context;
}

  Future<bool> login(String username, String password, bool isChecked) async {

    final configs = await Configs.create();
    String userBase64 = Utils.base64EncodeString(username);
    String passwordBase64 = Utils.base64EncodeString(password);
    try{
        var response = await configs.dio.post("/login", data: {
          "username": userBase64,
          "password": passwordBase64
        });
        if(response.statusCode == 200){
          Login login = Login.fromJson(response.data);

            // Salvar Sessão
            if(login.token != null){
              await Utils.salvarToken(login.token ?? "");
              if(isChecked){
                login.user?.username = username;
                login.user?.password = password;
                await Utils.salvarUser(login.user as User);
                await Utils.salvarManterConectado(isChecked);
              }else{
                await Utils.removerUser();
              }
              Navigator.pushNamed(_context!, AppRoutes.home);
            return true;
          }
        }
      }catch(error){
        Utils.showDefaultSnackbar(_context!,'''Erro: ${Utils.textoDinamico(inicio: 0, qtdCaracters: 20, value: error.toString())}''');
        return false;
      }
    return true;
  }

Future<void> loginGoogle(String idToken, bool manterConectado) async {
  final context = _context!;
  final configs = await Configs.create();
  final response = await configs.dio.post(
    '/login/google',
    data: {'idToken': idToken},
  );

  if (response.statusCode != 200) {
    throw StateError('Login Google recusado pela API.');
  }

  final login = Login.fromJson(response.data);
  final token = login.token;
  final user = login.user;
  if (token == null || token.isEmpty || user == null) {
    throw StateError('Resposta de login incompleta.');
  }

  if (manterConectado) {
    user.password = null;
    await Utils.salvarUser(user);
  } else {
    await Utils.removerUser();
  }
  await Utils.salvarManterConectado(manterConectado);
  await Utils.salvarToken(token);

  if (context.mounted) {
    Navigator.pushNamed(context, AppRoutes.home);
  }
}
}