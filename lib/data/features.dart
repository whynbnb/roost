/// 功能开关目录。
///
/// 存储本身是每个子库里的 `feature_flags(key, value, updated_at)` 表：
/// - key 是任意字符串，不建枚举、不加列，新增/删除功能不需要改表；
/// - 布尔值用 `1` / `0` 保存，将来也可以放字符串值；
/// - 这里只提供「已知功能」的默认值与分组，用于设置界面；
///   未知 key 仍会原样保存和展示。
library;

enum FeatureGroup {
  navigation,
  thoughts,
  organize,
  calendar,
  insights,
  data,
  security,
}

class FeatureDef {
  const FeatureDef(
    this.key,
    this.group, {
    this.defaultOn = true,
    this.core = false,
  });

  final String key;
  final FeatureGroup group;

  /// 缺省值：用户没有写过这个 key 时是否开启
  final bool defaultOn;

  /// 核心功能：设置界面里不可关闭
  final bool core;
}

const List<FeatureDef> featureCatalog = [
  // ---------- 导航模块 ----------
  FeatureDef('module.timeline', FeatureGroup.navigation),
  FeatureDef('module.todos', FeatureGroup.navigation),
  FeatureDef('module.tags', FeatureGroup.navigation),
  FeatureDef('module.calendar', FeatureGroup.navigation),
  FeatureDef('module.insights', FeatureGroup.navigation),
  FeatureDef('module.wander', FeatureGroup.navigation),

  // ---------- 思绪 ----------
  FeatureDef('thought.search', FeatureGroup.thoughts),
  FeatureDef('thought.favorites', FeatureGroup.thoughts),
  FeatureDef('thought.pin', FeatureGroup.thoughts),
  FeatureDef('thought.batch', FeatureGroup.thoughts),
  FeatureDef('thought.attachments', FeatureGroup.thoughts),
  FeatureDef('thought.comments', FeatureGroup.thoughts),
  FeatureDef('thought.reactions', FeatureGroup.thoughts),
  FeatureDef('thought.templates', FeatureGroup.thoughts),
  FeatureDef('thought.markdown', FeatureGroup.thoughts),
  FeatureDef('thought.drafts', FeatureGroup.thoughts),
  FeatureDef('thought.lock', FeatureGroup.thoughts),
  FeatureDef('thought.archive', FeatureGroup.thoughts),
  FeatureDef('thought.trash', FeatureGroup.thoughts),
  FeatureDef('thought.move', FeatureGroup.thoughts),
  FeatureDef('thought.timeline', FeatureGroup.thoughts),

  // ---------- 组织 ----------
  FeatureDef('tags.advanced', FeatureGroup.organize),
  FeatureDef('views.smart', FeatureGroup.organize),
  FeatureDef('views.cross_space', FeatureGroup.organize),

  // ---------- 日历 ----------
  FeatureDef('calendar.reminders', FeatureGroup.calendar),
  FeatureDef('calendar.lunar', FeatureGroup.calendar),
  FeatureDef('calendar.recurring', FeatureGroup.calendar),

  // ---------- 洞察 ----------
  FeatureDef('review.yearly', FeatureGroup.insights),

  // ---------- 数据 ----------
  FeatureDef('data.export', FeatureGroup.data),
  FeatureDef('data.backup', FeatureGroup.data),
  FeatureDef('data.sync', FeatureGroup.data),

  // ---------- 安全 ----------
  FeatureDef('security.lock', FeatureGroup.security),
];

final Map<String, FeatureDef> featureCatalogByKey = {
  for (final f in featureCatalog) f.key: f,
};

FeatureDef? featureDefOf(String key) => featureCatalogByKey[key];

/// 未存储时该 key 的默认值；未知 key 默认关闭
bool featureDefaultOf(String key) => featureDefOf(key)?.defaultOn ?? false;

bool parseFeatureValue(String? raw, String key) {
  if (raw == null) return featureDefaultOf(key);
  final v = raw.trim().toLowerCase();
  return v == '1' || v == 'true' || v == 'yes' || v == 'on';
}

String encodeFeatureValue(bool value) => value ? '1' : '0';
