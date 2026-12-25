import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'desktop_window.dart';

/// Shared by on-demand and live playback. Pinning also works in the normal window.
class PlaybackWindowButtons extends StatefulWidget {
  const PlaybackWindowButtons({super.key, required this.toggleMini, this.onVideo = true});

  final VoidCallback toggleMini;
  final bool onVideo;

  @override
  State<PlaybackWindowButtons> createState() => _PlaybackWindowButtonsState();
}

class _PlaybackWindowButtonsState extends State<PlaybackWindowButtons> {
  @override
  Widget build(BuildContext context) {
    final window = DesktopWindow.instance;
    final pinned = window.alwaysOnTop;
    final color = widget.onVideo ? Colors.white : null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('window-pin'),
          tooltip: pinned ? '取消置顶' : '窗口置顶',
          onPressed: () => setState(window.toggleAlwaysOnTop),
          icon: Icon(pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, color: color),
        ),
        IconButton(
          key: const Key('window-mini'),
          tooltip: window.mini ? '退出小窗 (Esc)' : '小窗播放',
          onPressed: widget.toggleMini,
          icon: Icon(window.mini ? Icons.open_in_full_rounded : Icons.picture_in_picture_alt_rounded, color: color),
        ),
      ],
    );
  }
}

class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key, required this.player, required this.title, required this.onRestore, this.seekBar});

  final Player? player;
  final String title;
  final VoidCallback onRestore;
  final Widget? seekBar;

  @override
  Widget build(BuildContext context) {
    final current = player;
    return Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?seekBar,
            Row(
              children: [
                if (current != null)
                  StreamBuilder<bool>(
                    stream: current.stream.playing,
                    initialData: current.state.playing,
                    builder: (context, snap) => IconButton(
                      tooltip: snap.data == true ? '暂停' : '播放',
                      onPressed: current.playOrPause,
                      icon: Icon(snap.data == true ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
                    ),
                  ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                PlaybackWindowButtons(toggleMini: onRestore),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
