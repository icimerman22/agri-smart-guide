import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import '../../../app/routes.dart';
import '../domain/auth_error_messages.dart';
import '../domain/auth_service.dart';
import '../domain/auth_validators.dart';
import 'auth_keys.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        await widget.authService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } on AuthException catch (e) {
        if (!mounted) return;
        setState(() {
          _errorMessage = AuthErrorMessages.login(e.code, message: e.message);
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Neočekivana pogreška. Pokušajte ponovno.';
        });
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Agri Smart Guide - Prijava'),
      body: Padding(
        padding: AppSpace.page,
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Dobrodošli!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpace.xl),

                  if (_errorMessage != null) ...[
                    FormErrorMessage(_errorMessage!),
                    const SizedBox(height: AppSpace.lg),
                  ],

                  AppTextField(
                    key: AuthKeys.loginEmail,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    labelText: 'E-mail adresa',
                    icon: Icons.email,
                    validator: AuthValidators.email,
                  ),
                  const SizedBox(height: AppSpace.lg),

                  AppTextField(
                    key: AuthKeys.loginPassword,
                    controller: _passwordController,
                    obscureText: true,
                    labelText: 'Lozinka',
                    icon: Icons.lock,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Molimo unesite lozinku.';
                      }
                      if (value.length < 6) {
                        return 'Lozinka mora imati najmanje 6 znakova.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpace.xl),

                  AppButton(
                    key: AuthKeys.loginSubmit,
                    text: 'Prijavi se',
                    loading: _isLoading,
                    onPressed: _isLoading ? null : _handleLogin,
                  ),
                  const SizedBox(height: AppSpace.lg),

                  TextButton(
                    key: AuthKeys.goToRegister,
                    onPressed: _isLoading
                        ? null
                        : () {
                            Navigator.pushReplacementNamed(
                              context,
                              AppRoutes.register,
                            );
                          },
                    child: const Text('Nemate račun? Registrirajte se'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
