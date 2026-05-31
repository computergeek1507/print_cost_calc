import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/material_profile.dart';
import '../models/printer_profile.dart';
import '../models/rate_settings.dart';

/// Holds the user's material/printer profiles and rate settings, persisting
/// them via [SharedPreferences]. Listenable for reactive UI updates.
class SettingsStore extends ChangeNotifier {
  static const _key = 'print_cost_calc.settings.v1';

  List<MaterialProfile> _materials = _defaultMaterials();
  List<PrinterProfile> _printers = _defaultPrinters();
  RateSettings _rates = const RateSettings();
  int _selectedMaterial = 0;
  int _selectedPrinter = 0;

  List<MaterialProfile> get materials => List.unmodifiable(_materials);
  List<PrinterProfile> get printers => List.unmodifiable(_printers);
  RateSettings get rates => _rates;

  int get selectedMaterialIndex =>
      _selectedMaterial.clamp(0, _materials.length - 1);
  int get selectedPrinterIndex =>
      _selectedPrinter.clamp(0, _printers.length - 1);

  MaterialProfile get selectedMaterial => _materials[selectedMaterialIndex];
  PrinterProfile get selectedPrinter => _printers[selectedPrinterIndex];

  // --- Loading / saving ---------------------------------------------------

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _materials = (json['materials'] as List)
          .map((e) => MaterialProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      _printers = (json['printers'] as List)
          .map((e) => PrinterProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      _rates =
          RateSettings.fromJson(json['rates'] as Map<String, dynamic>);
      _selectedMaterial = json['selectedMaterial'] as int? ?? 0;
      _selectedPrinter = json['selectedPrinter'] as int? ?? 0;
      if (_materials.isEmpty) _materials = _defaultMaterials();
      if (_printers.isEmpty) _printers = _defaultPrinters();
      _addMissingBuiltInPrinters();
      notifyListeners();
    } catch (_) {
      // Corrupt prefs — fall back to defaults silently.
    }
  }

