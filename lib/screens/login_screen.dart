import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../core/validators.dart';
import '../provider/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.register = false});
  final bool register;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    if (widget.register) {
      final success = await auth.register(_name.text, _phone.text, _password.text);
      if (!mounted || !success) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Бүртгэл амжилттай. Нэвтэрнэ үү.')),
      );
      context.go('/login');
    } else {
      await auth.login(_phone.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.local_shipping_rounded, size: 72,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 16),
                    Text('Cargo', textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineLarge),
                    Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    if (widget.register) ...[
                      TextFormField(
                        controller: _name,
                        enabled: !auth.busy,
                        decoration: const InputDecoration(labelText: 'Нэр', border: OutlineInputBorder()),
                        validator: (v) => Validators.requiredText(v, 'Нэрээ оруулна уу'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _phone,
                      enabled: !auth.busy,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Утас', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()),
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      enabled: !auth.busy,
                      obscureText: _obscure,
                      onFieldSubmitted: (_) { if (!auth.busy) _submit(); },
                      decoration: InputDecoration(
                        labelText: 'Нууц үг', border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: Validators.password,
                    ),
                    if (auth.error != null) ...[
                      const SizedBox(height: 12),
                      Text(auth.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: auth.busy ? null : _submit,
                      child: auth.busy ? const SizedBox(
                        height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2),
                      ) : Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх'),
                    ),
                    TextButton(
                      onPressed: auth.busy ? null : () => context.go(widget.register ? '/login' : '/register'),
                      child: Text(widget.register ? 'Нэвтрэх хэсэг рүү' : 'Шинээр бүртгүүлэх'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
