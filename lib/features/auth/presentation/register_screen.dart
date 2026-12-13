import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import '../../../app/routes.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../domain/auth_error_messages.dart';
import '../domain/auth_service.dart';
import '../domain/auth_validators.dart';
import 'auth_keys.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_isLoading) return;
    // Nakon prvog pokušaja polja se provjeravaju dok korisnik tipka,
    // pa poruka greške nestane čim ispravi unos.
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Firebase nakon uspješne registracije korisnika odmah i prijavi.
      await widget.authService.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = AuthErrorMessages.registration(e.code));
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = AuthErrorMessages.registration(''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToLogin() {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AppTopBar(title: 'Agri Smart Guide - Registracija'),
      body: Padding(
        padding: AppSpace.page,
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Izradite račun',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  if (_errorMessage != null) ...[
                    FormErrorMessage(_errorMessage!),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  AppTextField(
                    key: AuthKeys.registerEmail,
                    controller: _emailController,
                    labelText: 'E-mail adresa',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthValidators.email,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  AppTextField(
                    key: AuthKeys.registerPassword,
                    controller: _passwordController,
                    labelText: 'Lozinka',
                    icon: Icons.lock,
                    obscureText: true,
                    validator: AuthValidators.password,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  AppTextField(
                    key: AuthKeys.registerConfirmPassword,
                    controller: _confirmPasswordController,
                    labelText: 'Potvrda lozinke',
                    icon: Icons.lock_outline,
                    obscureText: true,
                    validator: (value) => AuthValidators.confirmPassword(
                      value,
                      _passwordController.text,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  AppButton(
                    key: AuthKeys.registerSubmit,
                    text: _isLoading
                        ? 'Registracija u tijeku...'
                        : 'Registriraj se',
                    onPressed: _isLoading ? null : _handleRegister,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  TextButton(
                    key: AuthKeys.goToLogin,
                    onPressed: _isLoading ? null : _goToLogin,
                    child: const Text('Već imate račun? Prijavite se'),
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
