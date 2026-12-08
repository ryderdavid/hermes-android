# Design: Phosphor icons app-wide

## D1. Package, version and fonts

The owner asked for `phosphor_flutter`, pinned. Its latest release is **2.1.0** (pub.dev, checked
2026-12-08; the GitHub repository has had only README commits since). Its pubspec allows any Flutter
from 1.17, but it does not compile on Flutter 3.44.0: its `PhosphorIconData` class `extends
IconData`, and `IconData` is a `final class` in this Flutter
(`packages/flutter/lib/src/widgets/icon_data.dart`). `flutter analyze` does not show it (it skips
dependencies); the first `flutter test` that imports it fails with "The class 'IconData' can't be
extended outside of its library because it's a final class". No earlier release avoids it, and the
unofficial forks on pub.dev are not an owner-approved source.

So the app uses the **official Phosphor fonts from `phosphor_flutter` 2.1.0**, copied unmodified to
`assets/fonts/phosphor/` (regular `Phosphor.ttf`, `Phosphor-Fill.ttf`, `Phosphor-Bold.ttf`) and
declared in `pubspec.yaml` as the families `PhosphorRegular`, `PhosphorFill` and `PhosphorBold`.
`HermesIcons` builds plain `const IconData` values from that release's code points. The package is
not a dependency. When an upstream release compiles again, `HermesIcons` can point at it in one file.
This is the closest faithful version of the request; it is listed as a deviation in the report.

Licence: MIT, Copyright (c) 2020-2021 Phosphor Icons. The app keeps its notices in `NOTICE.md`; the
licence text is added there and ships beside the fonts as `assets/fonts/phosphor/LICENSE.txt`, as the
Google Sans Flex licence does. Release builds tree-shake icon fonts to the glyphs used, because every
`HermesIcons` member is a `const IconData`. Thin, light and duotone are not bundled.

Phosphor's own package marks every glyph `matchTextDirection: true`. `HermesIcons` keeps Material's
behaviour instead: a glyph mirrors in right-to-left locales only when the Material icon it replaced
did (arrows, chevrons, send, help, lists, undo and a few more). The app ships no RTL locale today.

## D2. One place: `HermesIcons`

`lib/core/theme/hermes_icons.dart` holds `abstract final class HermesIcons` with one `static const
IconData` per semantic name. App code uses `HermesIcons.<name>` only; it never names a Phosphor or
Material glyph directly. A later swap (another set, another weight) changes this one file.

Names are semantic and follow the Material icon each one replaced, without its style suffix:
`Icons.folder_outlined` and `Icons.folder_rounded` both became `HermesIcons.folder`;
`Icons.chevron_right` became `HermesIcons.chevronRight`. The fill weight of a name adds `Fill`
(`HermesIcons.folderFill`). Keeping the old base name makes the swap mechanical: each call site
changed only its icon reference, so the many files other beads are editing at the same time merge
cleanly.

Several Material names now share one glyph (for example `task_alt` and `check_circle_outline` both
draw `check-circle`). They keep separate names so a later change can split them again.

## D3. Weights

- **Regular** by default.
- **Fill** for a selected, on or active state: the selected glyph of a navigation destination or
  toggle (nav bar, project tabs, the MockStudio comment toggle, targeting mode), pinned, done or
  enabled marks, a checked radio or check box, the live dot, the solid status marks on surfaces
  (success, error, info), the composer's Stop and Send buttons, and the microphone while listening.
  Where the Material code used a filled glyph only as a style (the `_rounded` variants, the chat
  topic icons), the Phosphor glyph is regular.
- **Bold** only where an icon must read below 18 dp: the switch thumb's check (16 dp in M3,
  `HermesIcons.checkBold`). The other small icons (12-16 dp status marks beside text) read in
  regular. `HermesIcons` adds a `...Bold` name when another needs it.

## D4. Sizes and optical balance

Sizes stay as they were: 24 dp by default, and every explicit `size:` unchanged. Phosphor draws on a
256-unit grid with a 16-unit stroke, about 1.5 dp at 24 dp, against Material's 2 dp; its glyphs fill
much the same live area. Next to text, a 24 dp Phosphor icon reads slightly lighter than the Material
one but at the same height, so no size is changed. Checked in the regenerated goldens (nav bar,
list tiles, chips, composer) in light and dark.

## D5. Nav bar

| Destination | Unselected (regular) | Selected (fill) |
|---|---|---|
| Home | `house` | `house` |
| Chats | `chat-circle` | `chat-circle` |
| Projects | `folder` | `folder` |
| Activity | `lightning` | `lightning` |
| More | `dots-three` | `dots-three` |

`HermesDestination.icon` and `.selectedIcon` return the regular and fill names. NavigationBar and
NavigationRail already swap `icon` for `selectedIcon` as their indicator animates in, so the glyph
swaps regular to fill with the existing selection animation; nothing new animates. TalkBack labels
come from the destination labels and do not change.

## D6. Framework-drawn icons

Some icons are drawn by Flutter itself, not by app code:

- Back, close and drawer buttons: `hermesTheme` sets `ActionIconThemeData` builders to
  `HermesIcons.arrowBack`, `HermesIcons.close` and `HermesIcons.menu`.
