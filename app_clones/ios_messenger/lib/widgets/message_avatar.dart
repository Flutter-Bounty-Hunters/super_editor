import "package:ios_messenger/domain/messages_models.dart";
import "package:material_ui/material_ui.dart";

/// Renders a single participant's circular Memoji-style emoji or initials avatar (`S01`, `S13`, `S14`).
class ParticipantAvatar extends StatelessWidget {
  const ParticipantAvatar({
    super.key,
    required this.participant,
    this.size = 44,
    this.borderColor,
    this.borderWidth = 0,
  });

  final ChatParticipant participant;
  final double size;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: participant.avatarColor,
        border: borderWidth > 0 && borderColor != null
            ? Border.all(color: borderColor!, width: borderWidth)
            : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(participant.avatarColor, Colors.white, 0.25)!,
            participant.avatarColor,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        participant.initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.40,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Renders either a 1:1 contact avatar or a group conversation avatar (`S01`, `S06`, `S14`).
class ThreadAvatar extends StatelessWidget {
  const ThreadAvatar({
    super.key,
    required this.thread,
    this.size = 48,
  });

  final ConversationThread thread;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!thread.isGroup) {
      final other = thread.primaryOtherParticipant;
      if (other != null) {
        return ParticipantAvatar(participant: other, size: size);
      }
    }

    final others = thread.participants.where((p) => !p.isMe).take(2).toList();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFDCDCE2),
            ),
          ),
          if (others.isNotEmpty)
            Positioned(
              left: size * 0.08,
              top: size * 0.06,
              child: ParticipantAvatar(participant: others[0], size: size * 0.62),
            ),
          if (others.length > 1)
            Positioned(
              right: size * 0.06,
              bottom: size * 0.06,
              child: ParticipantAvatar(
                participant: others[1],
                size: size * 0.46,
                borderColor: Colors.white,
                borderWidth: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}
