import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/material_profile.dart';
import '../models/printer_profile.dart';
import '../models/rate_settings.dart';
import '../services/settings_store.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SettingsStore>();
    final c = store.rates.currencySymbol;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // --- Materials ---
              _sectionHeader(context, 'Materials', onAdd: () {
                _editMaterial(context, store, null);
              }),
              for (var i = 0; i < store.materials.length; i++)
                _materialTile(context, store, i, c),
              const SizedBox(height: 24),

              // --- Printers ---
              _sectionHeader(context, 'Printers', onAdd: () {
                _editPrinter(context, store, null);
              }),
              for (var i = 0; i < store.printers.length; i++)
                _printerTile(context, store, i, c),
              const SizedBox(height: 24),

              // --- Rates ---
              Text('Rates & markup',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _RatesForm(store: store),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title,
      {required VoidCallback onAdd}) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        IconButton.filledTonal(
          icon: const Icon(Icons.add),
          tooltip: 'Add',
          onPressed: onAdd,
        ),
      ],
    );
  }

  Widget _materialTile(
      BuildContext context, SettingsStore store, int i, String c) {
    final m = store.materials[i];
    return Card(
      child: ListTile(
        title: Text(m.name),
        subtitle: Text(
            '${m.densityGramsPerCm3} g/cm³ · $c${m.spoolPrice.toStringAsFixed(2)} / ${m.spoolWeightG.toStringAsFixed(0)} g · ⌀${m.filamentDiameterMm} mm'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _editMaterial(context, store, i),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: store.materials.length <= 1
                  ? null
                  : () => store.removeMaterial(i),
            ),
          ],
        ),
      ),
    );
  }

  Widget _printerTile(
      BuildContext context, SettingsStore store, int i, String c) {
    final p = store.printers[i];
    return Card(
      child: ListTile(
        title: Text(p.name),
        subtitle: Text(
            '${p.powerWatts.toStringAsFixed(0)} W · $c${p.purchasePrice.toStringAsFixed(0)} / ${p.lifetimeHours.toStringAsFixed(0)} h · ${p.flowRateMm3s} mm³/s'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _editPrinter(context, store, i),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: store.printers.length <= 1
                  ? null
                  : () => store.removePrinter(i),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editMaterial(
      BuildContext context, SettingsStore store, int? index) async {
    final existing = index == null ? null : store.materials[index];
    final result = await showDialog<MaterialProfile>(
      context: context,
      builder: (_) => _MaterialDialog(initial: existing),
    );
    if (result == null) return;
    if (index == null) {
      store.addMaterial(result);
    } else {
      store.updateMaterial(index, result);
    }
  }

  Future<void> _editPrinter(
      BuildContext context, SettingsStore store, int? index) async {
    final existing = index == null ? null : store.printers[index];
    final result = await showDialog<PrinterProfile>(
      context: context,
      builder: (_) => _PrinterDialog(initial: existing),
    );
    if (result == null) return;
    if (index == null) {
      store.addPrinter(result);
    } else {
      store.updatePrinter(index, result);
    }
  }
}

/// Helper to build a labeled numeric text field bound to a controller.
TextField _numField(TextEditingController c, String label, {String? suffix}) {
  return TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      suffixText: suffix,
      isDense: true,
    ),
  );
}

double _parse(TextEditingController c, double fallback) =>
    double.tryParse(c.text.trim()) ?? fallback;

class _MaterialDialog extends StatefulWidget {
  final MaterialProfile? initial;
  const _MaterialDialog({this.initial});

  @override
  State<_MaterialDialog> createState() => _MaterialDialogState();
}

class _MaterialDialogState extends State<_MaterialDialog> {
  late final _name =
      TextEditingController(text: widget.initial?.name ?? 'New material');
  late final _density = TextEditingController(
      text: (widget.initial?.densityGramsPerCm3 ?? 1.24).toString());
  late final _price = TextEditingController(
      text: (widget.initial?.spoolPrice ?? 20).toString());
  late final _weight = TextEditingController(
      text: (widget.initial?.spoolWeightG ?? 1000).toString());
  late final _diameter = TextEditingController(
      text: (widget.initial?.filamentDiameterMm ?? 1.75).toString());

  @override
  void dispose() {
    for (final c in [_name, _density, _price, _weight, _diameter]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add material' : 'Edit material'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _numFieldName(_name, 'Name'),
            const SizedBox(height: 12),
            _numField(_density, 'Density', suffix: 'g/cm³'),
            const SizedBox(height: 12),
            _numField(_price, 'Spool price'),
            const SizedBox(height: 12),
            _numField(_weight, 'Spool weight', suffix: 'g'),
            const SizedBox(height: 12),
            _numField(_diameter, 'Filament diameter', suffix: 'mm'),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              MaterialProfile(
                name: _name.text.trim().isEmpty ? 'Material' : _name.text.trim(),
                densityGramsPerCm3: _parse(_density, 1.24),
                spoolPrice: _parse(_price, 20),
                spoolWeightG: _parse(_weight, 1000),
                filamentDiameterMm: _parse(_diameter, 1.75),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  TextField _numFieldName(TextEditingController c, String label) => TextField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      );
}

class _PrinterDialog extends StatefulWidget {
  final PrinterProfile? initial;
  const _PrinterDialog({this.initial});

  @override
  State<_PrinterDialog> createState() => _PrinterDialogState();
}

class _PrinterDialogState extends State<_PrinterDialog> {
  late final _name =
      TextEditingController(text: widget.initial?.name ?? 'New printer');
  late final _power = TextEditingController(
      text: (widget.initial?.powerWatts ?? 200).toString());
  late final _price = TextEditingController(
      text: (widget.initial?.purchasePrice ?? 300).toString());
  late final _lifetime = TextEditingController(
      text: (widget.initial?.lifetimeHours ?? 2000).toString());
  late final _maint = TextEditingController(
      text: (widget.initial?.maintenancePerHour ?? 0.05).toString());
  late final _flow = TextEditingController(
      text: (widget.initial?.flowRateMm3s ?? 5).toString());

  @override
  void dispose() {
    for (final c in [_name, _power, _price, _lifetime, _maint, _flow]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add printer' : 'Edit printer'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                  isDense: true),
            ),
            const SizedBox(height: 12),
            _numField(_power, 'Power draw', suffix: 'W'),
            const SizedBox(height: 12),
            _numField(_price, 'Purchase price'),
            const SizedBox(height: 12),
            _numField(_lifetime, 'Lifetime', suffix: 'h'),
            const SizedBox(height: 12),
            _numField(_maint, 'Maintenance / hour'),
            const SizedBox(height: 12),
            _numField(_flow, 'Flow rate (for time est.)', suffix: 'mm³/s'),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              PrinterProfile(
                name: _name.text.trim().isEmpty ? 'Printer' : _name.text.trim(),
                powerWatts: _parse(_power, 200),
                purchasePrice: _parse(_price, 300),
                lifetimeHours: _parse(_lifetime, 2000),
                maintenancePerHour: _parse(_maint, 0.05),
                flowRateMm3s: _parse(_flow, 5),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RatesForm extends StatefulWidget {
  final SettingsStore store;
  const _RatesForm({required this.store});

  @override
  State<_RatesForm> createState() => _RatesFormState();
}

class _RatesFormState extends State<_RatesForm> {
  late final RateSettings _r = widget.store.rates;
  late final _electricity =
      TextEditingController(text: _r.electricityRatePerKwh.toString());
  late final _labor =
      TextEditingController(text: _r.laborRatePerHour.toString());
  late final _waste = TextEditingController(text: _r.wastePercent.toString());
  late final _margin = TextEditingController(text: _r.marginPercent.toString());
  late final _solidity =
      TextEditingController(text: _r.solidityPercent.toString());
  late final _efficiency =
      TextEditingController(text: _r.printEfficiencyPercent.toString());
  late final _currency = TextEditingController(text: _r.currencySymbol);

  @override
  void dispose() {
    for (final c in [
      _electricity,
      _labor,
      _waste,
      _margin,
      _solidity,
      _efficiency,
      _currency
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _apply() {
    widget.store.updateRates(RateSettings(
      electricityRatePerKwh: _parse(_electricity, 0.15),
      laborRatePerHour: _parse(_labor, 15),
      wastePercent: _parse(_waste, 5),
      marginPercent: _parse(_margin, 0),
      solidityPercent: _parse(_solidity, 25),
      printEfficiencyPercent: _parse(_efficiency, 40),
      currencySymbol:
          _currency.text.trim().isEmpty ? '\$' : _currency.text.trim(),
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rates saved'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _numField(_electricity, 'Electricity rate (per kWh)'),
            const SizedBox(height: 12),
            _numField(_labor, 'Labor rate (per hour)'),
            const SizedBox(height: 12),
            _numField(_waste, 'Waste / failure allowance', suffix: '%'),
            const SizedBox(height: 12),
            _numField(_margin, 'Profit margin', suffix: '%'),
            const SizedBox(height: 12),
            _numField(_solidity, 'STL solidity (infill estimate)',
                suffix: '%'),
            const SizedBox(height: 12),
            _numField(_efficiency, 'Print efficiency (time estimate)',
                suffix: '%'),
            const SizedBox(height: 12),
            TextField(
              controller: _currency,
              decoration: const InputDecoration(
                labelText: 'Currency symbol',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _apply,
                icon: const Icon(Icons.save),
                label: const Text('Save rates'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
