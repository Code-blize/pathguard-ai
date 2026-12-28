import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/services/litert/yolo_output_decoder.dart';

enum AppLanguage {
  nigerianEnglish('en-NG', 'en_ng', 'Nigerian English'),
  nigerianPidgin('en-NG', 'pidgin', 'Nigerian Pidgin'),
  yoruba('yo-NG', 'yoruba', 'Yoruba');

  const AppLanguage(this.ttsLocale, this.assetFolder, this.displayName);
  final String ttsLocale;
  final String assetFolder;
  final String displayName;
}

class LanguagePack {
  const LanguagePack({
    required this.language,
    required this.stopPrefix,
    required this.cautionPrefix,
    required this.clearPath,
    required this.uncertainNaira,
    required this.dimLightPrompt,
    required this.sosCountdown,
    required this.sosCancelled,
    required this.sosSending,
    required this.noLastCue,
    required this.hazardPhrases,
    required this.zonePhrases,
    required this.nairaPhrases,
  });

  final AppLanguage language;
  final String stopPrefix;
  final String cautionPrefix;
  final String clearPath;
  final String uncertainNaira;
  final String dimLightPrompt;
  final String sosCountdown;
  final String sosCancelled;
  final String sosSending;
  final String noLastCue;
  final Map<String, String> hazardPhrases;
  final Map<HazardZone, String> zonePhrases;
  final Map<String, String> nairaPhrases;

  String buildHazardCue({
    required String hazardLabel,
    required HazardZone zone,
    required bool isCritical,
    int? distanceCm,
  }) {
    final name = hazardPhrases[hazardLabel] ?? 'Obstacle';
    final dir = zonePhrases[zone] ?? '';
    final prefix = isCritical ? stopPrefix : cautionPrefix;
    final distSuffix = distanceCm == null
        ? ''
        : distanceCm < 100
            ? ', $distanceCm centimeters'
            : ', ${(distanceCm / 100.0).toStringAsFixed(1)} meters';
    return '$prefix $name $dir$distSuffix.'.replaceAll('  ', ' ').trim();
  }

  String buildNairaCue(NairaPrediction prediction) {
    if (!prediction.isReliable) return uncertainNaira;
    final phrase = nairaPhrases[prediction.label] ?? uncertainNaira;
    final pct = (prediction.confidence * 100).round();
    return '$phrase. $pct percent confidence.';
  }
}

