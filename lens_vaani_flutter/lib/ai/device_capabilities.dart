import 'package:flutter/services.dart';

/// Real-time device RAM, storage, memory, thermal, and battery metrics.
class DeviceMetrics {
  const DeviceMetrics({
    this.totalRamBytes,
    this.availRamBytes,
    this.lowMemory = false,
    this.freeStorageBytes,
    this.pssKb,
    this.thermalStatus = 0,
    this.powerSaveMode = false,
    this.batteryPct,
  });

  final int? totalRamBytes;
  final int? availRamBytes;
  final bool lowMemory;
  final int? freeStorageBytes;
  final int? pssKb;
  final int thermalStatus;
  final bool powerSaveMode;
  final int? batteryPct;

  double? get totalRamGb =>
      totalRamBytes == null ? null : totalRamBytes! / (1024 * 1024 * 1024);

  double? get availRamMb =>
      availRamBytes == null ? null : availRamBytes! / (1024 * 1024);

  double? get pssMb => pssKb == null ? null : pssKb! / 1024.0;

  double? get freeStorageMb =>
      freeStorageBytes == null ? null : freeStorageBytes! / (1024 * 1024);

  /// True when device resources are constrained (4 GB class RAM, low memory,
  /// power-save mode, or severe thermal throttling).
  bool get shouldPreferLightweight {
    if (lowMemory || powerSaveMode || thermalStatus >= 3) return true;
    if (totalRamBytes != null && totalRamBytes! < 5.5 * 1024 * 1024 * 1024) {
      return true;
    }
    if (availRamBytes != null && availRamBytes! < 1.6 * 1024 * 1024 * 1024) {
      return true;
    }
    return false;
  }

  /// True when device has sufficient RAM & thermal headroom for 1B Q4.
  bool get canRunAdvanced1B {
    if (lowMemory || thermalStatus >= 4) return false;
    if (totalRamBytes != null && totalRamBytes! < 3.5 * 1024 * 1024 * 1024) {
      return false;
    }
    if (availRamBytes != null && availRamBytes! < 1.1 * 1024 * 1024 * 1024) {
      return false;
    }
    return true;
  }

  String get thermalLabel => switch (thermalStatus) {
        0 => 'Nominal',
        1 => 'Light',
        2 => 'Moderate',
        3 => 'Severe',
        >= 4 => 'Critical',
        _ => 'Nominal',
      };
}

class DeviceCapabilityService {
  const DeviceCapabilityService();

  static const _channel = MethodChannel('lens_vaani/phone');

  Future<DeviceMetrics> readMetrics() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getDeviceMetrics');
      if (raw == null) return const DeviceMetrics();
      return DeviceMetrics(
        totalRamBytes: (raw['totalRamBytes'] as num?)?.toInt(),
        availRamBytes: (raw['availRamBytes'] as num?)?.toInt(),
        lowMemory: raw['lowMemory'] as bool? ?? false,
        freeStorageBytes: (raw['freeStorageBytes'] as num?)?.toInt(),
        pssKb: (raw['pssKb'] as num?)?.toInt(),
        thermalStatus: (raw['thermalStatus'] as num?)?.toInt() ?? 0,
        powerSaveMode: raw['powerSaveMode'] as bool? ?? false,
        batteryPct: (raw['batteryPct'] as num?)?.toInt(),
      );
    } catch (_) {
      return const DeviceMetrics();
    }
  }
}