- `PopupMenuButton` without an icon: each one passes `HermesIcons.moreVert` (`dots-three-vertical`).
- Left as Flutter draws them (listed as framework exceptions): the `ExpansionTile` and dropdown
  arrows, the checkbox and radio marks (painted, not font glyphs), and pickers. Changing them means
  rebuilding those widgets, which this change does not do.

## D7. Keeping it that way

`tools/check_no_material_icons.sh [ROOT]` fails when `Icons.` appears in a Dart file under `lib/`
other than `lib/core/theme/hermes_icons.dart`. `test/tools/no_material_icons_test.dart` runs the same
check in `flutter test`, and the PR quality workflow runs the script beside the colour check. A new
icon is added to `HermesIcons` first, in Phosphor, or as a listed Material exception.

## D8. Not Material Symbols Rounded

Material Symbols Rounded is the set M3 Expressive assumes, and the obvious alternative: one variable
font with fill and weight axes, the same metaphors as the current icons. Ryder compared both in nav
bar mockups and chose Phosphor for its rounder, lighter look and the round chat bubble. This change
does not add Material Symbols.

## Material Expressive conformance

- **Components and tokens.** No new components; the icons sit in the same M3 components at the same
  sizes. Colours come from `IconTheme` and colour roles, unchanged. Motion is the NavigationBar and
  NavigationRail's own selection animation.
- **Deviation 1: icon set.** M3 (and Material 3 Expressive) specify Material Symbols. The app uses
  Phosphor instead, on the owner's explicit decision (bead `hmy-hbzn`, 2026-12-08), recorded here
  and in the `HermesIcons` doc comment. `material-expressive-design` has no icon requirement to
  modify (`openspec/changes/material-expressive-default/specs/material-expressive-design/spec.md`
  covers components, values, motion, accessibility floors and deviations), so the new
  `app-iconography` capability carries the rule and names this deviation.
- **Deviation 2: stroke weight.** Phosphor regular's stroke (about 1.5 dp at 24 dp) is lighter than
  Material Symbols' default weight 400 (2 dp). Contrast floors still hold: icons keep the same colour
  roles, which measure at least 3:1 against what they sit on.
- **Accessibility.** Touch targets, semantics labels and tooltips are unchanged; the icon swap never
  changes a label.

## Exceptions: icons that stay Material for now

| Material | `HermesIcons` | Why |
|---|---|---|
| `extension_off` | `extensionOff` | no puzzle-piece-slash glyph |
| `hourglass_disabled_outlined` | `hourglassDisabled` | no hourglass-slash glyph |
| `person_off_outlined` | `personOff` | no user-slash glyph |
| `search_off`, `search_off_rounded` | `searchOff` | no magnifying-glass-slash glyph |
| `sync_problem_rounded` | `syncProblem` | no sync-with-warning glyph |
| `timer_off_outlined` | `timerOff` | no timer-slash glyph |
| `wrap_text_rounded` | `wrapText` | no text-wrap glyph |

Brand marks have Phosphor equivalents (`android` became `android-logo`), and no Android-specific
glyph was left without one, so none is an exception. Framework-drawn exceptions are in D6.

## Mapping table

Every `Icons.*` name the app and its tests used, the `HermesIcons` name that replaces it, and the
Phosphor glyph (kebab-case, as on phosphoricons.com).

