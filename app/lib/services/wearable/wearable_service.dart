import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';
import 'package:pathguard_ai/core/logging/app_error_logger.dart';
import 'package:pathguard_ai/services/wearable/wearable_packets.dart';
import 'package:permission_handler/permission_handler.dart';

enum WearableLinkStatus {
  standaloneAppOnly,
  scanning,
  connectedBle,
  permissionDenied,
  error,
}

class WearableConnectionState {
  const WearableConnectionState({
    required this.status,
    required this.message,
    this.deviceName,
  });

  final WearableLinkStatus status;
  final String message;
  final String? deviceName;

  bool get isBleConnected => status == WearableLinkStatus.connectedBle;
}

/// Decoupled WearableService contract so PathGuard AI runs 100% standalone
/// on Android without ESP32-S3 hardware, while allowing optional BLE add-on.
abstract class WearableService {
  Stream<WearableConnectionState> get connectionStream;
  Stream<HazardPacketV1> get hazardStream;
  Stream<ButtonEventPacketV1> get buttonStream;
  WearableConnectionState get currentState;

  Future<void> connect();
  Future<void> disconnect();
  void injectSimulatedHazard(HazardPacketV1 packet);
  void injectSimulatedButton(WearableButtonEventType eventType);
  Future<void> dispose();
}

class StandaloneWearableService implements WearableService {
  StandaloneWearableService({required this.logger});

  final AppErrorLogger logger;
  final _connCtrl = StreamController<WearableConnectionState>.broadcast();
  final _hazardCtrl = StreamController<HazardPacketV1>.broadcast();
  final _buttonCtrl = StreamController<ButtonEventPacketV1>.broadcast();
  int _seq = 0;

  WearableConnectionState _state = const WearableConnectionState(
    status: WearableLinkStatus.standaloneAppOnly,
    message: 'Standalone Android Mode (₦0 Hardware Required)',
    deviceName: 'Phone-Only + Simulator',
  );

  @override
  WearableConnectionState get currentState => _state;
  @override
  Stream<WearableConnectionState> get connectionStream => _connCtrl.stream;
  @override
  Stream<HazardPacketV1> get hazardStream => _hazardCtrl.stream;
  @override
  Stream<ButtonEventPacketV1> get buttonStream => _buttonCtrl.stream;

  @override
  Future<void> connect() async {
    _connCtrl.add(_state);
  }

  @override
  Future<void> disconnect() async {
    _state = const WearableConnectionState(
      status: WearableLinkStatus.standaloneAppOnly,
      message: 'Standalone Android Mode (₦0 Hardware Required)',
    );
    _connCtrl.add(_state);
  }

  @override
  void injectSimulatedHazard(HazardPacketV1 packet) {
    try {
      final raw = BlePacketCodec.encodeHazardPacket(packet);
      _hazardCtrl.add(BlePacketCodec.decodeHazardPacket(raw));
    } catch (e, st) {
      logger.recordError('StandaloneWearableService.injectHazard', e, st);
    }
  }

  @override
  void injectSimulatedButton(WearableButtonEventType eventType) {
    try {
      _seq = (_seq + 1) & 0xFF;
      final raw = BlePacketCodec.encodeButtonEvent(
        ButtonEventPacketV1(
          eventType: eventType,
          seqNum: _seq,
          holdMs: eventType == WearableButtonEventType.longPressSos ? 3100 : 150,
        ),
      );
      _buttonCtrl.add(BlePacketCodec.decodeButtonEvent(raw));
    } catch (e, st) {
      logger.recordError('StandaloneWearableService.injectButton', e, st);
    }
  }

  @override
  Future<void> dispose() async {
    await _connCtrl.close();
    await _hazardCtrl.close();
    await _buttonCtrl.close();
  }
}

class Esp32BleWearableService implements WearableService {
  Esp32BleWearableService({required this.logger});

  final AppErrorLogger logger;
  final _connCtrl = StreamController<WearableConnectionState>.broadcast();
  final _hazardCtrl = StreamController<HazardPacketV1>.broadcast();
  final _buttonCtrl = StreamController<ButtonEventPacketV1>.broadcast();

  BluetoothDevice? _device;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<List<int>>? _hazardSub;
  StreamSubscription<List<int>>? _buttonSub;

  WearableConnectionState _state = const WearableConnectionState(
    status: WearableLinkStatus.standaloneAppOnly,
    message: 'ESP32-S3 Optional Wearable Disconnected',
  );

  @override
  WearableConnectionState get currentState => _state;
  @override
  Stream<WearableConnectionState> get connectionStream => _connCtrl.stream;
  @override
  Stream<HazardPacketV1> get hazardStream => _hazardCtrl.stream;
  @override
  Stream<ButtonEventPacketV1> get buttonStream => _buttonCtrl.stream;

  void _emit(WearableConnectionState next) {
    _state = next;
    if (!_connCtrl.isClosed) _connCtrl.add(next);
  }

