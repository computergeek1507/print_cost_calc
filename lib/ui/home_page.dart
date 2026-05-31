import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cost_breakdown.dart';
import '../models/print_estimate.dart';
import '../services/cost_calculator.dart';
import '../services/gcode_parser.dart';
import '../services/settings_store.dart';
import '../services/stl_parser.dart';
import 'settings_page.dart';
import 'widgets/cost_breakdown_view.dart';
import 'widgets/estimate_summary_view.dart';
import 'widgets/mesh_viewer.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PrintEstimate? _estimate;
  String? _fileName;
  String? _error;
  bool _loading = false;
  double _laborHours = 0.25;
  final _laborController = TextEditingController(text: '0.25');

  @override
  void dispose() {
    _laborController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final store = context.read<SettingsStore>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['stl', 'gcode', 'gco', 'g'],
        withData: true,
      );
      if (result == null) {
        setState(() => _loading = false);
        return; // cancelled
      }
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw 'Could not read file data.';
      }
      final ext = (file.extension ?? '').toLowerCase();

      final estimate = _parse(bytes, ext, store);
      setState(() {
        _estimate = estimate;
        _fileName = file.name;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  PrintEstimate _parse(Uint8List bytes, String ext, SettingsStore store) {
    if (ext == 'stl') {
      return StlParser.estimate(
        bytes,
        material: store.selectedMaterial,
        printer: store.selectedPrinter,
        rates: store.rates,
      );
    }
    // gcode / gco / g
    return GcodeParser.estimate(
      String.fromCharCodes(bytes),
      material: store.selectedMaterial,
      printer: store.selectedPrinter,
      rates: store.rates,
    );
  }

  void _setLaborHours(String text) {
    final value = double.tryParse(text);
    if (value != null && value >= 0) {
      setState(() => _laborHours = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SettingsStore>();
    final estimate = _estimate;

    CostBreakdown? breakdown;
    if (estimate != null) {
      breakdown = CostCalculator.calculate(
        estimate: estimate,
        material: store.selectedMaterial,
        printer: store.selectedPrinter,
        rates: store.rates,
        laborHours: _laborHours,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Print Cost Calculator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _profileSelectors(context, store),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loading ? null : _pickFile,
                icon: const Icon(Icons.upload_file),
                label: Flexible(
                  child: Text(
                    _fileName == null
                        ? 'Pick STL or gcode file'
                        : 'File: $_fileName',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _laborField(),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_error != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline),
                        const SizedBox(width: 12),
                        Expanded(child: Text('Failed to parse file:\n$_error')),
                      ],
                    ),
                  ),
                ),
              if (estimate != null && !_loading) ...[
                _preview(estimate),
                const SizedBox(height: 16),
                EstimateSummaryView(estimate: estimate),
                const SizedBox(height: 16),
                CostBreakdownView(
                  breakdown: breakdown!,
                  currency: store.rates.currencySymbol,
                  marginPercent: store.rates.marginPercent,
                ),
              ],
              if (estimate == null && !_loading && _error == null)
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Center(
                    child: Text(
                      'Pick a .stl or .gcode file to estimate its print cost.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(PrintEstimate estimate) {
    if (estimate.mesh != null && estimate.mesh!.triangles.isNotEmpty) {
      return MeshViewer(mesh: estimate.mesh!);
    }
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          '3D preview available for STL files',
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      ),
    );
  }

  Widget _profileSelectors(BuildContext context, SettingsStore store) {
    final material = DropdownButtonFormField<int>(
      initialValue: store.selectedMaterialIndex,
      isExpanded: true, // truncate long names instead of overflowing
      decoration: const InputDecoration(
          labelText: 'Material', border: OutlineInputBorder()),
      items: [
        for (var i = 0; i < store.materials.length; i++)
          DropdownMenuItem(value: i, child: Text(store.materials[i].name)),
      ],
      onChanged: (v) => v == null ? null : store.selectMaterial(v),
    );
    final printer = DropdownButtonFormField<int>(
      initialValue: store.selectedPrinterIndex,
      isExpanded: true,
      decoration: const InputDecoration(
          labelText: 'Printer', border: OutlineInputBorder()),
      items: [
        for (var i = 0; i < store.printers.length; i++)
          DropdownMenuItem(value: i, child: Text(store.printers[i].name)),
      ],
      onChanged: (v) => v == null ? null : store.selectPrinter(v),
    );

    // Side by side when there's room; stacked on narrow windows.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 460) {
          return Column(
            children: [material, const SizedBox(height: 12), printer],
          );
        }
        return Row(
          children: [
            Expanded(child: material),
            const SizedBox(width: 12),
            Expanded(child: printer),
          ],
        );
      },
    );
  }

  Widget _laborField() {
    return TextField(
      controller: _laborController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(
        labelText: 'Labor hours (setup + post-processing)',
        border: OutlineInputBorder(),
        suffixText: 'h',
      ),
      onChanged: _setLaborHours,
    );
  }
}