  /// Append any built-in printer preset (by name) that the saved settings don't
  /// already contain. Lets existing installs pick up newly-added presets
  /// without losing the user's own printers. Persists if anything was added.
  void _addMissingBuiltInPrinters() {
    final names = _printers.map((p) => p.name).toSet();
    final additions =
        _defaultPrinters().where((p) => !names.contains(p.name)).toList();
    if (additions.isNotEmpty) {
      _printers = [..._printers, ...additions];
      _save();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final json = {
      'materials': _materials.map((e) => e.toJson()).toList(),
      'printers': _printers.map((e) => e.toJson()).toList(),
      'rates': _rates.toJson(),
      'selectedMaterial': selectedMaterialIndex,
      'selectedPrinter': selectedPrinterIndex,
    };
    await prefs.setString(_key, jsonEncode(json));
  }

  // --- Selection ----------------------------------------------------------

  void selectMaterial(int index) {
    _selectedMaterial = index;
    notifyListeners();
    _save();
  }

  void selectPrinter(int index) {
    _selectedPrinter = index;
    notifyListeners();
    _save();
  }

  // --- Material CRUD ------------------------------------------------------

  void addMaterial(MaterialProfile m) {
    _materials = [..._materials, m];
    notifyListeners();
    _save();
  }

  void updateMaterial(int index, MaterialProfile m) {
    final list = [..._materials];
    list[index] = m;
    _materials = list;
    notifyListeners();
    _save();
  }

  void removeMaterial(int index) {
    if (_materials.length <= 1) return; // keep at least one
    final list = [..._materials]..removeAt(index);
    _materials = list;
    if (_selectedMaterial >= list.length) _selectedMaterial = list.length - 1;
    notifyListeners();
    _save();
  }

  // --- Printer CRUD -------------------------------------------------------

  void addPrinter(PrinterProfile p) {
    _printers = [..._printers, p];
    notifyListeners();
    _save();
  }

  void updatePrinter(int index, PrinterProfile p) {
    final list = [..._printers];
    list[index] = p;
    _printers = list;
    notifyListeners();
    _save();
  }

  void removePrinter(int index) {
    if (_printers.length <= 1) return;
    final list = [..._printers]..removeAt(index);
    _printers = list;
    if (_selectedPrinter >= list.length) _selectedPrinter = list.length - 1;
    notifyListeners();
    _save();
  }

  // --- Rates --------------------------------------------------------------

  void updateRates(RateSettings r) {
    _rates = r;
    notifyListeners();
    _save();
  }

  // --- Defaults -----------------------------------------------------------

  static List<MaterialProfile> _defaultMaterials() => const [
        MaterialProfile(
            name: 'PLA',
            densityGramsPerCm3: 1.24,
            spoolPrice: 20,
            spoolWeightG: 1000),
        MaterialProfile(
            name: 'PETG',
            densityGramsPerCm3: 1.27,
            spoolPrice: 23,
            spoolWeightG: 1000),
        MaterialProfile(
            name: 'ABS',
            densityGramsPerCm3: 1.04,
            spoolPrice: 22,
            spoolWeightG: 1000),
        MaterialProfile(
            name: 'TPU',
            densityGramsPerCm3: 1.21,
            spoolPrice: 30,
            spoolWeightG: 1000),
      ];

  static List<PrinterProfile> _defaultPrinters() => const [
        PrinterProfile(
          name: 'Generic FDM',
          powerWatts: 200,
          purchasePrice: 300,
          lifetimeHours: 2000,
          maintenancePerHour: 0.05,
          flowRateMm3s: 5,
        ),
        // Average power draw is well below the 240 W PSU rating — the heatbed
        // cycles on and off. Prices are approximate assembled MSRP (USD).
        PrinterProfile(
          name: 'Prusa MK4S',
          powerWatts: 100,
          purchasePrice: 1099,
          lifetimeHours: 4000,
          maintenancePerHour: 0.05,
          flowRateMm3s: 12,
        ),
        PrinterProfile(
          name: 'Prusa CORE One',
          powerWatts: 120, // enclosed CoreXY; chamber retains heat
          purchasePrice: 1199,
          lifetimeHours: 4000,
          maintenancePerHour: 0.05,
          flowRateMm3s: 15, // CoreXY runs faster than the bedslinger
        ),
        // Larger-format CORE One. Specs are estimates scaled up from the
        // CORE One (bigger bed + enclosure => more power & cost) — edit to suit.
        PrinterProfile(
          name: 'Prusa CORE One L',
          powerWatts: 150,
          purchasePrice: 1699,
          lifetimeHours: 4000,
          maintenancePerHour: 0.06,
          flowRateMm3s: 15,
        ),
        // Snapmaker U1 — fast multicolor CoreXY. Specs are estimates; edit them
        // (especially price/power) to match your unit and pledge tier.
        PrinterProfile(
          name: 'Snapmaker U1',
          powerWatts: 110,
          purchasePrice: 699,
          lifetimeHours: 4000,
          maintenancePerHour: 0.05,
          flowRateMm3s: 15,
        ),
        // Prusa XL — large CoreXY (single-tool config). Big 360x360 heatbed
        // draws more; price is the 1-toolhead assembled MSRP.
        PrinterProfile(
          name: 'Prusa XL',
          powerWatts: 200,
          purchasePrice: 1999,
          lifetimeHours: 4000,
          maintenancePerHour: 0.06,
          flowRateMm3s: 15,
        ),
        // Prusa MINI+ — small budget bedslinger; low power, smaller bed.
        PrinterProfile(
          name: 'Prusa MINI+',
          powerWatts: 80,
          purchasePrice: 459,
          lifetimeHours: 3000,
          maintenancePerHour: 0.04,
          flowRateMm3s: 8,
        ),
        // Prusa MK3S+ — classic bedslinger, no input shaping, so a lower
        // effective flow than the MK4. Price is assembled MSRP.
        PrinterProfile(
          name: 'Prusa MK3S+',
          powerWatts: 120,
          purchasePrice: 899,
          lifetimeHours: 4000,
          maintenancePerHour: 0.05,
          flowRateMm3s: 8,
        ),
      ];
}