| Material | HermesIcons | Phosphor | Weight |
|---|---|---|---|
| `ac_unit_rounded` | `acUnit` | `snowflake` | regular |
| `accessibility_new_rounded` | `accessibilityNew` | `person-arms-spread` | regular |
| `account_balance_rounded` | `accountBalance` | `bank` | regular |
| `account_tree_outlined` | `accountTree` | `tree-structure` | regular |
| `account_tree_rounded` | `accountTree` | `tree-structure` | regular |
| `add` | `add` | `plus` | regular |
| `add_comment` | `addCommentFill` | `chat-circle-text` | fill |
| `add_comment_outlined` | `addComment` | `chat-circle-text` | regular |
| `add_photo_alternate_outlined` | `addPhotoAlternate` | `image` | regular |
| `add_rounded` | `add` | `plus` | regular |
| `ads_click` | `adsClickFill` | `cursor-click` | fill |
| `ads_click_outlined` | `adsClick` | `cursor-click` | regular |
| `alarm_rounded` | `alarm` | `alarm` | regular |
| `alt_route` | `altRoute` | `arrows-split` | regular |
| `android` | `android` | `android-logo` | regular |
| `api_rounded` | `api` | `plugs` | regular |
| `archive_outlined` | `archive` | `archive` | regular |
| `arrow_back` | `arrowBack` | `arrow-left` | regular |
| `arrow_downward` | `arrowDownward` | `arrow-down` | regular |
| `arrow_downward_rounded` | `arrowDownward` | `arrow-down` | regular |
| `arrow_drop_down` | `arrowDropDown` | `caret-down` | regular |
| `arrow_drop_up` | `arrowDropUp` | `caret-up` | regular |
| `arrow_forward` | `arrowForward` | `arrow-right` | regular |
| `arrow_forward_rounded` | `arrowForward` | `arrow-right` | regular |
| `arrow_upward` | `arrowUpward` | `arrow-up` | regular |
| `assignment_outlined` | `assignment` | `clipboard-text` | regular |
| `audio_file_outlined` | `audioFile` | `file-audio` | regular |
| `auto_awesome` | `autoAwesome` | `sparkle` | regular |
| `auto_awesome_outlined` | `autoAwesome` | `sparkle` | regular |
| `auto_awesome_rounded` | `autoAwesome` | `sparkle` | regular |
| `auto_fix_high_outlined` | `autoFixHigh` | `magic-wand` | regular |
| `auto_mode_rounded` | `autoMode` | `arrows-clockwise` | regular |
| `auto_stories_outlined` | `autoStories` | `book-open` | regular |
| `autorenew_rounded` | `autorenew` | `arrows-clockwise` | regular |
| `bar_chart_rounded` | `barChart` | `chart-bar` | regular |
| `battery_charging_full_rounded` | `batteryChargingFull` | `battery-charging` | regular |
| `bedtime_rounded` | `bedtime` | `moon` | regular |
| `biotech_rounded` | `biotech` | `microscope` | regular |
| `block` | `block` | `prohibit` | regular |
| `block_rounded` | `block` | `prohibit` | regular |
| `bluetooth_rounded` | `bluetooth` | `bluetooth` | regular |
| `bolt_outlined` | `bolt` | `lightning` | regular |
| `bolt_rounded` | `bolt` | `lightning` | regular |
| `bookmark_rounded` | `bookmark` | `bookmark-simple` | regular |
| `brightness_auto_outlined` | `brightnessAuto` | `circle-half` | regular |
| `broken_image_outlined` | `brokenImage` | `image-broken` | regular |
| `brush_rounded` | `brush` | `paint-brush` | regular |
| `bug_report_outlined` | `bugReport` | `bug` | regular |
| `bug_report_rounded` | `bugReport` | `bug` | regular |
| `build_outlined` | `build` | `wrench` | regular |
| `cake_rounded` | `cake` | `cake` | regular |
| `calculate_rounded` | `calculate` | `calculator` | regular |
| `calendar_month_rounded` | `calendarMonth` | `calendar-blank` | regular |
| `call_merge_rounded` | `callMerge` | `arrows-merge` | regular |
| `call_rounded` | `call` | `phone` | regular |
| `call_split` | `callSplit` | `arrows-split` | regular |
| `call_split_outlined` | `callSplit` | `arrows-split` | regular |
| `call_split_rounded` | `callSplit` | `arrows-split` | regular |
| `campaign_outlined` | `campaign` | `megaphone` | regular |
| `campaign_rounded` | `campaign` | `megaphone` | regular |
| `cancel` | `cancel` | `x-circle` | regular |
| `cancel_outlined` | `cancel` | `x-circle` | regular |
| `card_giftcard_rounded` | `cardGiftcard` | `gift` | regular |
| `category_rounded` | `category` | `shapes` | regular |
| `celebration_rounded` | `celebration` | `confetti` | regular |
| `chair_rounded` | `chair` | `armchair` | regular |
| `chat` | `chat` | `chat-circle-text` | regular |
| `chat_bubble_outline` | `chatBubble` | `chat-circle` | regular |
| `chat_bubble_outline_rounded` | `chatBubble` | `chat-circle` | regular |
| `chat_bubble_rounded` | `chatBubble` | `chat-circle` | regular |
| `chat_rounded` | `chat` | `chat-circle-text` | regular |
| `check` | `check` | `check` | regular |
| `check_box_outline_blank_rounded` | `checkBoxOutlineBlank` | `square` | regular |
| `check_box_rounded` | `checkBoxFill` | `check-square` | fill |
| `check_circle` | `checkCircleFill` | `check-circle` | fill |
| `check_circle_outline` | `checkCircle` | `check-circle` | regular |
| `check_circle_outline_rounded` | `checkCircle` | `check-circle` | regular |
| `check_circle_rounded` | `checkCircleFill` | `check-circle` | fill |
| `check_rounded` | `check` | `check` | regular |
| `checklist_rounded` | `checklist` | `list-checks` | regular |
| `checkroom_rounded` | `checkroom` | `coat-hanger` | regular |
| `chevron_left` | `chevronLeft` | `caret-left` | regular |
| `chevron_right` | `chevronRight` | `caret-right` | regular |
| `chevron_right_rounded` | `chevronRight` | `caret-right` | regular |
| `child_care_rounded` | `childCare` | `baby` | regular |
| `circle_outlined` | `circle` | `circle` | regular |
| `cleaning_services_rounded` | `cleaningServices` | `broom` | regular |
| `clear` | `clear` | `x` | regular |
| `close` | `close` | `x` | regular |
| `close_rounded` | `close` | `x` | regular |
| `cloud_off_outlined` | `cloudOff` | `cloud-slash` | regular |
| `cloud_off_rounded` | `cloudOff` | `cloud-slash` | regular |
| `cloud_outlined` | `cloud` | `cloud` | regular |
| `cloud_rounded` | `cloud` | `cloud` | regular |
| `cloud_sync_rounded` | `cloudSync` | `cloud-arrow-up` | regular |
| `code` | `code` | `code` | regular |
| `code_rounded` | `code` | `code` | regular |
| `compare_arrows_rounded` | `compareArrows` | `arrows-left-right` | regular |
| `computer_rounded` | `computer` | `desktop` | regular |
| `confirmation_number_rounded` | `confirmationNumber` | `ticket` | regular |
| `construction_rounded` | `construction` | `hammer` | regular |
| `content_copy_rounded` | `contentCopy` | `copy` | regular |
| `content_cut_rounded` | `contentCut` | `scissors` | regular |
| `contrast` | `contrast` | `circle-half-tilt` | regular |
| `copy` | `copy` | `copy` | regular |
| `copy_outlined` | `copy` | `copy` | regular |
| `copy_rounded` | `copy` | `copy` | regular |
| `create_new_folder_outlined` | `createNewFolder` | `folder-plus` | regular |
| `credit_card_rounded` | `creditCard` | `credit-card` | regular |
| `currency_bitcoin_rounded` | `currencyBitcoin` | `currency-btc` | regular |
| `dark_mode_outlined` | `darkMode` | `moon` | regular |
| `dashboard` | `dashboardFill` | `squares-four` | fill |
| `dashboard_customize_outlined` | `dashboardCustomize` | `layout` | regular |
| `dashboard_outlined` | `dashboard` | `squares-four` | regular |
| `dashboard_rounded` | `dashboard` | `squares-four` | regular |
| `data_object` | `dataObject` | `brackets-curly` | regular |
| `data_object_rounded` | `dataObject` | `brackets-curly` | regular |
| `delete` | `delete` | `trash` | regular |
| `delete_outline` | `delete` | `trash` | regular |
| `delete_rounded` | `delete` | `trash` | regular |
| `description_outlined` | `description` | `file-text` | regular |
| `description_rounded` | `description` | `file-text` | regular |
| `design_services_outlined` | `designServices` | `pencil-ruler` | regular |
| `desktop_windows` | `desktopWindows` | `desktop` | regular |
| `developer_board_rounded` | `developerBoard` | `cpu` | regular |
| `devices` | `devices` | `devices` | regular |
| `devices_rounded` | `devices` | `devices` | regular |
| `directions_bike_rounded` | `directionsBike` | `bicycle` | regular |
| `directions_car_rounded` | `directionsCar` | `car` | regular |
| `directions_run_rounded` | `directionsRun` | `person-simple-run` | regular |
| `dns_rounded` | `dns` | `hard-drives` | regular |
| `do_not_disturb_on_outlined` | `doNotDisturbOn` | `minus-circle` | regular |
| `download` | `download` | `download-simple` | regular |
| `download_outlined` | `download` | `download-simple` | regular |
| `draw_outlined` | `draw` | `scribble` | regular |
| `drive_file_move_outline` | `driveFileMove` | `arrow-square-right` | regular |
| `eco_rounded` | `eco` | `leaf` | regular |
| `edit` | `edit` | `pencil-simple` | regular |
| `edit_note` | `editNote` | `note-pencil` | regular |
| `edit_note_rounded` | `editNote` | `note-pencil` | regular |
| `edit_off_outlined` | `editOff` | `pencil-simple-slash` | regular |
| `edit_outlined` | `edit` | `pencil-simple` | regular |
| `emoji_events_rounded` | `emojiEvents` | `trophy` | regular |
| `error` | `errorFill` | `warning-circle` | fill |
| `error_outline` | `error` | `warning-circle` | regular |
| `error_outline_rounded` | `error` | `warning-circle` | regular |
| `expand_less` | `expandLess` | `caret-up` | regular |
| `expand_less_rounded` | `expandLess` | `caret-up` | regular |
| `expand_more` | `expandMore` | `caret-down` | regular |
| `expand_more_rounded` | `expandMore` | `caret-down` | regular |
| `extension_off` | `extensionOff` | (keeps Material: no puzzle-piece-slash glyph) | - |
| `extension_outlined` | `extension` | `puzzle-piece` | regular |
| `extension_rounded` | `extension` | `puzzle-piece` | regular |
| `fact_check_outlined` | `factCheck` | `check-square-offset` | regular |
| `fact_check_rounded` | `factCheck` | `check-square-offset` | regular |
| `family_restroom_rounded` | `familyRestroom` | `users` | regular |
| `favorite_rounded` | `favorite` | `heart` | regular |
| `fiber_manual_record` | `fiberManualRecordFill` | `circle` | fill |
| `filter_list` | `filterList` | `funnel-simple` | regular |
| `filter_list_off` | `filterListOff` | `funnel-simple-x` | regular |
| `filter_list_rounded` | `filterList` | `funnel-simple` | regular |
| `fitness_center_rounded` | `fitnessCenter` | `barbell` | regular |
| `flag_rounded` | `flag` | `flag` | regular |
| `flight_rounded` | `flight` | `airplane` | regular |
| `folder` | `folderFill` | `folder` | fill |
| `folder_copy_outlined` | `folderCopy` | `folders` | regular |
| `folder_open_outlined` | `folderOpen` | `folder-open` | regular |
| `folder_outlined` | `folder` | `folder` | regular |
| `folder_rounded` | `folder` | `folder` | regular |
| `fork_right_rounded` | `forkRight` | `git-fork` | regular |
| `format_list_bulleted_rounded` | `formatListBulleted` | `list-bullets` | regular |
| `format_size` | `formatSize` | `text-aa` | regular |
| `forum` | `forumFill` | `chats-circle` | fill |
| `forum_outlined` | `forum` | `chats-circle` | regular |
| `forum_rounded` | `forum` | `chats-circle` | regular |
| `front_hand_outlined` | `frontHand` | `hand` | regular |
| `fullscreen` | `fullscreen` | `corners-out` | regular |
| `gavel_rounded` | `gavel` | `gavel` | regular |
| `gesture` | `gesture` | `scribble-loop` | regular |
| `gpp_maybe_outlined` | `gppMaybe` | `shield-warning` | regular |
| `groups_rounded` | `groups` | `users-three` | regular |
| `handshake_rounded` | `handshake` | `handshake` | regular |
| `handyman_rounded` | `handyman` | `toolbox` | regular |
| `headphones_rounded` | `headphones` | `headphones` | regular |
| `help_outline` | `help` | `question` | regular |
| `help_outline_rounded` | `help` | `question` | regular |
| `help_rounded` | `help` | `question` | regular |
| `history` | `history` | `clock-counter-clockwise` | regular |
| `history_outlined` | `history` | `clock-counter-clockwise` | regular |
| `history_rounded` | `history` | `clock-counter-clockwise` | regular |
| `history_toggle_off` | `historyToggleOff` | `clock-countdown` | regular |
| `home_outlined` | `home` | `house` | regular |
| `home_rounded` | `home` | `house` | regular |
| `hotel_rounded` | `hotel` | `bed` | regular |
| `hourglass_bottom_rounded` | `hourglassBottom` | `hourglass-low` | regular |
| `hourglass_disabled_outlined` | `hourglassDisabled` | (keeps Material: no hourglass-slash glyph) | - |
| `hourglass_empty` | `hourglassEmpty` | `hourglass` | regular |
| `hourglass_empty_rounded` | `hourglassEmpty` | `hourglass` | regular |
| `hourglass_top_rounded` | `hourglassTop` | `hourglass-high` | regular |
| `hub_outlined` | `hub` | `graph` | regular |
| `hub_rounded` | `hub` | `graph` | regular |
| `image_outlined` | `image` | `image` | regular |
| `image_search_outlined` | `imageSearch` | `magnifying-glass-plus` | regular |
| `inbox_outlined` | `inbox` | `tray` | regular |
| `info` | `infoFill` | `info` | fill |
| `info_outline` | `info` | `info` | regular |
| `info_outline_rounded` | `info` | `info` | regular |
| `info_rounded` | `info` | `info` | regular |
| `insert_drive_file_outlined` | `insertDriveFile` | `file` | regular |
| `inventory_2_outlined` | `inventory2` | `package` | regular |
| `inventory_2_rounded` | `inventory2` | `package` | regular |
| `ios_share` | `iosShare` | `export` | regular |
| `ios_share_outlined` | `iosShare` | `export` | regular |
| `key_outlined` | `key` | `key` | regular |
| `key_rounded` | `key` | `key` | regular |
| `keyboard_arrow_down` | `keyboardArrowDown` | `caret-down` | regular |
| `keyboard_arrow_up` | `keyboardArrowUp` | `caret-up` | regular |
| `keyboard_rounded` | `keyboard` | `keyboard` | regular |
| `language` | `language` | `globe` | regular |
| `language_rounded` | `language` | `globe` | regular |
| `laptop_mac` | `laptopMac` | `laptop` | regular |
| `laptop_mac_rounded` | `laptopMac` | `laptop` | regular |
| `light_mode_outlined` | `lightMode` | `sun` | regular |
| `light_rounded` | `light` | `lamp-pendant` | regular |
| `lightbulb_outline_rounded` | `lightbulb` | `lightbulb` | regular |
| `lightbulb_rounded` | `lightbulb` | `lightbulb` | regular |
| `link_off_rounded` | `linkOff` | `link-break` | regular |
| `link_rounded` | `link` | `link` | regular |
| `list_alt` | `listAlt` | `list-dashes` | regular |
| `list_rounded` | `list` | `list` | regular |
| `local_bar_rounded` | `localBar` | `martini` | regular |
| `local_cafe_rounded` | `localCafe` | `coffee` | regular |
| `local_florist_rounded` | `localFlorist` | `flower` | regular |
| `local_gas_station_rounded` | `localGasStation` | `gas-pump` | regular |
| `local_shipping_rounded` | `localShipping` | `truck` | regular |
| `lock` | `lock` | `lock` | regular |
| `lock_outline` | `lock` | `lock` | regular |
| `lock_outline_rounded` | `lock` | `lock` | regular |
| `lock_rounded` | `lock` | `lock` | regular |
| `login` | `login` | `sign-in` | regular |
| `luggage_rounded` | `luggage` | `suitcase` | regular |
| `mail_rounded` | `mail` | `envelope-simple` | regular |
| `manage_search` | `manageSearch` | `list-magnifying-glass` | regular |
| `map_rounded` | `map` | `map-trifold` | regular |
| `medical_services_rounded` | `medicalServices` | `first-aid-kit` | regular |
| `medication_rounded` | `medication` | `pill` | regular |
| `memory` | `memory` | `memory` | regular |
| `memory_rounded` | `memory` | `memory` | regular |
| `menu` | `menu` | `list` | regular |
| `menu_book_outlined` | `menuBook` | `book-open-text` | regular |
| `menu_book_rounded` | `menuBook` | `book-open-text` | regular |
| `merge_rounded` | `merge` | `git-merge` | regular |
| `mic` | `micFill` | `microphone` | fill |
| `mic_none` | `mic` | `microphone` | regular |
| `mic_rounded` | `mic` | `microphone` | regular |
| `monitor_heart_rounded` | `monitorHeart` | `heartbeat` | regular |
| `mood_rounded` | `mood` | `smiley` | regular |
| `more_horiz` | `moreHoriz` | `dots-three` | regular |
| `more_horiz_rounded` | `moreHoriz` | `dots-three` | regular |
| `more_vert` | `moreVert` | `dots-three-vertical` | regular |
| `movie_outlined` | `movie` | `film-slate` | regular |
| `movie_rounded` | `movie` | `film-slate` | regular |
| `music_note_rounded` | `musicNote` | `music-note` | regular |
| `newspaper_rounded` | `newspaper` | `newspaper` | regular |
| `notes_rounded` | `notes` | `notepad` | regular |
| `notifications_outlined` | `notifications` | `bell` | regular |
| `notifications_rounded` | `notifications` | `bell` | regular |
| `open_in_full` | `openInFull` | `arrows-out` | regular |
| `open_in_new` | `openInNew` | `arrow-square-out` | regular |
| `palette_outlined` | `palette` | `palette` | regular |
| `palette_rounded` | `palette` | `palette` | regular |
| `pan_tool_outlined` | `panTool` | `hand` | regular |
| `park_rounded` | `park` | `tree` | regular |
| `pause` | `pause` | `pause` | regular |
| `pause_circle` | `pauseCircle` | `pause-circle` | regular |
| `pause_circle_outline` | `pauseCircle` | `pause-circle` | regular |
| `pause_circle_outline_rounded` | `pauseCircle` | `pause-circle` | regular |
| `payments_rounded` | `payments` | `money` | regular |
| `pending_actions_rounded` | `pendingActions` | `clock-clockwise` | regular |
| `person_off_outlined` | `personOff` | (keeps Material: no user-slash glyph) | - |
| `person_outline_rounded` | `person` | `user` | regular |
| `person_rounded` | `person` | `user` | regular |
| `pets_rounded` | `pets` | `paw-print` | regular |
| `phone_android` | `phoneAndroid` | `device-mobile` | regular |
| `phone_android_rounded` | `phoneAndroid` | `device-mobile` | regular |
| `phone_iphone` | `phoneIphone` | `device-mobile` | regular |
| `phone_iphone_rounded` | `phoneIphone` | `device-mobile` | regular |
| `photo_camera_outlined` | `photoCamera` | `camera` | regular |
| `photo_camera_rounded` | `photoCamera` | `camera` | regular |
| `photo_library` | `photoLibraryFill` | `images` | fill |
| `photo_library_outlined` | `photoLibrary` | `images` | regular |
| `picture_as_pdf_outlined` | `pictureAsPdf` | `file-pdf` | regular |
| `play_arrow` | `playArrow` | `play` | regular |
| `play_arrow_rounded` | `playArrow` | `play` | regular |
| `play_circle` | `playCircle` | `play-circle` | regular |
| `play_circle_outline` | `playCircle` | `play-circle` | regular |
| `play_circle_outline_rounded` | `playCircle` | `play-circle` | regular |
| `policy_rounded` | `policy` | `shield-check` | regular |
| `pool_rounded` | `pool` | `swimming-pool` | regular |
| `print_rounded` | `print` | `printer` | regular |
| `priority_high_rounded` | `priorityHigh` | `exclamation-mark` | regular |
| `psychology` | `psychology` | `brain` | regular |
| `psychology_outlined` | `psychology` | `brain` | regular |
| `psychology_rounded` | `psychology` | `brain` | regular |
| `public` | `public` | `globe-hemisphere-west` | regular |
| `public_rounded` | `public` | `globe-hemisphere-west` | regular |
| `push_pin` | `pushPinFill` | `push-pin` | fill |
| `push_pin_outlined` | `pushPin` | `push-pin` | regular |
| `qr_code_rounded` | `qrCode` | `qr-code` | regular |
| `question_mark_rounded` | `questionMark` | `question-mark` | regular |
| `queue_rounded` | `queue` | `queue` | regular |
| `quiz_rounded` | `quiz` | `exam` | regular |
| `radio_button_checked` | `radioButtonCheckedFill` | `radio-button` | fill |
| `radio_button_checked_rounded` | `radioButtonCheckedFill` | `radio-button` | fill |
| `radio_button_off_rounded` | `radioButtonOff` | `circle` | regular |
| `radio_button_unchecked` | `radioButtonUnchecked` | `circle` | regular |
| `radio_button_unchecked_rounded` | `radioButtonUnchecked` | `circle` | regular |
| `rate_review_outlined` | `rateReview` | `chat-teardrop-text` | regular |
| `rate_review_rounded` | `rateReview` | `chat-teardrop-text` | regular |
| `real_estate_agent_rounded` | `realEstateAgent` | `house-line` | regular |
| `receipt_long_rounded` | `receiptLong` | `receipt` | regular |
| `record_voice_over_rounded` | `recordVoiceOver` | `user-sound` | regular |
| `refresh` | `refresh` | `arrow-clockwise` | regular |
| `refresh_rounded` | `refresh` | `arrow-clockwise` | regular |
| `remove_circle_outline` | `removeCircle` | `minus-circle` | regular |
| `reply` | `reply` | `arrow-bend-up-left` | regular |
| `reply_rounded` | `reply` | `arrow-bend-up-left` | regular |
| `request_quote_rounded` | `requestQuote` | `invoice` | regular |
| `restart_alt` | `restartAlt` | `arrow-counter-clockwise` | regular |
| `restaurant_menu_rounded` | `restaurantMenu` | `bowl-food` | regular |
| `restaurant_rounded` | `restaurant` | `fork-knife` | regular |
| `restore` | `restore` | `clock-counter-clockwise` | regular |
| `restore_rounded` | `restore` | `clock-counter-clockwise` | regular |
| `rocket_launch_rounded` | `rocketLaunch` | `rocket-launch` | regular |
| `router` | `router` | `network` | regular |
| `router_rounded` | `router` | `network` | regular |
| `rss_feed_rounded` | `rssFeed` | `rss` | regular |
| `rule` | `rule` | `checks` | regular |
| `rule_rounded` | `rule` | `checks` | regular |
| `sailing_rounded` | `sailing` | `sailboat` | regular |
| `savings_outlined` | `savings` | `piggy-bank` | regular |
| `savings_rounded` | `savings` | `piggy-bank` | regular |
| `schedule` | `schedule` | `clock` | regular |
| `schedule_outlined` | `schedule` | `clock` | regular |
| `schedule_rounded` | `schedule` | `clock` | regular |
| `school_rounded` | `school` | `graduation-cap` | regular |
| `science_outlined` | `science` | `flask` | regular |
| `science_rounded` | `science` | `flask` | regular |
| `search` | `search` | `magnifying-glass` | regular |
| `search_off` | `searchOff` | (keeps Material: no magnifying-glass-slash glyph) | - |
| `search_off_rounded` | `searchOff` | (keeps Material: no magnifying-glass-slash glyph) | - |
| `search_rounded` | `search` | `magnifying-glass` | regular |
| `security_rounded` | `security` | `shield-check` | regular |
| `self_improvement_rounded` | `selfImprovement` | `flower-lotus` | regular |
| `sell_rounded` | `sell` | `tag` | regular |
| `send` | `sendFill` | `paper-plane-right` | fill |
| `send_outlined` | `send` | `paper-plane-right` | regular |
| `send_rounded` | `sendFill` | `paper-plane-right` | fill |
| `sensors_rounded` | `sensors` | `broadcast` | regular |
| `settings` | `settings` | `gear` | regular |
| `settings_backup_restore` | `settingsBackupRestore` | `arrow-counter-clockwise` | regular |
| `settings_outlined` | `settings` | `gear` | regular |
| `settings_rounded` | `settings` | `gear` | regular |
| `share_outlined` | `share` | `share-network` | regular |
| `share_rounded` | `share` | `share-network` | regular |
| `shield_outlined` | `shield` | `shield` | regular |
| `shopping_cart_rounded` | `shoppingCart` | `shopping-cart` | regular |
| `signal_cellular_alt_rounded` | `signalCellularAlt` | `cell-signal-full` | regular |
| `slideshow_rounded` | `slideshow` | `slideshow` | regular |
| `smart_toy` | `smartToy` | `robot` | regular |
| `smart_toy_outlined` | `smartToy` | `robot` | regular |
| `smart_toy_rounded` | `smartToy` | `robot` | regular |
| `smartphone` | `smartphone` | `device-mobile` | regular |
| `speaker_rounded` | `speaker` | `speaker-hifi` | regular |
| `speed_rounded` | `speed` | `gauge` | regular |
| `spellcheck_rounded` | `spellcheck` | `text-a-underline` | regular |
| `sports_esports_rounded` | `sportsEsports` | `game-controller` | regular |
| `sports_soccer_rounded` | `sportsSoccer` | `soccer-ball` | regular |
| `star_rounded` | `star` | `star` | regular |
| `sticky_note_2_rounded` | `stickyNote2` | `note` | regular |
| `stop_circle_outlined` | `stopCircle` | `stop-circle` | regular |
| `stop_rounded` | `stopFill` | `stop` | fill |
| `storage_rounded` | `storage` | `database` | regular |
| `storefront_rounded` | `storefront` | `storefront` | regular |
| `straighten_rounded` | `straighten` | `ruler` | regular |
| `summarize_rounded` | `summarize` | `article` | regular |
| `support_agent_rounded` | `supportAgent` | `headset` | regular |
| `swap_horiz_rounded` | `swapHoriz` | `swap` | regular |
| `sync` | `sync` | `arrows-clockwise` | regular |
| `sync_problem_rounded` | `syncProblem` | (keeps Material: no sync-with-warning glyph) | - |
| `sync_rounded` | `sync` | `arrows-clockwise` | regular |
| `system_update_rounded` | `systemUpdate` | `arrow-circle-down` | regular |
| `table_chart_rounded` | `tableChart` | `table` | regular |
| `tablet` | `tablet` | `device-tablet` | regular |
| `tablet_android_rounded` | `tabletAndroid` | `device-tablet` | regular |
| `tag_rounded` | `tag` | `hash` | regular |
| `task_alt_outlined` | `taskAlt` | `check-circle` | regular |
| `task_alt_rounded` | `taskAlt` | `check-circle` | regular |
| `terminal` | `terminal` | `terminal-window` | regular |
| `terminal_rounded` | `terminal` | `terminal-window` | regular |
| `thermostat_rounded` | `thermostat` | `thermometer` | regular |
| `timelapse_rounded` | `timelapse` | `clock-countdown` | regular |
| `timeline` | `timelineFill` | `line-segments` | fill |
| `timeline_outlined` | `timeline` | `line-segments` | regular |
| `timeline_rounded` | `timeline` | `line-segments` | regular |
| `timer_off_outlined` | `timerOff` | (keeps Material: no timer-slash glyph) | - |
| `timer_outlined` | `timer` | `timer` | regular |
| `touch_app_outlined` | `touchApp` | `hand-tap` | regular |
| `train_rounded` | `train` | `train` | regular |
| `translate_rounded` | `translate` | `translate` | regular |
| `travel_explore` | `travelExplore` | `binoculars` | regular |
| `travel_explore_rounded` | `travelExplore` | `binoculars` | regular |
| `trending_up_rounded` | `trendingUp` | `trend-up` | regular |
| `tune` | `tune` | `sliders-horizontal` | regular |
| `tune_rounded` | `tune` | `sliders-horizontal` | regular |
| `tv_rounded` | `tv` | `television` | regular |
| `undo_rounded` | `undo` | `arrow-u-up-left` | regular |
| `unfold_less_rounded` | `unfoldLess` | `arrows-in-line-vertical` | regular |
| `unfold_more_rounded` | `unfoldMore` | `arrows-out-line-vertical` | regular |
| `upload_file` | `uploadFile` | `file-arrow-up` | regular |
| `usb_rounded` | `usb` | `usb` | regular |
| `verified_rounded` | `verified` | `seal-check` | regular |
| `verified_user_outlined` | `verifiedUser` | `shield-check` | regular |
| `videocam_rounded` | `videocam` | `video-camera` | regular |
| `view_agenda_outlined` | `viewAgenda` | `rows` | regular |
| `view_in_ar_rounded` | `viewInAr` | `cube` | regular |
| `view_kanban_outlined` | `viewKanban` | `kanban` | regular |
| `view_week_outlined` | `viewWeek` | `columns` | regular |
| `visibility` | `visibility` | `eye` | regular |
| `visibility_off` | `visibilityOff` | `eye-slash` | regular |
| `visibility_off_outlined` | `visibilityOff` | `eye-slash` | regular |
| `visibility_outlined` | `visibility` | `eye` | regular |
| `volume_up_outlined` | `volumeUp` | `speaker-high` | regular |
| `volunteer_activism_rounded` | `volunteerActivism` | `hand-heart` | regular |
| `vpn_lock_rounded` | `vpnLock` | `lock-key` | regular |
| `wallpaper` | `wallpaper` | `image-square` | regular |
| `warning_amber` | `warningAmber` | `warning` | regular |
| `warning_amber_outlined` | `warningAmber` | `warning` | regular |
| `warning_amber_rounded` | `warningAmber` | `warning` | regular |
| `warning_rounded` | `warning` | `warning` | regular |
| `watch_rounded` | `watch` | `watch` | regular |
| `water_drop_rounded` | `waterDrop` | `drop` | regular |
| `wb_sunny_rounded` | `wbSunny` | `sun` | regular |
| `web_rounded` | `web` | `browser` | regular |
| `widgets_outlined` | `widgets` | `circles-four` | regular |
| `wifi` | `wifi` | `wifi-high` | regular |
| `wifi_rounded` | `wifi` | `wifi-high` | regular |
| `work_rounded` | `work` | `briefcase` | regular |
| `workspace_premium_rounded` | `workspacePremium` | `medal` | regular |
| `wrap_text_rounded` | `wrapText` | (keeps Material: no text-wrap glyph) | - |
| `yard_rounded` | `yard` | `potted-plant` | regular |