  @override
  Future<void> connect() async {
    try {
      final scan = await Permission.bluetoothScan.request();
      final conn = await Permission.bluetoothConnect.request();
      if (!scan.isGranted || !conn.isGranted) {
        _emit(
          const WearableConnectionState(
            status: WearableLinkStatus.permissionDenied,
            message:
                'Bluetooth permission denied. Enable Bluetooth or use Standalone Phone Mode.',
          ),
        );
        return;
      }

      _emit(
        const WearableConnectionState(
          status: WearableLinkStatus.scanning,
          message: 'Scanning for PathGuard ESP32-S3 wearable...',
        ),
      );

      final foundCompleter = Completer<BluetoothDevice?>();
      await _scanSub?.cancel();
      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          if (r.device.platformName.startsWith(AppBleConstants.deviceNamePrefix)) {
            if (!foundCompleter.isCompleted) foundCompleter.complete(r.device);
            break;
          }
        }
      });

      await FlutterBluePlus.startScan(
        withServices: [Guid(AppBleConstants.serviceUuid)],
        timeout: const Duration(seconds: 8),
      );
      final found = await foundCompleter.future.timeout(
        const Duration(seconds: 9),
        onTimeout: () => null,
      );
      await FlutterBluePlus.stopScan();

      if (found == null) {
        _emit(
          const WearableConnectionState(
            status: WearableLinkStatus.standaloneAppOnly,
            message: 'No ESP32-S3 wearable found. Standalone phone mode remains active.',
          ),
        );
        return;
      }

      _device = found;
      await found.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 10),
      );

      final services = await found.discoverServices();
      for (final svc in services) {
        if (svc.uuid.str.toLowerCase() != AppBleConstants.serviceUuid) continue;
        for (final char in svc.characteristics) {
          final id = char.uuid.str.toLowerCase();
          if (id == AppBleConstants.hazardStreamCharUuid) {
            await char.setNotifyValue(true);
            _hazardSub = char.onValueReceived.listen((bytes) {
              try {
                _hazardCtrl.add(BlePacketCodec.decodeHazardPacket(bytes));
              } catch (e, st) {
                logger.recordError('Esp32Ble.decodeHazard', e, st);
              }
            });
          } else if (id == AppBleConstants.buttonEventCharUuid) {
            await char.setNotifyValue(true);
            _buttonSub = char.onValueReceived.listen((bytes) {
              try {
                _buttonCtrl.add(BlePacketCodec.decodeButtonEvent(bytes));
              } catch (e, st) {
                logger.recordError('Esp32Ble.decodeButton', e, st);
              }
            });
          }
        }
      }

      _emit(
        WearableConnectionState(
          status: WearableLinkStatus.connectedBle,
          message: 'Connected to ${found.platformName}',
          deviceName: found.platformName,
        ),
      );
    } catch (e, st) {
      logger.recordError('Esp32BleWearableService.connect', e, st);
      _emit(
        const WearableConnectionState(
          status: WearableLinkStatus.error,
          message: 'Bluetooth error. Standalone phone mode remains active.',
        ),
      );
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      await _hazardSub?.cancel();
      await _buttonSub?.cancel();
      await _device?.disconnect();
    } catch (e, st) {
      logger.recordError('Esp32BleWearableService.disconnect', e, st);
    }
    _emit(
      const WearableConnectionState(
        status: WearableLinkStatus.standaloneAppOnly,
        message: 'ESP32-S3 Optional Wearable Disconnected',
      ),
    );
  }

  @override
  void injectSimulatedHazard(HazardPacketV1 packet) {}
  @override
  void injectSimulatedButton(WearableButtonEventType eventType) {}

  @override
  Future<void> dispose() async {
    await _scanSub?.cancel();
    await _hazardSub?.cancel();
    await _buttonSub?.cancel();
    await _connCtrl.close();
    await _hazardCtrl.close();
    await _buttonCtrl.close();
  }
}

enum WearableMode {
  standalone('Standalone Android (₦0 Hardware)'),
  esp32Ble('Optional ESP32-S3 BLE Wearable');

  const WearableMode(this.label);
  final String label;
}

class WearableModeNotifier extends Notifier<WearableMode> {
  @override
  WearableMode build() => WearableMode.standalone;

  void setMode(WearableMode mode) => state = mode;
}

final wearableModeProvider =
    NotifierProvider<WearableModeNotifier, WearableMode>(
  WearableModeNotifier.new,
);

final wearableServiceProvider = Provider<WearableService>((ref) {
  final mode = ref.watch(wearableModeProvider);
  final logger = ref.watch(appErrorLoggerProvider);
  final service = mode == WearableMode.standalone
      ? StandaloneWearableService(logger: logger)
      : Esp32BleWearableService(logger: logger);
  ref.onDispose(service.dispose);
  return service;
});

final wearableConnectionProvider = StreamProvider<WearableConnectionState>((ref) async* {
  final svc = ref.watch(wearableServiceProvider);
  yield svc.currentState;
  yield* svc.connectionStream;
});

final wearableButtonStreamProvider = StreamProvider<ButtonEventPacketV1>((ref) {
  return ref.watch(wearableServiceProvider).buttonStream;
});
