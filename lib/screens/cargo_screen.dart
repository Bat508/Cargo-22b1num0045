import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_rules.dart';
import '../core/validators.dart';
import '../provider/cargo_provider.dart';

class CargoInputData {
  CargoInputData({required this.code, this.weight});
  final String code;
  final double? weight;
}

class CargoScreen extends StatefulWidget {
  const CargoScreen({super.key, required this.username});

  final String username;

  @override
  State<CargoScreen> createState() => _CargoScreenState();
}

class _CargoScreenState extends State<CargoScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CargoProvider>().load(widget.username);
      }
    });
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Dialog for entering tracking code and optional weight.
  /// When [isEditing] is true, tracking code cannot be modified.
  Future<CargoInputData?> _askCargoDetails({
    String? initialCode,
    double? initialWeight,
    bool isEditing = false,
  }) {
    final formKey = GlobalKey<FormState>();
    var code = initialCode ?? '';
    var weightStr = initialWeight != null ? initialWeight.toString() : '';

    return showDialog<CargoInputData>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEditing ? 'Жин засах (${initialCode ?? ''})' : 'Ачаа нэмэх'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: code,
                  readOnly: isEditing,
                  enabled: !isEditing,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Трак код',
                    hintText: 'AB12345678',
                    helperText: isEditing
                        ? 'Трак кодыг засах боломжгүй'
                        : '8–20 урттай латин үсэг, тоо',
                    border: const OutlineInputBorder(),
                  ),
                  validator: isEditing ? null : Validators.trackingCode,
                  onSaved: (value) {
                    if (!isEditing) {
                      code = value!.trim().toUpperCase();
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: weightStr,
                  autofocus: isEditing,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Жин (кг)',
                    hintText: '0.5',
                    helperText: 'кг-аар оруулна уу',
                    border: OutlineInputBorder(),
                    suffixText: 'кг',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Жингээ оруулна уу';
                    }
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Зөв жин оруулна уу (0-ээс их тоо)';
                    }
                    return null;
                  },
                  onSaved: (value) => weightStr = value?.trim() ?? '',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Цуцлах'),
          ),
          FilledButton(
            onPressed: () {
              final form = formKey.currentState!;
              if (!form.validate()) return;
              form.save();
              final parsedWeight = double.tryParse(weightStr);
              Navigator.pop(
                dialogContext,
                CargoInputData(code: code, weight: parsedWeight),
              );
            },
            child: const Text('Хадгалах'),
          ),
        ],
      ),
    );
  }

  Future<void> _setCargoWeight(
      CargoProvider provider, Map<String, Object?> cargo) async {
    final formKey = GlobalKey<FormState>();
    var weightStr = cargo['weight'] != null ? cargo['weight'].toString() : '';

    final weight = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${cargo['code']} — Жин оруулах'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: TextFormField(
              initialValue: weightStr,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Жин (кг)',
                hintText: '1.5',
                border: OutlineInputBorder(),
                suffixText: 'кг',
              ),
              validator: (value) {
                final parsed = double.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed <= 0) {
                  return 'Зөв жин оруулна уу (0-ээс их тоо)';
                }
                return null;
              },
              onSaved: (value) => weightStr = value!.trim(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Цуцлах'),
          ),
          FilledButton(
            onPressed: () {
              final form = formKey.currentState!;
              if (!form.validate()) return;
              form.save();
              Navigator.pop(dialogContext, double.parse(weightStr));
            },
            child: const Text('Хадгалах'),
          ),
        ],
      ),
    );

    if (!mounted || weight == null) return;
    final message = await provider.setCargoWeight(cargo['id'] as int, weight);
    _message(message ?? 'Жин шинэчлэгдлээ');
  }

  Future<void> _addCargo(CargoProvider provider) async {
    final input = await _askCargoDetails(isEditing: false);
    if (!mounted || input == null) return;
    final message = await provider.addCargo(input.code, weight: input.weight);
    _message(message ?? 'Ачаа нэмэгдлээ');
  }

  Future<void> _editCargo(
      CargoProvider provider, Map<String, Object?> cargo) async {
    final existingWeight = cargo['weight'] is num
        ? (cargo['weight'] as num).toDouble()
        : null;
    final input = await _askCargoDetails(
      initialCode: cargo['code'] as String,
      initialWeight: existingWeight,
      isEditing: true,
    );
    if (!mounted || input == null) return;
    final message = await provider.editCargo(
      cargo['id'] as int,
      cargo['code'] as String,
      weight: input.weight,
    );
    _message(message ?? 'Жин шинэчлэгдлээ');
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
              onPressed: () => provider.load(widget.username),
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
                  tooltip: 'Жин засах',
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
                  ),
                  DataCell(Text(status.label)),
                  DataCell(Text('${cargo['weight'] ?? '—'} кг')),
                  DataCell(Text('${cargo['price'] ?? '—'} ₮')),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Жин засах',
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
