/// The app's icons, in one place.
///
/// Every icon in the app comes from here, so a future icon-set swap is one
/// file. The set is Phosphor (MIT; see NOTICE.md), an owner's deviation
/// from Material Symbols (openspec change `phosphor-icons`). The fonts are
/// the official ones from `phosphor_flutter` 2.1.0, bundled in
/// `assets/fonts/phosphor/`: that package's own Dart classes extend
/// `IconData`, which Flutter 3.44 made final, so they do not compile here
/// (design D1). Code points and glyph names are that release's.
///
/// - regular weight by default;
/// - fill (`...Fill`) for a selected, on or active state;
/// - bold (`...Bold`) only where an icon must read below 18 dp.
///
/// Names are semantic and follow the Material icon each one replaced, so
/// `Icons.folder_outlined` became [HermesIcons.folder]. A few glyphs have no
/// good Phosphor equivalent and stay Material for now; they are marked
/// "Material exception" below. `tools/check_no_material_icons.sh` keeps
/// `Icons.` out of the rest of `lib/`.
library;

import 'package:material_ui/material_ui.dart';

/// Font families declared in pubspec.yaml (assets/fonts/phosphor/).
const String _regular = 'PhosphorRegular';
const String _fill = 'PhosphorFill';
const String _bold = 'PhosphorBold';

abstract final class HermesIcons {
  /// Phosphor `person-arms-spread` (regular). Replaces `accessibility_new_rounded`.
  static const IconData accessibilityNew = IconData(
    0xecfe,
    fontFamily: _regular,
  );

  /// Phosphor `bank` (regular). Replaces `account_balance_rounded`.
  static const IconData accountBalance = IconData(0xe0b4, fontFamily: _regular);

  /// Phosphor `tree-structure` (regular). Replaces `account_tree_outlined`, `account_tree_rounded`.
  static const IconData accountTree = IconData(0xe67c, fontFamily: _regular);

  /// Phosphor `snowflake` (regular). Replaces `ac_unit_rounded`.
  static const IconData acUnit = IconData(0xe5aa, fontFamily: _regular);

  /// Phosphor `plus` (regular). Replaces `add`, `add_rounded`.
  static const IconData add = IconData(0xe3d4, fontFamily: _regular);

  /// Phosphor `chat-circle-text` (regular). Replaces `add_comment_outlined`.
  static const IconData addComment = IconData(0xe16e, fontFamily: _regular);

  /// Phosphor `chat-circle-text` (fill). Replaces `add_comment`.
  static const IconData addCommentFill = IconData(0xe16e, fontFamily: _fill);

  /// Phosphor `image` (regular). Replaces `add_photo_alternate_outlined`.
  static const IconData addPhotoAlternate = IconData(
    0xe2ca,
    fontFamily: _regular,
  );

  /// Phosphor `cursor-click` (regular). Replaces `ads_click_outlined`.
  static const IconData adsClick = IconData(0xe7c8, fontFamily: _regular);

  /// Phosphor `cursor-click` (fill). Replaces `ads_click`.
  static const IconData adsClickFill = IconData(0xe7c8, fontFamily: _fill);

  /// Phosphor `alarm` (regular). Replaces `alarm_rounded`.
  static const IconData alarm = IconData(0xe006, fontFamily: _regular);

  /// Phosphor `arrows-split` (regular). Replaces `alt_route`.
  static const IconData altRoute = IconData(0xed3c, fontFamily: _regular);

  /// Phosphor `android-logo` (regular). Replaces `android`.
  static const IconData android = IconData(0xe008, fontFamily: _regular);

  /// Phosphor `plugs` (regular). Replaces `api_rounded`.
  static const IconData api = IconData(0xeb56, fontFamily: _regular);

  /// Phosphor `squares-four` (regular). The MockStudio artboard toggle, off
  /// (hmy-b9hc.4.11).
  static const IconData artboard = IconData(0xe464, fontFamily: _regular);

  /// Phosphor `squares-four` (fill). The MockStudio artboard toggle, on.
  static const IconData artboardFill = IconData(0xe464, fontFamily: _fill);

  /// Phosphor `archive` (regular). Replaces `archive_outlined`.
  static const IconData archive = IconData(0xe00c, fontFamily: _regular);

