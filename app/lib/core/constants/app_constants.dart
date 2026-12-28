/// Centralized layout, BLE, LiteRT, and validation constants for PathGuard AI.
abstract final class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;

  /// Exceeds 48x48dp minimum for blind, low-vision, and on-the-move ergonomics.
  static const double minTouchTarget = 64.0;
  static const double borderRadius = 16.0;
  static const double borderWidth = 2.0;
}

abstract final class AppBleConstants {
  static const String deviceNamePrefix = 'PathGuard';
  static const String serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String hazardStreamCharUuid =
      '4fafc201-1fb5-459e-8fcc-c5c9c331914c';
  static const String buttonEventCharUuid =
      '4fafc201-1fb5-459e-8fcc-c5c9c331914d';
  static const String configCmdCharUuid =
      '4fafc201-1fb5-459e-8fcc-c5c9c331914e';

  static const int hazardPacketLength = 16;
  static const int buttonPacketLength = 4;
  static const int protocolVersion = 1;
}

abstract final class AppModelConstants {
  static const int hazardInputSize = 416;
  static const int nairaInputSize = 224;
  static const double hazardScoreThreshold = 0.45;
  static const double nmsIouThreshold = 0.45;
  static const double minNairaConfidence = 0.75;
  static const double dimLightLumaThreshold = 55.0;

  static const List<String> hazardLabels = [
    'open_gutter',
    'head_level_obstacle',
    'stairs_steps',
    'vehicle',
    'person',
  ];

  static const List<String> nairaLabels = [
    'naira_200_old',
    'naira_200_new',
    'naira_500_old',
    'naira_500_new',
    'naira_1000_old',
    'naira_1000_new',
    'unclear_background',
  ];
}

abstract final class AppValidation {
  /// Strict Nigerian local (070/080/081/090/091) and +234 mobile regex.
  static final RegExp nigerianPhoneRegex = RegExp(
    r'^(\+234|0)[789][01]\d{8}$',
  );

  static final RegExp caregiverNameRegex = RegExp(
    r"^[A-Za-z][A-Za-z\s\-'.]{1,48}$",
  );

  static const int coordinateDecimals = 6;

  static bool isValidNigerianPhone(String input) =>
      nigerianPhoneRegex.hasMatch(input.trim().replaceAll(' ', ''));

  static bool isValidCaregiverName(String input) =>
      caregiverNameRegex.hasMatch(input.trim());

  static String formatCoordinate(double value) =>
      value.toStringAsFixed(coordinateDecimals);
}
