import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/couple_interaction.dart';
import 'package:siklus/domain/couple_streak_calculator.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';

void main() {
  group('CycleMascotAdvisor', () {
    test('resolves comfyRest during menstrual phase or cramps symptom', () {
      expect(
        CycleMascotAdvisor.resolveMoodState(
          phase: CyclePhase.menstrual,
          todayEntry: null,
        ),
        MascotMoodState.comfyRest,
      );

      expect(
        CycleMascotAdvisor.resolveMoodState(
          phase: CyclePhase.follicular,
          todayEntry: const DayEntry(
            date: '2026-10-29',
            symptoms: {Symptom.cramps},
          ),
        ),
        MascotMoodState.comfyRest,
      );
    });

    test('resolves cravingPouty on luteal phase or sensitive/sad mood', () {
      expect(
        CycleMascotAdvisor.resolveMoodState(
          phase: CyclePhase.luteal,
          todayEntry: null,
        ),
        MascotMoodState.cravingPouty,
      );

      expect(
        CycleMascotAdvisor.resolveMoodState(
          phase: CyclePhase.follicular,
          todayEntry: const DayEntry(
            date: '2026-10-29',
            moods: {Mood.sensitive},
          ),
        ),
        MascotMoodState.cravingPouty,
      );
    });

    test('returns non-empty owner and partner bubble messages for all characters', () {
      for (final character in MascotCharacter.values) {
        final ownerQuotes = CycleMascotAdvisor.bubbleMessages(
          character: character,
          state: MascotMoodState.glowingLove,
          isPartner: false,
          partnerName: 'Nata',
        );
        final partnerQuotes = CycleMascotAdvisor.bubbleMessages(
          character: character,
          state: MascotMoodState.comfyRest,
          isPartner: true,
          partnerName: 'Nata',
        );
        expect(ownerQuotes.length, greaterThanOrEqualTo(3));
        expect(partnerQuotes.length, greaterThanOrEqualTo(3));
        expect(partnerQuotes.first, contains('Nata'));
      }
    });

    test('overrides mascot displayName when customMascotName is non-empty and falls back when blank', () {
      final customQuotes = CycleMascotAdvisor.bubbleMessages(
        character: MascotCharacter.peachBob,
        state: MascotMoodState.sparklingHappy,
        isPartner: false,
        partnerName: 'Nata',
        customMascotName: '  Momo  ',
      );
      expect(customQuotes.any((q) => q.contains('Momo')), isTrue);
      expect(customQuotes.any((q) => q.contains('Mika')), isFalse);

      final fallbackQuotes = CycleMascotAdvisor.bubbleMessages(
        character: MascotCharacter.peachBob,
        state: MascotMoodState.sparklingHappy,
        isPartner: false,
        partnerName: 'Nata',
        customMascotName: '   ',
      );
      expect(fallbackQuotes.any((q) => q.contains('Mika')), isTrue);
    });

    test('returns distinct Indonesian quotes across all 3 MascotVoiceStyles for owner and partner across all moods', () {
      for (final isPartner in [false, true]) {
        for (final mood in MascotMoodState.values) {
          final byStyle = <MascotVoiceStyle, List<String>>{};
          for (final style in MascotVoiceStyle.values) {
            final quotes = CycleMascotAdvisor.bubbleMessages(
              character: MascotCharacter.lilacWave,
              state: mood,
              isPartner: isPartner,
              partnerName: 'Nata',
              customMascotName: 'Lulu',
              voiceStyle: style,
            );
            expect(quotes.length, greaterThanOrEqualTo(3));
            expect(quotes.every((q) => q.trim().isNotEmpty), isTrue);
            if (isPartner) {
              expect(quotes.any((q) => q.contains('Nata')), isTrue);
            } else if (style != MascotVoiceStyle.sweetRomantic ||
                mood != MascotMoodState.cravingPouty) {
              expect(quotes.any((q) => q.contains('Lulu')), isTrue);
            }
            byStyle[style] = quotes;
          }

          expect(
            byStyle[MascotVoiceStyle.sweetRomantic],
            isNot(equals(byStyle[MascotVoiceStyle.cheerfulBright])),
          );
          expect(
            byStyle[MascotVoiceStyle.sweetRomantic],
            isNot(equals(byStyle[MascotVoiceStyle.calmWarm])),
          );
          expect(
            byStyle[MascotVoiceStyle.cheerfulBright],
            isNot(equals(byStyle[MascotVoiceStyle.calmWarm])),
          );
        }
      }
    });
  });

  group('CoupleStreakCalculator', () {
    test('calculates daysTogether accurately including day 1', () {
      final today = DateTime(2026, 10, 29);
      expect(
        CoupleStreakCalculator.daysTogether(
          anniversaryDate: DateTime(2026, 10, 20),
          today: today,
        ),
        10,
      );
      expect(
        CoupleStreakCalculator.daysTogether(
          anniversaryDate: null,
          today: today,
        ),
        isNull,
      );
    });

    test('calculates consecutive care streak across days', () {
      final today = DateTime(2026, 10, 29, 14, 0);
      final interactions = [
        CoupleInteraction(
          id: '1',
          senderUid: 'u1',
          senderName: 'Nata',
          emoji: '🧋',
          text: 'Boba',
          createdAt: DateTime(2026, 10, 29, 10, 0),
          isRead: false,
        ),
        CoupleInteraction(
          id: '2',
          senderUid: 'u2',
          senderName: 'Menza',
          emoji: '🧸',
          text: 'Peluk',
          createdAt: DateTime(2026, 10, 28, 20, 0),
          isRead: true,
        ),
        CoupleInteraction(
          id: '3',
          senderUid: 'u1',
          senderName: 'Nata',
          emoji: '🍫',
          text: 'Cokelat',
          createdAt: DateTime(2026, 10, 27, 9, 0),
          isRead: true,
        ),
      ];

      expect(
        CoupleStreakCalculator.calculateStreak(
          interactions: interactions,
          today: today,
        ),
        3,
      );
    });

    test('preserves streak if no interaction today yet but yesterday had one', () {
      final today = DateTime(2026, 10, 29, 8, 0);
      final interactions = [
        CoupleInteraction(
          id: '1',
          senderUid: 'u2',
          senderName: 'Menza',
          emoji: '🧸',
          text: 'Peluk',
          createdAt: DateTime(2026, 10, 28, 21, 0),
          isRead: true,
        ),
        CoupleInteraction(
          id: '2',
          senderUid: 'u1',
          senderName: 'Nata',
          emoji: '🍫',
          text: 'Cokelat',
          createdAt: DateTime(2026, 10, 27, 15, 0),
          isRead: true,
        ),
      ];

      expect(
        CoupleStreakCalculator.calculateStreak(
          interactions: interactions,
          today: today,
        ),
        2,
      );
    });
  });

  group('MascotCharacter and PartnerAvatar storage keys & asset paths', () {
    test('maps current and legacy mascot keys safely to 3D female presets', () {
      expect(MascotCharacter.fromStorageKey('peachBob'), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('lilacWave'), MascotCharacter.lilacWave);
      expect(MascotCharacter.fromStorageKey('sunnyBlonde'), MascotCharacter.sunnyBlonde);
      expect(MascotCharacter.fromStorageKey('twinBraids'), MascotCharacter.twinBraids);

      // Legacy 2D animal keys
      expect(MascotCharacter.fromStorageKey('mochiKitten'), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('fluffyBunny'), MascotCharacter.lilacWave);
      expect(MascotCharacter.fromStorageKey('babyDino'), MascotCharacter.sunnyBlonde);
      expect(MascotCharacter.fromStorageKey('chibiGirl'), MascotCharacter.twinBraids);

      // Fallback on null or unknown
      expect(MascotCharacter.fromStorageKey(null), MascotCharacter.peachBob);
      expect(MascotCharacter.fromStorageKey('unknown'), MascotCharacter.peachBob);
    });

    test('resolves partner avatar storage keys with safe fallback', () {
      expect(PartnerAvatar.fromStorageKey('skyBangs'), PartnerAvatar.skyBangs);
      expect(PartnerAvatar.fromStorageKey('mochaCurly'), PartnerAvatar.mochaCurly);
      expect(PartnerAvatar.fromStorageKey('glassesNeat'), PartnerAvatar.glassesNeat);
      expect(PartnerAvatar.fromStorageKey('beanieChill'), PartnerAvatar.beanieChill);
      expect(PartnerAvatar.fromStorageKey(null), PartnerAvatar.skyBangs);
      expect(PartnerAvatar.fromStorageKey('invalid'), PartnerAvatar.skyBangs);
    });

    test('generates deterministic WebP asset paths for all characters and moods', () {
      expect(
        MascotCharacter.peachBob.assetPath(MascotMoodState.comfyRest),
        'assets/avatars/female/peachBob_comfyRest.webp',
      );
      expect(
        MascotCharacter.sunnyBlonde.profileAssetPath,
        'assets/avatars/female/sunnyBlonde_sparklingHappy.webp',
      );
      expect(
        PartnerAvatar.mochaCurly.assetPath,
        'assets/avatars/male/mochaCurly.webp',
      );
    });
  });

  group('CycleProfile new fields serialization', () {
    test('parses selectedMascot (including legacy), partnerAvatar, partnerName, and anniversaryDate', () {
      final profile = CycleProfile.fromMap('p1', {
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
        'name': 'Nata',
        'partnerName': 'Menza',
        'selectedMascot': 'fluffyBunny',
        'partnerAvatar': 'glassesNeat',
        'anniversaryDate': '2025-02-14',
      });

      expect(profile.partnerName, 'Menza');
      expect(profile.selectedMascot, MascotCharacter.lilacWave);
      expect(profile.partnerAvatar, PartnerAvatar.glassesNeat);
      expect(profile.anniversaryDate, DateTime(2025, 2, 14));
    });
  });
}
