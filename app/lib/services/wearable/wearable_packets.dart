import 'package:flutter/foundation.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';
import 'package:pathguard_ai/services/litert/yolo_output_decoder.dart';

enum WearableSeverity {
  clear(0),
  medium(1),
  high(2),
  critical(3);

  const WearableSeverity(this.wireCode);
  final int wireCode;

  static WearableSeverity fromWireCode(int code) {
    return WearableSeverity.values.firstWhere(
      (s) => s.wireCode == code,
      orElse: () => WearableSeverity.clear,
    );
  }
}

enum WearableButtonEventType {
  shortPressNaira(1),
  doublePressRepeat(2),
  longPressSos(3),
  triplePressMute(4);

  const WearableButtonEventType(this.wireCode);
  final int wireCode;

  static WearableButtonEventType? fromWireCode(int code) {
    for (final v in WearableButtonEventType.values) {
      if (v.wireCode == code) return v;
    }
    return null;
  }
}

@immutable
class HazardPacketV1 {
  const HazardPacketV1({
    this.version = AppBleConstants.protocolVersion,
    required this.severity,
    required this.classIndex,
    required this.zone,
    required this.forwardDistCm,
    this.dropoffDeltaCm = 0,
    this.confidencePct = 95,
    this.batteryPct = 255,
    this.isApproaching = true,
    this.isVisionConfirmed = false,
    this.localHapticFired = false,
    required this.uptimeMs,
  });

  final int version;
  final WearableSeverity severity;
  final int classIndex;
  final HazardZone zone;
  final int forwardDistCm;
  final int dropoffDeltaCm;
  final int confidencePct;
  final int batteryPct;
  final bool isApproaching;
  final bool isVisionConfirmed;
  final bool localHapticFired;
  final int uptimeMs;

  String get hazardLabel =>
      classIndex >= 0 && classIndex < AppModelConstants.hazardLabels.length
          ? AppModelConstants.hazardLabels[classIndex]
          : 'open_gutter';

  int get flagsBitmask =>
      (isApproaching ? 1 : 0) |
      (isVisionConfirmed ? 2 : 0) |
      (localHapticFired ? 4 : 0);
}

@immutable
class ButtonEventPacketV1 {
  const ButtonEventPacketV1({
    required this.eventType,
    required this.seqNum,
    required this.holdMs,
  });

  final WearableButtonEventType eventType;
  final int seqNum;
  final int holdMs;
}

abstract final class BlePacketCodec {
  static Uint8List encodeHazardPacket(HazardPacketV1 packet) {
    final buffer = ByteData(AppBleConstants.hazardPacketLength);
    buffer.setUint8(0, packet.version);
    buffer.setUint8(1, packet.severity.wireCode);
    buffer.setUint8(2, packet.classIndex);
    buffer.setUint8(3, packet.zone.index);
    buffer.setUint16(4, packet.forwardDistCm.clamp(0, 65535), Endian.little);
    buffer.setUint16(6, packet.dropoffDeltaCm.clamp(0, 65535), Endian.little);
    buffer.setUint8(8, packet.confidencePct.clamp(0, 100));
    buffer.setUint8(9, packet.batteryPct.clamp(0, 255));
    buffer.setUint16(10, packet.flagsBitmask, Endian.little);
    buffer.setUint32(12, packet.uptimeMs & 0xFFFFFFFF, Endian.little);
    return buffer.buffer.asUint8List();
  }

  static HazardPacketV1 decodeHazardPacket(List<int> bytes) {
    if (bytes.length < AppBleConstants.hazardPacketLength) {
      throw FormatException(
        'Invalid HazardPacketV1 length: expected ${AppBleConstants.hazardPacketLength}, got ${bytes.length}.',
      );
    }
    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    final version = data.getUint8(0);
    if (version != AppBleConstants.protocolVersion) {
      throw FormatException('Unsupported BLE protocol version: $version.');
    }
    final flags = data.getUint16(10, Endian.little);
    final zoneIdx = data.getUint8(3);

    return HazardPacketV1(
      version: version,
      severity: WearableSeverity.fromWireCode(data.getUint8(1)),
      classIndex: data.getUint8(2),
      zone: zoneIdx < HazardZone.values.length
          ? HazardZone.values[zoneIdx]
          : HazardZone.center,
      forwardDistCm: data.getUint16(4, Endian.little),
      dropoffDeltaCm: data.getUint16(6, Endian.little),
      confidencePct: data.getUint8(8),
      batteryPct: data.getUint8(9),
      isApproaching: (flags & 1) != 0,
      isVisionConfirmed: (flags & 2) != 0,
      localHapticFired: (flags & 4) != 0,
      uptimeMs: data.getUint32(12, Endian.little),
    );
  }

  static Uint8List encodeButtonEvent(ButtonEventPacketV1 event) {
    final buffer = ByteData(AppBleConstants.buttonPacketLength);
    buffer.setUint8(0, event.eventType.wireCode);
    buffer.setUint8(1, event.seqNum & 0xFF);
    buffer.setUint16(2, event.holdMs.clamp(0, 65535), Endian.little);
    return buffer.buffer.asUint8List();
  }

  static ButtonEventPacketV1 decodeButtonEvent(List<int> bytes) {
    if (bytes.length < AppBleConstants.buttonPacketLength) {
      throw FormatException(
        'Invalid ButtonEventPacketV1 length: expected ${AppBleConstants.buttonPacketLength}, got ${bytes.length}.',
      );
    }
    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    final eventType = WearableButtonEventType.fromWireCode(data.getUint8(0));
    if (eventType == null) {
      throw FormatException('Unknown button event code: ${data.getUint8(0)}.');
    }
    return ButtonEventPacketV1(
      eventType: eventType,
      seqNum: data.getUint8(1),
      holdMs: data.getUint16(2, Endian.little),
    );
  }
}
