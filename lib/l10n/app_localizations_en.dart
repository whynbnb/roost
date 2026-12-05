// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Roost';

  @override
  String get navHome => 'Thoughts';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navWander => 'Wander';

  @override
  String get navSettings => 'Settings';

  @override
  String get newThought => 'New thought';

  @override
  String get editThought => 'Edit thought';

  @override
  String get spaceLabel => 'Space';

  @override
  String get spacesTitle => 'Spaces';

  @override
  String get viewsTitle => 'Views';

  @override
  String get allSpaces => 'All spaces';

  @override
  String get newSpace => 'New space';

  @override
  String get newSpaceHint => 'A space is an independent database file';

  @override
  String get spaceName => 'Space name';

  @override
  String get spaceNameEmpty => 'Space name cannot be empty';

  @override
  String get renameSpace => 'Rename space';

  @override
  String get deleteSpace => 'Delete space';

  @override
  String get deleteSpaceTitle => 'Delete space?';

  @override
  String get deleteSpaceBody =>
      'All thoughts, tags, templates and attachments in this space will be permanently deleted.';

  @override
  String get keepOneSpace => 'Keep at least one space';

  @override
  String get newView => 'New view';

  @override
  String get editView => 'Edit view';

  @override
  String get viewName => 'View name';

  @override
  String get viewNameEmpty => 'View name cannot be empty';

  @override
  String get deleteView => 'Delete view';

  @override
  String get deleteViewTitle => 'Delete view?';

  @override
  String get deleteViewBody =>
      'Only the view is removed; the underlying space data is untouched.';

  @override
  String get viewSpacesHint => 'Spaces to combine (none = all)';

  @override
  String get viewFilterHint => 'Filters';

  @override
  String get filterStarred => 'Starred only';

  @override
  String get filterWeekend => 'Weekends only';

  @override
  String get manageViews => 'Manage views';

  @override
  String get manageSpaces => 'Manage spaces';

  @override
  String get noViews => 'No views yet';

  @override
  String get noSpaces => 'No spaces yet';

  @override
  String get thoughtHint => 'What are you thinking about?';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirmDeleteTitle => 'Delete this thought?';

  @override
  String get confirmDeleteBody => 'This action cannot be undone.';

  @override
  String get emptyThoughts => 'No thoughts yet.\nWrite down your first one.';

  @override
  String get emptyDay => 'Nothing recorded on this day.';

  @override
  String get addEntry => 'Add entry';

  @override
  String get recordDay => 'Date';

  @override
  String get moodLabel => 'Mood';

  @override
  String get star => 'Star';

  @override
  String get unstar => 'Unstar';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get emptyFavoritesHint =>
      'No favorites yet.\nTap the star on a thought card to save it here.';

  @override
  String get tagEditorTitle => 'Edit tag';

  @override
  String createdAtLabel(String date) {
    return 'Created $date';
  }

  @override
  String get tagName => 'Name';

  @override
  String get tagIcon => 'Icon';

  @override
  String get tagEmoji => 'Emoji';

  @override
  String get glyphHint => 'Any character or emoji';

  @override
  String get glyphOnlyOne => 'Enter a single character or emoji';

  @override
  String get noIcon => 'None';

  @override
  String get tagColor => 'Color';

  @override
  String get defaultColor => 'Default';

  @override
  String get kindMood => 'Mood';

  @override
  String get kindNormal => 'Tag';

  @override
  String get createMoodTag => 'New mood tag';

  @override
  String get searchHint => 'Search thoughts…';

  @override
  String get wanderTitle => 'Daily Wander';

  @override
  String get onThisDayHeader => 'On this day';

  @override
  String get randomHeader => 'Random wander';

  @override
  String get thisWeekTitle => 'This week';

  @override
  String get thisMonthTitle => 'This month';

  @override
  String get recapEmpty => 'Nothing recorded in this period yet.';

  @override
  String get showAll => 'Show all';

  @override
  String get collapse => 'Show less';

  @override
  String get templatesTitle => 'Writing templates';

  @override
  String get templatesHint =>
      'Reusable multi-line snippets (e.g. \"Three questions\") you can insert while writing.';

  @override
  String get manageTemplates => 'Manage templates';

  @override
  String get insertTemplate => 'Insert template';

  @override
  String get pickTemplate => 'Choose a template';

  @override
  String get newTemplate => 'New template';

  @override
  String get editTemplate => 'Edit template';

  @override
  String get templateName => 'Template name';

  @override
  String get templateContent => 'Content';

  @override
  String get templateHint =>
      'Multiple lines allowed; still editable after inserting.';

  @override
  String get templatesEmpty =>
      'No templates yet.\nTap + to add one, e.g. \"Three questions\".';

  @override
  String get templateNameEmpty => 'Template name can\'t be empty';

  @override
  String get templateContentEmpty => 'Template content can\'t be empty';

  @override
  String get deleteTemplateTitle => 'Delete this template?';

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String onThisDay(int years) {
    return 'On this day, $years year(s) ago';
  }

  @override
  String get noMemories =>
      'No memories to revisit yet.\nCome back after writing for a while.';

  @override
  String get shuffle => 'Shuffle';

  @override
  String entriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'no entries',
    );
    return '$_temp0';
  }

  @override
  String streak(int days) {
    return 'Streak $days day(s)';
  }

  @override
  String totalEntries(int count) {
    return '$count total';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTabAppearance => 'Appearance';

  @override
  String get settingsTabGeneral => 'General';

  @override
  String get settingsTabWriting => 'Writing';

  @override
  String get settingsTabSecurity => 'Security';

  @override
  String get settingsTabData => 'Data';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeColorTitle => 'Theme color';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get less => 'Less';

  @override
  String get more => 'More';

  @override
  String get today => 'Today';

  @override
  String get saved => 'Saved';

  @override
  String get todayEntryExists => 'You already wrote today. Nice.';

  @override
  String wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chars',
    );
    return '$_temp0';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterByMood => 'Filter by mood';

  @override
  String get navTags => 'Tags';

  @override
  String get tagsEmpty =>
      'No tags yet.\nAdd tags to your thoughts and they will show up here.';

  @override
  String get tagHint => 'Tags (separated by spaces)';

  @override
  String get tagAdd => 'Add';

  @override
  String get renameTag => 'Rename tag';

  @override
  String get deleteTag => 'Delete tag';

  @override
  String deleteTagBody(int count) {
    return 'The tag will be removed from $count thought(s). The thoughts themselves won\'t be deleted.';
  }

  @override
  String get tagNameEmpty => 'Tag name can\'t be empty';

  @override
  String get tagExists => 'A tag with this name already exists';

  @override
  String get addTag => 'New tag';

  @override
  String get addMood => 'New mood';

  @override
  String get moodManagement => 'Moods';

  @override
  String moodCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moods',
      one: '1 mood',
    );
    return '$_temp0';
  }

  @override
  String get moodsEmpty => 'No moods yet.\nTap + to create one.';

  @override
  String get viewEntries => 'View entries';

  @override
  String yearTotal(int year, int count) {
    return '$year · $count entries';
  }

  @override
  String get keepWriting => 'Keep writing';

  @override
  String longestStreak(Object days) {
    return 'Longest $days day(s)';
  }

  @override
  String get longestStreakLabel => 'Longest streak';

  @override
  String get confirm => 'Confirm';

  @override
  String get keepGoing => 'Continue';

  @override
  String get vaultTitle => 'Vaults';

  @override
  String get vaultSectionHint =>
      'Thoughts and tags are fully isolated per vault.';

  @override
  String get vaultActive => 'Active';

  @override
  String get createVault => 'New vault';

  @override
  String get vaultNameHint => 'Vault name';

  @override
  String get vaultCreated => 'Created and switched to the new vault';

  @override
  String get renameVault => 'Rename vault';

  @override
  String get deleteVault => 'Delete vault';

  @override
  String deleteVaultBody(String name) {
    return 'This permanently deletes all data in \"$name\". This cannot be undone.';
  }

  @override
  String get vaultDeleted => 'Vault deleted';

  @override
  String get lastVaultWarn => 'At least one vault is required';

  @override
  String get dataSection => 'Data';

  @override
  String get exportData => 'Export data';

  @override
  String get importData => 'Import data (merge)';

  @override
  String get resetMoodTags => 'Reset mood tags';

  @override
  String get resetAllData => 'Reset all data';

  @override
  String get exportDone => 'Exported';

  @override
  String get exportUnsupported => 'Export is not supported on this platform';

  @override
  String get importMergeBody =>
      'Imported thoughts and tags will be merged into existing data.';

  @override
  String importDone(int count) {
    return 'Imported $count';
  }

  @override
  String get importInvalid => 'Invalid file format';

  @override
  String get resetMoodBody =>
      'All mood tags and their marks will be removed, then the presets will be restored. Normal tags and thoughts are not affected.';

  @override
  String get resetAllBody1 =>
      'All thoughts, tags and moods will be deleted. This cannot be undone.';

  @override
  String get doubleConfirmTitle => 'Confirm again';

  @override
  String get doubleConfirmClear =>
      'One more confirmation: really clear all local data?';

  @override
  String get confirmClear => 'Clear now';

  @override
  String get resetDone => 'Reset done';

  @override
  String get opFailed => 'Operation failed';

  @override
  String get dataCorruptTitle => 'Data issue';

  @override
  String get dataCorruptBody =>
      'Local data can\'t be read and may be corrupted. Clearing will reset the app to its initial state (preset moods restored). This cannot be undone.';

  @override
  String get cleanData => 'Clear data';

  @override
  String get attachments => 'Attachments';

  @override
  String get commentsLabel => 'Comments';

  @override
  String get commentHint => 'Write a comment…';

  @override
  String get addComment => 'Add comment';

  @override
  String get deleteComment => 'Delete comment';

  @override
  String get reactionsLabel => 'Reactions';

  @override
  String get addReaction => 'Add reaction';

  @override
  String get deleteReaction => 'Remove reaction';

  @override
  String get archiveTrashTitle => 'Archive & Trash';

  @override
  String get archiveTab => 'Archive';

  @override
  String get trashTab => 'Trash';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Unarchive';

  @override
  String get moveToTrash => 'Delete';

  @override
  String get restore => 'Restore';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get deleteForeverBody => 'This cannot be undone.';

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get emptyTrashBody =>
      'All thoughts in trash will be permanently deleted. This cannot be undone.';

  @override
  String get emptyArchiveHint => 'No archived thoughts';

  @override
  String get emptyTrashHint => 'Trash is empty';

  @override
  String get trashRetentionHint =>
      'Thoughts in trash are removed automatically after 7 days.';

  @override
  String get movedToTrash => 'Moved to trash';

  @override
  String get undo => 'Undo';

  @override
  String get archiveHint =>
      'Archive is not delete: archived thoughts stay here and can be unarchived anytime.';

  @override
  String get navInsights => 'Insights';

  @override
  String get insightsTitle => 'Insights';

  @override
  String get insightsOverview => 'Overview';

  @override
  String get totalThoughts => 'Thoughts';

  @override
  String get totalWords => 'Words';

  @override
  String get activeDays => 'Active days';

  @override
  String get currentStreak => 'Current streak';

  @override
  String daysValue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get insightsMonthly => 'Monthly trend';

  @override
  String get seriesThoughts => 'Entries';

  @override
  String get seriesWords => 'Words';

  @override
  String get insightsMood => 'Mood';

  @override
  String get moodDistribution => 'Mood distribution';

  @override
  String get insightsTags => 'Top tags';

  @override
  String get insightsWritingTime => 'Writing time';

  @override
  String get insightsCalendar => 'Calendar';

  @override
  String get eventTotal => 'Events';

  @override
  String get eventTypeDistribution => 'By type';

  @override
  String get insightsEmpty => 'No data yet';

  @override
  String get addImage => 'Add image';

  @override
  String get recordAudio => 'Record audio';

  @override
  String get recordHint => 'Tap to start recording';

  @override
  String get recording => 'Recording';

  @override
  String get stopRecord => 'Stop';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get attachmentTooLarge => 'File too large (max 20 MB each)';

  @override
  String get micPermissionDenied => 'Microphone permission denied';

  @override
  String get specialDaysTitle => 'Special days';

  @override
  String get specialDaysHint =>
      'Stored as special thoughts (everything is a thought), recurring on the same date each year.';

  @override
  String get specialDayEmpty => 'No special days yet';

  @override
  String get addSpecialDay => 'Add special day';

  @override
  String get specialDayNameHint => 'Name, e.g. Mom\'s birthday';

  @override
  String get specialDayDate => 'Date';

  @override
  String get holidayPlanTitle => 'Holiday schedule';

  @override
  String get holidayPlanHint =>
      'Weekends are off by default; tap a date to mark rest/work. Enter national holidays and makeup workdays manually.';

  @override
  String get restLabel => 'Off';

  @override
  String get workLabel => 'Work';

  @override
  String get clearFlag => 'Clear mark';

  @override
  String get defaultRestLabel => 'Default off';

  @override
  String get glyphRest => 'O';

  @override
  String get glyphWork => 'W';

  @override
  String get weekStartTitle => 'First day of week';

  @override
  String get weekStartSunday => 'Sunday';

  @override
  String get weekStartMonday => 'Monday';

  @override
  String get calendarManageTitle => 'Calendar manager';

  @override
  String get dayEventsLabel => 'Events';

  @override
  String get eventTypesSection => 'Event types';

  @override
  String get specialThoughtsSection => 'Special days (thoughts)';

  @override
  String get addEventType => 'New type';

  @override
  String get editType => 'Edit type';

  @override
  String get typeNameHint => 'Name, e.g. 2026 holidays';

  @override
  String get markNone => 'None';

  @override
  String get cornerGlyphHint => 'Corner glyph (optional)';

  @override
  String get statusPresetTitle => 'Statuses';

  @override
  String get statusLabel => 'Status';

  @override
  String get statusNameHint => 'Status name (e.g. Done)';

  @override
  String get statusGlyphHint => 'Glyph';

  @override
  String get addStatus => 'Add status';

  @override
  String get statusRest => 'Holiday';

  @override
  String get statusMakeup => 'Makeup';

  @override
  String get addEvent => 'Add event';

  @override
  String get editEvent => 'Edit event';

  @override
  String get deleteEvent => 'Delete event';

  @override
  String get eventTitleHint => 'Title (optional, defaults to type name)';

  @override
  String get startDateLabel => 'Start date';

  @override
  String get endDateLabel => 'End date (optional, long-press to clear)';

  @override
  String get recordAsThought => 'Also save as thought';

  @override
  String get deleteType => 'Delete type';

  @override
  String deleteTypeBody(String name) {
    return 'Deletes \"$name\" and all its events.';
  }

  @override
  String get emptyTypes => 'No types yet — tap + to create';

  @override
  String eventsCount(int count) {
    return '$count events';
  }

  @override
  String get presetHoliday => 'Holidays';

  @override
  String get presetMakeup => 'Makeup workdays';

  @override
  String get presetBirthday => 'Birthdays';

  @override
  String get presetPeriod => 'Cycle';

  @override
  String get presetTravel => 'Travel';

  @override
  String get counterType => 'Counter';

  @override
  String get counterHint => 'Tap +1 daily (habit tallies); no date ranges';

  @override
  String get counterLabel => 'Counters';

  @override
  String get addOne => '+1';

  @override
  String totalCount(int count) {
    return '$count in total';
  }

  @override
  String get presetCheckIn => 'Check-in';

  @override
  String get kindHoliday => 'Holidays (with makeup)';

  @override
  String get kindCustom => 'Custom';

  @override
  String get typeNameSimpleHint => 'Name';

  @override
  String get instancesHint =>
      'Instances above appear on the calendar; the section below only defines types (e.g. create \"Mom\'s birthday\" under a Birthday type).';

  @override
  String get emptyEvents => 'No events yet — tap Add event below';

  @override
  String get pickTypeTitle => 'Pick a type';

  @override
  String get noEventTypes => 'Create a type below first';

  @override
  String get calendarLink => 'Link to calendar';

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String get unlinkEvent => 'Unlink';

  @override
  String get newEvent => 'New event';

  @override
  String get linkExistingHint => 'Existing events on that day (link directly)';

  @override
  String get navTodos => 'To-dos';

  @override
  String get todosTitle => 'To-dos';

  @override
  String get todoBadgeHint =>
      'Mark a status as \"done\" (e.g. Done); unfinished events of that type will show up in To-dos.';

  @override
  String get statusDoneToggle => 'Done state';

  @override
  String get todosEmpty =>
      'No to-dos. Give a type a \"done\" status and unfinished events will appear here.';

  @override
  String get todoComplete => 'Done';

  @override
  String todoCompleted(String title) {
    return 'Completed \"$title\"';
  }

  @override
  String get todoNoStatus => 'No status';

  @override
  String get lockTitle => 'App lock';

  @override
  String get lockSectionHint =>
      'Set a passcode for the app; locked thoughts are excluded from search and require unlock to view.';

  @override
  String get lockChooseMethod => 'Choose unlock method';

  @override
  String get lockPin => 'PIN';

  @override
  String get lockPattern => 'Pattern';

  @override
  String get lockSetPin => 'Set PIN';

  @override
  String get lockSetPattern => 'Set pattern';

  @override
  String get lockEnterPinHint => 'Enter 4-8 digits';

  @override
  String get lockConfirmHint => 'Confirm once more';

  @override
  String get lockPatternHint => 'Connect at least 4 dots';

  @override
  String get lockMismatch => 'Doesn\'t match — try again';

  @override
  String get lockWrong => 'Wrong passcode';

  @override
  String get lockPatternShort => 'Connect at least 4 dots';

  @override
  String get lockVerifyTitle => 'Locked';

  @override
  String get lockPrivate => 'Mark as private';

  @override
  String get lockUnlockEntry => 'Unmark private';

  @override
  String get lockChange => 'Change passcode';

  @override
  String get lockTurnOff => 'Turn off app lock';

  @override
  String get lockTurnOffBody =>
      'After turning off, private thoughts can be viewed without unlocking (the private mark is kept).';

  @override
  String get lockLockNow => 'Lock now';

  @override
  String get lockedBadge => 'Private';

  @override
  String get lockProtectedHint =>
      'Private thoughts are excluded from search and wander.';

  @override
  String get advancedTagsSection => 'Advanced tags';

  @override
  String get advancedTagsHint =>
      'Add tag groups to a thought as needed; each group can be single- or multi-select.';

  @override
  String get advancedTagsEmpty => 'No tag groups added yet';

  @override
  String get addTagCategory => 'Add tag group';

  @override
  String get removeTagCategory => 'Remove tag group';

  @override
  String get allTagCategoriesAdded => 'All tag groups added';

  @override
  String get addOption => 'New option';

  @override
  String get optionsEmpty => 'No options yet — tap + to add';

  @override
  String optionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options',
      zero: 'No options',
    );
    return '$_temp0';
  }

  @override
  String get categorySingle => 'Single';

  @override
  String get categoryMulti => 'Multi';

  @override
  String get editTagCategory => 'Edit tag group';

  @override
  String get deleteTagCategory => 'Delete tag group';

  @override
  String deleteTagCategoryBody(String name) {
    return 'Deletes \"$name\" and all its options; those values are removed from thoughts.';
  }

  @override
  String get normalTagsSection => 'Tags';

  @override
  String get viewKeywordLabel => 'Keyword';

  @override
  String get viewKeywordHint => 'Only keep thoughts containing this text';

  @override
  String get filterDateRange => 'Date range';

  @override
  String get filterFromDate => 'From';

  @override
  String get filterToDate => 'To';

  @override
  String get filterAnyDate => 'Any';

  @override
  String get clearFilter => 'Clear filters';

  @override
  String filterSummary(String summary) {
    return 'Filtered: $summary';
  }

  @override
  String get searchTitle => 'Search';

  @override
  String get searchAllSpacesChip => 'All spaces';

  @override
  String get searchCurrentSpaceChip => 'Current space';

  @override
  String get searchIncludeArchived => 'Archived';

  @override
  String get searchIncludeTrash => 'Trash';

  @override
  String get searchEmptyHint => 'Type to search thoughts across all spaces.';

  @override
  String get searchNoResults => 'No matching thoughts';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get searchHistoryTitle => 'Recent searches';

  @override
  String get searchClearHistory => 'Clear history';

  @override
  String get searchLockedExcluded =>
      'Private thoughts are excluded from search';

  @override
  String searchInSpace(String name) {
    return 'Search in \"$name\"';
  }

  @override
  String get backupSection => 'Backup & restore';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupAuto => 'Daily auto backup';

  @override
  String get backupAutoHint => 'Backs up once per day when the app starts';

  @override
  String lastBackup(String time) {
    return 'Last backup: $time';
  }

  @override
  String get noBackups => 'No backups yet';

  @override
  String get backupDone => 'Backup complete';

  @override
  String get backupFailed => 'Backup failed';

  @override
  String get backupRestore => 'Restore from backup';

  @override
  String get backupRestoreBody =>
      'Merges spaces and thoughts from the backup; duplicates are skipped.';

  @override
  String backupRestored(int count) {
    return 'Restored $count thoughts';
  }

  @override
  String get backupDelete => 'Delete backup';

  @override
  String get backupDeleteBody => 'Delete this backup file?';

  @override
  String get backupFolder => 'Backup location';

  @override
  String get backupKeepHint => 'Keeps up to 10 backups';

  @override
  String get backupListTitle => 'Choose a backup';

  @override
  String get exportSpace => 'Export this space';

  @override
  String get importSpace => 'Import into this space';

  @override
  String exportSpaceDone(String name) {
    return 'Exported \"$name\"';
  }

  @override
  String importSpaceBody(String name) {
    return 'Import the backup into \"$name\"? Duplicates are skipped.';
  }

  @override
  String importSpaceDone(int count) {
    return 'Imported $count thoughts';
  }

  @override
  String get recoverMeta => 'Rebuild management database';

  @override
  String get recoverMetaBody =>
      'Scans existing space files and rebuilds the registry. No thoughts are deleted.';

  @override
  String get recoverMetaDone => 'Management database rebuilt';

  @override
  String get recoverFromBackup => 'Restore from a backup file';

  @override
  String get recoverDone => 'Restore complete';

  @override
  String get moveToSpace => 'Move to another space';

  @override
  String get moveToSpaceTitle => 'Move to';

  @override
  String moveDone(String name) {
    return 'Moved to \"$name\"';
  }

  @override
  String get pin => 'Pin';

  @override
  String get unpin => 'Unpin';

  @override
  String get select => 'Select';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get exitSelection => 'Exit selection';

  @override
  String get batchTag => 'Add tag';

  @override
  String get tagNamePrompt => 'Tag name';

  @override
  String batchDone(int count) {
    return 'Updated $count items';
  }

  @override
  String get draftFound => 'An unsaved draft was found';

  @override
  String get restoreDraft => 'Restore draft';

  @override
  String get discardDraft => 'Discard draft';

  @override
  String get addFile => 'Add file';

  @override
  String get reminderLabel => 'Reminder';

  @override
  String get remindNone => 'No reminder';

  @override
  String get remindAtNine => 'On the day at 9:00';

  @override
  String get remindDayBefore => '1 day before';

  @override
  String get remindThreeDays => '3 days before';

  @override
  String get remindWeekBefore => '1 week before';

  @override
  String get repeatLabel => 'Repeat';

  @override
  String get repeatNone => 'Does not repeat';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatYearly => 'Yearly';

  @override
  String get showLunar => 'Show lunar calendar';

  @override
  String get showLunarHint =>
      'Show lunar dates, solar terms and lunar festivals in the calendar';

  @override
  String get readingSection => 'Reading & editing';

  @override
  String get fontScaleLabel => 'Text size';

  @override
  String get lineHeightLabel => 'Line height';

  @override
  String get editorWidthLabel => 'Editor width';

  @override
  String get scaleSmall => 'Small';

  @override
  String get scaleNormal => 'Normal';

  @override
  String get scaleLarge => 'Large';

  @override
  String get scaleXLarge => 'Extra large';

  @override
  String get widthNarrow => 'Narrow';

  @override
  String get widthMedium => 'Medium';

  @override
  String get widthWide => 'Wide';

  @override
  String get exportMarkdown => 'Export Markdown';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get mergeTag => 'Merge tag';

  @override
  String get mergeInto => 'Merge into';

  @override
  String mergeTagBody(String source, String target) {
    return 'Move every thought from \"$source\" into \"$target\", then delete \"$source\".';
  }

  @override
  String mergeDone(int count) {
    return 'Merged $count thoughts';
  }

  @override
  String get cleanOrphans => 'Clean orphan attachments';

  @override
  String get cleanOrphansBody =>
      'Deletes attachment records and blobs that no longer belong to any thought.';

  @override
  String cleanOrphansDone(int count) {
    return 'Cleaned $count items';
  }

  @override
  String get storageUsage => 'Storage usage';

  @override
  String storageUsageBody(String name, String size) {
    return '\"$name\" uses $size';
  }

  @override
  String get yearReview => 'Year in review';

  @override
  String yearReviewFor(String year) {
    return 'Year in review · $year';
  }

  @override
  String get reviewEntries => 'thoughts';

  @override
  String get reviewWords => 'characters';

  @override
  String get reviewActiveDays => 'active days';

  @override
  String get reviewLongestStreak => 'longest streak';

  @override
  String get reviewMonthly => 'Monthly activity';

  @override
  String reviewBestMonth(int month) {
    return 'Busiest month: $month';
  }

  @override
  String get reviewTopMoods => 'Moods';

  @override
  String get reviewTopTags => 'Top tags';

  @override
  String get reviewPeakHour => 'Peak writing hour';

  @override
  String get reviewLongestEntry => 'Longest thought';

  @override
  String get reviewEmpty => 'No thoughts this year yet';

  @override
  String get importPreviewTitle => 'Import preview';

  @override
  String importPreviewSpaces(int count) {
    return 'Spaces: $count';
  }

  @override
  String importPreviewThoughts(int count) {
    return 'Thoughts: $count';
  }

  @override
  String importPreviewAttachments(int count) {
    return 'Attachments: $count';
  }

  @override
  String importPreviewComments(int count) {
    return 'Comments: $count';
  }

  @override
  String importPreviewEvents(int count) {
    return 'Calendar events: $count';
  }

  @override
  String trashDaysLeft(int days) {
    return 'Auto-deletes in $days days';
  }

  @override
  String get trashExpired => 'Will be deleted soon';

  @override
  String get sortLabel => 'Sort';

  @override
  String get sortByDay => 'Entry date';

  @override
  String get sortByCreated => 'Created';

  @override
  String get sortByUpdated => 'Updated';

  @override
  String get sortByLength => 'Length';

  @override
  String get pasteImage => 'Paste image';

  @override
  String get pasteEmpty => 'No image in the clipboard';

  @override
  String get syncSection => 'Multi-device sync';

  @override
  String get syncHint =>
      'Pick a shared folder that every device can access (iCloud Drive, Dropbox, Syncthing, ...).';

  @override
  String get syncFolderLabel => 'Shared folder';

  @override
  String get syncChooseFolder => 'Choose folder';

  @override
  String get syncNoFolder => 'No shared folder selected';

  @override
  String get syncDevice => 'Device ID';

  @override
  String get syncNow => 'Sync now';

  @override
  String syncLast(String time) {
    return 'Last sync: $time';
  }

  @override
  String get syncNever => 'Never synced';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String syncDone(int written, int merged, int deleted) {
    return 'Synced: $written files written, $merged records merged, $deleted deleted';
  }

  @override
  String get syncFailed => 'Sync failed';

  @override
  String get syncUnsupported => 'Folder sync is not supported on this platform';

  @override
  String get syncConflictHint =>
      'Conflicts merge by last-modified time; deletions propagate to other devices.';

  @override
  String get syncNeedFolder => 'Choose a shared folder first';

  @override
  String get markdownLabel => 'Markdown rendering';

  @override
  String get markdownHint =>
      'Headings, bold, lists and code blocks are rendered with styles';

  @override
  String get markdownPreview => 'Preview';

  @override
  String get markdownEdit => 'Edit';

  @override
  String get mdHeading => 'Heading';

  @override
  String get mdBold => 'Bold';

  @override
  String get mdItalic => 'Italic';

  @override
  String get mdStrike => 'Strikethrough';

  @override
  String get mdHighlight => 'Highlight';

  @override
  String get mdCode => 'Inline code';

  @override
  String get mdList => 'List';

  @override
  String get mdQuote => 'Quote';

  @override
  String get mdLink => 'Link';

  @override
  String get fModuleTags => 'Tags';

  @override
  String get fModuleTagsDesc => 'Tag page, management and advanced tags';

  @override
  String get fModuleCalendar => 'Calendar';

  @override
  String get fModuleCalendarDesc => 'Calendar views, events and todos';

  @override
  String get fModuleInsights => 'Insights';

  @override
  String get fModuleInsightsDesc => 'Statistics, heatmap and yearly review';

  @override
  String get fModuleWander => 'Wander';

  @override
  String get fModuleWanderDesc => 'Random review and browsing';

  @override
  String get fThoughtSearch => 'Search';

  @override
  String get fThoughtSearchDesc => 'Top search bar and global search';

  @override
  String get fThoughtFavorites => 'Favorites';

  @override
  String get fThoughtFavoritesDesc => 'Star button, favorites page and filter';

  @override
  String get fThoughtPin => 'Pin';

  @override
  String get fThoughtPinDesc => 'Pin thoughts to the top';

  @override
  String get fThoughtBatch => 'Batch actions';

  @override
  String get fThoughtBatchDesc => 'Multi-select and batch operations';

  @override
  String get fThoughtAttachments => 'Attachments';

  @override
  String get fThoughtAttachmentsDesc => 'Images, audio and file attachments';

  @override
  String get fThoughtComments => 'Comments';

  @override
  String get fThoughtCommentsDesc => 'Comments under thoughts';

  @override
  String get fThoughtReactions => 'Reactions';

  @override
  String get fThoughtReactionsDesc => 'Emoji reactions under thoughts';

  @override
  String get fThoughtTemplates => 'Templates';

  @override
  String get fThoughtTemplatesDesc => 'Writing templates and quick insert';

  @override
  String get fThoughtMarkdown => 'Markdown';

  @override
  String get fThoughtMarkdownDesc => 'Markdown rendering, toolbar and preview';

  @override
  String get fThoughtDrafts => 'Drafts';

  @override
  String get fThoughtDraftsDesc => 'Auto-save drafts while editing';

  @override
  String get fThoughtLock => 'Private thoughts';

  @override
  String get fThoughtLockDesc => 'Lock individual thoughts';

  @override
  String get fThoughtArchive => 'Archive';

  @override
  String get fThoughtArchiveDesc => 'Archive thoughts and list';

  @override
  String get fThoughtTrash => 'Trash';

  @override
  String get fThoughtTrashDesc => 'Trash, restore and countdown';

  @override
  String get fThoughtMove => 'Move across spaces';

  @override
  String get fThoughtMoveDesc => 'Move thoughts to another space';

  @override
  String get fTagsAdvanced => 'Advanced tags';

  @override
  String get fTagsAdvancedDesc => 'Categorized tag groups';

  @override
  String get fViewsSmart => 'Smart views';

  @override
  String get fViewsSmartDesc => 'Custom views and filters';

  @override
  String get fViewsCrossSpace => 'Cross-space views';

  @override
  String get fViewsCrossSpaceDesc => 'Aggregate multiple spaces';

  @override
  String get fCalendarReminders => 'Reminders';

  @override
  String get fCalendarRemindersDesc => 'Local notifications for events';

  @override
  String get fCalendarLunar => 'Lunar calendar';

  @override
  String get fCalendarLunarDesc => 'Lunar dates and solar terms';

  @override
  String get fCalendarRecurring => 'Recurring events';

  @override
  String get fCalendarRecurringDesc => 'Weekly, monthly and yearly repeats';

  @override
  String get fCalendarTodos => 'Todos';

  @override
  String get fCalendarTodosDesc => 'Event todos and counters';

  @override
  String get fReviewYearly => 'Year review';

  @override
  String get fReviewYearlyDesc => 'Yearly review page';

  @override
  String get fDataExport => 'Import & export';

  @override
  String get fDataExportDesc => 'JSON, Markdown and CSV';

  @override
  String get fDataBackup => 'Backups';

  @override
  String get fDataBackupDesc => 'Scheduled local backups';

  @override
  String get fDataSync => 'Multi-device sync';

  @override
  String get fDataSyncDesc => 'Shared-folder snapshot sync';

  @override
  String get fSecurityLock => 'App lock';

  @override
  String get fSecurityLockDesc => 'PIN or password lock';

  @override
  String get settingsTabFeatures => 'Features';

  @override
  String get featuresTitle => 'Feature flags';

  @override
  String featuresHint(String space) {
    return 'Only affects the current database: $space. Disabled entries disappear; data is kept.';
  }

  @override
  String get featuresCustomTitle => 'Custom flags';

  @override
  String get featuresCustomHint =>
      'Stored as key-value pairs; add keys outside the catalog and their values are preserved.';

  @override
  String get featuresAddCustom => 'Add custom flag';

  @override
  String get featuresCustomKey => 'Key';

  @override
  String get featuresCustomKeyHint => 'e.g. experiment.newEditor';

  @override
  String get featuresCustomValue => 'Value';

  @override
  String get featuresCustomValueHint => '1 / 0 or any string';

  @override
  String get featuresCustomInvalid => 'Key and value must not be empty';

  @override
  String get featuresDeleteCustom => 'Delete';

  @override
  String get featuresGroupNavigation => 'Navigation';

  @override
  String get featuresGroupThoughts => 'Thoughts';

  @override
  String get featuresGroupOrganize => 'Organize & views';

  @override
  String get featuresGroupCalendar => 'Calendar';

  @override
  String get featuresGroupInsights => 'Insights & review';

  @override
  String get featuresGroupData => 'Data';

  @override
  String get featuresGroupSecurity => 'Security';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutTagline =>
      'A local-first journaling and note-taking app. All data stays on your device.';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutLicense => 'License';

  @override
  String get aboutMitLicense => 'MIT License';

  @override
  String get aboutViewLicense => 'View';

  @override
  String get aboutGitHub => 'GitHub';

  @override
  String get aboutCopyright => 'Copyright';

  @override
  String get aboutOpenSourceLicenses => 'Open-source licenses';

  @override
  String get aboutOpenGitHub => 'Open GitHub';

  @override
  String get aboutCopyLink => 'Copy link';

  @override
  String get aboutLinkCopied => 'Link copied';

  @override
  String get aboutBuiltWith => 'Built with Flutter and SQLite';

  @override
  String get navTimeline => 'Timeline';

  @override
  String get fModuleTodos => 'To-do list';

  @override
  String get fModuleTodosDesc =>
      'Standalone tasks with due dates, priorities and completion';

  @override
  String get fModuleTimeline => 'Timeline';

  @override
  String get fModuleTimelineDesc =>
      'Thoughts added to the timeline, plus to-dos and calendar events by date';

  @override
  String get fThoughtTimeline => 'Add to timeline';

  @override
  String get fThoughtTimelineDesc =>
      'Place thoughts on the timeline and view them by date';

  @override
  String get todoFilterOpen => 'Open';

  @override
  String get todoFilterDone => 'Done';

  @override
  String get todoFilterAll => 'All';

  @override
  String get todoNew => 'New to-do';

  @override
  String get todoEdit => 'Edit to-do';

  @override
  String get todoTitleLabel => 'Title';

  @override
  String get todoTitleHint => 'What needs doing?';

  @override
  String get todoNoteLabel => 'Notes';

  @override
  String get todoNoteHint => 'Optional details';

  @override
  String get todoDue => 'Due';

  @override
  String get todoNoDue => 'No due date';

  @override
  String get todoDueToday => 'Due today';

  @override
  String todoOverdueDays(int days) {
    return '$days days overdue';
  }

  @override
  String get todoPriorityLabel => 'Priority';

  @override
  String get todoPriorityNormal => 'Normal';

  @override
  String get todoPriorityImportant => 'Important';

  @override
  String get todoPriorityUrgent => 'Urgent';

  @override
  String get todoLinkedThought => 'Linked thought';

  @override
  String get todoNoLink => 'None';

  @override
  String get todoChooseThought => 'Choose a thought';

  @override
  String get todoUnlink => 'Remove link';

  @override
  String get todoDelete => 'Delete';

  @override
  String get todoDeleted => 'To-do deleted';

  @override
  String get todoEmptyTitle => 'Nothing to do';

  @override
  String get todoEmptyBody => 'Tap the button to add a to-do.';

  @override
  String get todoDoneTitle => 'Completed';

  @override
  String get todoLinkMissing => 'Linked thought was deleted';

  @override
  String get todoTitleRequired => 'Title cannot be empty';

  @override
  String get todoSearchThought => 'Search thoughts';

  @override
  String get todoNoThoughts => 'No thoughts found';

  @override
  String get timelineTitle => 'Timeline';

  @override
  String get timelineEmptyTitle => 'Your timeline is empty';

  @override
  String get timelineEmptyBody =>
      'Long-press a thought and choose \"Add to timeline\".';

  @override
  String get timelineFilterAll => 'All';

  @override
  String get timelineFilterThoughts => 'Thoughts';

  @override
  String get timelineFilterTodos => 'To-dos';

  @override
  String get timelineFilterEvents => 'Calendar';

  @override
  String get timelineToday => 'Today';

  @override
  String get timelineYesterday => 'Yesterday';

  @override
  String get timelineAdd => 'Add to timeline';

  @override
  String get timelineChangeDay => 'Change timeline date';

  @override
  String get timelineRemove => 'Remove from timeline';

  @override
  String get timelinePickDay => 'Timeline date';

  @override
  String get timelineAdded => 'Added to timeline';

  @override
  String get timelineRemoved => 'Removed from timeline';

  @override
  String get timelineNoItems => 'Nothing matches this filter';

  @override
  String get edit => 'Edit';

  @override
  String get todoRemind => 'Reminder';

  @override
  String get todoRemindHint => 'Notify at 09:00 on the due date';
}
