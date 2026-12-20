import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'visionguard_models.dart';

/// Persists VisionGuard accessibility, voice, vibration, flash, and performance settings.
class VisionGuardSettingsService extends ChangeNotifier {
  static const _kMode = 'vg_perf_mode';
  static const _kFlash = 'vg_flash_mode';
  static const _kLang = 'vg_lang';
  static const _kRate = 'vg_speech_rate';
  static const _kVol = 'vg_speech_vol';
  static const _kVib = 'vg_vibration';
  static const _kOverlay = 'vg_overlays';
  static const _kCooldown = 'vg_cooldown_ms';
  static const _kGps = 'vg_gps_consent';

  SharedPreferences? _prefs;

  VgPerformanceMode performanceMode = VgPerformanceMode.balanced;
  VgFlashMode flashMode = VgFlashMode.automatic;
  VgLang lang = VgLang.en;
  double speechRate = 0.52;
  double speechVolume = 1.0;
  bool vibrationEnabled = true;
  bool showOverlays = true;
  int cooldownMs = 2600;
  bool gpsConsentEnabled = false;

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    performanceMode =
        VgPerformanceMode.values.asNameMap()[p.getString(_kMode)] ??
            VgPerformanceMode.balanced;
    flashMode = VgFlashMode.values.asNameMap()[p.getString(_kFlash)] ??
        VgFlashMode.automatic;
    // Until someone chooses here, use the language of the rest of the app.
    final names = VgLang.values.asNameMap();
    lang = names[p.getString(_kLang)] ?? names[p.getString('lang')] ?? VgLang.en;
    speechRate = p.getDouble(_kRate) ?? 0.52;
    speechVolume = p.getDouble(_kVol) ?? 1.0;
    vibrationEnabled = p.getBool(_kVib) ?? true;
    showOverlays = p.getBool(_kOverlay) ?? true;
    cooldownMs = p.getInt(_kCooldown) ?? 2600;
    gpsConsentEnabled = p.getBool(_kGps) ?? false;
    notifyListeners();
  }

  Future<void> setPerformanceMode(VgPerformanceMode m) async {
    performanceMode = m;
    await _prefs?.setString(_kMode, m.name);
    notifyListeners();
  }

  Future<void> setFlashMode(VgFlashMode m) async {
    flashMode = m;
    await _prefs?.setString(_kFlash, m.name);
    notifyListeners();
  }

  Future<void> setLang(VgLang l) async {
    lang = l;
    await _prefs?.setString(_kLang, l.name);
    notifyListeners();
  }

  Future<void> setSpeechRate(double r) async {
    speechRate = r.clamp(0.3, 0.8);
    await _prefs?.setDouble(_kRate, speechRate);
    notifyListeners();
  }

  Future<void> setSpeechVolume(double v) async {
    speechVolume = v.clamp(0.2, 1.0);
    await _prefs?.setDouble(_kVol, speechVolume);
    notifyListeners();
  }

  Future<void> setVibrationEnabled(bool on) async {
    vibrationEnabled = on;
    await _prefs?.setBool(_kVib, on);
    notifyListeners();
  }

  Future<void> setShowOverlays(bool on) async {
    showOverlays = on;
    await _prefs?.setBool(_kOverlay, on);
    notifyListeners();
  }

  Future<void> setCooldownMs(int ms) async {
    cooldownMs = ms;
    await _prefs?.setInt(_kCooldown, ms);
    notifyListeners();
  }

  Future<void> setGpsConsent(bool on) async {
    gpsConsentEnabled = on;
    await _prefs?.setBool(_kGps, on);
    notifyListeners();
  }
}
