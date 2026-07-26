import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ====================================================
// MODEL PRESET WARNA
// ====================================================
class ColorPreset {
  final String name;
  final Color primary;
  final Color accent;

  const ColorPreset({
    required this.name,
    required this.primary,
    required this.accent,
  });
}

// ====================================================
// THEME PROVIDER (SIAP PAKE BUAT collorsetting.dart!)
// ====================================================
class ThemeProvider extends ChangeNotifier {
  // ========== DEFAULT COLOR ==========
  static const Color _defaultPrimary = Color(0xFF2563EB); // Royal Blue
static const Color _defaultAccent  = Color(0xFF3B82F6); // Bright Blue

  Color _primaryColor = _defaultPrimary;
  Color _accentColor = _defaultAccent;
  bool _isDarkMode = true;
  int _currentPresetIndex = 0;

  // ========== GETTERS ==========
  Color get primaryColor => _primaryColor;
  Color get accentColor => _accentColor;
  bool get isDarkMode => _isDarkMode;

  // Warna-warna UI lainnya
  Color get backgroundColor => _isDarkMode ? const Color(0xFF0D1117) : const Color(0xFFF5F5F5);
  Color get textPrimaryColor => _isDarkMode ? Colors.white : Colors.black87;
  Color get textSecondaryColor => _isDarkMode ? Colors.white54 : Colors.black54;
  Color get glassPrimary => _isDarkMode ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05);
  Color get glassSecondary => _isDarkMode ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08);

  // ========== COLOR PRESETS (INI YANG MUNCUL DI GRID!) ==========
  static const List<ColorPreset> colorPresets = [
    ColorPreset(name: 'Neon Cyan', primary: Color(0xFF2563EB), accent: Color(0xFF1E40AF)),
ColorPreset(name: 'Hijau', primary: Color(0xFF3B82F6), accent: Color(0xFF1D4ED8)),
ColorPreset(name: 'Biru', primary: Color(0xFF60A5FA), accent: Color(0xFF2563EB)),
ColorPreset(name: 'Ungu', primary: Color(0xFF1E40AF), accent: Color(0xFF1E3A8A)),
ColorPreset(name: 'Oranye', primary: Color(0xFF38BDF8), accent: Color(0xFF0284C7)),
ColorPreset(name: 'Pink', primary: Color(0xFF2563EB), accent: Color(0xFF1D4ED8)),
ColorPreset(name: 'Emas', primary: Color(0xFF93C5FD), accent: Color(0xFF3B82F6)),
ColorPreset(name: 'Merah', primary: Color(0xFF2563EB), accent: Color(0xFF1E40AF)),
ColorPreset(name: 'Putih', primary: Color(0xFFFFFFFF), accent: Color(0xFF94A3B8)),
ColorPreset(name: 'Hitam', primary: Color(0xFF161B22), accent: Color(0xFF0D1117)),
];
  // ========== CONSTRUCTOR ==========
  ThemeProvider() {
    _loadSavedTheme();
  }

  // ========== LOAD SAVED THEME ==========
  Future<void> _loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _currentPresetIndex = prefs.getInt('theme_preset_index') ?? 0;
    _isDarkMode = prefs.getBool('theme_dark_mode') ?? true;
    _applyPresetByIndex(_currentPresetIndex);
    notifyListeners();
  }

  // ========== SAVE THEME ==========
  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_preset_index', _currentPresetIndex);
    await prefs.setBool('theme_dark_mode', _isDarkMode);
  }

  // ========== APPLY PRESET BY OBJECT ==========
  void applyPreset(ColorPreset preset) {
    final index = colorPresets.indexWhere((p) => p.name == preset.name);
    if (index != -1) {
      _applyPresetByIndex(index);
      _saveTheme();
      notifyListeners();
    }
  }

  // ========== APPLY PRESET BY INDEX ==========
  void _applyPresetByIndex(int index) {
    if (index >= 0 && index < colorPresets.length) {
      _currentPresetIndex = index;
      _primaryColor = colorPresets[index].primary;
      _accentColor = colorPresets[index].accent;
    }
  }

  // ========== CEK APAKAH PRESET AKTIF ==========
  bool isActivePreset(ColorPreset preset) {
    return _primaryColor == preset.primary && _accentColor == preset.accent;
  }

  // ========== RESET KE DEFAULT ==========
  void resetToDefault() {
    _currentPresetIndex = 0;
    _primaryColor = _defaultPrimary;
    _accentColor = _defaultAccent;
    _saveTheme();
    notifyListeners();
  }

  // ========== TOGGLE DARK MODE ==========
  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    _saveTheme();
    notifyListeners();
  }

  // ========== SET DARK MODE ==========
  void setDarkMode(bool value) {
    _isDarkMode = value;
    _saveTheme();
    notifyListeners();
  }
}