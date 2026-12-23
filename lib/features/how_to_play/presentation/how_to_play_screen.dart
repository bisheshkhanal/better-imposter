import 'package:flutter/material.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';

/// Offline rules. Each step is printed on the field its screen uses, so the
/// page also teaches the colours: dark means private.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FieldScaffold(
      field: AppField.home,
      appBar: AppBar(
        title: const Text('HOW TO PLAY', key: Key('howto.title')),
      ),
      child: SingleChildScrollView(
        key: const Key('howto.body'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _Band(
              field: AppField.home,
              title: 'One of you is faking it',
              text:
                  'A party game for 3 to 10 players and one phone. Everyone gets the same secret word, except the imposter, who gets nothing and has to bluff.',
              picture: _OddOneOut(),
            ),
            const _Band(
              field: AppField.hidden,
              title: '1. Read in private',
              text:
                  'Pass the phone around. Press and hold your disc, remember what it says, then let go. The crew sees the word. Imposters see no word, just a hint if hints are on. Dark screens are private, so nobody else looks.',
              picture: _TwoDiscs(),
            ),
            _Band(
              field: AppField.talk,
              title: '2. Give a clue',
              text:
                  'A random player starts. Say one short clue about the word, then move to the next speaker. Too vague and you look guilty. Too clear and you hand the imposter the word.',
              picture: Column(
                children: <Widget>[
                  Text('ELEPHANT', style: AppText.title24),
                  const SizedBox(height: AppSpace.x3),
                  const _Clue(seat: 2, text: '“Tusks.”', note: 'crew'),
                  const SizedBox(height: AppSpace.x2),
                  const _Clue(seat: 4, text: '“Um… huge?”', note: 'imposter'),
                ],
              ),
            ),
            const _Band(
              field: AppField.hidden,
              title: '3. Vote in private',
              text:
                  'You vote one at a time, and never for yourself. Whoever gets the most votes is accused. With several imposters, catching any one of them wins it for the crew.\n\nA tie starts a fresh vote. After the third tied vote, the imposters win.',
              picture: _Votes(),
            ),
            const _Band(
              field: AppField.alarm,
              title: '4. Last chance',
              text:
                  'When a single imposter is caught, they get one guess at the word. Capitals, spaces and punctuation don’t matter. A correct guess steals the win.',
              picture: RingMark(size: 104),
            ),
            const _Band(
              field: AppField.won,
              title: '5. Keep score',
              text: 'Points carry over from round to round.',
              picture: _Points(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({
    required this.field,
    required this.title,
    required this.text,
    required this.picture,
  });

  final AppField field;
  final String title;
  final String text;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    return FieldTheme(
      field: field,
      child: ColoredBox(
        color: field.ground,
        child: ResponsiveFrame(
          shrinkWrap: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screen, vertical: AppSpace.x8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(child: picture),
                const SizedBox(height: AppSpace.x5),
                Semantics(
                  header: true,
                  child: Text(title.toUpperCase(), style: AppText.title24),
                ),
                const SizedBox(height: AppSpace.x2),
                Text(text, style: AppText.body17),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of crew marks with one that does not line up.
class _OddOneOut extends StatelessWidget {
  const _OddOneOut();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: Row(
        children: <Widget>[
          for (int i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: RingMark(size: 58, imposter: i == 3),
            ),
        ],
      ),
    );
  }
}

class _TwoDiscs extends StatelessWidget {
  const _TwoDiscs();

  @override
  Widget build(BuildContext context) {
    Widget open(String lead, String word) => Container(
          width: 148,
          height: 148,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.butter,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.chalk, width: 6),
          ),
          child: FittedBox(
            child: Column(
              children: <Widget>[
                Text(lead,
                    style: AppText.strong15.copyWith(color: AppColors.ink)),
                Text(word,
                    style: AppText.title24.copyWith(color: AppColors.ink)),
              ],
            ),
          ),
        );
    return FittedBox(
      child: Row(
        children: <Widget>[
          open('The word is', 'ELEPHANT'),
          const SizedBox(width: AppSpace.x4),
          open('You are the', 'IMPOSTER'),
        ],
      ),
    );
  }
}

class _Clue extends StatelessWidget {
  const _Clue({required this.seat, required this.text, required this.note});

  final int seat;
  final String text;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Token(seat: seat, size: 44),
        const SizedBox(width: AppSpace.x3),
        Flexible(child: Text(text, style: AppText.strong17)),
        const SizedBox(width: AppSpace.x2),
        Text(note),
      ],
    );
  }
}

class _Votes extends StatelessWidget {
  const _Votes();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (final (int seat, int votes) in const <(int, int)>[
            (0, 1),
            (4, 3),
            (7, 0),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < votes; i++)
                    Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.only(bottom: 5),
                      decoration: const BoxDecoration(
                        color: AppColors.butter,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Token(seat: seat, size: 60),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points();

  @override
  Widget build(BuildContext context) {
    Widget row(String who, String points) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(who, style: AppText.strong17)),
              const SizedBox(width: AppSpace.x3),
              Text(points, style: AppText.display34),
            ],
          ),
        );
    return Column(
      children: <Widget>[
        row('Crew wins: each crew member', '+1'),
        const Divider(),
        row('Imposter wins: each imposter', '+2'),
        const Divider(),
        row('Win stolen with a guess: the imposter, and nothing for the crew',
            '+3'),
      ],
    );
  }
}
