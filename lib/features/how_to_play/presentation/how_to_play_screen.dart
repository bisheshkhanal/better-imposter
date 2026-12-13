import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/paper_card.dart';
import 'package:better_imposter/core/widgets/redaction_bar.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';

/// Compact, offline rules for the Case File game flow.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HOW TO PLAY', key: Key('howto.title')),
      ),
      body: ResponsiveFrame(
        child: SingleChildScrollView(
          key: const Key('howto.body'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.x4,
            AppSpace.screen,
            AppSpace.x8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('THE CASE', style: AppText.display56),
              const SizedBox(height: AppSpace.x2),
              Text(
                'A pass-and-play party game for 3 to 10 players. One phone, one secret word, at least one imposter.',
                style: AppText.body16.copyWith(color: AppColors.fog),
              ),
              const SizedBox(height: AppSpace.x8),
              const _Step(
                number: '01',
                title: 'Read in private',
                text:
                    'Pass the phone around entry order. Press and hold your card, remember your role, then release it. The crew sees the word. Imposters see no word, plus a hint if hints are on.',
              ),
              const SizedBox(height: AppSpace.x6),
              const _Step(
                number: '02',
                title: 'Give a clue',
                text:
                    'A random player starts. Give a short clue, then move to the next speaker. Keep it specific enough for the crew to trust you and vague enough to hide the word.',
              ),
              const SizedBox(height: AppSpace.x6),
              PaperCard(
                tab: 'Example',
                padding: const EdgeInsets.all(AppSpace.x5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'THE WORD',
                      style: AppText.label11.copyWith(
                        color: AppColors.paperInk.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x3),
                    Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Text(
                          'ELEPHANT',
                          style: AppText.display32.copyWith(
                            color: AppColors.paperInk,
                          ),
                        ),
                        const RedactionBar(height: 36),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x3),
                    Text(
                      'Crew clue: “Tusks.” Imposter clue: “Huge.”',
                      style: AppText.body14.copyWith(color: AppColors.paperInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x8),
              const _Step(
                number: '03',
                title: 'Vote in private',
                text:
                    'Everyone votes one at a time and cannot vote for themselves. The player with the most votes is accused. With several imposters, catching any one of them is a crew win.',
              ),
              const SizedBox(height: AppSpace.x6),
              const _Step(
                number: '04',
                title: 'Break a tie',
                text:
                    'A tie starts a fresh vote. After the third tied vote, the imposters win by default.',
              ),
              const SizedBox(height: AppSpace.x6),
              const _Step(
                number: '05',
                title: 'One last chance',
                text:
                    'When a single imposter is caught, they get one guess at the secret word. A correct guess steals the win. The guess is trimmed and ignores letter case.',
              ),
              const SizedBox(height: AppSpace.x6),
              const _Step(
                number: '06',
                title: 'Count the points',
                text:
                    'A crew win gives every crew member 1 point. An imposter win gives every imposter 2 points. A correct single-imposter guess gives that imposter 3 points total and removes the crew award.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.text});

  final String number;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 56,
          child: Text(
            number,
            style: AppText.display56.copyWith(color: AppColors.signal),
          ),
        ),
        const SizedBox(width: AppSpace.x4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title.toUpperCase(), style: AppText.title22),
                const SizedBox(height: AppSpace.x2),
                Text(text,
                    style: AppText.body16.copyWith(color: AppColors.fog)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
