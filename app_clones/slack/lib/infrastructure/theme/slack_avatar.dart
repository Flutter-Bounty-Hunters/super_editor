import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Authentic Slack rounded-square user avatar with optional presence badge (`S01`, `S10`).
class SlackAvatar extends StatelessWidget {
  const SlackAvatar({
    super.key,
    required this.user,
    this.size = SlackLayout.messageAvatarSize,
    this.borderRadius,
    this.showPresence = false,
    this.presenceRingColor,
  });

  final SlackUser user;
  final double size;
  final double? borderRadius;
  final bool showPresence;
  final Color? presenceRingColor;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final radius = borderRadius ?? (size >= 30 ? 6.0 : 4.0);
    final ringColor = presenceRingColor ?? palette.mainCanvasBg;

    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: user.avatarColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Text(
        user.initials,
        style: TextStyle(
          fontFamily: SlackTypography.primaryFontFamily,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          height: 1.0,
        ),
      ),
    );

    if (!showPresence) {
      return badge;
    }

    final dotSize = size >= 30 ? 11.0 : 8.5;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          badge,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: ringColor,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(1.8),
              child: SlackPresenceDot(
                presence: user.presence,
                size: dotSize - 3.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Active green / hollow away / DND presence dot (`S01`, `S10`).
class SlackPresenceDot extends StatelessWidget {
  const SlackPresenceDot({
    super.key,
    required this.presence,
    this.size = 8,
    this.awayBorderColor,
  });

  final SlackPresence presence;
  final double size;
  final Color? awayBorderColor;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    if (presence == SlackPresence.active) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.presenceActiveGreen,
          shape: BoxShape.circle,
        ),
      );
    }
    if (presence == SlackPresence.dnd) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Color(0xFFE01E5A),
          shape: BoxShape.circle,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: awayBorderColor ?? palette.secondaryMutedInk,
          width: 1.5,
        ),
      ),
    );
  }
}
