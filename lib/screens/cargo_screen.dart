import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_rules.dart';
import '../core/validators.dart';
import '../provider/cargo_provider.dart';

class CargoInputData {
  CargoInputData({required this.code, required this.description});
  final String code;
  final String description;
}

class CargoScreen extends StatefulWidget {
  const CargoScreen({super.key, required this.ownerId});

  final int ownerId;

  @override
  State<CargoScreen> createState() => _CargoScreenState();
}

class _CargoScreenState extends State<CargoScreen> {
  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<CargoInputData?> _askCargoDetails({Map<String, Object?>? cargo}) {
    final formKey = GlobalKey<FormState>();
    var code = cargo?['code'] as String? ?? '';
    var description = cargo?['description'] as String? ?? '';
    return showDialog<CargoInputData>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(cargo == null ? 'Ачаа нэмэх' : 'Ачаа засах'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Трак код'),
                  validator: Validators.trackingCode,
                  onSaved: (value) => code = value!.trim().toUpperCase(),
                ),
                TextFormField(
                  initialValue: description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Барааны тайлбар'),
                  validator: (value) => Validators.requiredText(value, 'Тайлбар оруулна уу'),
                  onSaved: (value) => description = value!.trim(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Цуцлах')),
          FilledButton(
            onPressed: () {
              final form = formKey.currentState!;
              if (!form.validate()) return;
              form.save();
              Navigator.pop(dialogContext, CargoInputData(code: code, description: description));
            },
            child: const Text('Хадгалах'),
          ),
        ],
      ),
    );
  }

  Future<void> _addCargo(CargoProvider provider) async {
    final input = await _askCargoDetails();
    if (!mounted || input == null) return;
    final message = await provider.addCargo(input.code, description: input.description);
    _message(message ?? 'Ачаа нэмэгдлээ');
  }

  Future<void> _editCargo(CargoProvider provider, Map<String, Object?> cargo) async {
    final input = await _askCargoDetails(cargo: cargo);
    if (!mounted || input == null) return;
    final message = await provider.editCargo(cargo['id'] as int, input.code,
        description: input.description);
    _message(message ?? 'Ачаа шинэчлэгдлээ');
  }

  Future<void> _details(CargoProvider provider, Map<String, Object?> cargo) async {
    final history = provider.history(cargo['id'] as int);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cargo['code'] as String),
        content: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(cargo['description'] as String? ?? ''),
            Text("Жин: ${cargo['weight'] ?? '—'} кг"),
            Text("Үнэ: ${cargo['price'] ?? '—'} ₮"),
            const SizedBox(height: 12),
            const Text('Төлөвийн түүх'),
            FutureBuilder<List<Map<String, Object?>>>(
              future: history,
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Text('Түүх уншихад алдаа гарлаа');
                if (!snapshot.hasData) return const CircularProgressIndicator();
                return Column(children: [
                  for (final row in snapshot.data!)
                    ListTile(
                      title: Text(CargoStatus.fromName(row['status'] as String).label),
                      subtitle: Text(DateTime.parse(row['changedAt'] as String).toLocal().toString()),
                    ),
                ]);
              },
            ),
          ],
        )),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Хаах'))],
      ),
    );
  }

  Future<void> _deleteCargo(
      CargoProvider provider, Map<String, Object?> cargo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ачаа устгах'),
        content: Text('${cargo['code']} кодтой ачааг устгах уу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Цуцлах'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    final message = await provider.deleteCargo(cargo['id'] as int);
    _message(message ?? 'Ачаа устгагдлаа');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ачаа'),
        actions: [
          IconButton(
            tooltip:
                provider.isTableView ? 'Жагсаалтаар харах' : 'Хүснэгтээр харах',
            icon: Icon(
                provider.isTableView ? Icons.view_list : Icons.table_chart),
            onPressed: () => provider.toggleTableView(),
          ),
          IconButton(
            tooltip: 'Дахин унших',
            onPressed:
                provider.loading || provider.saving ? null : provider.reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.ready ? () => _addCargo(provider) : null,
        tooltip: 'Ачаа нэмэх',
        child: const Icon(Icons.add),
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(CargoProvider provider) {
    if (provider.loading || provider.saving) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(provider.error!, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => provider.load(widget.ownerId),
              child: const Text('Дахин оролдох'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Summary Grid cards showing Total Cargos, Total Weight, Total Price
        _buildTopSummaryGrid(provider),

        // Header controls (Add button + List/Table SegmentedButton toggle)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Ачааны жагсаалт (${provider.cargos.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),

        Expanded(
          child: provider.cargos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_shipping_outlined, size: 64),
                      const SizedBox(height: 12),
                      const Text('Ачаа хоосон байна'),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed:
                            provider.ready ? () => _addCargo(provider) : null,
                        icon: const Icon(Icons.add),
                        label: const Text('Ачаа нэмэх'),
                      ),
                    ],
                  ),
                )
              : (provider.isTableView
                  ? _buildTableView(provider)
                  : _buildListView(provider)),
        ),
      ],
    );
  }

  Widget _buildTopSummaryGrid(CargoProvider provider) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.local_shipping_outlined,
                            size: 18, color: colorScheme.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Нийт ачаа',
                            style: Theme.of(context).textTheme.labelSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${provider.cargos.length}',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListView(CargoProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      itemCount: provider.cargos.length,
      itemBuilder: (context, index) {
        final cargo = provider.cargos[index];
        final status = CargoStatus.fromName(cargo['status'] as String);
        final canEdit = provider.ready && CargoRules.canEditOrDelete(status);

        return Card(
          child: ListTile(
            onTap: () => _details(provider, cargo),
            leading: const Icon(Icons.local_shipping_outlined),
            title: Text(cargo['code'] as String),
            subtitle: Text(
              '${status.label}\n'
              'Жин: ${cargo['weight'] ?? '—'} кг · Үнэ: ${cargo['price'] ?? '—'} ₮',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Засах',
                  onPressed:
                      canEdit ? () => _editCargo(provider, cargo) : null,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Устгах',
                  onPressed:
                      canEdit ? () => _deleteCargo(provider, cargo) : null,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTableView(CargoProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Card(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Трак код')),
              DataColumn(label: Text('Төлөв')),
              DataColumn(label: Text('Жин')),
              DataColumn(label: Text('Үнэ')),
              DataColumn(label: Text('Үйлдэл')),
            ],
            rows: provider.cargos.map((cargo) {
              final status = CargoStatus.fromName(cargo['status'] as String);
              final canEdit = provider.ready && CargoRules.canEditOrDelete(status);
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      cargo['code'] as String,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _details(provider, cargo),
                  ),
                  DataCell(Text(status.label)),
                  DataCell(Text('${cargo['weight'] ?? '—'} кг')),
                  DataCell(Text('${cargo['price'] ?? '—'} ₮')),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Засах',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: canEdit
                              ? () => _editCargo(provider, cargo)
                              : null,
                        ),
                        IconButton(
                          tooltip: 'Устгах',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: canEdit
                              ? () => _deleteCargo(provider, cargo)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
