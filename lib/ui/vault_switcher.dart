import 'package:flutter/material.dart';

import '../data/database_provider.dart';
import '../l10n/app_localizations.dart';
import '../pages/spaces_page.dart';

/// 移动端 AppBar 左上角切换入口；桌面端（宽屏）改在导航栏左下角显示
Widget? appBarSpaceSwitcher(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 720
        ? null
        : const SpaceSwitchButton.leading();

/// 空间快速切换：点按弹出清单，选中即切换当前空间（独立数据库）
class SpaceSwitchButton extends StatelessWidget {
  /// 导航栏底部窄条样式（图标+名称竖排）
  const SpaceSwitchButton.rail({super.key}) : _style = _SpaceStyle.rail;

  /// AppBar leading 样式：仅图标的圆角方块
  const SpaceSwitchButton.leading({super.key}) : _style = _SpaceStyle.leading;

  final _SpaceStyle _style;

  Future<void> _switch(BuildContext context, String id) async {
    final store = DataStore.instance;
    if (id == store.activeSpace?.id) return;
    try {
      await store.setActiveSpace(id);
      await store.checkHealth();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final store = DataStore.instance;
    final current = store.activeSpace;
    if (current == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context)!;

    final Widget label;
    switch (_style) {
      case _SpaceStyle.rail:
        label = SizedBox(
          width: 72,
          height: 52,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.folder_outlined,
                size: 22,
                color: current.color == null ? scheme.primary : Color(current.color!),
              ),
              const SizedBox(height: 2),
              Text(
                current.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: current.color == null
                          ? scheme.primary
                          : Color(current.color!),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        );
      case _SpaceStyle.leading:
        label = Align(
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.folder_outlined,
              size: 24,
              color: current.color == null
                  ? scheme.onSurfaceVariant
                  : Color(current.color!),
            ),
          ),
        );
    }

    return PopupMenuButton<String>(
      borderRadius: BorderRadius.circular(12),
      tooltip: _style == _SpaceStyle.leading ? current.name : l.spacesTitle,
      onSelected: (id) {
        if (id == '__manage__') {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SpacesPage()),
          );
          return;
        }
        _switch(context, id);
      },
      itemBuilder: (context) => [
        for (final space in store.spaces)
          CheckedPopupMenuItem(
            value: space.id,
            checked: space.id == current.id,
            child: Text(space.name, overflow: TextOverflow.ellipsis),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: '__manage__',
          child: Row(
            children: [
              const Icon(Icons.tune, size: 18),
              const SizedBox(width: 8),
              Text(l.manageSpaces),
            ],
          ),
        ),
      ],
      child: label,
    );
  }
}

enum _SpaceStyle { rail, leading }
