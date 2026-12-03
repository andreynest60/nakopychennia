import 'package:flutter/material.dart' hide Category, Summary;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../ui.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _signUp = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Введи пошту.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Пароль має бути щонайменше 6 символів.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (_signUp) {
        final res = await auth.signUp(email: email, password: password);
        if (res.session == null) {
          setState(() => _error = 'Акаунт створено. Якщо прийшов лист, підтвердь пошту й увійди.');
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (e) {
      setState(() => _error = _translate(e.message));
    } catch (e) {
      setState(() => _error = 'Не вдалося з’єднатися. Перевір інтернет.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _translate(String m) {
    final l = m.toLowerCase();
    if (l.contains('invalid login')) return 'Неправильна пошта або пароль.';
    if (l.contains('already registered')) return 'Такий акаунт уже існує. Спробуй увійти.';
    if (l.contains('email not confirmed')) return 'Пошту ще не підтверджено.';
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.savings_outlined, size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Накопичення', textAlign: TextAlign.center, style: serif(34, color: context.fg)),
                  const SizedBox(height: 4),
                  Text(
                    'Твої гроші на всіх пристроях',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Пошта', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(labelText: 'Пароль', border: OutlineInputBorder()),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                    ),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _busy
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_signUp ? 'Створити акаунт' : 'Увійти'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() {
                      _signUp = !_signUp;
                      _error = null;
                    }),
                    child: Text(_signUp ? 'Вже маю акаунт' : 'Створити новий акаунт'),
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
