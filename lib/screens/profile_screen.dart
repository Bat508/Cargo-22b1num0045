import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../provider/auth_provider.dart';
import '../provider/settings_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Профайл')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: const Icon(Icons.person, size: 52),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    auth.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auth.phone,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Харанхуй горим'),
              subtitle: const Text('Аппын өнгөний загварыг сольно'),
              value: settings.isDark,
              onChanged: (value) => settings.setDarkMode(value),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout_outlined),
              title: const Text('Гарах'),
              onTap: auth.busy ? null : () async {
                final settingsProvider = context.read<SettingsProvider>();
                await auth.logout();
                await settingsProvider.reset();
                if (!context.mounted) return;
                if (auth.error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.error!)));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