  /// Phosphor `arrow-left` (regular). Replaces `arrow_back`.
  static const IconData arrowBack = IconData(
    0xe058,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `arrow-down` (regular). Replaces `arrow_downward`, `arrow_downward_rounded`.
  static const IconData arrowDownward = IconData(0xe03e, fontFamily: _regular);

  /// Phosphor `caret-down` (regular). Replaces `arrow_drop_down`.
  static const IconData arrowDropDown = IconData(0xe136, fontFamily: _regular);

  /// Phosphor `caret-up` (regular). Replaces `arrow_drop_up`.
  static const IconData arrowDropUp = IconData(0xe13c, fontFamily: _regular);

  /// Phosphor `arrow-right` (regular). Replaces `arrow_forward`, `arrow_forward_rounded`.
  static const IconData arrowForward = IconData(
    0xe06c,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `arrow-up` (regular). Replaces `arrow_upward`.
  static const IconData arrowUpward = IconData(0xe08e, fontFamily: _regular);

  /// Phosphor `clipboard-text` (regular). Replaces `assignment_outlined`.
  static const IconData assignment = IconData(
    0xe198,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `file-audio` (regular). Replaces `audio_file_outlined`.
  static const IconData audioFile = IconData(0xea20, fontFamily: _regular);

  /// Phosphor `sparkle` (regular). Replaces `auto_awesome`, `auto_awesome_outlined`, `auto_awesome_rounded`.
  static const IconData autoAwesome = IconData(0xe6a2, fontFamily: _regular);

  /// Phosphor `magic-wand` (regular). Replaces `auto_fix_high_outlined`.
  static const IconData autoFixHigh = IconData(0xe6b6, fontFamily: _regular);

  /// Phosphor `arrows-clockwise` (regular). Replaces `auto_mode_rounded`.
  static const IconData autoMode = IconData(0xe094, fontFamily: _regular);

  /// Phosphor `arrows-clockwise` (regular). Replaces `autorenew_rounded`.
  static const IconData autorenew = IconData(0xe094, fontFamily: _regular);

  /// Phosphor `book-open` (regular). Replaces `auto_stories_outlined`.
  static const IconData autoStories = IconData(0xe0e6, fontFamily: _regular);

  /// Phosphor `chart-bar` (regular). Replaces `bar_chart_rounded`.
  static const IconData barChart = IconData(0xe150, fontFamily: _regular);

  /// Phosphor `battery-charging` (regular). Replaces `battery_charging_full_rounded`.
  static const IconData batteryChargingFull = IconData(
    0xe0ba,
    fontFamily: _regular,
  );

  /// Phosphor `moon` (regular). Replaces `bedtime_rounded`.
  static const IconData bedtime = IconData(0xe330, fontFamily: _regular);

  /// Phosphor `microscope` (regular). Replaces `biotech_rounded`.
  static const IconData biotech = IconData(0xec7a, fontFamily: _regular);

  /// Phosphor `prohibit` (regular). Replaces `block`, `block_rounded`.
  static const IconData block = IconData(0xe3de, fontFamily: _regular);

  /// Phosphor `bluetooth` (regular). Replaces `bluetooth_rounded`.
  static const IconData bluetooth = IconData(0xe0da, fontFamily: _regular);

  /// Phosphor `lightning` (regular). Replaces `bolt_outlined`, `bolt_rounded`.
  static const IconData bolt = IconData(0xe2de, fontFamily: _regular);

  /// Phosphor `lightning` (fill). Added: nav bar selected.
  static const IconData boltFill = IconData(0xe2de, fontFamily: _fill);

  /// Phosphor `bookmark-simple` (regular). Replaces `bookmark_rounded`.
  static const IconData bookmark = IconData(0xe0ea, fontFamily: _regular);

  /// Phosphor `circle-half` (regular). Replaces `brightness_auto_outlined`.
  static const IconData brightnessAuto = IconData(0xe18c, fontFamily: _regular);

  /// Phosphor `image-broken` (regular). Replaces `broken_image_outlined`.
  static const IconData brokenImage = IconData(0xe7a8, fontFamily: _regular);

  /// Phosphor `paint-brush` (regular). Replaces `brush_rounded`.
  static const IconData brush = IconData(0xe6f0, fontFamily: _regular);

  /// Phosphor `bug` (regular). Replaces `bug_report_outlined`, `bug_report_rounded`.
  static const IconData bugReport = IconData(0xe5f4, fontFamily: _regular);

  /// Phosphor `wrench` (regular). Replaces `build_outlined`.
  static const IconData build = IconData(0xe5d4, fontFamily: _regular);

  /// Phosphor `cake` (regular). Replaces `cake_rounded`.
  static const IconData cake = IconData(0xe780, fontFamily: _regular);

  /// Phosphor `calculator` (regular). Replaces `calculate_rounded`.
  static const IconData calculate = IconData(0xe538, fontFamily: _regular);

  /// Phosphor `calendar-blank` (regular). Replaces `calendar_month_rounded`.
  static const IconData calendarMonth = IconData(0xe10a, fontFamily: _regular);

  /// Phosphor `phone` (regular). Replaces `call_rounded`.
  static const IconData call = IconData(0xe3b8, fontFamily: _regular);

  /// Phosphor `arrows-merge` (regular). Replaces `call_merge_rounded`.
  static const IconData callMerge = IconData(
    0xed3e,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `arrows-split` (regular). Replaces `call_split`, `call_split_outlined`, `call_split_rounded`.
  static const IconData callSplit = IconData(
    0xed3c,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `megaphone` (regular). Replaces `campaign_outlined`, `campaign_rounded`.
  static const IconData campaign = IconData(0xe324, fontFamily: _regular);

  /// Phosphor `x-circle` (regular). Replaces `cancel`, `cancel_outlined`.
  static const IconData cancel = IconData(0xe4f8, fontFamily: _regular);

  /// Phosphor `gift` (regular). Replaces `card_giftcard_rounded`.
  static const IconData cardGiftcard = IconData(0xe276, fontFamily: _regular);

  /// Phosphor `shapes` (regular). Replaces `category_rounded`.
  static const IconData category = IconData(0xec5e, fontFamily: _regular);

  /// Phosphor `confetti` (regular). Replaces `celebration_rounded`.
  static const IconData celebration = IconData(0xe81a, fontFamily: _regular);

  /// Phosphor `armchair` (regular). Replaces `chair_rounded`.
  static const IconData chair = IconData(0xe012, fontFamily: _regular);

  /// Phosphor `chat-circle-text` (regular). Replaces `chat`, `chat_rounded`.
  static const IconData chat = IconData(0xe16e, fontFamily: _regular);

  /// Phosphor `chat-circle` (regular). Replaces `chat_bubble_outline`, `chat_bubble_outline_rounded`, `chat_bubble_rounded`.
  static const IconData chatBubble = IconData(0xe168, fontFamily: _regular);

  /// Phosphor `chat-circle` (fill). Added: nav bar selected.
  static const IconData chatBubbleFill = IconData(0xe168, fontFamily: _fill);

  /// Phosphor `check` (regular). Replaces `check`, `check_rounded`.
  static const IconData check = IconData(0xe182, fontFamily: _regular);

  /// Phosphor `check` (bold). Added: switch thumb, 16 dp.
  static const IconData checkBold = IconData(0xe182, fontFamily: _bold);

  /// Phosphor `check-square` (fill). Replaces `check_box_rounded`.
  static const IconData checkBoxFill = IconData(0xe186, fontFamily: _fill);

  /// Phosphor `square` (regular). Replaces `check_box_outline_blank_rounded`.
  static const IconData checkBoxOutlineBlank = IconData(
    0xe45e,
    fontFamily: _regular,
  );

  /// Phosphor `check-circle` (regular). Replaces `check_circle_outline`, `check_circle_outline_rounded`.
  static const IconData checkCircle = IconData(0xe184, fontFamily: _regular);

  /// Phosphor `check-circle` (fill). Replaces `check_circle`, `check_circle_rounded`.
  static const IconData checkCircleFill = IconData(0xe184, fontFamily: _fill);

  /// Phosphor `list-checks` (regular). Replaces `checklist_rounded`.
  static const IconData checklist = IconData(0xeadc, fontFamily: _regular);

  /// Phosphor `coat-hanger` (regular). Replaces `checkroom_rounded`.
  static const IconData checkroom = IconData(0xe7fe, fontFamily: _regular);

  /// Phosphor `caret-left` (regular). Replaces `chevron_left`.
  static const IconData chevronLeft = IconData(
    0xe138,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `caret-right` (regular). Replaces `chevron_right`, `chevron_right_rounded`.
  static const IconData chevronRight = IconData(
    0xe13a,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `baby` (regular). Replaces `child_care_rounded`.
  static const IconData childCare = IconData(0xe774, fontFamily: _regular);

  /// Phosphor `circle` (regular). Replaces `circle_outlined`.
  static const IconData circle = IconData(0xe18a, fontFamily: _regular);

  /// Phosphor `broom` (regular). Replaces `cleaning_services_rounded`.
  static const IconData cleaningServices = IconData(
    0xec54,
    fontFamily: _regular,
  );

  /// Phosphor `x` (regular). Replaces `clear`.
  static const IconData clear = IconData(0xe4f6, fontFamily: _regular);

  /// Phosphor `x` (regular). Replaces `close`, `close_rounded`.
  static const IconData close = IconData(0xe4f6, fontFamily: _regular);

  /// Phosphor `cloud` (regular). Replaces `cloud_outlined`, `cloud_rounded`.
  static const IconData cloud = IconData(0xe1aa, fontFamily: _regular);

  /// Phosphor `cloud-slash` (regular). Replaces `cloud_off_outlined`, `cloud_off_rounded`.
  static const IconData cloudOff = IconData(0xe1b6, fontFamily: _regular);

  /// Phosphor `cloud-arrow-up` (regular). Replaces `cloud_sync_rounded`.
  static const IconData cloudSync = IconData(0xe1ae, fontFamily: _regular);

  /// Phosphor `code` (regular). Replaces `code`, `code_rounded`.
  static const IconData code = IconData(0xe1bc, fontFamily: _regular);

  /// Phosphor `arrows-left-right` (regular). Replaces `compare_arrows_rounded`.
  static const IconData compareArrows = IconData(0xe0a0, fontFamily: _regular);

  /// Phosphor `desktop` (regular). Replaces `computer_rounded`.
  static const IconData computer = IconData(0xe560, fontFamily: _regular);

  /// Phosphor `ticket` (regular). Replaces `confirmation_number_rounded`.
  static const IconData confirmationNumber = IconData(
    0xe490,
    fontFamily: _regular,
  );

  /// Phosphor `hammer` (regular). Replaces `construction_rounded`.
  static const IconData construction = IconData(0xe80e, fontFamily: _regular);

  /// Phosphor `copy` (regular). Replaces `content_copy_rounded`.
  static const IconData contentCopy = IconData(0xe1ca, fontFamily: _regular);

  /// Phosphor `scissors` (regular). Replaces `content_cut_rounded`.
  static const IconData contentCut = IconData(0xeae0, fontFamily: _regular);

  /// Phosphor `circle-half-tilt` (regular). Replaces `contrast`.
  static const IconData contrast = IconData(0xe18e, fontFamily: _regular);

  /// Phosphor `copy` (regular). Replaces `copy`, `copy_outlined`, `copy_rounded`.
  static const IconData copy = IconData(0xe1ca, fontFamily: _regular);

  /// Phosphor `folder-plus` (regular). Replaces `create_new_folder_outlined`.
  static const IconData createNewFolder = IconData(
    0xe258,
    fontFamily: _regular,
  );

  /// Phosphor `credit-card` (regular). Replaces `credit_card_rounded`.
  static const IconData creditCard = IconData(0xe1d2, fontFamily: _regular);

  /// Phosphor `currency-btc` (regular). Replaces `currency_bitcoin_rounded`.
  static const IconData currencyBitcoin = IconData(
    0xe618,
    fontFamily: _regular,
  );

  /// Phosphor `moon` (regular). Replaces `dark_mode_outlined`.
  static const IconData darkMode = IconData(0xe330, fontFamily: _regular);

  /// Phosphor `squares-four` (regular). Replaces `dashboard_outlined`, `dashboard_rounded`.
  static const IconData dashboard = IconData(0xe464, fontFamily: _regular);

  /// Phosphor `layout` (regular). Replaces `dashboard_customize_outlined`.
  static const IconData dashboardCustomize = IconData(
    0xe6d6,
    fontFamily: _regular,
  );

  /// Phosphor `squares-four` (fill). Replaces `dashboard`.
  static const IconData dashboardFill = IconData(0xe464, fontFamily: _fill);

  /// Phosphor `brackets-curly` (regular). Replaces `data_object`, `data_object_rounded`.
  static const IconData dataObject = IconData(0xe860, fontFamily: _regular);

  /// Phosphor `trash` (regular). Replaces `delete`, `delete_outline`, `delete_rounded`.
  static const IconData delete = IconData(0xe4a6, fontFamily: _regular);

  /// Phosphor `file-text` (regular). Replaces `description_outlined`, `description_rounded`.
  static const IconData description = IconData(0xe23a, fontFamily: _regular);

  /// Phosphor `pencil-ruler` (regular). Replaces `design_services_outlined`.
  static const IconData designServices = IconData(0xe906, fontFamily: _regular);

  /// Phosphor `desktop` (regular). Replaces `desktop_windows`.
  static const IconData desktopWindows = IconData(0xe560, fontFamily: _regular);

  /// Phosphor `cpu` (regular). Replaces `developer_board_rounded`.
  static const IconData developerBoard = IconData(0xe610, fontFamily: _regular);

  /// Phosphor `devices` (regular). Replaces `devices`, `devices_rounded`.
  static const IconData devices = IconData(0xeba4, fontFamily: _regular);

  /// Phosphor `bicycle` (regular). Replaces `directions_bike_rounded`.
  static const IconData directionsBike = IconData(0xe0d6, fontFamily: _regular);

  /// Phosphor `car` (regular). Replaces `directions_car_rounded`.
  static const IconData directionsCar = IconData(0xe112, fontFamily: _regular);

  /// Phosphor `person-simple-run` (regular). Replaces `directions_run_rounded`.
  static const IconData directionsRun = IconData(0xe730, fontFamily: _regular);

  /// Phosphor `hard-drives` (regular). Replaces `dns_rounded`.
  static const IconData dns = IconData(0xe2a0, fontFamily: _regular);

  /// Phosphor `minus-circle` (regular). Replaces `do_not_disturb_on_outlined`.
  static const IconData doNotDisturbOn = IconData(0xe32c, fontFamily: _regular);

  /// Phosphor `download-simple` (regular). Replaces `download`, `download_outlined`.
  static const IconData download = IconData(0xe20c, fontFamily: _regular);

  /// Phosphor `scribble` (regular). Replaces `draw_outlined`.
  static const IconData draw = IconData(0xe806, fontFamily: _regular);

  /// Phosphor `arrow-square-right` (regular). Replaces `drive_file_move_outline`.
  static const IconData driveFileMove = IconData(0xe076, fontFamily: _regular);

  /// Phosphor `leaf` (regular). Replaces `eco_rounded`.
  static const IconData eco = IconData(0xe2da, fontFamily: _regular);

  /// Phosphor `pencil-simple` (regular). Replaces `edit`, `edit_outlined`.
  static const IconData edit = IconData(0xe3b4, fontFamily: _regular);

  /// Phosphor `note-pencil` (regular). Replaces `edit_note`, `edit_note_rounded`.
  static const IconData editNote = IconData(0xe34c, fontFamily: _regular);

  /// Phosphor `pencil-simple-slash` (regular). Replaces `edit_off_outlined`.
  static const IconData editOff = IconData(0xecf6, fontFamily: _regular);

  /// Phosphor `trophy` (regular). Replaces `emoji_events_rounded`.
  static const IconData emojiEvents = IconData(0xe67e, fontFamily: _regular);

  /// Phosphor `warning-circle` (regular). Replaces `error_outline`, `error_outline_rounded`.
  static const IconData error = IconData(0xe4e2, fontFamily: _regular);

  /// Phosphor `warning-circle` (fill). Replaces `error`.
  static const IconData errorFill = IconData(0xe4e2, fontFamily: _fill);

  /// Phosphor `caret-up` (regular). Replaces `expand_less`, `expand_less_rounded`.
  static const IconData expandLess = IconData(0xe13c, fontFamily: _regular);

  /// Phosphor `caret-down` (regular). Replaces `expand_more`, `expand_more_rounded`.
  static const IconData expandMore = IconData(0xe136, fontFamily: _regular);

  /// Phosphor `puzzle-piece` (regular). Replaces `extension_outlined`, `extension_rounded`.
  static const IconData extension = IconData(0xe596, fontFamily: _regular);

  /// Material exception (no puzzle-piece-slash glyph): replaces `extension_off`.
  static const IconData extensionOff = Icons.extension_off;

  /// Phosphor `check-square-offset` (regular). Replaces `fact_check_outlined`, `fact_check_rounded`.
  static const IconData factCheck = IconData(0xe188, fontFamily: _regular);

  /// Phosphor `users` (regular). Replaces `family_restroom_rounded`.
  static const IconData familyRestroom = IconData(0xe4d6, fontFamily: _regular);

  /// Phosphor `heart` (regular). Replaces `favorite_rounded`.
  static const IconData favorite = IconData(0xe2a8, fontFamily: _regular);

  /// Phosphor `circle` (fill). Replaces `fiber_manual_record`.
  static const IconData fiberManualRecordFill = IconData(
    0xe18a,
    fontFamily: _fill,
  );

  /// Phosphor `funnel-simple` (regular). Replaces `filter_list`, `filter_list_rounded`.
  static const IconData filterList = IconData(0xe268, fontFamily: _regular);

  /// Phosphor `funnel-simple-x` (regular). Replaces `filter_list_off`.
  static const IconData filterListOff = IconData(0xe26a, fontFamily: _regular);

  /// Phosphor `barbell` (regular). Replaces `fitness_center_rounded`.
  static const IconData fitnessCenter = IconData(0xe0b6, fontFamily: _regular);

  /// Phosphor `fingerprint` (regular). Added: the key-change confirmation.
  static const IconData fingerprint = IconData(0xe23e, fontFamily: _regular);

  /// Phosphor `flag` (regular). Replaces `flag_rounded`.
  static const IconData flag = IconData(0xe244, fontFamily: _regular);

  /// Phosphor `airplane` (regular). Replaces `flight_rounded`.
  static const IconData flight = IconData(0xe002, fontFamily: _regular);

  /// Phosphor `folder` (regular). Replaces `folder_outlined`, `folder_rounded`.
  static const IconData folder = IconData(0xe24a, fontFamily: _regular);

  /// Phosphor `folders` (regular). Replaces `folder_copy_outlined`.
  static const IconData folderCopy = IconData(0xe260, fontFamily: _regular);

  /// Phosphor `folder` (fill). Replaces `folder`.
  static const IconData folderFill = IconData(0xe24a, fontFamily: _fill);

  /// Phosphor `folder-open` (regular). Replaces `folder_open_outlined`.
  static const IconData folderOpen = IconData(0xe256, fontFamily: _regular);

  /// Phosphor `git-fork` (regular). Replaces `fork_right_rounded`.
  static const IconData forkRight = IconData(0xe27e, fontFamily: _regular);

  /// Phosphor `list-bullets` (regular). Replaces `format_list_bulleted_rounded`.
  static const IconData formatListBulleted = IconData(
    0xe2f2,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `text-aa` (regular). Replaces `format_size`.
  static const IconData formatSize = IconData(0xe6ee, fontFamily: _regular);

  /// Phosphor `chats-circle` (regular). Replaces `forum_outlined`, `forum_rounded`.
  static const IconData forum = IconData(0xe17e, fontFamily: _regular);

  /// Phosphor `chats-circle` (fill). Replaces `forum`.
  static const IconData forumFill = IconData(0xe17e, fontFamily: _fill);

  /// Phosphor `hand` (regular). Replaces `front_hand_outlined`.
  static const IconData frontHand = IconData(0xe298, fontFamily: _regular);

  /// Phosphor `corners-out` (regular). Replaces `fullscreen`.
  static const IconData fullscreen = IconData(0xe1d0, fontFamily: _regular);

  /// Phosphor `gavel` (regular). Replaces `gavel_rounded`.
  static const IconData gavel = IconData(0xea32, fontFamily: _regular);

  /// Phosphor `scribble-loop` (regular). Replaces `gesture`.
  static const IconData gesture = IconData(0xe662, fontFamily: _regular);

  /// Phosphor `shield-warning` (regular). Replaces `gpp_maybe_outlined`.
  static const IconData gppMaybe = IconData(0xe412, fontFamily: _regular);

  /// Phosphor `users-three` (regular). Replaces `groups_rounded`.
  static const IconData groups = IconData(0xe68e, fontFamily: _regular);

  /// Phosphor `handshake` (regular). Replaces `handshake_rounded`.
  static const IconData handshake = IconData(0xe582, fontFamily: _regular);

  /// Phosphor `toolbox` (regular). Replaces `handyman_rounded`.
  static const IconData handyman = IconData(0xeca0, fontFamily: _regular);

  /// Phosphor `headphones` (regular). Replaces `headphones_rounded`.
  static const IconData headphones = IconData(0xe2a6, fontFamily: _regular);

  /// Phosphor `question` (regular). Replaces `help_outline`, `help_outline_rounded`, `help_rounded`.
  static const IconData help = IconData(
    0xe3e8,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `clock-counter-clockwise` (regular). Replaces `history`, `history_outlined`, `history_rounded`.
  static const IconData history = IconData(0xe1a0, fontFamily: _regular);

  /// Phosphor `clock-countdown` (regular). Replaces `history_toggle_off`.
  static const IconData historyToggleOff = IconData(
    0xed2c,
    fontFamily: _regular,
  );

  /// Phosphor `house` (regular). Replaces `home_outlined`, `home_rounded`.
  static const IconData home = IconData(0xe2c2, fontFamily: _regular);

  /// Phosphor `house` (fill). Added: nav bar selected.
  static const IconData homeFill = IconData(0xe2c2, fontFamily: _fill);

  /// Phosphor `bed` (regular). Replaces `hotel_rounded`.
  static const IconData hotel = IconData(0xe0cc, fontFamily: _regular);

  /// Phosphor `hourglass-low` (regular). Replaces `hourglass_bottom_rounded`.
  static const IconData hourglassBottom = IconData(
    0xe2b6,
    fontFamily: _regular,
  );

  /// Material exception (no hourglass-slash glyph): replaces `hourglass_disabled_outlined`.
  static const IconData hourglassDisabled = Icons.hourglass_disabled_outlined;

  /// Phosphor `hourglass` (regular). Replaces `hourglass_empty`, `hourglass_empty_rounded`.
  static const IconData hourglassEmpty = IconData(0xe2b2, fontFamily: _regular);

  /// Phosphor `hourglass-high` (regular). Replaces `hourglass_top_rounded`.
  static const IconData hourglassTop = IconData(0xe2b4, fontFamily: _regular);

  /// Phosphor `graph` (regular). Replaces `hub_outlined`, `hub_rounded`.
  static const IconData hub = IconData(0xeb58, fontFamily: _regular);

  /// Phosphor `image` (regular). Replaces `image_outlined`.
  static const IconData image = IconData(0xe2ca, fontFamily: _regular);

  /// Phosphor `magnifying-glass-plus` (regular). Replaces `image_search_outlined`.
  static const IconData imageSearch = IconData(0xe310, fontFamily: _regular);

  /// Phosphor `tray` (regular). Replaces `inbox_outlined`.
  static const IconData inbox = IconData(0xe4aa, fontFamily: _regular);

  /// Phosphor `info` (regular). Replaces `info_outline`, `info_outline_rounded`, `info_rounded`.
  static const IconData info = IconData(0xe2ce, fontFamily: _regular);

  /// Phosphor `info` (fill). Replaces `info`.
  static const IconData infoFill = IconData(0xe2ce, fontFamily: _fill);

  /// Phosphor `file` (regular). Replaces `insert_drive_file_outlined`.
  static const IconData insertDriveFile = IconData(
    0xe230,
    fontFamily: _regular,
  );

  /// Phosphor `package` (regular). Replaces `inventory_2_outlined`, `inventory_2_rounded`.
  static const IconData inventory2 = IconData(0xe390, fontFamily: _regular);

  /// Phosphor `export` (regular). Replaces `ios_share`, `ios_share_outlined`.
  static const IconData iosShare = IconData(0xeaf0, fontFamily: _regular);

  /// Phosphor `key` (regular). Replaces `key_outlined`, `key_rounded`.
  static const IconData key = IconData(0xe2d6, fontFamily: _regular);

  /// Phosphor `keyboard` (regular). Replaces `keyboard_rounded`.
  static const IconData keyboard = IconData(0xe2d8, fontFamily: _regular);

  /// Phosphor `caret-down` (regular). Replaces `keyboard_arrow_down`.
  static const IconData keyboardArrowDown = IconData(
    0xe136,
    fontFamily: _regular,
  );

  /// Phosphor `caret-up` (regular). Replaces `keyboard_arrow_up`.
  static const IconData keyboardArrowUp = IconData(
    0xe13c,
    fontFamily: _regular,
  );

  /// Phosphor `globe` (regular). Replaces `language`, `language_rounded`.
  static const IconData language = IconData(0xe288, fontFamily: _regular);

  /// Phosphor `laptop` (regular). Replaces `laptop_mac`, `laptop_mac_rounded`.
  static const IconData laptopMac = IconData(0xe586, fontFamily: _regular);

  /// Phosphor `lamp-pendant` (regular). Replaces `light_rounded`.
  static const IconData light = IconData(0xee2e, fontFamily: _regular);

  /// Phosphor `lightbulb` (regular). Replaces `lightbulb_outline_rounded`, `lightbulb_rounded`.
  static const IconData lightbulb = IconData(0xe2dc, fontFamily: _regular);

  /// Phosphor `sun` (regular). Replaces `light_mode_outlined`.
  static const IconData lightMode = IconData(0xe472, fontFamily: _regular);

  /// Phosphor `link` (regular). Replaces `link_rounded`.
  static const IconData link = IconData(0xe2e2, fontFamily: _regular);

  /// Phosphor `link-break` (regular). Replaces `link_off_rounded`.
  static const IconData linkOff = IconData(0xe2e4, fontFamily: _regular);

  /// Phosphor `list` (regular). Replaces `list_rounded`.
  static const IconData list = IconData(
    0xe2f0,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `list-dashes` (regular). Replaces `list_alt`.
  static const IconData listAlt = IconData(
    0xe2f4,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `martini` (regular). Replaces `local_bar_rounded`.
  static const IconData localBar = IconData(0xe31c, fontFamily: _regular);

  /// Phosphor `coffee` (regular). Replaces `local_cafe_rounded`.
  static const IconData localCafe = IconData(0xe1c2, fontFamily: _regular);

  /// Phosphor `flower` (regular). Replaces `local_florist_rounded`.
  static const IconData localFlorist = IconData(0xe75e, fontFamily: _regular);

  /// Phosphor `gas-pump` (regular). Replaces `local_gas_station_rounded`.
  static const IconData localGasStation = IconData(
    0xe768,
    fontFamily: _regular,
  );

  /// Phosphor `truck` (regular). Replaces `local_shipping_rounded`.
  static const IconData localShipping = IconData(0xe4b4, fontFamily: _regular);

  /// Phosphor `lock` (regular). Replaces `lock`, `lock_outline`, `lock_outline_rounded`, `lock_rounded`.
  static const IconData lock = IconData(0xe2fa, fontFamily: _regular);

  /// Phosphor `sign-in` (regular). Replaces `login`.
  static const IconData login = IconData(0xe428, fontFamily: _regular);

  /// Phosphor `suitcase` (regular). Replaces `luggage_rounded`.
  static const IconData luggage = IconData(0xe5ae, fontFamily: _regular);

  /// Phosphor `envelope-simple` (regular). Replaces `mail_rounded`.
  static const IconData mail = IconData(0xe218, fontFamily: _regular);

  /// Phosphor `list-magnifying-glass` (regular). Replaces `manage_search`.
  static const IconData manageSearch = IconData(0xebe0, fontFamily: _regular);

  /// Phosphor `map-trifold` (regular). Replaces `map_rounded`.
  static const IconData map = IconData(0xe31a, fontFamily: _regular);

  /// Phosphor `first-aid-kit` (regular). Replaces `medical_services_rounded`.
  static const IconData medicalServices = IconData(
    0xe570,
    fontFamily: _regular,
  );

  /// Phosphor `pill` (regular). Replaces `medication_rounded`.
  static const IconData medication = IconData(0xe700, fontFamily: _regular);

  /// Phosphor `memory` (regular). Replaces `memory`, `memory_rounded`.
  static const IconData memory = IconData(0xe9c4, fontFamily: _regular);

  /// Phosphor `list` (regular). Replaces `menu`.
  static const IconData menu = IconData(0xe2f0, fontFamily: _regular);

  /// Phosphor `book-open-text` (regular). Replaces `menu_book_outlined`, `menu_book_rounded`.
  static const IconData menuBook = IconData(0xe8f2, fontFamily: _regular);

  /// Phosphor `git-merge` (regular). Replaces `merge_rounded`.
  static const IconData merge = IconData(0xe280, fontFamily: _regular);

  /// Phosphor `microphone` (regular). Replaces `mic_none`, `mic_rounded`.
  static const IconData mic = IconData(0xe326, fontFamily: _regular);

  /// Phosphor `microphone` (fill). Replaces `mic`.
  static const IconData micFill = IconData(0xe326, fontFamily: _fill);

  /// Phosphor `heartbeat` (regular). Replaces `monitor_heart_rounded`.
  static const IconData monitorHeart = IconData(0xe2ac, fontFamily: _regular);

  /// Phosphor `smiley` (regular). Replaces `mood_rounded`.
  static const IconData mood = IconData(0xe436, fontFamily: _regular);

  /// Phosphor `dots-three` (regular). Replaces `more_horiz`, `more_horiz_rounded`.
  static const IconData moreHoriz = IconData(0xe1fe, fontFamily: _regular);

  /// Phosphor `dots-three` (fill). Added: nav bar selected.
  static const IconData moreHorizFill = IconData(0xe1fe, fontFamily: _fill);

  /// Phosphor `dots-three-vertical` (regular). Replaces `more_vert`.
  static const IconData moreVert = IconData(0xe208, fontFamily: _regular);

  /// Phosphor `film-slate` (regular). Replaces `movie_outlined`, `movie_rounded`.
  static const IconData movie = IconData(0xe8c2, fontFamily: _regular);

  /// Phosphor `music-note` (regular). Replaces `music_note_rounded`.
  static const IconData musicNote = IconData(0xe33c, fontFamily: _regular);

  /// Phosphor `newspaper` (regular). Replaces `newspaper_rounded`.
  static const IconData newspaper = IconData(0xe344, fontFamily: _regular);

  /// Phosphor `notepad` (regular). Replaces `notes_rounded`.
  static const IconData notes = IconData(0xe63e, fontFamily: _regular);

  /// Phosphor `bell` (regular). Replaces `notifications_outlined`, `notifications_rounded`.
  static const IconData notifications = IconData(0xe0ce, fontFamily: _regular);

  /// Phosphor `arrows-out` (regular). Replaces `open_in_full`.
  static const IconData openInFull = IconData(0xe0a2, fontFamily: _regular);

  /// Phosphor `arrow-square-out` (regular). Replaces `open_in_new`.
  static const IconData openInNew = IconData(
    0xe5de,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `palette` (regular). Replaces `palette_outlined`, `palette_rounded`.
  static const IconData palette = IconData(0xe6c8, fontFamily: _regular);

  /// Phosphor `hand` (regular). Replaces `pan_tool_outlined`.
  static const IconData panTool = IconData(0xe298, fontFamily: _regular);

  /// Phosphor `tree` (regular). Replaces `park_rounded`.
  static const IconData park = IconData(0xe6da, fontFamily: _regular);

  /// Phosphor `pause` (regular). Replaces `pause`.
  static const IconData pause = IconData(0xe39e, fontFamily: _regular);

  /// Phosphor `pause-circle` (regular). Replaces `pause_circle`, `pause_circle_outline`, `pause_circle_outline_rounded`.
  static const IconData pauseCircle = IconData(0xe3a0, fontFamily: _regular);

  /// Phosphor `money` (regular). Replaces `payments_rounded`.
  static const IconData payments = IconData(0xe588, fontFamily: _regular);

  /// Phosphor `clock-clockwise` (regular). Replaces `pending_actions_rounded`.
  static const IconData pendingActions = IconData(0xe19e, fontFamily: _regular);

  /// Phosphor `user` (regular). Replaces `person_outline_rounded`, `person_rounded`.
  static const IconData person = IconData(0xe4c2, fontFamily: _regular);

  /// Material exception (no user-slash glyph): replaces `person_off_outlined`.
  static const IconData personOff = Icons.person_off_outlined;

  /// Phosphor `paw-print` (regular). Replaces `pets_rounded`.
  static const IconData pets = IconData(0xe648, fontFamily: _regular);

  /// Phosphor `device-mobile` (regular). Replaces `phone_android`, `phone_android_rounded`.
  static const IconData phoneAndroid = IconData(0xe1e0, fontFamily: _regular);

  /// Phosphor `device-mobile` (regular). Replaces `phone_iphone`, `phone_iphone_rounded`.
  static const IconData phoneIphone = IconData(0xe1e0, fontFamily: _regular);

  /// Phosphor `camera` (regular). Replaces `photo_camera_outlined`, `photo_camera_rounded`.
  static const IconData photoCamera = IconData(0xe10e, fontFamily: _regular);

  /// Phosphor `images` (regular). Replaces `photo_library_outlined`.
  static const IconData photoLibrary = IconData(0xe836, fontFamily: _regular);

  /// Phosphor `images` (fill). Replaces `photo_library`.
  static const IconData photoLibraryFill = IconData(0xe836, fontFamily: _fill);

  /// Phosphor `file-pdf` (regular). Replaces `picture_as_pdf_outlined`.
  static const IconData pictureAsPdf = IconData(0xe702, fontFamily: _regular);

  /// Phosphor `play` (regular). Replaces `play_arrow`, `play_arrow_rounded`.
  static const IconData playArrow = IconData(0xe3d0, fontFamily: _regular);

  /// Phosphor `play-circle` (regular). Replaces `play_circle`, `play_circle_outline`, `play_circle_outline_rounded`.
  static const IconData playCircle = IconData(0xe3d2, fontFamily: _regular);

  /// Phosphor `shield-check` (regular). Replaces `policy_rounded`.
  static const IconData policy = IconData(0xe40c, fontFamily: _regular);

  /// Phosphor `swimming-pool` (regular). Replaces `pool_rounded`.
  static const IconData pool = IconData(0xecb6, fontFamily: _regular);

  /// Phosphor `printer` (regular). Replaces `print_rounded`.
  static const IconData print = IconData(0xe3dc, fontFamily: _regular);

  /// Phosphor `exclamation-mark` (regular). Replaces `priority_high_rounded`.
  static const IconData priorityHigh = IconData(0xee44, fontFamily: _regular);

  /// Phosphor `brain` (regular). Replaces `psychology`, `psychology_outlined`, `psychology_rounded`.
  static const IconData psychology = IconData(0xe74e, fontFamily: _regular);

  /// Phosphor `globe-hemisphere-west` (regular). Replaces `public`, `public_rounded`.
  static const IconData public = IconData(0xe28c, fontFamily: _regular);

  /// Phosphor `push-pin` (regular). Replaces `push_pin_outlined`.
  static const IconData pushPin = IconData(0xe3e2, fontFamily: _regular);

  /// Phosphor `push-pin` (fill). Replaces `push_pin`.
  static const IconData pushPinFill = IconData(0xe3e2, fontFamily: _fill);

  /// Phosphor `qr-code` (regular). Replaces `qr_code_rounded`.
  static const IconData qrCode = IconData(0xe3e6, fontFamily: _regular);

  /// Phosphor `question-mark` (regular). Replaces `question_mark_rounded`.
  static const IconData questionMark = IconData(0xe3e9, fontFamily: _regular);

  /// Phosphor `queue` (regular). Replaces `queue_rounded`.
  static const IconData queue = IconData(0xe6ac, fontFamily: _regular);

  /// Phosphor `exam` (regular). Replaces `quiz_rounded`.
  static const IconData quiz = IconData(0xe742, fontFamily: _regular);

  /// Phosphor `radio-button` (fill). Replaces `radio_button_checked`, `radio_button_checked_rounded`.
  static const IconData radioButtonCheckedFill = IconData(
    0xeb08,
    fontFamily: _fill,
  );

  /// Phosphor `circle` (regular). Replaces `radio_button_off_rounded`.
  static const IconData radioButtonOff = IconData(0xe18a, fontFamily: _regular);

  /// Phosphor `circle` (regular). Replaces `radio_button_unchecked`, `radio_button_unchecked_rounded`.
  static const IconData radioButtonUnchecked = IconData(
    0xe18a,
    fontFamily: _regular,
  );

  /// Phosphor `chat-teardrop-text` (regular). Replaces `rate_review_outlined`, `rate_review_rounded`.
  static const IconData rateReview = IconData(0xe178, fontFamily: _regular);

  /// Phosphor `house-line` (regular). Replaces `real_estate_agent_rounded`.
  static const IconData realEstateAgent = IconData(
    0xe2c4,
    fontFamily: _regular,
  );

  /// Phosphor `receipt` (regular). Replaces `receipt_long_rounded`.
  static const IconData receiptLong = IconData(0xe3ec, fontFamily: _regular);

  /// Phosphor `user-sound` (regular). Replaces `record_voice_over_rounded`.
  static const IconData recordVoiceOver = IconData(
    0xeca8,
    fontFamily: _regular,
  );

  /// Phosphor `arrow-clockwise` (regular). Replaces `refresh`, `refresh_rounded`.
  static const IconData refresh = IconData(0xe036, fontFamily: _regular);

  /// Phosphor `minus-circle` (regular). Replaces `remove_circle_outline`.
  static const IconData removeCircle = IconData(0xe32c, fontFamily: _regular);

  /// Phosphor `arrow-bend-up-left` (regular). Replaces `reply`, `reply_rounded`.
  static const IconData reply = IconData(
    0xe024,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `invoice` (regular). Replaces `request_quote_rounded`.
  static const IconData requestQuote = IconData(0xee42, fontFamily: _regular);

  /// Phosphor `arrow-counter-clockwise` (regular). Replaces `restart_alt`.
  static const IconData restartAlt = IconData(0xe038, fontFamily: _regular);

  /// Phosphor `fork-knife` (regular). Replaces `restaurant_rounded`.
  static const IconData restaurant = IconData(0xe262, fontFamily: _regular);

  /// Phosphor `bowl-food` (regular). Replaces `restaurant_menu_rounded`.
  static const IconData restaurantMenu = IconData(0xeaa4, fontFamily: _regular);

  /// Phosphor `clock-counter-clockwise` (regular). Replaces `restore`, `restore_rounded`.
  static const IconData restore = IconData(0xe1a0, fontFamily: _regular);

  /// Phosphor `rocket-launch` (regular). Replaces `rocket_launch_rounded`.
  static const IconData rocketLaunch = IconData(0xe3fe, fontFamily: _regular);

  /// Phosphor `network` (regular). Replaces `router`, `router_rounded`.
  static const IconData router = IconData(0xedde, fontFamily: _regular);

  /// Phosphor `rss` (regular). Replaces `rss_feed_rounded`.
  static const IconData rssFeed = IconData(0xe400, fontFamily: _regular);

  /// Phosphor `checks` (regular). Replaces `rule`, `rule_rounded`.
  static const IconData rule = IconData(0xe53a, fontFamily: _regular);

  /// Phosphor `sailboat` (regular). Replaces `sailing_rounded`.
  static const IconData sailing = IconData(0xe78a, fontFamily: _regular);

  /// Phosphor `piggy-bank` (regular). Replaces `savings_outlined`, `savings_rounded`.
  static const IconData savings = IconData(0xea04, fontFamily: _regular);

  /// Phosphor `clock` (regular). Replaces `schedule`, `schedule_outlined`, `schedule_rounded`.
  static const IconData schedule = IconData(0xe19a, fontFamily: _regular);

  /// Phosphor `graduation-cap` (regular). Replaces `school_rounded`.
  static const IconData school = IconData(0xe62c, fontFamily: _regular);

  /// Phosphor `flask` (regular). Replaces `science_outlined`, `science_rounded`.
  static const IconData science = IconData(0xe79e, fontFamily: _regular);

  /// Phosphor `magnifying-glass` (regular). Replaces `search`, `search_rounded`.
  static const IconData search = IconData(0xe30c, fontFamily: _regular);

  /// Material exception (no magnifying-glass-slash glyph): replaces `search_off`, `search_off_rounded`.
  static const IconData searchOff = Icons.search_off;

  /// Phosphor `shield-check` (regular). Replaces `security_rounded`.
  static const IconData security = IconData(0xe40c, fontFamily: _regular);

  /// Phosphor `flower-lotus` (regular). Replaces `self_improvement_rounded`.
  static const IconData selfImprovement = IconData(
    0xe6cc,
    fontFamily: _regular,
  );

  /// Phosphor `tag` (regular). Replaces `sell_rounded`.
  static const IconData sell = IconData(0xe478, fontFamily: _regular);

  /// Phosphor `paper-plane-right` (regular). Replaces `send_outlined`.
  static const IconData send = IconData(
    0xe396,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `paper-plane-right` (fill). Replaces `send`, `send_rounded`.
  static const IconData sendFill = IconData(
    0xe396,
    fontFamily: _fill,
    matchTextDirection: true,
  );

  /// Phosphor `broadcast` (regular). Replaces `sensors_rounded`.
  static const IconData sensors = IconData(0xe0f2, fontFamily: _regular);

  /// Phosphor `gear` (regular). Replaces `settings`, `settings_outlined`, `settings_rounded`.
  static const IconData settings = IconData(0xe270, fontFamily: _regular);

  /// Phosphor `arrow-counter-clockwise` (regular). Replaces `settings_backup_restore`.
  static const IconData settingsBackupRestore = IconData(
    0xe038,
    fontFamily: _regular,
  );

  /// Phosphor `share-network` (regular). Replaces `share_outlined`, `share_rounded`.
  static const IconData share = IconData(0xe408, fontFamily: _regular);

  /// Phosphor `shield` (regular). Replaces `shield_outlined`.
  static const IconData shield = IconData(0xe40a, fontFamily: _regular);

  /// Phosphor `shopping-cart` (regular). Replaces `shopping_cart_rounded`.
  static const IconData shoppingCart = IconData(0xe41e, fontFamily: _regular);

  /// Phosphor `cell-signal-full` (regular). Replaces `signal_cellular_alt_rounded`.
  static const IconData signalCellularAlt = IconData(
    0xe142,
    fontFamily: _regular,
  );

  /// Phosphor `slideshow` (regular). Replaces `slideshow_rounded`.
  static const IconData slideshow = IconData(0xed32, fontFamily: _regular);

  /// Phosphor `device-mobile` (regular). Replaces `smartphone`.
  static const IconData smartphone = IconData(0xe1e0, fontFamily: _regular);

  /// Phosphor `robot` (regular). Replaces `smart_toy`, `smart_toy_outlined`, `smart_toy_rounded`.
  static const IconData smartToy = IconData(0xe762, fontFamily: _regular);

  /// Phosphor `speaker-hifi` (regular). Replaces `speaker_rounded`.
  static const IconData speaker = IconData(0xea08, fontFamily: _regular);

  /// Phosphor `gauge` (regular). Replaces `speed_rounded`.
  static const IconData speed = IconData(0xe628, fontFamily: _regular);

  /// Phosphor `text-a-underline` (regular). Replaces `spellcheck_rounded`.
  static const IconData spellcheck = IconData(0xed34, fontFamily: _regular);

  /// Phosphor `game-controller` (regular). Replaces `sports_esports_rounded`.
  static const IconData sportsEsports = IconData(0xe26e, fontFamily: _regular);

  /// Phosphor `soccer-ball` (regular). Replaces `sports_soccer_rounded`.
  static const IconData sportsSoccer = IconData(0xe716, fontFamily: _regular);

  /// Phosphor `star` (regular). Replaces `star_rounded`.
  static const IconData star = IconData(0xe46a, fontFamily: _regular);

  /// Phosphor `note` (regular). Replaces `sticky_note_2_rounded`.
  static const IconData stickyNote2 = IconData(0xe348, fontFamily: _regular);

  /// Phosphor `stop-circle` (regular). Replaces `stop_circle_outlined`.
  static const IconData stopCircle = IconData(0xe46e, fontFamily: _regular);

  /// Phosphor `stop` (fill). Replaces `stop_rounded`.
  static const IconData stopFill = IconData(0xe46c, fontFamily: _fill);

  /// Phosphor `database` (regular). Replaces `storage_rounded`.
  static const IconData storage = IconData(0xe1de, fontFamily: _regular);

  /// Phosphor `storefront` (regular). Replaces `storefront_rounded`.
  static const IconData storefront = IconData(0xe470, fontFamily: _regular);

  /// Phosphor `ruler` (regular). Replaces `straighten_rounded`.
  static const IconData straighten = IconData(0xe6b8, fontFamily: _regular);

  /// Phosphor `article` (regular). Replaces `summarize_rounded`.
  static const IconData summarize = IconData(0xe0a8, fontFamily: _regular);

  /// Phosphor `headset` (regular). Replaces `support_agent_rounded`.
  static const IconData supportAgent = IconData(0xe584, fontFamily: _regular);

  /// Phosphor `swap` (regular). Replaces `swap_horiz_rounded`.
  static const IconData swapHoriz = IconData(0xe83c, fontFamily: _regular);

  /// Phosphor `arrows-clockwise` (regular). Replaces `sync`, `sync_rounded`.
  static const IconData sync = IconData(0xe094, fontFamily: _regular);

  /// Material exception (no sync-with-warning glyph): replaces `sync_problem_rounded`.
  static const IconData syncProblem = Icons.sync_problem_rounded;

  /// Phosphor `arrow-circle-down` (regular). Replaces `system_update_rounded`.
  static const IconData systemUpdate = IconData(0xe028, fontFamily: _regular);

  /// Phosphor `table` (regular). Replaces `table_chart_rounded`.
  static const IconData tableChart = IconData(0xe476, fontFamily: _regular);

  /// Phosphor `device-tablet` (regular). Replaces `tablet`.
  static const IconData tablet = IconData(0xe1e6, fontFamily: _regular);

  /// Phosphor `device-tablet` (regular). Replaces `tablet_android_rounded`.
  static const IconData tabletAndroid = IconData(0xe1e6, fontFamily: _regular);

  /// Phosphor `hash` (regular). Replaces `tag_rounded`.
  static const IconData tag = IconData(0xe2a2, fontFamily: _regular);

  /// Phosphor `check-circle` (regular). Replaces `task_alt_outlined`, `task_alt_rounded`.
  static const IconData taskAlt = IconData(0xe184, fontFamily: _regular);

  /// Phosphor `terminal-window` (regular). Replaces `terminal`, `terminal_rounded`.
  static const IconData terminal = IconData(0xeae8, fontFamily: _regular);

  /// Phosphor `thermometer` (regular). Replaces `thermostat_rounded`.
  static const IconData thermostat = IconData(0xe5c6, fontFamily: _regular);

  /// Phosphor `clock-countdown` (regular). Replaces `timelapse_rounded`.
  static const IconData timelapse = IconData(0xed2c, fontFamily: _regular);

  /// Phosphor `line-segments` (regular). Replaces `timeline_outlined`, `timeline_rounded`.
  static const IconData timeline = IconData(0xe6d4, fontFamily: _regular);

  /// Phosphor `line-segments` (fill). Replaces `timeline`.
  static const IconData timelineFill = IconData(0xe6d4, fontFamily: _fill);

  /// Phosphor `timer` (regular). Replaces `timer_outlined`.
  static const IconData timer = IconData(0xe492, fontFamily: _regular);

  /// Material exception (no timer-slash glyph): replaces `timer_off_outlined`.
  static const IconData timerOff = Icons.timer_off_outlined;

  /// Phosphor `hand-tap` (regular). Replaces `touch_app_outlined`.
  static const IconData touchApp = IconData(0xec90, fontFamily: _regular);

  /// Phosphor `train` (regular). Replaces `train_rounded`.
  static const IconData train = IconData(0xe496, fontFamily: _regular);

  /// Phosphor `translate` (regular). Replaces `translate_rounded`.
  static const IconData translate = IconData(0xe4a2, fontFamily: _regular);

  /// Phosphor `binoculars` (regular). Replaces `travel_explore`, `travel_explore_rounded`.
  static const IconData travelExplore = IconData(0xea64, fontFamily: _regular);

  /// Phosphor `trend-up` (regular). Replaces `trending_up_rounded`.
  static const IconData trendingUp = IconData(
    0xe4ae,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `sliders-horizontal` (regular). Replaces `tune`, `tune_rounded`.
  static const IconData tune = IconData(0xe434, fontFamily: _regular);

  /// Phosphor `television` (regular). Replaces `tv_rounded`.
  static const IconData tv = IconData(0xe754, fontFamily: _regular);

  /// Phosphor `arrow-u-up-left` (regular). Replaces `undo_rounded`.
  static const IconData undo = IconData(
    0xe08a,
    fontFamily: _regular,
    matchTextDirection: true,
  );

  /// Phosphor `arrows-in-line-vertical` (regular). Replaces `unfold_less_rounded`.
  static const IconData unfoldLess = IconData(0xe532, fontFamily: _regular);

  /// Phosphor `arrows-out-line-vertical` (regular). Replaces `unfold_more_rounded`.
  static const IconData unfoldMore = IconData(0xe536, fontFamily: _regular);

  /// Phosphor `file-arrow-up` (regular). Replaces `upload_file`.
  static const IconData uploadFile = IconData(0xe61e, fontFamily: _regular);

  /// Phosphor `usb` (regular). Replaces `usb_rounded`.
  static const IconData usb = IconData(0xe956, fontFamily: _regular);

  /// Phosphor `seal-check` (regular). Replaces `verified_rounded`.
  static const IconData verified = IconData(0xe606, fontFamily: _regular);

  /// Phosphor `shield-check` (regular). Replaces `verified_user_outlined`.
  static const IconData verifiedUser = IconData(0xe40c, fontFamily: _regular);

  /// Phosphor `video-camera` (regular). Replaces `videocam_rounded`.
  static const IconData videocam = IconData(0xe4da, fontFamily: _regular);

  /// Phosphor `rows` (regular). Replaces `view_agenda_outlined`.
  static const IconData viewAgenda = IconData(0xe5a2, fontFamily: _regular);

  /// Phosphor `cube` (regular). Replaces `view_in_ar_rounded`.
  static const IconData viewInAr = IconData(0xe1da, fontFamily: _regular);

  /// Phosphor `kanban` (regular). Replaces `view_kanban_outlined`.
  static const IconData viewKanban = IconData(0xeb54, fontFamily: _regular);

  /// Phosphor `columns` (regular). Replaces `view_week_outlined`.
  static const IconData viewWeek = IconData(0xe546, fontFamily: _regular);

  /// Phosphor `eye` (regular). Replaces `visibility`, `visibility_outlined`.
  static const IconData visibility = IconData(0xe220, fontFamily: _regular);

  /// Phosphor `eye-slash` (regular). Replaces `visibility_off`, `visibility_off_outlined`.
  static const IconData visibilityOff = IconData(0xe224, fontFamily: _regular);

  /// Phosphor `speaker-high` (regular). Replaces `volume_up_outlined`.
  static const IconData volumeUp = IconData(0xe44a, fontFamily: _regular);

  /// Phosphor `hand-heart` (regular). Replaces `volunteer_activism_rounded`.
  static const IconData volunteerActivism = IconData(
    0xe810,
    fontFamily: _regular,
  );

  /// Phosphor `lock-key` (regular). Replaces `vpn_lock_rounded`.
  static const IconData vpnLock = IconData(0xe2fe, fontFamily: _regular);

  /// Phosphor `image-square` (regular). Replaces `wallpaper`.
  static const IconData wallpaper = IconData(0xe2cc, fontFamily: _regular);

  /// Phosphor `warning` (regular). Replaces `warning_rounded`.
  static const IconData warning = IconData(0xe4e0, fontFamily: _regular);

  /// Phosphor `warning` (regular). Replaces `warning_amber`, `warning_amber_outlined`, `warning_amber_rounded`.
  static const IconData warningAmber = IconData(0xe4e0, fontFamily: _regular);

  /// Phosphor `watch` (regular). Replaces `watch_rounded`.
  static const IconData watch = IconData(0xe4e6, fontFamily: _regular);

  /// Phosphor `drop` (regular). Replaces `water_drop_rounded`.
  static const IconData waterDrop = IconData(0xe210, fontFamily: _regular);

  /// Phosphor `sun` (regular). Replaces `wb_sunny_rounded`.
  static const IconData wbSunny = IconData(0xe472, fontFamily: _regular);

  /// Phosphor `browser` (regular). Replaces `web_rounded`.
  static const IconData web = IconData(0xe0f4, fontFamily: _regular);

  /// Phosphor `circles-four` (regular). Replaces `widgets_outlined`.
  static const IconData widgets = IconData(0xe190, fontFamily: _regular);

  /// Phosphor `wifi-high` (regular). Replaces `wifi`, `wifi_rounded`.
  static const IconData wifi = IconData(0xe4ea, fontFamily: _regular);

  /// Phosphor `briefcase` (regular). Replaces `work_rounded`.
  static const IconData work = IconData(0xe0ee, fontFamily: _regular);

  /// Phosphor `medal` (regular). Replaces `workspace_premium_rounded`.
  static const IconData workspacePremium = IconData(
    0xe320,
    fontFamily: _regular,
  );

  /// Material exception (no text-wrap glyph): replaces `wrap_text_rounded`.
  static const IconData wrapText = Icons.wrap_text_rounded;

  /// Phosphor `potted-plant` (regular). Replaces `yard_rounded`.
  static const IconData yard = IconData(0xec22, fontFamily: _regular);
}