abstract final class NigerianLanguagePacks {
  static const Map<AppLanguage, LanguagePack> all = {
    AppLanguage.nigerianEnglish: LanguagePack(
      language: AppLanguage.nigerianEnglish,
      stopPrefix: 'Stop!',
      cautionPrefix: 'Caution:',
      clearPath: 'Path looks clear ahead.',
      uncertainNaira:
          'Note unclear. Hold the Naira note steadier or move to brighter light.',
      dimLightPrompt: 'Lighting is dim. Tap the flashlight button to brighten.',
      sosCountdown: 'Emergency SOS in 3 seconds. Tap anywhere to cancel.',
      sosCancelled: 'Emergency SOS cancelled.',
      sosSending: 'Opening offline emergency SMS with your GPS location.',
      noLastCue: 'No recent hazard alert to repeat.',
      hazardPhrases: {
        'open_gutter': 'Open gutter',
        'head_level_obstacle': 'Low obstacle at head height',
        'stairs_steps': 'Steps ahead',
        'vehicle': 'Vehicle nearby',
        'person': 'Person',
      },
      zonePhrases: {
        HazardZone.left: 'on your left',
        HazardZone.center: 'directly ahead',
        HazardZone.right: 'on your right',
      },
      nairaPhrases: {
        'naira_200_old': 'Old two hundred Naira note',
        'naira_200_new': 'Redesigned two hundred Naira note',
        'naira_500_old': 'Old five hundred Naira note',
        'naira_500_new': 'Redesigned five hundred Naira note',
        'naira_1000_old': 'Old one thousand Naira note',
        'naira_1000_new': 'Redesigned one thousand Naira note',
      },
    ),
    AppLanguage.nigerianPidgin: LanguagePack(
      language: AppLanguage.nigerianPidgin,
      stopPrefix: 'Wait! Hold on!',
      cautionPrefix: 'Watch out:',
      clearPath: 'Road clear for front.',
      uncertainNaira:
          'I no see the money well. Hold am steady or on your torchlight.',
      dimLightPrompt: 'Place dark small. Tap torchlight button make light show.',
      sosCountdown: 'Emergency SOS for 3 seconds. Tap screen to stop am.',
      sosCancelled: 'SOS don cancel.',
      sosSending: 'I dey open offline emergency SMS with your GPS location.',
      noLastCue: 'No warning dey to repeat.',
      hazardPhrases: {
        'open_gutter': 'Open gutter dey',
        'head_level_obstacle': 'Something hang low for head',
        'stairs_steps': 'Steps dey',
        'vehicle': 'Motor dey come',
        'person': 'Person dey',
      },
      zonePhrases: {
        HazardZone.left: 'for your left',
        HazardZone.center: 'for front',
        HazardZone.right: 'for your right',
      },
      nairaPhrases: {
        'naira_200_old': 'Old two hundred Naira',
        'naira_200_new': 'New two hundred Naira',
        'naira_500_old': 'Old five hundred Naira',
        'naira_500_new': 'New five hundred Naira',
        'naira_1000_old': 'Old one thousand Naira',
        'naira_1000_new': 'New one thousand Naira',
      },
    ),
    AppLanguage.yoruba: LanguagePack(
      language: AppLanguage.yoruba,
      stopPrefix: 'Duro!',
      cautionPrefix: 'Sora:',
      clearPath: 'Ona mo ni iwaju.',
      uncertainNaira:
          'Owo ko han kedere. Di owo naa mu daradara tabi tan ina.',
      dimLightPrompt: 'Ibi yii ṣokunkun. Tẹ bọtini ina.',
      sosCountdown: 'Ifiranṣẹ pajawiri ni iṣẹju-aaya mẹta. Tẹ lati fagilee.',
      sosCancelled: 'Ifiranṣẹ pajawiri ti fagilee.',
      sosSending: 'N ṣi ifiranṣẹ pajawiri pẹlu ipo GPS rẹ.',
      noLastCue: 'Ko si ikilo tuntun lati tun so.',
      hazardPhrases: {
        'open_gutter': 'Koto omi',
        'head_level_obstacle': 'Ohun idiwọ ni oke ori',
        'stairs_steps': 'Atẹgun',
        'vehicle': 'Ọkọ n bọ',
        'person': 'Eniyan',
      },
      zonePhrases: {
        HazardZone.left: 'ni apa osi rẹ',
        HazardZone.center: 'ni iwaju rẹ',
        HazardZone.right: 'ni apa ọtun rẹ',
      },
      nairaPhrases: {
        'naira_200_old': 'Igba Naira atijọ',
        'naira_200_new': 'Igba Naira tuntun',
        'naira_500_old': 'Ẹẹdẹgbẹta Naira atijọ',
        'naira_500_new': 'Ẹẹdẹgbẹta Naira tuntun',
        'naira_1000_old': 'Ẹgbẹrun kan Naira atijọ',
        'naira_1000_new': 'Ẹgbẹrun kan Naira tuntun',
      },
    ),
  };

  static LanguagePack of(AppLanguage language) =>
      all[language] ?? all[AppLanguage.nigerianEnglish]!;
}

class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.nigerianEnglish;

  void select(AppLanguage language) => state = language;
}

final appLanguageProvider = NotifierProvider<AppLanguageNotifier, AppLanguage>(
  AppLanguageNotifier.new,
);
