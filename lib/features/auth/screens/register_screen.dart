import 'package:app_volei/core/services/auth_service.dart'; // Atualizado
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isPasswordStrong(String password) {
    if (password.length < 8) return false;
    if (!password.contains(RegExp(r'[A-Z]'))) return false;
    if (!password.contains(RegExp(r'[a-z]'))) return false;
    if (!password.contains(RegExp(r'[0-9]'))) return false;
    return true;
  }

  Future<void> _signUp() async {
    // Validação inicial dos campos
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Por favor, preencha todos os campos.');
      return;
    }
    if (!_isPasswordStrong(_passwordController.text)) {
      setState(() {
        _errorMessage =
            'A senha deve ter no mínimo 8 caracteres, incluindo uma letra maiúscula, uma minúscula e um número.';
      });
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() => _errorMessage = 'As senhas não coincidem.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _authService.signUpWithEmailAndPassword(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      // --- CORREÇÃO AQUI ---
      // Agora, após o sucesso, fechamos este ecrã.
      // O AuthWrapper irá detetar o novo utilizador e navegar para o ecrã principal.
      if (mounted) {
        Navigator.of(context).pop();
      }
      // --- FIM DA CORREÇÃO ---

    } on FirebaseAuthException catch (e) {
      String tempErrorMessage;
      if (e.code == 'invalid-email') {
        tempErrorMessage = 'O formato do e-mail é inválido.';
      } else if (e.code == 'email-already-in-use') {
        tempErrorMessage = 'Este e-mail já está em uso por outra conta.';
      } else {
        tempErrorMessage = 'Ocorreu um erro ao criar a conta.';
      }

      if (mounted) {
        setState(() {
          _errorMessage = tempErrorMessage;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Ocorreu um erro inesperado.';
          _isLoading = false;
        });
      }
    }
  }

  InputDecoration _buildInputDecoration(String hintText, Color colorScheme) {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
      hintText: hintText,
      hintStyle: TextStyle(color: colorScheme.withOpacity(0.9)),
      filled: true,
      fillColor: colorScheme.withOpacity(0.2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        backgroundColor: corPrincipal,
        iconTheme: const IconThemeData(color: corBranca),
        title: const Text(
          'Criar sua Conta',
          style: TextStyle(
            color: corBranca,
            fontSize: 20,
            fontWeight: FontWeight.w100,
          ),
        ),
        elevation: 4.0,
      ),
      backgroundColor: corBranca,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 10),
              const Text('Nome',
                  style: TextStyle(
                      color: corSecundaria, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8.0),
              TextField(
                controller: _nameController,
                decoration: _buildInputDecoration('Seu nome', corSecundaria),
              ),
              const SizedBox(height: 20.0),
              const Text('Email',
                  style: TextStyle(
                      color: corSecundaria, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8.0),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration:
                    _buildInputDecoration('seu@email.com', corSecundaria),
              ),
              const SizedBox(height: 20.0),
              const Text('Senha',
                  style: TextStyle(
                      color: corSecundaria, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8.0),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration:
                    _buildInputDecoration('Crie uma senha', corSecundaria),
              ),
              const SizedBox(height: 20.0),
              const Text('Confirmar Senha',
                  style: TextStyle(
                      color: corSecundaria, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8.0),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration:
                    _buildInputDecoration('Repita sua senha', corSecundaria),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 32.0),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                onPressed: _isLoading ? null : _signUp,
                child: _isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3),
                      )
                    : const Text('Cadastrar',
                        style: TextStyle(fontSize: 18, color: corBranca)),
              ),
              const SizedBox(height: 16.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Já tem uma conta?',
                      style: TextStyle(color: corSecundaria)),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text('Faça login',
                        style: TextStyle(
                            color: corPrincipal, fontWeight: FontWeight.bold)),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}