// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '思栖';

  @override
  String get navHome => '思绪';

  @override
  String get navCalendar => '日历';

  @override
  String get navWander => '漫步';

  @override
  String get navSettings => '设置';

  @override
  String get newThought => '新的思绪';

  @override
  String get editThought => '编辑思绪';

  @override
  String get spaceLabel => '空间';

  @override
  String get spacesTitle => '空间';

  @override
  String get viewsTitle => '视图';

  @override
  String get allSpaces => '全部空间';

  @override
  String get newSpace => '新建空间';

  @override
  String get newSpaceHint => '空间是彼此独立的数据库文件';

  @override
  String get spaceName => '空间名称';

  @override
  String get spaceNameEmpty => '空间名称不能为空';

  @override
  String get renameSpace => '重命名空间';

  @override
  String get deleteSpace => '删除空间';

  @override
  String get deleteSpaceTitle => '删除空间？';

  @override
  String get deleteSpaceBody => '该空间的全部思绪、标签、模板与附件都会被永久删除。';

  @override
  String get keepOneSpace => '至少保留一个空间';

  @override
  String get newView => '新建视图';

  @override
  String get editView => '编辑视图';

  @override
  String get viewName => '视图名称';

  @override
  String get viewNameEmpty => '视图名称不能为空';

  @override
  String get deleteView => '删除视图';

  @override
  String get deleteViewTitle => '删除视图？';

  @override
  String get deleteViewBody => '只会删除视图本身，底层空间数据不受影响。';

  @override
  String get viewSpacesHint => '选择参与聚合的空间（不选 = 全部）';

  @override
  String get viewFilterHint => '过滤条件';

  @override
  String get filterStarred => '只看星标';

  @override
  String get filterWeekend => '只看周末';

  @override
  String get manageViews => '管理视图';

  @override
  String get manageSpaces => '管理空间';

  @override
  String get noViews => '还没有视图';

  @override
  String get noSpaces => '还没有空间';

  @override
  String get thoughtHint => '此刻在想什么？';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get cancel => '取消';

  @override
  String get confirmDeleteTitle => '删除这条思绪？';

  @override
  String get confirmDeleteBody => '删除后无法恢复。';

  @override
  String get emptyThoughts => '还没有思绪。\n写下第一条吧。';

  @override
  String get emptyDay => '这一天没有记录。';

  @override
  String get addEntry => '记一条';

  @override
  String get recordDay => '记录日';

  @override
  String get moodLabel => '心情';

  @override
  String get star => '收藏';

  @override
  String get unstar => '取消收藏';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get emptyFavoritesHint => '还没有收藏的思绪。\n点思绪卡片上的星标即可收藏。';

  @override
  String get tagEditorTitle => '编辑标签';

  @override
  String createdAtLabel(String date) {
    return '创建于 $date';
  }

  @override
  String get tagName => '名称';

  @override
  String get tagIcon => '图标';

  @override
  String get tagEmoji => 'Emoji';

  @override
  String get glyphHint => '输入任意字符或 Emoji';

  @override
  String get glyphOnlyOne => '只能输入一个字符或一个 Emoji';

  @override
  String get noIcon => '无';

  @override
  String get tagColor => '颜色';

  @override
  String get defaultColor => '默认';

  @override
  String get kindMood => '心情';

  @override
  String get kindNormal => '标签';

  @override
  String get createMoodTag => '新建心情';

  @override
  String get searchHint => '搜索思绪…';

  @override
  String get wanderTitle => '每日漫步';

  @override
  String get onThisDayHeader => '那年今日';

  @override
  String get randomHeader => '随机漫游';

  @override
  String get thisWeekTitle => '本周回顾';

  @override
  String get thisMonthTitle => '本月回顾';

  @override
  String get recapEmpty => '这段时间还没有记录。';

  @override
  String get showAll => '显示全部';

  @override
  String get collapse => '收起';

  @override
  String get templatesTitle => '写作模板';

  @override
  String get templatesHint => '预设多行文本（如“今日三问”），写思绪时一键插入。';

  @override
  String get manageTemplates => '管理模板';

  @override
  String get insertTemplate => '插入模板';

  @override
  String get pickTemplate => '选择模板';

  @override
  String get newTemplate => '新建模板';

  @override
  String get editTemplate => '编辑模板';

  @override
  String get templateName => '模板名称';

  @override
  String get templateContent => '内容';

  @override
  String get templateHint => '可含多行；插入后可自由编辑。';

  @override
  String get templatesEmpty => '还没有模板。\n点右下角 + 新建一个，如“今日三问”。';

  @override
  String get templateNameEmpty => '模板名不能为空';

  @override
  String get templateContentEmpty => '模板内容不能为空';

  @override
  String get deleteTemplateTitle => '删除这个模板？';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String onThisDay(int years) {
    return '$years 年前的今天';
  }

  @override
  String get noMemories => '还没有可以回味的记忆。\n写一段时间后再来看看。';

  @override
  String get shuffle => '换一换';

  @override
  String entriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
      zero: '无记录',
    );
    return '$_temp0';
  }

  @override
  String streak(int days) {
    return '连续 $days 天';
  }

  @override
  String totalEntries(int count) {
    return '共 $count 条';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsTabAppearance => '外观';

  @override
  String get settingsTabGeneral => '通用';

  @override
  String get settingsTabWriting => '写作';

  @override
  String get settingsTabSecurity => '安全';

  @override
  String get settingsTabData => '数据';

  @override
  String get themeTitle => '主题';

  @override
  String get themeColorTitle => '主题色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get languageTitle => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get less => '少';

  @override
  String get more => '多';

  @override
  String get today => '今天';

  @override
  String get saved => '已保存';

  @override
  String get todayEntryExists => '今天已经写过啦，不错。';

  @override
  String wordCount(int count) {
    return '$count 字';
  }

  @override
  String get filterAll => '全部';

  @override
  String get filterByMood => '按心情筛选';

  @override
  String get navTags => '标签';

  @override
  String get tagsEmpty => '还没有标签。\n给思绪添加标签后会显示在这里。';

  @override
  String get tagHint => '标签（用空格分隔）';

  @override
  String get tagAdd => '添加';

  @override
  String get renameTag => '重命名标签';

  @override
  String get deleteTag => '删除标签';

  @override
  String deleteTagBody(int count) {
    return '该标签将从 $count 条思绪中移除，思绪本身不会被删除。';
  }

  @override
  String get tagNameEmpty => '标签名不能为空';

  @override
  String get tagExists => '已存在同名标签';

  @override
  String get addTag => '新建标签';

  @override
  String get addMood => '新建心情';

  @override
  String get moodManagement => '心情管理';

  @override
  String moodCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个心情',
    );
    return '$_temp0';
  }

  @override
  String get moodsEmpty => '还没有心情。\n点右上角 + 新建一个。';

  @override
  String get viewEntries => '查看思绪';

  @override
  String yearTotal(int year, int count) {
    return '$year 年 · $count 条';
  }

  @override
  String get keepWriting => '继续记录';

  @override
  String longestStreak(Object days) {
    return '最长 $days 天';
  }

  @override
  String get longestStreakLabel => '最长连击';

  @override
  String get confirm => '确认';

  @override
  String get keepGoing => '继续';

  @override
  String get vaultTitle => '保险库';

  @override
  String get vaultSectionHint => '每个保险库的思绪与标签完全独立。';

  @override
  String get vaultActive => '当前';

  @override
  String get createVault => '新建保险库';

  @override
  String get vaultNameHint => '保险库名称';

  @override
  String get vaultCreated => '已创建并切换到新保险库';

  @override
  String get renameVault => '重命名保险库';

  @override
  String get deleteVault => '删除保险库';

  @override
  String deleteVaultBody(String name) {
    return '将永久删除「$name」中的全部数据，且无法恢复。';
  }

  @override
  String get vaultDeleted => '已删除保险库';

  @override
  String get lastVaultWarn => '至少保留一个保险库';

  @override
  String get dataSection => '数据';

  @override
  String get exportData => '导出数据';

  @override
  String get importData => '导入数据（合并）';

  @override
  String get resetMoodTags => '重置心情标签';

  @override
  String get resetAllData => '清空全部数据';

  @override
  String get exportDone => '已导出';

  @override
  String get exportUnsupported => '当前平台不支持导出';

  @override
  String get importMergeBody => '导入的思绪与标签将合并到现有数据中。';

  @override
  String importDone(int count) {
    return '已导入 $count 条';
  }

  @override
  String get importInvalid => '文件格式不正确';

  @override
  String get resetMoodBody => '将删除全部心情标签及其标记，然后恢复预设心情。普通标签与思绪不受影响。';

  @override
  String get resetAllBody1 => '将删除全部思绪、标签与心情，此操作无法撤销。';

  @override
  String get doubleConfirmTitle => '二次确认';

  @override
  String get doubleConfirmClear => '再确认一次：真的要清空本地数据吗？';

  @override
  String get confirmClear => '确认清空';

  @override
  String get resetDone => '已重置';

  @override
  String get opFailed => '操作失败';

  @override
  String get dataCorruptTitle => '数据异常';

  @override
  String get dataCorruptBody => '本地数据无法读取，可能已损坏。清理后应用将重置为初始状态（恢复预设心情），此操作无法撤销。';

  @override
  String get cleanData => '清理数据';

  @override
  String get attachments => '附件';

  @override
  String get commentsLabel => '评论';

  @override
  String get commentHint => '写下评论…';

  @override
  String get addComment => '添加评论';

  @override
  String get deleteComment => '删除评论';

  @override
  String get reactionsLabel => '反应';

  @override
  String get addReaction => '添加反应';

  @override
  String get deleteReaction => '移除反应';

  @override
  String get archiveTrashTitle => '归档与回收站';

  @override
  String get archiveTab => '归档';

  @override
  String get trashTab => '回收站';

  @override
  String get archive => '归档';

  @override
  String get unarchive => '取消归档';

  @override
  String get moveToTrash => '删除';

  @override
  String get restore => '恢复';

  @override
  String get deleteForever => '永久删除';

  @override
  String get deleteForeverBody => '永久删除后无法恢复。';

  @override
  String get emptyTrash => '清空回收站';

  @override
  String get emptyTrashBody => '将永久删除回收站中的全部思绪，无法恢复。';

  @override
  String get emptyArchiveHint => '还没有归档的思绪';

  @override
  String get emptyTrashHint => '回收站是空的';

  @override
  String get trashRetentionHint => '回收站中的思绪将在 7 天后自动清除。';

  @override
  String get movedToTrash => '已移入回收站';

  @override
  String get undo => '撤销';

  @override
  String get archiveHint => '归档 ≠ 删除：归档的思绪会一直保留在这里，可随时取消归档。';

  @override
  String get navInsights => '洞察';

  @override
  String get insightsTitle => '洞察';

  @override
  String get insightsOverview => '概览';

  @override
  String get totalThoughts => '总思绪';

  @override
  String get totalWords => '总字数';

  @override
  String get activeDays => '活跃天数';

  @override
  String get currentStreak => '当前连击';

  @override
  String daysValue(num count) {
    return '$count 天';
  }

  @override
  String get insightsMonthly => '月度趋势';

  @override
  String get seriesThoughts => '条数';

  @override
  String get seriesWords => '字数';

  @override
  String get insightsMood => '心情';

  @override
  String get moodDistribution => '心情分布';

  @override
  String get insightsTags => '标签 Top';

  @override
  String get insightsWritingTime => '写作时段';

  @override
  String get insightsCalendar => '日历洞察';

  @override
  String get eventTotal => '事件总数';

  @override
  String get eventTypeDistribution => '类型分布';

  @override
  String get insightsEmpty => '暂无数据';

  @override
  String get addImage => '添加图片';

  @override
  String get recordAudio => '录音';

  @override
  String get recordHint => '点按开始录音';

  @override
  String get recording => '录音中';

  @override
  String get stopRecord => '停止';

  @override
  String get play => '播放';

  @override
  String get pause => '暂停';

  @override
  String get attachmentTooLarge => '文件过大（单个最多 20 MB）';

  @override
  String get micPermissionDenied => '未获得麦克风权限';

  @override
  String get specialDaysTitle => '特殊日子';

  @override
  String get specialDaysHint => '以特殊思绪记录（万物皆思绪），每年同日循环出现。';

  @override
  String get specialDayEmpty => '还没有特殊日子';

  @override
  String get addSpecialDay => '添加特殊日子';

  @override
  String get specialDayNameHint => '名称，如：妈妈的生日';

  @override
  String get specialDayDate => '日期';

  @override
  String get holidayPlanTitle => '放假安排';

  @override
  String get holidayPlanHint => '周六日默认休息；点按日期可设为休/班，国家法定假日与调休手动录入。';

  @override
  String get restLabel => '休';

  @override
  String get workLabel => '班';

  @override
  String get clearFlag => '清除标记';

  @override
  String get defaultRestLabel => '默认休';

  @override
  String get glyphRest => '休';

  @override
  String get glyphWork => '班';

  @override
  String get weekStartTitle => '每周起始日';

  @override
  String get weekStartSunday => '周日';

  @override
  String get weekStartMonday => '周一';

  @override
  String get calendarManageTitle => '日历管理';

  @override
  String get dayEventsLabel => '事件';

  @override
  String get eventTypesSection => '事件类型';

  @override
  String get specialThoughtsSection => '特殊日子（思绪）';

  @override
  String get addEventType => '新建类型';

  @override
  String get editType => '编辑类型';

  @override
  String get typeNameHint => '名称，如：2026 法定节假日';

  @override
  String get markNone => '无';

  @override
  String get cornerGlyphHint => '字符角标（可选）';

  @override
  String get statusPresetTitle => '状态预设';

  @override
  String get statusLabel => '状态';

  @override
  String get statusNameHint => '状态名（如：已完成）';

  @override
  String get statusGlyphHint => '字符';

  @override
  String get addStatus => '添加状态';

  @override
  String get statusRest => '放假';

  @override
  String get statusMakeup => '补班';

  @override
  String get addEvent => '添加事件';

  @override
  String get editEvent => '编辑事件';

  @override
  String get deleteEvent => '删除事件';

  @override
  String get eventTitleHint => '标题（可选，默认用类型名）';

  @override
  String get startDateLabel => '开始日期';

  @override
  String get endDateLabel => '结束日期（可选，长按清除）';

  @override
  String get recordAsThought => '同时记录为思绪';

  @override
  String get deleteType => '删除类型';

  @override
  String deleteTypeBody(String name) {
    return '将删除\"$name\"及其下全部事件。';
  }

  @override
  String get emptyTypes => '还没有类型，点右下角新建';

  @override
  String eventsCount(int count) {
    return '$count 个事件';
  }

  @override
  String get presetHoliday => '法定节假日';

  @override
  String get presetMakeup => '调休补班';

  @override
  String get presetBirthday => '生日';

  @override
  String get presetPeriod => '月经周期';

  @override
  String get presetTravel => '旅行';

  @override
  String get counterType => '计数器';

  @override
  String get counterHint => '每天可 +1 计次（打卡、次数统计），不涉及日期区间';

  @override
  String get counterLabel => '计数器';

  @override
  String get addOne => '+1';

  @override
  String totalCount(int count) {
    return '累计 $count 次';
  }

  @override
  String get presetCheckIn => '打卡';

  @override
  String get kindHoliday => '法定节假日（含调休）';

  @override
  String get kindCustom => '自定义';

  @override
  String get typeNameSimpleHint => '名称';

  @override
  String get instancesHint => '上方为显示在日历上的实例；下方仅定义类型（如\"生日\"下建\"妈妈的生日\"实例）。';

  @override
  String get emptyEvents => '还没有事件，点下方\"添加事件\"';

  @override
  String get pickTypeTitle => '选择类型';

  @override
  String get noEventTypes => '请先在下方创建类型';

  @override
  String get calendarLink => '关联到日历';

  @override
  String get addToCalendar => '添加到日历';

  @override
  String get unlinkEvent => '取消关联';

  @override
  String get newEvent => '新建事件';

  @override
  String get linkExistingHint => '当天已有事件（可直接关联）';

  @override
  String get navTodos => '待办';

  @override
  String get todosTitle => '待办';

  @override
  String get todoBadgeHint => '标记为完成态的状态（如：已完成）；未完成的事件会汇总在待办视图。';

  @override
  String get statusDoneToggle => '完成态';

  @override
  String get todosEmpty => '没有待办。给类型加一个完成态状态，事件未完成时就会出现在这里。';

  @override
  String get todoComplete => '完成';

  @override
  String todoCompleted(String title) {
    return '已完成「$title」';
  }

  @override
  String get todoNoStatus => '无状态';

  @override
  String get lockTitle => '应用锁';

  @override
  String get lockSectionHint => '为应用设置密码；上锁的思绪不参与搜索，查看详情需先解锁。';

  @override
  String get lockChooseMethod => '选择解锁方式';

  @override
  String get lockPin => 'PIN 码';

  @override
  String get lockPattern => '九宫格图案';

  @override
  String get lockSetPin => '设置 PIN 码';

  @override
  String get lockSetPattern => '设置图案';

  @override
  String get lockEnterPinHint => '输入 4-8 位数字';

  @override
  String get lockConfirmHint => '再输入一次确认';

  @override
  String get lockPatternHint => '连接至少 4 个点';

  @override
  String get lockMismatch => '两次输入不一致';

  @override
  String get lockWrong => '密码错误';

  @override
  String get lockPatternShort => '至少连接 4 个点';

  @override
  String get lockVerifyTitle => '已上锁';

  @override
  String get lockPrivate => '设为私密';

  @override
  String get lockUnlockEntry => '取消私密';

  @override
  String get lockChange => '更换密码';

  @override
  String get lockTurnOff => '关闭应用锁';

  @override
  String get lockTurnOffBody => '关闭后，私密思绪将不再需要解锁即可查看（私密标记仍保留）。';

  @override
  String get lockLockNow => '立即上锁';

  @override
  String get lockedBadge => '私密';

  @override
  String get lockProtectedHint => '私密思绪不出现在搜索与漫步中。';

  @override
  String get advancedTagsSection => '高级标签';

  @override
  String get advancedTagsHint => '给思绪按需添加标签组；组内可单选或多选。';

  @override
  String get advancedTagsEmpty => '还没有添加标签组';

  @override
  String get addTagCategory => '添加标签组';

  @override
  String get removeTagCategory => '移除标签组';

  @override
  String get allTagCategoriesAdded => '已添加全部标签组';

  @override
  String get addOption => '新建选项';

  @override
  String get optionsEmpty => '还没有选项，点右上角 + 新建';

  @override
  String optionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个选项',
      zero: '无选项',
    );
    return '$_temp0';
  }

  @override
  String get categorySingle => '单选';

  @override
  String get categoryMulti => '多选';

  @override
  String get editTagCategory => '编辑标签组';

  @override
  String get deleteTagCategory => '删除标签组';

  @override
  String deleteTagCategoryBody(String name) {
    return '将删除「$name」及其全部选项，相关思绪上的该组标签值也会一并移除。';
  }

  @override
  String get normalTagsSection => '普通标签';

  @override
  String get viewKeywordLabel => '关键词';

  @override
  String get viewKeywordHint => '只保留包含这段文字的思绪';

  @override
  String get filterDateRange => '日期范围';

  @override
  String get filterFromDate => '起始日期';

  @override
  String get filterToDate => '结束日期';

  @override
  String get filterAnyDate => '不限';

  @override
  String get clearFilter => '清除条件';

  @override
  String filterSummary(String summary) {
    return '筛选：$summary';
  }

  @override
  String get searchTitle => '搜索';

  @override
  String get searchAllSpacesChip => '全部库';

  @override
  String get searchCurrentSpaceChip => '当前库';

  @override
  String get searchIncludeArchived => '含归档';

  @override
  String get searchIncludeTrash => '含回收站';

  @override
  String get searchEmptyHint => '输入关键词，跨所有库搜索思绪。';

  @override
  String get searchNoResults => '没有找到匹配的思绪';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条结果',
      zero: '无结果',
    );
    return '$_temp0';
  }

  @override
  String get searchHistoryTitle => '最近搜索';

  @override
  String get searchClearHistory => '清除历史';

  @override
  String get searchLockedExcluded => '私密思绪不参与搜索';

  @override
  String searchInSpace(String name) {
    return '在「$name」中搜索';
  }

  @override
  String get backupSection => '备份与恢复';

  @override
  String get backupNow => '立即备份';

  @override
  String get backupAuto => '每日自动备份';

  @override
  String get backupAutoHint => '启动时若距上次备份超过 24 小时，自动备份一次';

  @override
  String lastBackup(String time) {
    return '上次备份：$time';
  }

  @override
  String get noBackups => '还没有备份';

  @override
  String get backupDone => '备份完成';

  @override
  String get backupFailed => '备份失败';

  @override
  String get backupRestore => '从备份恢复';

  @override
  String get backupRestoreBody => '将把备份中的库与思绪合并导入，重复条目会自动跳过。';

  @override
  String backupRestored(int count) {
    return '已恢复 $count 条思绪';
  }

  @override
  String get backupDelete => '删除备份';

  @override
  String get backupDeleteBody => '删除这份备份文件？';

  @override
  String get backupFolder => '备份位置';

  @override
  String get backupKeepHint => '最多保留 10 份备份';

  @override
  String get backupListTitle => '选择备份';

  @override
  String get exportSpace => '导出此库';

  @override
  String get importSpace => '导入到此库';

  @override
  String exportSpaceDone(String name) {
    return '已导出「$name」';
  }

  @override
  String importSpaceBody(String name) {
    return '把备份导入「$name」？重复条目会自动跳过。';
  }

  @override
  String importSpaceDone(int count) {
    return '已导入 $count 条';
  }

  @override
  String get recoverMeta => '尝试重建管理库';

  @override
  String get recoverMetaBody => '扫描本机现有的子库文件并重建管理库，不会删除任何思绪。';

  @override
  String get recoverMetaDone => '管理库已重建';

  @override
  String get recoverFromBackup => '从备份文件恢复';

  @override
  String get recoverDone => '恢复完成';

  @override
  String get moveToSpace => '移动到其他库';

  @override
  String get moveToSpaceTitle => '移动到';

  @override
  String moveDone(String name) {
    return '已移动到「$name」';
  }

  @override
  String get pin => '置顶';

  @override
  String get unpin => '取消置顶';

  @override
  String get select => '多选';

  @override
  String selectedCount(int count) {
    return '已选 $count 条';
  }

  @override
  String get selectAll => '全选';

  @override
  String get exitSelection => '退出多选';

  @override
  String get batchTag => '添加标签';

  @override
  String get tagNamePrompt => '标签名';

  @override
  String batchDone(int count) {
    return '已完成 $count 条';
  }

  @override
  String get draftFound => '发现未保存的草稿';

  @override
  String get restoreDraft => '恢复草稿';

  @override
  String get discardDraft => '丢弃草稿';

  @override
  String get addFile => '添加文件';

  @override
  String get reminderLabel => '提醒';

  @override
  String get remindNone => '不提醒';

  @override
  String get remindAtNine => '当天 09:00';

  @override
  String get remindDayBefore => '提前 1 天';

  @override
  String get remindThreeDays => '提前 3 天';

  @override
  String get remindWeekBefore => '提前 1 周';

  @override
  String get repeatLabel => '重复';

  @override
  String get repeatNone => '不重复';

  @override
  String get repeatWeekly => '每周';

  @override
  String get repeatMonthly => '每月';

  @override
  String get repeatYearly => '每年';

  @override
  String get showLunar => '显示农历与节气';

  @override
  String get showLunarHint => '日历格子与当日面板显示农历日期、节气与农历节日';

  @override
  String get readingSection => '阅读与编辑';

  @override
  String get fontScaleLabel => '正文字号';

  @override
  String get lineHeightLabel => '行距';

  @override
  String get editorWidthLabel => '编辑器宽度';

  @override
  String get scaleSmall => '小';

  @override
  String get scaleNormal => '标准';

  @override
  String get scaleLarge => '大';

  @override
  String get scaleXLarge => '特大';

  @override
  String get widthNarrow => '窄';

  @override
  String get widthMedium => '中';

  @override
  String get widthWide => '宽';

  @override
  String get exportMarkdown => '导出 Markdown';

  @override
  String get exportCsv => '导出 CSV';

  @override
  String get mergeTag => '合并标签';

  @override
  String get mergeInto => '合并到';

  @override
  String mergeTagBody(String source, String target) {
    return '把「$source」下的全部思绪并入「$target」，然后删除「$source」。';
  }

  @override
  String mergeDone(int count) {
    return '已合并 $count 条';
  }

  @override
  String get cleanOrphans => '清理孤立附件';

  @override
  String get cleanOrphansBody => '删除数据库中已无归属的附件与附件数据，不会影响现有思绪。';

  @override
  String cleanOrphansDone(int count) {
    return '已清理 $count 项';
  }

  @override
  String get storageUsage => '查看占用';

  @override
  String storageUsageBody(String name, String size) {
    return '「$name」占用 $size';
  }

  @override
  String get yearReview => '年度回顾';

  @override
  String yearReviewFor(String year) {
    return '$year 年度回顾';
  }

  @override
  String get reviewEntries => '条思绪';

  @override
  String get reviewWords => '字';

  @override
  String get reviewActiveDays => '个活跃日';

  @override
  String get reviewLongestStreak => '最长连续天';

  @override
  String get reviewMonthly => '每月分布';

  @override
  String reviewBestMonth(int month) {
    return '写得最多的月份：$month 月';
  }

  @override
  String get reviewTopMoods => '心情分布';

  @override
  String get reviewTopTags => '常用标签';

  @override
  String get reviewPeakHour => '最常写作时段';

  @override
  String get reviewLongestEntry => '最长的一条';

  @override
  String get reviewEmpty => '这一年还没有留下思绪';

  @override
  String get importPreviewTitle => '导入预览';

  @override
  String importPreviewSpaces(int count) {
    return '空间：$count 个';
  }

  @override
  String importPreviewThoughts(int count) {
    return '思绪：$count 条';
  }

  @override
  String importPreviewAttachments(int count) {
    return '附件：$count 个';
  }

  @override
  String importPreviewComments(int count) {
    return '评论：$count 条';
  }

  @override
  String importPreviewEvents(int count) {
    return '日历事件：$count 个';
  }

  @override
  String trashDaysLeft(int days) {
    return '还剩 $days 天自动清除';
  }

  @override
  String get trashExpired => '即将自动清除';

  @override
  String get sortLabel => '排序';

  @override
  String get sortByDay => '记录日';

  @override
  String get sortByCreated => '创建时间';

  @override
  String get sortByUpdated => '更新时间';

  @override
  String get sortByLength => '字数';

  @override
  String get pasteImage => '粘贴图片';

  @override
  String get pasteEmpty => '剪贴板里没有可粘贴的图片';

  @override
  String get syncSection => '多设备同步';

  @override
  String get syncHint => '选择一个多台设备都能访问的共享目录（iCloud Drive、Dropbox、Syncthing 等）。';

  @override
  String get syncFolderLabel => '共享目录';

  @override
  String get syncChooseFolder => '选择目录';

  @override
  String get syncNoFolder => '未选择共享目录';

  @override
  String get syncDevice => '设备标识';

  @override
  String get syncNow => '立即同步';

  @override
  String syncLast(String time) {
    return '上次同步：$time';
  }

  @override
  String get syncNever => '尚未同步';

  @override
  String get syncRunning => '同步中…';

  @override
  String syncDone(int written, int merged, int deleted) {
    return '同步完成：写入 $written 份，合并 $merged 条，删除 $deleted 条';
  }

  @override
  String get syncFailed => '同步失败';

  @override
  String get syncUnsupported => '当前平台不支持目录同步';

  @override
  String get syncConflictHint => '冲突按最后修改时间合并；删除会传播到其他设备。';

  @override
  String get syncNeedFolder => '先选择一个共享目录';

  @override
  String get markdownLabel => 'Markdown 渲染';

  @override
  String get markdownHint => '标题、粗体、列表、代码块等语法会渲染成排版样式';

  @override
  String get markdownPreview => '预览';

  @override
  String get markdownEdit => '编辑';

  @override
  String get mdHeading => '标题';

  @override
  String get mdBold => '粗体';

  @override
  String get mdItalic => '斜体';

  @override
  String get mdStrike => '删除线';

  @override
  String get mdHighlight => '高亮';

  @override
  String get mdCode => '行内代码';

  @override
  String get mdList => '列表';

  @override
  String get mdQuote => '引用';

  @override
  String get mdLink => '链接';

  @override
  String get fModuleTags => '标签';

  @override
  String get fModuleTagsDesc => '标签页、标签管理与高级标签入口';

  @override
  String get fModuleCalendar => '日历';

  @override
  String get fModuleCalendarDesc => '日历视图、事件与待办';

  @override
  String get fModuleInsights => '洞察';

  @override
  String get fModuleInsightsDesc => '数据统计、热力图与年度回顾入口';

  @override
  String get fModuleWander => '漫步';

  @override
  String get fModuleWanderDesc => '随机回顾与漫游浏览';

  @override
  String get fThoughtSearch => '搜索';

  @override
  String get fThoughtSearchDesc => '顶部搜索条与全局搜索页';

  @override
  String get fThoughtFavorites => '星标收藏';

  @override
  String get fThoughtFavoritesDesc => '星标按钮、收藏页与收藏筛选';

  @override
  String get fThoughtPin => '置顶';

  @override
  String get fThoughtPinDesc => '把思绪固定在列表顶部';

  @override
  String get fThoughtBatch => '多选批量';

  @override
  String get fThoughtBatchDesc => '多选后批量归档、删除、加标签或移动';

  @override
  String get fThoughtAttachments => '附件';

  @override
  String get fThoughtAttachmentsDesc => '图片、音频与任意文件附件';

  @override
  String get fThoughtComments => '评论';

  @override
  String get fThoughtCommentsDesc => '思绪下方的评论';

  @override
  String get fThoughtReactions => '表情反应';

  @override
  String get fThoughtReactionsDesc => '思绪下方的表情反馈';

  @override
  String get fThoughtTemplates => '模板';

  @override
  String get fThoughtTemplatesDesc => '写作模板与一键插入';

  @override
  String get fThoughtMarkdown => 'Markdown';

  @override
  String get fThoughtMarkdownDesc => 'Markdown 渲染、工具条与预览';

  @override
  String get fThoughtDrafts => '草稿';

  @override
  String get fThoughtDraftsDesc => '编辑过程中自动保存草稿';

  @override
  String get fThoughtLock => '私密思绪';

  @override
  String get fThoughtLockDesc => '给单条思绪上锁';

  @override
  String get fThoughtArchive => '归档';

  @override
  String get fThoughtArchiveDesc => '归档与归档列表';

  @override
  String get fThoughtTrash => '回收站';

  @override
  String get fThoughtTrashDesc => '删除进回收站、恢复与倒计时';

  @override
  String get fThoughtMove => '跨库移动';

  @override
  String get fThoughtMoveDesc => '把思绪移动到其他数据库';

  @override
  String get fTagsAdvanced => '高级标签组';

  @override
  String get fTagsAdvancedDesc => '分类标签组与单选/多选';

  @override
  String get fViewsSmart => '视图筛选';

  @override
  String get fViewsSmartDesc => '自定义视图、关键词与日期筛选';

  @override
  String get fViewsCrossSpace => '跨库视图';

  @override
  String get fViewsCrossSpaceDesc => '一个视图汇总多个数据库';

  @override
  String get fCalendarReminders => '日历提醒';

  @override
  String get fCalendarRemindersDesc => '事件本地通知与提醒设置';

  @override
  String get fCalendarLunar => '农历节气';

  @override
  String get fCalendarLunarDesc => '日历中显示农历与节气';

  @override
  String get fCalendarRecurring => '重复事件';

  @override
  String get fCalendarRecurringDesc => '每周、每月、每年重复';

  @override
  String get fCalendarTodos => '待办';

  @override
  String get fCalendarTodosDesc => '事件待办清单与计数器';

  @override
  String get fReviewYearly => '年度回顾';

  @override
  String get fReviewYearlyDesc => '年度数据回顾页';

  @override
  String get fDataExport => '导入导出';

  @override
  String get fDataExportDesc => 'JSON、Markdown、CSV 导出与导入';

  @override
  String get fDataBackup => '自动备份';

  @override
  String get fDataBackupDesc => '定期本地备份与恢复';

  @override
  String get fDataSync => '多设备同步';

  @override
  String get fDataSyncDesc => '共享目录快照同步';

  @override
  String get fSecurityLock => '应用锁';

  @override
  String get fSecurityLockDesc => 'PIN 或密码保护整库';

  @override
  String get settingsTabFeatures => '功能';

  @override
  String get featuresTitle => '功能开关';

  @override
  String featuresHint(String space) {
    return '只影响当前数据库：$space。关闭后入口和对应操作会隐藏，数据不会删除。';
  }

  @override
  String get featuresCustomTitle => '自定义开关';

  @override
  String get featuresCustomHint => '以 key-value 保存；可以添加目录之外的新键，值会原样保留。';

  @override
  String get featuresAddCustom => '添加自定义开关';

  @override
  String get featuresCustomKey => '键名';

  @override
  String get featuresCustomKeyHint => '例如 experiment.newEditor';

  @override
  String get featuresCustomValue => '值';

  @override
  String get featuresCustomValueHint => '1 / 0 或任意字符串';

  @override
  String get featuresCustomInvalid => '键名和值都不能为空';

  @override
  String get featuresDeleteCustom => '删除';

  @override
  String get featuresGroupNavigation => '导航模块';

  @override
  String get featuresGroupThoughts => '思绪';

  @override
  String get featuresGroupOrganize => '组织与视图';

  @override
  String get featuresGroupCalendar => '日历';

  @override
  String get featuresGroupInsights => '洞察与回顾';

  @override
  String get featuresGroupData => '数据';

  @override
  String get featuresGroupSecurity => '安全';

  @override
  String get aboutTitle => '关于';

  @override
  String get aboutTagline => '本地优先的思绪与笔记应用，所有数据都保存在你自己的设备上。';

  @override
  String get aboutVersion => '版本';

  @override
  String get aboutLicense => '许可证';

  @override
  String get aboutMitLicense => 'MIT 许可证';

  @override
  String get aboutViewLicense => '查看';

  @override
  String get aboutGitHub => 'GitHub';

  @override
  String get aboutCopyright => '版权';

  @override
  String get aboutOpenSourceLicenses => '第三方开源许可';

  @override
  String get aboutOpenGitHub => '打开 GitHub';

  @override
  String get aboutCopyLink => '复制链接';

  @override
  String get aboutLinkCopied => '链接已复制';

  @override
  String get aboutBuiltWith => '使用 Flutter 与 SQLite 构建';

  @override
  String get navTimeline => '时间线';

  @override
  String get fModuleTodos => '待办清单';

  @override
  String get fModuleTodosDesc => '独立待办：截止日、优先级与完成状态';

  @override
  String get fModuleTimeline => '时间线';

  @override
  String get fModuleTimelineDesc => '按日期汇总加入时间线的思绪、待办与日历事件';

  @override
  String get fThoughtTimeline => '加入时间线';

  @override
  String get fThoughtTimelineDesc => '把思绪手动放入时间线并按日期查看';

  @override
  String get todoFilterOpen => '未完成';

  @override
  String get todoFilterDone => '已完成';

  @override
  String get todoFilterAll => '全部';

  @override
  String get todoNew => '新建待办';

  @override
  String get todoEdit => '编辑待办';

  @override
  String get todoTitleLabel => '标题';

  @override
  String get todoTitleHint => '要做什么？';

  @override
  String get todoNoteLabel => '备注';

  @override
  String get todoNoteHint => '补充说明（可选）';

  @override
  String get todoDue => '截止';

  @override
  String get todoNoDue => '无截止日';

  @override
  String get todoDueToday => '今天到期';

  @override
  String todoOverdueDays(int days) {
    return '逾期 $days 天';
  }

  @override
  String get todoPriorityLabel => '优先级';

  @override
  String get todoPriorityNormal => '普通';

  @override
  String get todoPriorityImportant => '重要';

  @override
  String get todoPriorityUrgent => '紧急';

  @override
  String get todoLinkedThought => '关联思绪';

  @override
  String get todoNoLink => '不关联';

  @override
  String get todoChooseThought => '选择思绪';

  @override
  String get todoUnlink => '取消关联';

  @override
  String get todoDelete => '删除';

  @override
  String get todoDeleted => '待办已删除';

  @override
  String get todoEmptyTitle => '暂无待办';

  @override
  String get todoEmptyBody => '点右下角按钮新建一条待办。';

  @override
  String get todoDoneTitle => '已完成';

  @override
  String get todoLinkMissing => '关联的思绪已删除';

  @override
  String get todoTitleRequired => '标题不能为空';

  @override
  String get todoSearchThought => '搜索思绪';

  @override
  String get todoNoThoughts => '没有找到思绪';

  @override
  String get timelineTitle => '时间线';

  @override
  String get timelineEmptyTitle => '时间线还是空的';

  @override
  String get timelineEmptyBody => '长按一条思绪，选择「加入时间线」。';

  @override
  String get timelineFilterAll => '全部';

  @override
  String get timelineFilterThoughts => '思绪';

  @override
  String get timelineFilterTodos => '待办';

  @override
  String get timelineFilterEvents => '日历';

  @override
  String get timelineToday => '今天';

  @override
  String get timelineYesterday => '昨天';

  @override
  String get timelineAdd => '加入时间线';

  @override
  String get timelineChangeDay => '更改时间线日期';

  @override
  String get timelineRemove => '移出时间线';

  @override
  String get timelinePickDay => '时间线日期';

  @override
  String get timelineAdded => '已加入时间线';

  @override
  String get timelineRemoved => '已移出时间线';

  @override
  String get timelineNoItems => '没有符合筛选的内容';

  @override
  String get edit => '编辑';

  @override
  String get todoRemind => '提醒';

  @override
  String get todoRemindHint => '截止日当天 09:00 提醒';
}
