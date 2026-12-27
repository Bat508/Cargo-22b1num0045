import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_rules.dart';
import '../provider/admin_provider.dart';
import '../provider/auth_provider.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  void _message(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _weight(BuildContext context, AdminProvider provider, Map<String, Object?> cargo) async {
    final form = GlobalKey<FormState>();
    var weight = (cargo['weight'] as num?)?.toDouble();
    var input = weight?.toString() ?? '';
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("${cargo['code']} — Жин"),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: input,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Жин (кг)', suffixText: 'кг'),
                  onChanged: (value) => setState(() {
                    input = value;
                    weight = double.tryParse(value.trim());
                  }),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    return parsed == null || !CargoRules.validWeight(parsed)
                        ? '0-ээс их, 1000 кг хүртэл' : null;
                  },
                ),
                const SizedBox(height: 12),
                Text('Тариф: ${CargoRules.tariff} ₮/кг'),
                Text('Үнэ: ${weight != null && CargoRules.validWeight(weight!) ? CargoRules.calculatePrice(weight!, CargoRules.tariff) : '—'} ₮'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Цуцлах')),
            FilledButton(onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialogContext, weight);
            }, child: const Text('Хадгалах')),
          ],
        ),
      ),
    );
    if (!context.mounted || result == null) return;
    final error = await provider.setWeight(cargo['id'] as int, result);
    if (context.mounted) _message(context, error ?? 'Жин, үнэ хадгалагдлаа');
  }

  Future<void> _advance(BuildContext context, AdminProvider provider, Map<String, Object?> cargo) async {
    final status = CargoStatus.fromName(cargo['status'] as String);
    final next = status.next;
    if (next == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Төлөв өөрчлөх'),
        content: Text('${status.label} → ${next.label}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Цуцлах')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Батлах')),
        ],
      ),
    );
    if (!context.mounted || yes != true) return;
    final error = await provider.advance(cargo['id'] as int);
    if (context.mounted) _message(context, error ?? 'Төлөв шинэчлэгдлээ');
  }

  void _history(BuildContext context, AdminProvider provider, Map<String, Object?> cargo) {
    final future = provider.history(cargo['id'] as int);
    showDialog<void>(context: context, builder: (context) => AlertDialog(
      title: Text("${cargo['code']} — Түүх"),
      content: SingleChildScrollView(child: FutureBuilder<List<Map<String, Object?>>>(
        future: future,
        builder: (_, snapshot) {
          if (snapshot.hasError) return const Text('Түүх уншихад алдаа гарлаа');
          if (!snapshot.hasData) return const CircularProgressIndicator();
          return Column(mainAxisSize: MainAxisSize.min, children: [
            for (final row in snapshot.data!)
              ListTile(title: Text(CargoStatus.fromName(row['status'] as String).label),
                subtitle: Text(DateTime.parse(row['changedAt'] as String).toLocal().toString())),
          ]);
        },
      )),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Хаах'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Админ хяналтын самбар'),
        actions: [
          IconButton(tooltip: 'Шинэчлэх', onPressed: provider.loading || provider.saving ? null : provider.load, icon: const Icon(Icons.refresh)),
          IconButton(tooltip: 'Гарах', onPressed: auth.busy || provider.saving ? null : () async {
            await auth.logout();
            if (context.mounted && auth.error != null) _message(context, auth.error!);
          }, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search), labelText: 'Трак код эсвэл эзний утас',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: provider.setQuery,
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  ChoiceChip(
                    label: Text('Бүгд (${provider.total})'), selected: provider.filter == null,
                    onSelected: (_) => provider.setFilter(null),
                  ),
                  for (final status in CargoStatus.values)
                    ChoiceChip(
                      label: Text('${status.label} (${provider.count(status)})'),
                      selected: provider.filter == status,
                      onSelected: (_) => provider.setFilter(status),
                    ),
                ]),
              ],
            ),
          ),
          if (provider.loading || provider.saving)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (provider.error != null)
            Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(provider.error!),
              TextButton(onPressed: provider.load, child: const Text('Дахин оролдох')),
            ])))
          else if (provider.cargos.isEmpty)
            const Expanded(child: Center(child: Text('Ачаа олдсонгүй')))
          else
            Expanded(child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: provider.cargos.length,
              itemBuilder: (context, index) {
                final cargo = provider.cargos[index];
                final status = CargoStatus.fromName(cargo['status'] as String);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cargo['code'] as String, style: Theme.of(context).textTheme.titleMedium),
                        Text("${cargo['ownerName']} · ${cargo['ownerPhone']}"),
                        if ((cargo['description'] as String? ?? '').isNotEmpty) Text(cargo['description'] as String),
                        Text(status.label),
                        Text("Жин: ${cargo['weight'] ?? '—'} кг · Үнэ: ${cargo['price'] ?? '—'} ₮"),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: [
                          if (CargoRules.canSetWeight(status))
                            OutlinedButton(onPressed: () => _weight(context, provider, cargo), child: const Text('Жин бүртгэх')),
                          if (status.next != null)
                            FilledButton(onPressed: () => _advance(context, provider, cargo), child: Text(status.next!.label)),
                          TextButton(onPressed: () => _history(context, provider, cargo), child: const Text('Түүх')),
                        ]),
                      ],
                    ),
                  ),
                );
              },
            )),
        ],
      ),
    );
  }
}
