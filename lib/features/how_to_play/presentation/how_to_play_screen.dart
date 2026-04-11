import 'package:flutter/material.dart';

/// How to Play screen — scannable game rules and instructions.
///
/// Standard secondary screen with an AppBar back button.
/// All content is static and offline — no network dependencies.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'How to Play',
          style: theme.textTheme.titleLarge,
        ),
      ),
      body: SingleChildScrollView(
        key: const Key('howto.body'),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Overview ──────────────────────────────────────────
            _SectionHeader(
              icon: Icons.groups_rounded,
              title: 'The Game',
              color: colors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              'BetterImposter is a party game for 3–10 players on a '
              'single shared device. Everyone receives the same '
              'secret word — except the imposter, who gets nothing.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            // ── Word Reveal ───────────────────────────────────────
            _SectionHeader(
              icon: Icons.touch_app_rounded,
              title: 'Word Reveal',
              color: colors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              'Players take turns. Tap the card to reveal your word, '
              'memorize it, then tap again to hide it and pass the '
              'device to the next player. The imposter will see '
              '"You are the imposter!" instead of the secret word.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            // ── The Imposter's Goal ──────────────────────────────
            _SectionHeader(
              icon: Icons.person_off_rounded,
              title: 'The Imposter',
              color: colors.error,
            ),
            const SizedBox(height: 8),
            Text(
              'If you are the imposter, your goal is to blend in. '
              'Listen carefully to what others say, pick up context '
              'clues, and try to figure out the secret word — all '
              'without getting caught.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            // ── Discussion & Voting ──────────────────────────────
            _SectionHeader(
              icon: Icons.how_to_vote_rounded,
              title: 'Discussion & Voting',
              color: colors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              'After everyone has seen their word, take turns '
              'describing it with a single clue — be subtle enough '
              'that the imposter can\'t guess the word, but clear '
              'enough that other players know you aren\'t faking it. '
              'When ready, players vote one at a time in private. '
              'If votes are tied, re-vote until a majority is reached.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            // ── Hints ────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.lightbulb_outline_rounded,
              title: 'Hints',
              color: colors.tertiary,
            ),
            const SizedBox(height: 8),
            Text(
              'When hints are enabled, the imposter sees a few hint '
              'chips during the reveal phase. These give the imposter '
              'a fighting chance to figure out the secret word and '
              'blend in more convincingly. The host can toggle hints '
              'on or off in the setup options.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            // ── Winning ──────────────────────────────────────────
            _SectionHeader(
              icon: Icons.emoji_events_rounded,
              title: 'Winning',
              color: colors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              'The crew wins if they correctly identify the imposter '
              'by vote. If there is only one imposter and they are '
              'caught, they get one chance to guess the secret word '
              'and steal the win. The imposters win if a crewmate is '
              'voted out, or by default after three tied voting rounds.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 32),

            // ── Tip ──────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withAlpha(80),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.primary.withAlpha(40),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.tips_and_updates_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pro tip: Keep your clues vague enough to avoid '
                      'helping the imposter, but specific enough to '
                      'prove you know the word!',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// A styled section heading with an icon.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
