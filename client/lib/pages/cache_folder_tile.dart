import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../cache_folders.dart';

/// The device's two independently configurable cache locations.
class CacheFolderTile extends StatefulWidget {
  const CacheFolderTile({super.key, required this.playback});

  final bool playback;

  @override
  State<CacheFolderTile> createState() => _CacheFolderTileState();
}

class _CacheFolderTileState extends State<CacheFolderTile> {
  bool _busy = false;
  String? _error;

  Future<String?> _pick(CacheFolder folder) async {
    final volumes = await folder.volumes();
    if (!mounted) return null;
    if (volumes.isEmpty) {
      return getDirectoryPath(initialDirectory: folder.unavailable || folder.selected.isEmpty ? null : folder.selected, confirmButtonText: '选择目录');
    }
    return showDialog<String>(
      context: context,
      builder: (_) => _AndroidCacheLocation(volumes: volumes, selected: folder.selected),
    );
  }

  Future<void> _change(CacheFolder folder, {bool reset = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final path = reset ? '' : await _pick(folder);
      if (path == null || !mounted) return;
      await folder.save(path);
    } on Exception {
      if (mounted) setState(() => _error = '无法使用这个位置，请选择有写入权限的其他目录。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final folder = widget.playback ? CacheFolder.playback : CacheFolder.general;
    if (folder == null) return const SizedBox.shrink();
    final local = AppScope.of(context).localEngine;
    if (widget.playback && !local && defaultTargetPlatform == TargetPlatform.android) return const SizedBox.shrink();
    final label = local
        ? '缓存目录'
        : widget.playback
        ? '本机播放器临时目录'
        : '本机海报目录';
    final theme = Theme.of(context);
    final kind = widget.playback ? 'playback' : 'general';
    final error = _error ?? (folder.unavailable && !folder.pending ? '上次选择的位置不可用，本次使用默认目录。' : null);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            key: Key('$kind-cache-folder'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.folder_open_rounded),
            title: Text(label),
            subtitle: Text(folder.selected.isEmpty ? '默认位置' : folder.selected, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _busy ? null : () => _change(folder),
          ),
          if (folder.pending) Text('完全退出并重新打开映舟后生效。旧缓存保留在原处。', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
          if (error != null) Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
          if (folder.selected.isNotEmpty)
            TextButton(key: Key('$kind-cache-reset'), onPressed: _busy ? null : () => _change(folder, reset: true), child: const Text('恢复默认目录')),
        ],
      ),
    );
  }
}

/// Android's engines use files, so offer writable app storage on each mounted
/// volume, including removable media. A document-provider URI isn't a file path.
class _AndroidCacheLocation extends StatefulWidget {
  const _AndroidCacheLocation({required this.volumes, required this.selected});

  final List<String> volumes;
  final String selected;

  @override
  State<_AndroidCacheLocation> createState() => _AndroidCacheLocationState();
}

class _AndroidCacheLocationState extends State<_AndroidCacheLocation> {
  late String _volume;
  late String _name;
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final path = widget.selected;
    _volume = widget.volumes.firstWhere((v) => path == v || path.startsWith('$v/'), orElse: () => widget.volumes.first);
    _name = path.startsWith('$_volume/') ? path.substring(_volume.length + 1) : '';
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _name.isEmpty ? _volume : '$_volume/$_name');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('选择缓存位置'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<String>(
              autofocus: true,
              value: _volume,
              isExpanded: true,
              items: [
                for (final (i, volume) in widget.volumes.indexed)
                  DropdownMenuItem(
                    value: volume,
                    child: Text(switch (i) {
                      0 => '应用内部',
                      1 => '设备存储',
                      _ => '外部存储 ${i - 1}',
                    }),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _volume = v);
              },
            ),
            Text(_volume, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: _name,
              decoration: const InputDecoration(labelText: '子目录名（选填）'),
              onChanged: (name) => _name = name.trim(),
              validator: (_) => _name == '.' || _name == '..' || _name.contains(RegExp(r'[/\\]')) ? '请输入单个目录名称' : null,
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _save, child: const Text('使用此目录')),
      ],
    );
  }
}
