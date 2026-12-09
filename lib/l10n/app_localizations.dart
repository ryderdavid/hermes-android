import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('ru'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  ];

  /// No description provided for @all_servers.
  ///
  /// In en, this message translates to:
  /// **'All servers'**
  String get all_servers;

  /// Tooltip on the server avatar in the page header.
  ///
  /// In en, this message translates to:
  /// **'Server {label}: switch or settings'**
  String server_menu(String label);

  /// No description provided for @ask_hermes.
  ///
  /// In en, this message translates to:
  /// **'Ask Hermes'**
  String get ask_hermes;

  /// No description provided for @search_chats_and_projects.
  ///
  /// In en, this message translates to:
  /// **'Search chats and projects'**
  String get search_chats_and_projects;

  /// No description provided for @no_chats_or_projects_match.
  ///
  /// In en, this message translates to:
  /// **'No chats or projects match.'**
  String get no_chats_or_projects_match;

  /// No description provided for @new_chat_action.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get new_chat_action;

  /// No description provided for @summarizing_conversation.
  ///
  /// In en, this message translates to:
  /// **'Summarizing conversation…'**
  String get summarizing_conversation;

  /// No description provided for @a_one_off_question_archives_itself_after_72_hours_anything.
  ///
  /// In en, this message translates to:
  /// **'A one-off question. Archives itself after 72 hours; anything worth keeping is still remembered.'**
  String get a_one_off_question_archives_itself_after_72_hours_anything;

  /// No description provided for @ai_full_text.
  ///
  /// In en, this message translates to:
  /// **'AI + full-text'**
  String get ai_full_text;

  /// No description provided for @ai_search_model.
  ///
  /// In en, this message translates to:
  /// **'AI search model'**
  String get ai_search_model;

  /// No description provided for @ai_searched_for.
  ///
  /// In en, this message translates to:
  /// **'AI searched for: {aiRewrittenQuery}'**
  String ai_searched_for(Object aiRewrittenQuery);

  /// No description provided for @ai_assisted_filing.
  ///
  /// In en, this message translates to:
  /// **'AI-assisted filing'**
  String get ai_assisted_filing;

  /// No description provided for @api_key.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get api_key;

  /// No description provided for @api_server_key_from_hermes_env.
  ///
  /// In en, this message translates to:
  /// **'API_SERVER_KEY from ~/.hermes/.env'**
  String get api_server_key_from_hermes_env;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @activity_reads_the_durable_turn_journal_to_know_what_hermes.
  ///
  /// In en, this message translates to:
  /// **'Activity reads the durable turn journal to know what Hermes is doing. Check that the gateway is reachable, then try again.'**
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @add_connection.
  ///
  /// In en, this message translates to:
  /// **'Add Connection'**
  String get add_connection;

  /// No description provided for @add_cron_job.
  ///
  /// In en, this message translates to:
  /// **'Add Cron Job'**
  String get add_cron_job;

  /// No description provided for @add_gateway_connection.
  ///
  /// In en, this message translates to:
  /// **'Add Gateway Connection'**
  String get add_gateway_connection;

  /// No description provided for @add_and_update_connections_from_the_backup_keep_the_rest.
  ///
  /// In en, this message translates to:
  /// **'Add and update connections from the backup, keep the rest.'**
  String get add_and_update_connections_from_the_backup_keep_the_rest;

  /// No description provided for @add_attachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get add_attachment;

  /// No description provided for @add_new_cron_job.
  ///
  /// In en, this message translates to:
  /// **'Add new cron job'**
  String get add_new_cron_job;

  /// No description provided for @add_to_chat.
  ///
  /// In en, this message translates to:
  /// **'Add to chat'**
  String get add_to_chat;

  /// No description provided for @all_chats.
  ///
  /// In en, this message translates to:
  /// **'All chats'**
  String get all_chats;

  /// No description provided for @all_stored_message_content.
  ///
  /// In en, this message translates to:
  /// **'All stored message content'**
  String get all_stored_message_content;

  /// No description provided for @allow_for_this_session.
  ///
  /// In en, this message translates to:
  /// **'Allow for this session'**
  String get allow_for_this_session;

  /// No description provided for @allow_matching_commands_until_this_hermes_session_ends.
  ///
  /// In en, this message translates to:
  /// **'Allow matching commands until this Hermes session ends.'**
  String get allow_matching_commands_until_this_hermes_session_ends;

  /// No description provided for @allow_once.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get allow_once;

  /// No description provided for @always_allow.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get always_allow;

  /// No description provided for @apply_to_this_chat.
  ///
  /// In en, this message translates to:
  /// **'Apply to this chat'**
  String get apply_to_this_chat;

  /// No description provided for @approval_needed.
  ///
  /// In en, this message translates to:
  /// **'Approval needed'**
  String get approval_needed;

  /// No description provided for @approval_needed_description.
  ///
  /// In en, this message translates to:
  /// **'A command is waiting for your approval or denial.'**
  String get approval_needed_description;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archive_project.
  ///
  /// In en, this message translates to:
  /// **'Archive project'**
  String get archive_project;

  /// No description provided for @archive_2.
  ///
  /// In en, this message translates to:
  /// **'Archive {projectName}?'**
  String archive_2(Object projectName);

  /// No description provided for @archive_3.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}?'**
  String archive_3(Object name);

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @archived_conversations_appear_here.
  ///
  /// In en, this message translates to:
  /// **'Archived conversations appear here.'**
  String get archived_conversations_appear_here;

  /// No description provided for @archived_quick_chats.
  ///
  /// In en, this message translates to:
  /// **'Archived quick chats'**
  String get archived_quick_chats;

  /// No description provided for @artifacts_attachments_and_generated_media.
  ///
  /// In en, this message translates to:
  /// **'Artifacts, attachments, and generated media'**
  String get artifacts_attachments_and_generated_media;

  /// No description provided for @ask_ai_to_find_a_conversation.
  ///
  /// In en, this message translates to:
  /// **'Ask AI to find a conversation'**
  String get ask_ai_to_find_a_conversation;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get assets;

  /// No description provided for @assets_need_a_server_authoritative_assets_index_in_the_hermes.
  ///
  /// In en, this message translates to:
  /// **'Assets need a server-authoritative Assets index in the Hermes Gateway before they can be shown per project.'**
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes;

  /// No description provided for @assets_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Assets unavailable'**
  String get assets_unavailable;

  /// No description provided for @attach_image_or_file.
  ///
  /// In en, this message translates to:
  /// **'Attach image or file'**
  String get attach_image_or_file;

  /// No description provided for @attachment_drafts.
  ///
  /// In en, this message translates to:
  /// **'Attachment drafts'**
  String get attachment_drafts;

  /// No description provided for @attachment_of.
  ///
  /// In en, this message translates to:
  /// **'Attachment {index} of {total}'**
  String attachment_of(Object index, Object total);

  /// No description provided for @auto_device_default.
  ///
  /// In en, this message translates to:
  /// **'Auto (device default)'**
  String get auto_device_default;

  /// No description provided for @auto_archives_after_72_hours.
  ///
  /// In en, this message translates to:
  /// **'Auto-archives after 72 hours'**
  String get auto_archives_after_72_hours;

  /// No description provided for @automation.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get automation;

  /// No description provided for @autonomous_agents.
  ///
  /// In en, this message translates to:
  /// **'Autonomous agents'**
  String get autonomous_agents;

  /// No description provided for @legacy_notice_recovery_off.
  ///
  /// In en, this message translates to:
  /// **'Background recovery is off for this chat'**
  String get legacy_notice_recovery_off;

  /// No description provided for @background_task_completed.
  ///
  /// In en, this message translates to:
  /// **'Background task complete'**
  String get background_task_completed;

  /// No description provided for @background_task_completed_description.
  ///
  /// In en, this message translates to:
  /// **'A background terminal command finished.'**
  String get background_task_completed_description;

  /// No description provided for @backup_restore.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get backup_restore;

  /// No description provided for @backup_exported.
  ///
  /// In en, this message translates to:
  /// **'Backup exported — {destination}'**
  String backup_exported(Object destination);

  /// No description provided for @base_url.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get base_url;

  /// No description provided for @binary_preview_is_unavailable_download_the_file_to_open_it.
  ///
  /// In en, this message translates to:
  /// **'Binary preview is unavailable. Download the file to open it.'**
  String get binary_preview_is_unavailable_download_the_file_to_open_it;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @branch_chat.
  ///
  /// In en, this message translates to:
  /// **'Branch chat'**
  String get branch_chat;

  /// No description provided for @branch_created_in_hermes_history.
  ///
  /// In en, this message translates to:
  /// **'Branch created in Hermes history.'**
  String get branch_created_in_hermes_history;

  /// No description provided for @browse_and_manage_your_hermes_agent_sessions_from_your_phone.
  ///
  /// In en, this message translates to:
  /// **'Browse and manage your Hermes Agent sessions from your phone. Connects to a Hermes dashboard running on your local network.'**
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone;

  /// No description provided for @browse_server_files.
  ///
  /// In en, this message translates to:
  /// **'Browse server files'**
  String get browse_server_files;

  /// No description provided for @browse_the_miniserver_folders_behind_your_projects.
  ///
  /// In en, this message translates to:
  /// **'Browse the miniserver folders behind your projects'**
  String get browse_the_miniserver_folders_behind_your_projects;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cancel_voice_input.
  ///
  /// In en, this message translates to:
  /// **'Cancel voice input'**
  String get cancel_voice_input;

  /// No description provided for @cannot_reach.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach {host}:{port}.'**
  String cannot_reach(Object host, Object port);

  /// No description provided for @cannot_reach_check_the_host_and_port.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach {host}:{port}. Check the host and port.'**
  String cannot_reach_check_the_host_and_port(Object host, Object port);

  /// No description provided for @change_ai_search_model.
  ///
  /// In en, this message translates to:
  /// **'Change AI search model'**
  String get change_ai_search_model;

  /// No description provided for @changes_the_default_for_use_the_selector_in_a_chat.
  ///
  /// In en, this message translates to:
  /// **'Changes the default for {label}. Use the selector in a chat to override only that conversation.'**
  String changes_the_default_for_use_the_selector_in_a_chat(Object label);

  /// No description provided for @chat_actions.
  ///
  /// In en, this message translates to:
  /// **'Chat actions'**
  String get chat_actions;

  /// No description provided for @chats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chats;

  /// No description provided for @chats_from_this_gateway_are_not_grouped_yet_grouping_stays.
  ///
  /// In en, this message translates to:
  /// **'Chats from this gateway are not grouped yet. Grouping stays on this phone until the gateway can host projects.'**
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays;

  /// No description provided for @chats_in_this_project_will_show_their_state_and_last.
  ///
  /// In en, this message translates to:
  /// **'Chats in this project will show their state and last activity here.'**
  String get chats_in_this_project_will_show_their_state_and_last;

  /// No description provided for @chats_that_are_not_assigned_to_a_project.
  ///
  /// In en, this message translates to:
  /// **'Chats that are not assigned to a Project'**
  String get chats_that_are_not_assigned_to_a_project;

  /// No description provided for @chats_you_start_in_this_project_will_appear_here_on.
  ///
  /// In en, this message translates to:
  /// **'Chats you start in this project will appear here, on every device signed in to this Hermes.'**
  String get chats_you_start_in_this_project_will_appear_here_on;

  /// No description provided for @check_that_the_gateway_is_running_and_reachable_then_try.
  ///
  /// In en, this message translates to:
  /// **'Check that the gateway is running and reachable, then try again.'**
  String get check_that_the_gateway_is_running_and_reachable_then_try;

  /// No description provided for @check_the_dashboard_connection_and_try_again.
  ///
  /// In en, this message translates to:
  /// **'Check the Dashboard connection and try again.'**
  String get check_the_dashboard_connection_and_try_again;

  /// No description provided for @check_the_connection_and_try_again.
  ///
  /// In en, this message translates to:
  /// **'Check the connection and try again.'**
  String get check_the_connection_and_try_again;

  /// No description provided for @choose_a_small_model_to_rewrite_queries.
  ///
  /// In en, this message translates to:
  /// **'Choose a small model to rewrite queries'**
  String get choose_a_small_model_to_rewrite_queries;

  /// No description provided for @choose_an_ai_search_model_before_using_ai_search.
  ///
  /// In en, this message translates to:
  /// **'Choose an AI search model before using AI search.'**
  String get choose_an_ai_search_model_before_using_ai_search;

  /// No description provided for @choose_an_active_project_next.
  ///
  /// In en, this message translates to:
  /// **'Choose an active Project next'**
  String get choose_an_active_project_next;

  /// No description provided for @choose_files.
  ///
  /// In en, this message translates to:
  /// **'Choose files'**
  String get choose_files;

  /// No description provided for @choose_image.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get choose_image;

  /// No description provided for @choose_images.
  ///
  /// In en, this message translates to:
  /// **'Choose images'**
  String get choose_images;

  /// No description provided for @choose_its_destination_space.
  ///
  /// In en, this message translates to:
  /// **'Choose its destination space'**
  String get choose_its_destination_space;

  /// No description provided for @clear_search.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clear_search;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @code_copied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get code_copied;

  /// Approval card code view: the toggle segment for the verified formatted view, e.g. "Python formatted". The language name is not translated.
  ///
  /// In en, this message translates to:
  /// **'{language} formatted'**
  String approval_code_formatted(String language);

  /// Approval card code view: the toggle segment for the exact received command.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get approval_code_original;

  /// Approval card code view: copies the command exactly as Hermes sent it. Never implies the text is unredacted.
  ///
  /// In en, this message translates to:
  /// **'Copy original'**
  String get approval_code_copy_original;

  /// No description provided for @approval_code_copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get approval_code_copied;

  /// No description provided for @approval_code_layout.
  ///
  /// In en, this message translates to:
  /// **'Code layout'**
  String get approval_code_layout;

  /// No description provided for @coming_next.
  ///
  /// In en, this message translates to:
  /// **'Coming next'**
  String get coming_next;

  /// No description provided for @command.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get command;

  /// No description provided for @command_line_chats.
  ///
  /// In en, this message translates to:
  /// **'Command-line chats'**
  String get command_line_chats;

  /// No description provided for @compatibility_mode.
  ///
  /// In en, this message translates to:
  /// **'Compatibility mode'**
  String get compatibility_mode;

  /// No description provided for @configure_a_valid_desktop_gateway_url_before_attaching_files.
  ///
  /// In en, this message translates to:
  /// **'Configure a valid Desktop Gateway URL before attaching files.'**
  String get configure_a_valid_desktop_gateway_url_before_attaching_files;

  /// No description provided for @confirm_always_allow.
  ///
  /// In en, this message translates to:
  /// **'Confirm always allow'**
  String get confirm_always_allow;

  /// No description provided for @confirm_passphrase.
  ///
  /// In en, this message translates to:
  /// **'Confirm passphrase'**
  String get confirm_passphrase;

  /// No description provided for @connecting_to.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {baseUrl}...'**
  String connecting_to(Object baseUrl);

  /// No description provided for @connection_issue.
  ///
  /// In en, this message translates to:
  /// **'Connection issue'**
  String get connection_issue;

  /// No description provided for @connection_switched_the_running_reply_continues_on_the_server_and.
  ///
  /// In en, this message translates to:
  /// **'Connection switched — the running reply continues on the server and will reattach automatically.'**
  String get connection_switched_the_running_reply_continues_on_the_server_and;

  /// No description provided for @connection_appearance_and_device_preferences.
  ///
  /// In en, this message translates to:
  /// **'Connection, appearance, and device preferences'**
  String get connection_appearance_and_device_preferences;

  /// No description provided for @context_tokens.
  ///
  /// In en, this message translates to:
  /// **'Context: {effectiveContextLength} tokens'**
  String context_tokens(Object effectiveContextLength);

  /// No description provided for @continue_label.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continue_label;

  /// No description provided for @continue_working.
  ///
  /// In en, this message translates to:
  /// **'Continue working'**
  String get continue_working;

  /// No description provided for @conversations_in_this_project.
  ///
  /// In en, this message translates to:
  /// **'Conversations in this project'**
  String get conversations_in_this_project;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copy_code.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copy_code;

  /// No description provided for @copy_message.
  ///
  /// In en, this message translates to:
  /// **'Copy message'**
  String get copy_message;

  /// No description provided for @could_not_branch_chat.
  ///
  /// In en, this message translates to:
  /// **'Could not branch chat: {error}'**
  String could_not_branch_chat(Object error);

  /// No description provided for @could_not_delete_session.
  ///
  /// In en, this message translates to:
  /// **'Could not delete session: {error}'**
  String could_not_delete_session(Object error);

  /// No description provided for @could_not_deny_the_command.
  ///
  /// In en, this message translates to:
  /// **'Could not deny the command: {error}'**
  String could_not_deny_the_command(Object error);

  /// No description provided for @could_not_load_ai_search_models.
  ///
  /// In en, this message translates to:
  /// **'Could not load AI search models: {error}'**
  String could_not_load_ai_search_models(Object error);

  /// No description provided for @could_not_load_conversations.
  ///
  /// In en, this message translates to:
  /// **'Could not load conversations'**
  String get could_not_load_conversations;

  /// No description provided for @could_not_load_files.
  ///
  /// In en, this message translates to:
  /// **'Could not load files'**
  String get could_not_load_files;

  /// No description provided for @could_not_load_models_for_this_profile.
  ///
  /// In en, this message translates to:
  /// **'Could not load models for this profile: {error}'**
  String could_not_load_models_for_this_profile(Object error);

  /// No description provided for @could_not_load_more_chats.
  ///
  /// In en, this message translates to:
  /// **'Could not load more chats: {error}'**
  String could_not_load_more_chats(Object error);

  /// No description provided for @could_not_open_the_hermes_dashboard.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Hermes dashboard.'**
  String get could_not_open_the_hermes_dashboard;

  /// No description provided for @could_not_open_this_project.
  ///
  /// In en, this message translates to:
  /// **'Could not open this project'**
  String get could_not_open_this_project;

  /// No description provided for @could_not_preview_file.
  ///
  /// In en, this message translates to:
  /// **'Could not preview file'**
  String get could_not_preview_file;

  /// No description provided for @could_not_reach_hermes.
  ///
  /// In en, this message translates to:
  /// **'Could not reach Hermes'**
  String get could_not_reach_hermes;

  /// No description provided for @could_not_reach_authenticate_the_dashboard_at_check_the_port.
  ///
  /// In en, this message translates to:
  /// **'Could not reach/authenticate the dashboard at {host}:{dashboardPort}. Check the port and credentials.'**
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  );

  /// No description provided for @could_not_read_activity.
  ///
  /// In en, this message translates to:
  /// **'Could not read activity'**
  String get could_not_read_activity;

  /// No description provided for @could_not_rename_chat.
  ///
  /// In en, this message translates to:
  /// **'Could not rename chat: {error}'**
  String could_not_rename_chat(Object error);

  /// No description provided for @could_not_send_the_approval.
  ///
  /// In en, this message translates to:
  /// **'Could not send the approval: {error}'**
  String could_not_send_the_approval(Object error);

  /// No description provided for @could_not_skip_the_hermes_question.
  ///
  /// In en, this message translates to:
  /// **'Could not skip the Hermes question.'**
  String get could_not_skip_the_hermes_question;

  /// No description provided for @could_not_the_project.
  ///
  /// In en, this message translates to:
  /// **'Could not {action} the project: {error}'**
  String could_not_the_project(Object action, Object error);

  /// No description provided for @couldn_t_delete_project.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete project'**
  String get couldn_t_delete_project;

  /// No description provided for @couldn_t_load_runs.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load runs: {error}'**
  String couldn_t_load_runs(Object error);

  /// No description provided for @couldn_t_move_conversation.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move conversation'**
  String get couldn_t_move_conversation;

  /// No description provided for @couldn_t_move_to.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move to {label}: {reason}'**
  String couldn_t_move_to(Object label, Object reason);

  /// No description provided for @couldn_t_prepare_the_shared_files.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t prepare the shared files.'**
  String get couldn_t_prepare_the_shared_files;

  /// No description provided for @couldn_t_promote_conversation.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t promote conversation'**
  String get couldn_t_promote_conversation;

  /// No description provided for @couldn_t_project.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t {action} project'**
  String couldn_t_project(Object action);

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @create_a_project.
  ///
  /// In en, this message translates to:
  /// **'Create a project'**
  String get create_a_project;

  /// No description provided for @create_a_project_first_then_chats_can_live_inside_it.
  ///
  /// In en, this message translates to:
  /// **'Create a project first, then chats can live inside it.'**
  String get create_a_project_first_then_chats_can_live_inside_it;

  /// No description provided for @create_a_space_to_separate_related_conversations.
  ///
  /// In en, this message translates to:
  /// **'Create a space to separate related conversations.'**
  String get create_a_space_to_separate_related_conversations;

  /// No description provided for @create_branch.
  ///
  /// In en, this message translates to:
  /// **'Create branch'**
  String get create_branch;

  /// No description provided for @credit_notifications.
  ///
  /// In en, this message translates to:
  /// **'Credit notifications'**
  String get credit_notifications;

  /// No description provided for @credit_notifications_description.
  ///
  /// In en, this message translates to:
  /// **'Credit usage was stopped or restored.'**
  String get credit_notifications_description;

  /// No description provided for @cron.
  ///
  /// In en, this message translates to:
  /// **'Cron'**
  String get cron;

  /// No description provided for @cron_jobs.
  ///
  /// In en, this message translates to:
  /// **'Cron Jobs'**
  String get cron_jobs;

  /// No description provided for @cron_job_added.
  ///
  /// In en, this message translates to:
  /// **'Cron job added'**
  String get cron_job_added;

  /// No description provided for @cron_job_updated.
  ///
  /// In en, this message translates to:
  /// **'Cron job updated'**
  String get cron_job_updated;

  /// No description provided for @cron_run.
  ///
  /// In en, this message translates to:
  /// **'Cron run'**
  String get cron_run;

  /// No description provided for @cross_device_ordering_and_reversible_bulk_organization.
  ///
  /// In en, this message translates to:
  /// **'Cross-device ordering and reversible bulk organization'**
  String get cross_device_ordering_and_reversible_bulk_organization;

  /// No description provided for @current_profile_default.
  ///
  /// In en, this message translates to:
  /// **'Current profile default'**
  String get current_profile_default;

  /// No description provided for @custom_proxy_and_dashboard_details.
  ///
  /// In en, this message translates to:
  /// **'Custom proxy and dashboard details'**
  String get custom_proxy_and_dashboard_details;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @dashboard_proxy_settings.
  ///
  /// In en, this message translates to:
  /// **'Dashboard / Proxy Settings'**
  String get dashboard_proxy_settings;

  /// No description provided for @dashboard_password_optional.
  ///
  /// In en, this message translates to:
  /// **'Dashboard Password (optional)'**
  String get dashboard_password_optional;

  /// No description provided for @dashboard_port.
  ///
  /// In en, this message translates to:
  /// **'Dashboard Port'**
  String get dashboard_port;

  /// No description provided for @dashboard_username_optional.
  ///
  /// In en, this message translates to:
  /// **'Dashboard Username (optional)'**
  String get dashboard_username_optional;

  /// No description provided for @dashboard_behind_proxy.
  ///
  /// In en, this message translates to:
  /// **'Dashboard behind proxy'**
  String get dashboard_behind_proxy;

  /// No description provided for @dashboard_path_prefix.
  ///
  /// In en, this message translates to:
  /// **'Dashboard path prefix'**
  String get dashboard_path_prefix;

  /// No description provided for @delegated_task.
  ///
  /// In en, this message translates to:
  /// **'Delegated task: {goal}'**
  String delegated_task(Object goal);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @delete_2.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String delete_2(Object name);

  /// No description provided for @delete_from_the_remote_hermes_history_this_cannot_be_undone.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" from the remote Hermes history? This cannot be undone.'**
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  );

  /// No description provided for @delete_cron_job.
  ///
  /// In en, this message translates to:
  /// **'Delete Cron Job'**
  String get delete_cron_job;

  /// No description provided for @delete_connections_that_are_not_in_the_backup.
  ///
  /// In en, this message translates to:
  /// **'Delete connections that are not in the backup.'**
  String get delete_connections_that_are_not_in_the_backup;

  /// No description provided for @delete_failed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {error}'**
  String delete_failed(Object error);

  /// No description provided for @delete_project.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get delete_project;

  /// No description provided for @delete_session.
  ///
  /// In en, this message translates to:
  /// **'Delete session?'**
  String get delete_session;

  /// No description provided for @delete_3.
  ///
  /// In en, this message translates to:
  /// **'Delete {projectName}?'**
  String delete_3(Object projectName);

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String deleted(Object name);

  /// No description provided for @delivery_is_uncertain_recovering_without_resending.
  ///
  /// In en, this message translates to:
  /// **'Delivery is uncertain; recovering without resending…'**
  String get delivery_is_uncertain_recovering_without_resending;

  /// No description provided for @desktop_gateway_url_optional.
  ///
  /// In en, this message translates to:
  /// **'Desktop Gateway URL (optional)'**
  String get desktop_gateway_url_optional;

  /// No description provided for @desktop_gateway_is_not_configured_for_this_connection.
  ///
  /// In en, this message translates to:
  /// **'Desktop Gateway is not configured for this connection.'**
  String get desktop_gateway_is_not_configured_for_this_connection;

  /// No description provided for @desktop_app.
  ///
  /// In en, this message translates to:
  /// **'Desktop app'**
  String get desktop_app;

  /// No description provided for @developer_tool_calls.
  ///
  /// In en, this message translates to:
  /// **'Developer tool calls'**
  String get developer_tool_calls;

  /// No description provided for @discord_chats.
  ///
  /// In en, this message translates to:
  /// **'Discord chats'**
  String get discord_chats;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @do_not_run_this_command.
  ///
  /// In en, this message translates to:
  /// **'Do not run this command.'**
  String get do_not_run_this_command;

  /// No description provided for @documents_archives_audio_video_or_data.
  ///
  /// In en, this message translates to:
  /// **'Documents, archives, audio, video, or data'**
  String get documents_archives_audio_video_or_data;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @download_failed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String download_failed(Object error);

  /// No description provided for @durable_facts_hermes_keeps_about_you.
  ///
  /// In en, this message translates to:
  /// **'Durable facts Hermes keeps about you'**
  String get durable_facts_hermes_keeps_about_you;

  /// No description provided for @durable_work_inside_one_of_your_projects_shared_with_desktop.
  ///
  /// In en, this message translates to:
  /// **'Durable work inside one of your projects, shared with Desktop.'**
  String get durable_work_inside_one_of_your_projects_shared_with_desktop;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @edit_connection.
  ///
  /// In en, this message translates to:
  /// **'Edit Connection'**
  String get edit_connection;

  /// No description provided for @edit_cron_job.
  ///
  /// In en, this message translates to:
  /// **'Edit Cron Job'**
  String get edit_cron_job;

  /// No description provided for @edit_gateway_connection.
  ///
  /// In en, this message translates to:
  /// **'Edit Gateway Connection'**
  String get edit_gateway_connection;

  /// No description provided for @edit_and_resend.
  ///
  /// In en, this message translates to:
  /// **'Edit and resend'**
  String get edit_and_resend;

  /// No description provided for @enable_notifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get enable_notifications;

  /// No description provided for @enable_notifications_description.
  ///
  /// In en, this message translates to:
  /// **'Turning this off disables every notification below.'**
  String get enable_notifications_description;

  /// No description provided for @enables_file_attachments_through_the_desktop_remote_gateway.
  ///
  /// In en, this message translates to:
  /// **'Enables file attachments through the Desktop remote gateway.'**
  String get enables_file_attachments_through_the_desktop_remote_gateway;

  /// No description provided for @enter_a_name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get enter_a_name;

  /// No description provided for @enter_a_passphrase.
  ///
  /// In en, this message translates to:
  /// **'Enter a passphrase.'**
  String get enter_a_passphrase;

  /// No description provided for @enter_the_passphrase_for_this_backup.
  ///
  /// In en, this message translates to:
  /// **'Enter the passphrase for this backup.'**
  String get enter_the_passphrase_for_this_backup;

  /// No description provided for @every_conversation_is_already_assigned_to_a_project.
  ///
  /// In en, this message translates to:
  /// **'Every conversation is already assigned to a Project.'**
  String get every_conversation_is_already_assigned_to_a_project;

  /// No description provided for @everything_not_yet_native_in_the_authenticated_web_dashboard.
  ///
  /// In en, this message translates to:
  /// **'Everything not yet native, in the authenticated web dashboard'**
  String get everything_not_yet_native_in_the_authenticated_web_dashboard;

  /// No description provided for @explain_the_attached_content_clearly.
  ///
  /// In en, this message translates to:
  /// **'Explain the attached content clearly.'**
  String get explain_the_attached_content_clearly;

  /// No description provided for @explain_this_content_clearly.
  ///
  /// In en, this message translates to:
  /// **'Explain this content clearly:\n\n{text}'**
  String explain_this_content_clearly(Object text);

  /// No description provided for @explicit_choices_adjust_android_accessibility_text_size_system_leaves_it.
  ///
  /// In en, this message translates to:
  /// **'Explicit choices adjust Android accessibility text size; System leaves it unchanged.'**
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it;

  /// No description provided for @export_label.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export_label;

  /// No description provided for @export_share.
  ///
  /// In en, this message translates to:
  /// **'Export / share'**
  String get export_share;

  /// No description provided for @external_api_clients.
  ///
  /// In en, this message translates to:
  /// **'External API clients'**
  String get external_api_clients;

  /// No description provided for @extra_high.
  ///
  /// In en, this message translates to:
  /// **'Extra High'**
  String get extra_high;

  /// No description provided for @extract_tasks.
  ///
  /// In en, this message translates to:
  /// **'Extract tasks'**
  String get extract_tasks;

  /// No description provided for @extract_the_decisions_deadlines_owners_and_actionable_action_items_from.
  ///
  /// In en, this message translates to:
  /// **'Extract the decisions, deadlines, owners, and actionable action items from the attached content.'**
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from;

  /// No description provided for @extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2.
  ///
  /// In en, this message translates to:
  /// **'Extract the decisions, deadlines, owners, and actionable action items from this content:\n\n{text}'**
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  );

  /// No description provided for @failed_to_add_job.
  ///
  /// In en, this message translates to:
  /// **'Failed to add job: {error}'**
  String failed_to_add_job(Object error);

  /// No description provided for @failed_to_load_cron_jobs.
  ///
  /// In en, this message translates to:
  /// **'Failed to load cron jobs'**
  String get failed_to_load_cron_jobs;

  /// No description provided for @failed_to_load_memory.
  ///
  /// In en, this message translates to:
  /// **'Failed to load memory'**
  String get failed_to_load_memory;

  /// No description provided for @failed_to_load_messages.
  ///
  /// In en, this message translates to:
  /// **'Failed to load messages'**
  String get failed_to_load_messages;

  /// No description provided for @failed_to_load_settings.
  ///
  /// In en, this message translates to:
  /// **'Failed to load settings'**
  String get failed_to_load_settings;

  /// No description provided for @failed_to_load_skills.
  ///
  /// In en, this message translates to:
  /// **'Failed to load skills'**
  String get failed_to_load_skills;

  /// No description provided for @failed_to_update_job.
  ///
  /// In en, this message translates to:
  /// **'Failed to update job: {error}'**
  String failed_to_update_job(Object error);

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String failed(Object error);

  /// No description provided for @file_attached_document_catalog_registration_is_pending.
  ///
  /// In en, this message translates to:
  /// **'File attached; document catalog registration is pending.'**
  String get file_attached_document_catalog_registration_is_pending;

  /// No description provided for @file_reference_added_to_chat.
  ///
  /// In en, this message translates to:
  /// **'File reference added to chat'**
  String get file_reference_added_to_chat;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @fill_from_document.
  ///
  /// In en, this message translates to:
  /// **'Fill from document'**
  String get fill_from_document;

  /// No description provided for @folder_is_empty.
  ///
  /// In en, this message translates to:
  /// **'Folder is empty'**
  String get folder_is_empty;

  /// No description provided for @folders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get folders;

  /// No description provided for @full_text.
  ///
  /// In en, this message translates to:
  /// **'Full-text'**
  String get full_text;

  /// No description provided for @gateway_api_access.
  ///
  /// In en, this message translates to:
  /// **'Gateway API access'**
  String get gateway_api_access;

  /// No description provided for @gateway_connected_but_the_dashboard_could_not_be_reached_or.
  ///
  /// In en, this message translates to:
  /// **'Gateway connected, but the dashboard could not be reached or authenticated. Check the dashboard details, or clear them to skip.'**
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or;

  /// No description provided for @gateway_path_prefix.
  ///
  /// In en, this message translates to:
  /// **'Gateway path prefix'**
  String get gateway_path_prefix;

  /// No description provided for @go_to_end.
  ///
  /// In en, this message translates to:
  /// **'Go to end'**
  String get go_to_end;

  /// No description provided for @hermes_agent.
  ///
  /// In en, this message translates to:
  /// **'Hermes Agent'**
  String get hermes_agent;

  /// No description provided for @hermes_agent_for_android.
  ///
  /// In en, this message translates to:
  /// **'Hermes Agent for Android'**
  String get hermes_agent_for_android;

  /// No description provided for @hermes_could_not_accept_the_answer_please_try_again.
  ///
  /// In en, this message translates to:
  /// **'Hermes could not accept the answer. Please try again.'**
  String get hermes_could_not_accept_the_answer_please_try_again;

  /// No description provided for @hermes_could_not_load_your_saved_connections.
  ///
  /// In en, this message translates to:
  /// **'Hermes could not load your saved connections'**
  String get hermes_could_not_load_your_saved_connections;

  /// No description provided for @hermes_did_not_accept_the_response_please_try_again.
  ///
  /// In en, this message translates to:
  /// **'Hermes did not accept the response. Please try again.'**
  String get hermes_did_not_accept_the_response_please_try_again;

  /// No description provided for @hermes_is_responding.
  ///
  /// In en, this message translates to:
  /// **'Hermes is responding…'**
  String get hermes_is_responding;

  /// No description provided for @hermes_is_waiting_for_input.
  ///
  /// In en, this message translates to:
  /// **'Hermes is waiting for input…'**
  String get hermes_is_waiting_for_input;

  /// No description provided for @hermes_keeps_android_accessibility_text_scaling_active.
  ///
  /// In en, this message translates to:
  /// **'Hermes keeps Android accessibility text scaling active.'**
  String get hermes_keeps_android_accessibility_text_scaling_active;

  /// No description provided for @hermes_needs_your_input.
  ///
  /// In en, this message translates to:
  /// **'Hermes needs your input'**
  String get hermes_needs_your_input;

  /// No description provided for @hermes_profile_optional.
  ///
  /// In en, this message translates to:
  /// **'Hermes profile (optional)'**
  String get hermes_profile_optional;

  /// No description provided for @hermes_profile_must_be_a_plain_profile_name_such_as.
  ///
  /// In en, this message translates to:
  /// **'Hermes profile must be a plain profile name such as \"sol\", not a path.'**
  String get hermes_profile_must_be_a_plain_profile_name_such_as;

  /// No description provided for @hermes_recovery_is_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Hermes recovery is unavailable: {error}'**
  String hermes_recovery_is_unavailable(Object error);

  /// No description provided for @hermes_stopped_recovery_safely_no_prompt_was_resent.
  ///
  /// In en, this message translates to:
  /// **'Hermes stopped recovery safely. No prompt was resent.'**
  String get hermes_stopped_recovery_safely_no_prompt_was_resent;

  /// No description provided for @hide_passphrase.
  ///
  /// In en, this message translates to:
  /// **'Hide passphrase'**
  String get hide_passphrase;

  /// No description provided for @home_needs_your_recent_chats_to_know_what_deserves_your.
  ///
  /// In en, this message translates to:
  /// **'Home needs your recent chats to know what deserves your attention. Check that the gateway is reachable, then try again.'**
  String get home_needs_your_recent_chats_to_know_what_deserves_your;

  /// No description provided for @host.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// No description provided for @image_selection_was_interrupted_try_again.
  ///
  /// In en, this message translates to:
  /// **'Image selection was interrupted. Try again.'**
  String get image_selection_was_interrupted_try_again;

  /// No description provided for @import_label.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import_label;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inbox;

  /// No description provided for @inbox_is_clear.
  ///
  /// In en, this message translates to:
  /// **'Inbox is clear'**
  String get inbox_is_clear;

  /// No description provided for @input_needed.
  ///
  /// In en, this message translates to:
  /// **'Input needed'**
  String get input_needed;

  /// No description provided for @input_needed_description.
  ///
  /// In en, this message translates to:
  /// **'Hermes asked a question or needs a password or secret.'**
  String get input_needed_description;

  /// No description provided for @insert_a_remote_file_reference.
  ///
  /// In en, this message translates to:
  /// **'Insert a remote @file reference'**
  String get insert_a_remote_file_reference;

  /// No description provided for @invalid_port_number.
  ///
  /// In en, this message translates to:
  /// **'Invalid port number.'**
  String get invalid_port_number;

  /// No description provided for @job_paused.
  ///
  /// In en, this message translates to:
  /// **'Job paused'**
  String get job_paused;

  /// No description provided for @job_resumed.
  ///
  /// In en, this message translates to:
  /// **'Job resumed'**
  String get job_resumed;

  /// No description provided for @job_triggered.
  ///
  /// In en, this message translates to:
  /// **'Job triggered'**
  String get job_triggered;

  /// No description provided for @label.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get label;

  /// No description provided for @last_activity.
  ///
  /// In en, this message translates to:
  /// **'Last activity {day}/{month}/{year}'**
  String last_activity(Object day, Object month, Object year);

  /// No description provided for @last.
  ///
  /// In en, this message translates to:
  /// **'Last: {lastRun}'**
  String last(Object lastRun);

  /// No description provided for @leave_blank_for_default_8642_443_with_https.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for default (8642; 443 with https)'**
  String get leave_blank_for_default_8642_443_with_https;

  /// No description provided for @leave_blank_for_default_9119.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for default (9119)'**
  String get leave_blank_for_default_9119;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening • {elapsed}'**
  String listening(Object elapsed);

  /// No description provided for @listening_elapsed.
  ///
  /// In en, this message translates to:
  /// **'Listening, elapsed {elapsed}'**
  String listening_elapsed(Object elapsed);

  /// No description provided for @load_more.
  ///
  /// In en, this message translates to:
  /// **'Load more…'**
  String get load_more;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @make_sure_the_gateway_api_server_is_running_hermes_gateway.
  ///
  /// In en, this message translates to:
  /// **'Make sure the Gateway API Server is running\n(hermes gateway status)'**
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway;

  /// No description provided for @matches.
  ///
  /// In en, this message translates to:
  /// **'Matches {name} · {assigned}'**
  String matches(Object assigned, Object name);

  /// No description provided for @memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @memory_entries_are_cross_session_facts_the_agent_remembers_they.
  ///
  /// In en, this message translates to:
  /// **'Memory entries are cross-session facts the agent remembers.\nThey are configured in ~/.hermes/config.yaml'**
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @message_hermes.
  ///
  /// In en, this message translates to:
  /// **'Message Hermes…'**
  String get message_hermes;

  /// Hint in the folded, unfocused chat composer; tapping the field expands the composer.
  ///
  /// In en, this message translates to:
  /// **'Tap to type…'**
  String get composer_tap_to_type;

  /// No description provided for @message_actions.
  ///
  /// In en, this message translates to:
  /// **'Message actions'**
  String get message_actions;

  /// No description provided for @message_copied.
  ///
  /// In en, this message translates to:
  /// **'Message copied'**
  String get message_copied;

  /// No description provided for @migrating.
  ///
  /// In en, this message translates to:
  /// **'Migrating…'**
  String get migrating;

  /// No description provided for @migration_complete.
  ///
  /// In en, this message translates to:
  /// **'Migration complete'**
  String get migration_complete;

  /// No description provided for @migration_failed_local_spaces_were_kept_unchanged.
  ///
  /// In en, this message translates to:
  /// **'Migration failed. Local Spaces were kept unchanged.'**
  String get migration_failed_local_spaces_were_kept_unchanged;

  /// No description provided for @migration_incomplete.
  ///
  /// In en, this message translates to:
  /// **'Migration incomplete'**
  String get migration_incomplete;

  /// No description provided for @migration_preview.
  ///
  /// In en, this message translates to:
  /// **'Migration preview'**
  String get migration_preview;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @model_and_thinking_for_this_chat.
  ///
  /// In en, this message translates to:
  /// **'Model and thinking for this chat'**
  String get model_and_thinking_for_this_chat;

  /// No description provided for @model_was_not_changed.
  ///
  /// In en, this message translates to:
  /// **'Model was not changed: {error}'**
  String model_was_not_changed(Object error);

  /// No description provided for @move_attachment_next.
  ///
  /// In en, this message translates to:
  /// **'Move attachment next'**
  String get move_attachment_next;

  /// No description provided for @move_attachment_previous.
  ///
  /// In en, this message translates to:
  /// **'Move attachment previous'**
  String get move_attachment_previous;

  /// No description provided for @move_chat.
  ///
  /// In en, this message translates to:
  /// **'Move chat'**
  String get move_chat;

  /// No description provided for @move_conversation.
  ///
  /// In en, this message translates to:
  /// **'Move conversation'**
  String get move_conversation;

  /// No description provided for @move_to_project.
  ///
  /// In en, this message translates to:
  /// **'Move to project'**
  String get move_to_project;

  /// No description provided for @move_to_space.
  ///
  /// In en, this message translates to:
  /// **'Move to space'**
  String get move_to_space;

  /// No description provided for @moved_to_a_project.
  ///
  /// In en, this message translates to:
  /// **'Moved to a Project'**
  String get moved_to_a_project;

  /// No description provided for @moved_to.
  ///
  /// In en, this message translates to:
  /// **'Moved to {label}'**
  String moved_to(Object label);

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @name_prompt_and_schedule_are_required.
  ///
  /// In en, this message translates to:
  /// **'Name, prompt, and schedule are required'**
  String get name_prompt_and_schedule_are_required;

  /// No description provided for @nav_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get nav_activity;

  /// No description provided for @nav_projects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get nav_projects;

  /// No description provided for @needs_a_correction_aware_filing_contract_in_the_hermes_gateway.
  ///
  /// In en, this message translates to:
  /// **'Needs a correction-aware filing contract in the Hermes Gateway.'**
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway;

  /// No description provided for @needs_a_reachable_hermes_dashboard_check_the_host_port_and.
  ///
  /// In en, this message translates to:
  /// **'Needs a reachable Hermes dashboard. Check the host, port, and credentials of this connection.'**
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and;

  /// No description provided for @needs_a_server_authoritative_assets_index_in_the_hermes_gateway.
  ///
  /// In en, this message translates to:
  /// **'Needs a server-authoritative Assets index in the Hermes Gateway.'**
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway;

  /// No description provided for @needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in.
  ///
  /// In en, this message translates to:
  /// **'Needs durable pin ordering, batch mutation, and undo contracts in the Hermes Gateway.'**
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in;

  /// No description provided for @needs_you.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get needs_you;

  /// No description provided for @new_label.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get new_label;

  /// No description provided for @new_chat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get new_chat;

  /// No description provided for @new_chat_2.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get new_chat_2;

  /// No description provided for @new_chat_3.
  ///
  /// In en, this message translates to:
  /// **'New chat · {projectName}'**
  String new_chat_3(Object projectName);

  /// No description provided for @new_project.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get new_project;

  /// No description provided for @new_space.
  ///
  /// In en, this message translates to:
  /// **'New space'**
  String get new_space;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next: {nextRun}'**
  String next(Object nextRun);

  /// No description provided for @nginx_injects_auth_app_sends_clean_requests.
  ///
  /// In en, this message translates to:
  /// **'Nginx injects auth — app sends clean requests'**
  String get nginx_injects_auth_app_sends_clean_requests;

  /// No description provided for @no_tts_voices_found_ninstall_google_text_to_speech_and.
  ///
  /// In en, this message translates to:
  /// **'No TTS voices found.\nInstall Google Text-to-Speech and download voice data.'**
  String get no_tts_voices_found_ninstall_google_text_to_speech_and;

  /// No description provided for @no_active_projects_on_this_gateway.
  ///
  /// In en, this message translates to:
  /// **'No active Projects on this Gateway'**
  String get no_active_projects_on_this_gateway;

  /// No description provided for @no_activity_yet.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get no_activity_yet;

  /// No description provided for @no_chat_is_blocked_running_or_waiting_to_be_resumed.
  ///
  /// In en, this message translates to:
  /// **'No chat is blocked, running, or waiting to be resumed. Start a new one whenever you are ready.'**
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed;

  /// No description provided for @no_chats_in_this_project_match.
  ///
  /// In en, this message translates to:
  /// **'No chats in this project match “{searchQuery}”.'**
  String no_chats_in_this_project_match(Object searchQuery);

  /// No description provided for @no_chats_in_this_space_yet_tap_to_start_one.
  ///
  /// In en, this message translates to:
  /// **'No chats in this space yet. Tap + to start one.'**
  String get no_chats_in_this_space_yet_tap_to_start_one;

  /// No description provided for @no_chats_yet.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get no_chats_yet;

  /// No description provided for @no_connections.
  ///
  /// In en, this message translates to:
  /// **'No connections'**
  String get no_connections;

  /// No description provided for @no_conversation_matches_this_view.
  ///
  /// In en, this message translates to:
  /// **'No conversation matches this view.'**
  String get no_conversation_matches_this_view;

  /// No description provided for @no_cron_jobs.
  ///
  /// In en, this message translates to:
  /// **'No cron jobs'**
  String get no_cron_jobs;

  /// No description provided for @no_folders_yet.
  ///
  /// In en, this message translates to:
  /// **'No folders yet'**
  String get no_folders_yet;

  /// No description provided for @no_local_spaces_were_found_for_this_connection_so_projects.
  ///
  /// In en, this message translates to:
  /// **'No local spaces were found for this connection, so Projects are already the only organization in use here.'**
  String get no_local_spaces_were_found_for_this_connection_so_projects;

  /// No description provided for @no_matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get no_matches;

  /// No description provided for @no_memory_entries.
  ///
  /// In en, this message translates to:
  /// **'No memory entries'**
  String get no_memory_entries;

  /// No description provided for @no_message_content_matches.
  ///
  /// In en, this message translates to:
  /// **'No message-content matches'**
  String get no_message_content_matches;

  /// No description provided for @no_new_messages.
  ///
  /// In en, this message translates to:
  /// **'No new messages'**
  String get no_new_messages;

  /// No description provided for @no_projects_yet.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get no_projects_yet;

  /// No description provided for @no_runs_yet.
  ///
  /// In en, this message translates to:
  /// **'No runs yet.'**
  String get no_runs_yet;

  /// No description provided for @no_server_project_matches_this_name.
  ///
  /// In en, this message translates to:
  /// **'No server project matches this name · {assigned}'**
  String no_server_project_matches_this_name(Object assigned);

  /// No description provided for @no_sessions_yet.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet'**
  String get no_sessions_yet;

  /// No description provided for @no_skills_found.
  ///
  /// In en, this message translates to:
  /// **'No skills found'**
  String get no_skills_found;

  /// No description provided for @no_spaces_on_this_device.
  ///
  /// In en, this message translates to:
  /// **'No spaces on this device'**
  String get no_spaces_on_this_device;

  /// No description provided for @no_text_shared.
  ///
  /// In en, this message translates to:
  /// **'No text shared'**
  String get no_text_shared;

  /// No description provided for @no_turn_is_blocked_in_flight_or_recently_finished_work.
  ///
  /// In en, this message translates to:
  /// **'No turn is blocked, in flight, or recently finished. Work you start will show up here.'**
  String get no_turn_is_blocked_in_flight_or_recently_finished_work;

  /// No description provided for @no_turn_needs_your_input_or_has_failed.
  ///
  /// In en, this message translates to:
  /// **'No turn needs your input or has failed.'**
  String get no_turn_needs_your_input_or_has_failed;

  /// No description provided for @no_unassigned_chats.
  ///
  /// In en, this message translates to:
  /// **'No unassigned chats.'**
  String get no_unassigned_chats;

  /// No description provided for @nothing_changed_in_the_last_seven_days.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed in the last seven days.'**
  String get nothing_changed_in_the_last_seven_days;

  /// No description provided for @nothing_has_moved_yet_this_is_only_what_a_migration.
  ///
  /// In en, this message translates to:
  /// **'Nothing has moved yet — this is only what a migration would do.'**
  String get nothing_has_moved_yet_this_is_only_what_a_migration;

  /// No description provided for @nothing_here.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get nothing_here;

  /// No description provided for @nothing_is_running.
  ///
  /// In en, this message translates to:
  /// **'Nothing is running'**
  String get nothing_is_running;

  /// No description provided for @nothing_needs_you.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs you'**
  String get nothing_needs_you;

  /// No description provided for @nothing_to_migrate.
  ///
  /// In en, this message translates to:
  /// **'Nothing to migrate'**
  String get nothing_to_migrate;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notifications_permission_denied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked at the OS level. Enable them for this app in Android settings.'**
  String get notifications_permission_denied;

  /// No description provided for @off_no_thinking.
  ///
  /// In en, this message translates to:
  /// **'Off (no thinking)'**
  String get off_no_thinking;

  /// No description provided for @offline_showing_the_last_known_activity.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing the last known activity.'**
  String get offline_showing_the_last_known_activity;

  /// No description provided for @offline_showing_the_last_known_chats.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing the last known chats'**
  String get offline_showing_the_last_known_chats;

  /// No description provided for @offline_showing_the_last_known_projects.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing the last known projects.'**
  String get offline_showing_the_last_known_projects;

  /// No description provided for @on_this_device.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get on_this_device;

  /// No description provided for @on_device.
  ///
  /// In en, this message translates to:
  /// **'On-device'**
  String get on_device;

  /// No description provided for @open_inbox.
  ///
  /// In en, this message translates to:
  /// **'Open inbox'**
  String get open_inbox;

  /// No description provided for @open_inbox_2.
  ///
  /// In en, this message translates to:
  /// **'Open inbox ({count})'**
  String open_inbox_2(Object count);

  /// No description provided for @open_the_hermes_dashboard.
  ///
  /// In en, this message translates to:
  /// **'Open the Hermes dashboard'**
  String get open_the_hermes_dashboard;

  /// No description provided for @optional_for_the_memory_cron_skills_settings_tabs_leave_blank.
  ///
  /// In en, this message translates to:
  /// **'Optional. For the Memory/Cron/Skills/Settings tabs. Leave blank to use the default dashboard port (9119) with no login.'**
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank;

  /// No description provided for @organization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get organization;

  /// No description provided for @other_answer.
  ///
  /// In en, this message translates to:
  /// **'Other answer'**
  String get other_answer;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @passphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get passphrase;

  /// No description provided for @password_optional.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get password_optional;

  /// No description provided for @phone_or_tablet.
  ///
  /// In en, this message translates to:
  /// **'Phone or tablet'**
  String get phone_or_tablet;

  /// No description provided for @pin_batch_and_undo.
  ///
  /// In en, this message translates to:
  /// **'Pin, batch and undo'**
  String get pin_batch_and_undo;

  /// No description provided for @plugin_notifications.
  ///
  /// In en, this message translates to:
  /// **'Plugin notifications'**
  String get plugin_notifications;

  /// No description provided for @plugin_notifications_description.
  ///
  /// In en, this message translates to:
  /// **'The gateway sent a notice while the app was in the background.'**
  String get plugin_notifications_description;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @preparing_attachments.
  ///
  /// In en, this message translates to:
  /// **'Preparing attachments…'**
  String get preparing_attachments;

  /// No description provided for @preview_truncated.
  ///
  /// In en, this message translates to:
  /// **'Preview truncated'**
  String get preview_truncated;

  /// No description provided for @preview_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get preview_unavailable;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @profile_default_model.
  ///
  /// In en, this message translates to:
  /// **'Profile default model'**
  String get profile_default_model;

  /// No description provided for @profile_default_set_to_chats_with_their_own_model_keep.
  ///
  /// In en, this message translates to:
  /// **'Profile default set to {selectedModel}. Chats with their own model keep that override.'**
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  );

  /// No description provided for @profile_this_connection_chats_as_when_the_dashboard_serves_several.
  ///
  /// In en, this message translates to:
  /// **'Profile this connection chats as when the dashboard serves several profiles. Leave blank for an isolated per-profile dashboard.'**
  String get profile_this_connection_chats_as_when_the_dashboard_serves_several;

  /// No description provided for @project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// No description provided for @project_actions.
  ///
  /// In en, this message translates to:
  /// **'Project actions'**
  String get project_actions;

  /// No description provided for @project_chat.
  ///
  /// In en, this message translates to:
  /// **'Project chat'**
  String get project_chat;

  /// No description provided for @project_chats_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Project chats unavailable'**
  String get project_chats_unavailable;

  /// No description provided for @projects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projects;

  /// No description provided for @projects_group_related_chats_files_and_activity_and_stay_in.
  ///
  /// In en, this message translates to:
  /// **'Projects group related chats, files, and activity, and stay in sync with Hermes on your computer.'**
  String get projects_group_related_chats_files_and_activity_and_stay_in;

  /// No description provided for @projects_need_a_desktop_gateway_connection_add_the_desktop_gateway.
  ///
  /// In en, this message translates to:
  /// **'Projects need a Desktop Gateway connection. Add the Desktop Gateway URL to this connection to organize chats across your devices.'**
  String get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway;

  /// No description provided for @projects_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Projects unavailable'**
  String get projects_unavailable;

  /// No description provided for @projects_activity_new_navigation.
  ///
  /// In en, this message translates to:
  /// **'Projects, Activity — new navigation'**
  String get projects_activity_new_navigation;

  /// No description provided for @promote_to_project.
  ///
  /// In en, this message translates to:
  /// **'Promote to project'**
  String get promote_to_project;

  /// No description provided for @prompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get prompt;

  /// No description provided for @protect_this_backup.
  ///
  /// In en, this message translates to:
  /// **'Protect this backup'**
  String get protect_this_backup;

  /// No description provided for @provider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get provider;

  /// No description provided for @proxy_injects_auth_app_sends_clean_requests.
  ///
  /// In en, this message translates to:
  /// **'Proxy injects auth; app sends clean requests'**
  String get proxy_injects_auth_app_sends_clean_requests;

  /// No description provided for @quick_chat.
  ///
  /// In en, this message translates to:
  /// **'Quick chat'**
  String get quick_chat;

  /// No description provided for @quick_chats_appear_here_after_their_retention_period.
  ///
  /// In en, this message translates to:
  /// **'Quick chats appear here after their retention period.'**
  String get quick_chats_appear_here_after_their_retention_period;

  /// No description provided for @read_aloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get read_aloud;

  /// No description provided for @read_aloud_is_unavailable_on_this_device.
  ///
  /// In en, this message translates to:
  /// **'Read aloud is unavailable on this device'**
  String get read_aloud_is_unavailable_on_this_device;

  /// No description provided for @reading_response_aloud.
  ///
  /// In en, this message translates to:
  /// **'Reading response aloud'**
  String get reading_response_aloud;

  /// No description provided for @ready_to_upload.
  ///
  /// In en, this message translates to:
  /// **'Ready to upload'**
  String get ready_to_upload;

  /// No description provided for @reasoning.
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get reasoning;

  /// No description provided for @recently_completed.
  ///
  /// In en, this message translates to:
  /// **'Recently completed'**
  String get recently_completed;

  /// No description provided for @recently_active.
  ///
  /// In en, this message translates to:
  /// **'Recently active'**
  String get recently_active;

  /// No description provided for @recovering_hermes.
  ///
  /// In en, this message translates to:
  /// **'Recovering Hermes…'**
  String get recovering_hermes;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @regenerate_response.
  ///
  /// In en, this message translates to:
  /// **'Regenerate response'**
  String get regenerate_response;

  /// No description provided for @remove_attachment.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get remove_attachment;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @rename_chat.
  ///
  /// In en, this message translates to:
  /// **'Rename chat'**
  String get rename_chat;

  /// No description provided for @rename_project.
  ///
  /// In en, this message translates to:
  /// **'Rename project'**
  String get rename_project;

  /// No description provided for @rename_space.
  ///
  /// In en, this message translates to:
  /// **'Rename space'**
  String get rename_space;

  /// No description provided for @rename_2.
  ///
  /// In en, this message translates to:
  /// **'Rename {projectName}'**
  String rename_2(Object projectName);

  /// No description provided for @rename_3.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String rename_3(Object name);

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @repositories.
  ///
  /// In en, this message translates to:
  /// **'Repositories'**
  String get repositories;

  /// No description provided for @research_the_attached_content_verify_the_important_claims_and_cite.
  ///
  /// In en, this message translates to:
  /// **'Research the attached content, verify the important claims, and cite sources.'**
  String get research_the_attached_content_verify_the_important_claims_and_cite;

  /// No description provided for @research_this_content_verify_the_important_claims_and_cite_sources.
  ///
  /// In en, this message translates to:
  /// **'Research this content, verify the important claims, and cite sources:\n\n{text}'**
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  );

  /// No description provided for @reset_failed_the_secure_storage_may_need_reinstall.
  ///
  /// In en, this message translates to:
  /// **'Reset failed: {retryError}. The secure storage may need reinstall.'**
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError);

  /// No description provided for @reset_saved_connections.
  ///
  /// In en, this message translates to:
  /// **'Reset saved connections'**
  String get reset_saved_connections;

  /// No description provided for @responding.
  ///
  /// In en, this message translates to:
  /// **'Responding…'**
  String get responding;

  /// No description provided for @response_closed_locally_gateway_stop_failed.
  ///
  /// In en, this message translates to:
  /// **'Response closed locally; gateway stop failed: {error}'**
  String response_closed_locally_gateway_stop_failed(Object error);

  /// No description provided for @response_closed_locally_no_active_gateway_turn_was_found.
  ///
  /// In en, this message translates to:
  /// **'Response closed locally; no active gateway turn was found.'**
  String get response_closed_locally_no_active_gateway_turn_was_found;

  /// No description provided for @response_complete.
  ///
  /// In en, this message translates to:
  /// **'Response complete'**
  String get response_complete;

  /// No description provided for @response_complete_description.
  ///
  /// In en, this message translates to:
  /// **'A turn completed while the app was in the background.'**
  String get response_complete_description;

  /// No description provided for @response_ready.
  ///
  /// In en, this message translates to:
  /// **'Response ready'**
  String get response_ready;

  /// No description provided for @response_stopped.
  ///
  /// In en, this message translates to:
  /// **'Response stopped.'**
  String get response_stopped;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restore_configuration.
  ///
  /// In en, this message translates to:
  /// **'Restore configuration'**
  String get restore_configuration;

  /// No description provided for @restore_project.
  ///
  /// In en, this message translates to:
  /// **'Restore project'**
  String get restore_project;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @retry_failed_for_the_draft_and_prompt_were_kept.
  ///
  /// In en, this message translates to:
  /// **'Retry failed for {name}. The draft and prompt were kept.'**
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name);

  /// No description provided for @retry_upload.
  ///
  /// In en, this message translates to:
  /// **'Retry upload'**
  String get retry_upload;

  /// No description provided for @retrying.
  ///
  /// In en, this message translates to:
  /// **'Retrying {name}…'**
  String retrying(Object name);

  /// No description provided for @review_local_spaces.
  ///
  /// In en, this message translates to:
  /// **'Review local spaces'**
  String get review_local_spaces;

  /// No description provided for @review_or_promote_quick_chats_past_their_retention_period.
  ///
  /// In en, this message translates to:
  /// **'Review or promote quick chats past their retention period'**
  String get review_or_promote_quick_chats_past_their_retention_period;

  /// No description provided for @review_the_attached_content.
  ///
  /// In en, this message translates to:
  /// **'Review the attached content.'**
  String get review_the_attached_content;

  /// No description provided for @run_only_this_command.
  ///
  /// In en, this message translates to:
  /// **'Run only this command.'**
  String get run_only_this_command;

  /// No description provided for @running_now.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get running_now;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @save_changes.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get save_changes;

  /// No description provided for @save_a_permanent_rule_in_the_hermes_configuration.
  ///
  /// In en, this message translates to:
  /// **'Save a permanent rule in the Hermes configuration.'**
  String get save_a_permanent_rule_in_the_hermes_configuration;

  /// No description provided for @save_the_durable_facts_from_the_attached_content_to_memory.
  ///
  /// In en, this message translates to:
  /// **'Save the durable facts from the attached content to memory, then confirm what was retained.'**
  String get save_the_durable_facts_from_the_attached_content_to_memory;

  /// No description provided for @save_the_durable_facts_from_this_content_to_memory_then.
  ///
  /// In en, this message translates to:
  /// **'Save the durable facts from this content to memory, then confirm what was retained:\n\n{text}'**
  String save_the_durable_facts_from_this_content_to_memory_then(Object text);

  /// No description provided for @save_your_connections_and_settings_to_an_encrypted_file_then.
  ///
  /// In en, this message translates to:
  /// **'Save your connections and settings to an encrypted file, then restore them after reinstalling or on another device.'**
  String get save_your_connections_and_settings_to_an_encrypted_file_then;

  /// No description provided for @save_2.
  ///
  /// In en, this message translates to:
  /// **'Save {filename}'**
  String save_2(Object filename);

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @scheduled_jobs_and_their_last_runs.
  ///
  /// In en, this message translates to:
  /// **'Scheduled jobs and their last runs'**
  String get scheduled_jobs_and_their_last_runs;

  /// No description provided for @scheduled_tasks.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks'**
  String get scheduled_tasks;

  /// No description provided for @script_only_no_agent.
  ///
  /// In en, this message translates to:
  /// **'Script only (no agent)'**
  String get script_only_no_agent;

  /// No description provided for @scroll_horizontally.
  ///
  /// In en, this message translates to:
  /// **'Scroll horizontally'**
  String get scroll_horizontally;

  /// No description provided for @search_all_chats.
  ///
  /// In en, this message translates to:
  /// **'Search all chats'**
  String get search_all_chats;

  /// No description provided for @search_all_message_content.
  ///
  /// In en, this message translates to:
  /// **'Search all message content'**
  String get search_all_message_content;

  /// No description provided for @search_chats.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get search_chats;

  /// No description provided for @search_conversations.
  ///
  /// In en, this message translates to:
  /// **'Search conversations'**
  String get search_conversations;

  /// No description provided for @search_loaded_chats.
  ///
  /// In en, this message translates to:
  /// **'Search loaded chats'**
  String get search_loaded_chats;

  /// No description provided for @search_mode.
  ///
  /// In en, this message translates to:
  /// **'Search mode'**
  String get search_mode;

  /// No description provided for @select_one_option_or_enter_another_answer.
  ///
  /// In en, this message translates to:
  /// **'Select one option, or enter another answer.'**
  String get select_one_option_or_enter_another_answer;

  /// No description provided for @select_one_or_more_options_then_continue.
  ///
  /// In en, this message translates to:
  /// **'Select one or more options, then continue.'**
  String get select_one_or_more_options_then_continue;

  /// No description provided for @select_text.
  ///
  /// In en, this message translates to:
  /// **'Select text'**
  String get select_text;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @send_failed.
  ///
  /// In en, this message translates to:
  /// **'Send failed: {error}'**
  String send_failed(Object error);

  /// A sent message whose delivery the gateway has not confirmed yet. Never says the send failed.
  ///
  /// In en, this message translates to:
  /// **'Sent — waiting for Hermes to confirm.'**
  String get sent_waiting_for_hermes_to_confirm;

  /// The gateway accepted the message; its reply has not finished arriving.
  ///
  /// In en, this message translates to:
  /// **'Sent — Hermes is still working. The reply will appear here when it finishes.'**
  String get sent_hermes_is_still_working;

  /// No description provided for @send_message.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get send_message;

  /// No description provided for @send_test_notification.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get send_test_notification;

  /// No description provided for @session_sources.
  ///
  /// In en, this message translates to:
  /// **'Session Sources'**
  String get session_sources;

  /// No description provided for @session_deleted_from_remote_hermes.
  ///
  /// In en, this message translates to:
  /// **'Session deleted from remote Hermes.'**
  String get session_deleted_from_remote_hermes;

  /// No description provided for @session_search_failed.
  ///
  /// In en, this message translates to:
  /// **'Session search failed: {error}'**
  String session_search_failed(Object error);

  /// No description provided for @set_profile_default.
  ///
  /// In en, this message translates to:
  /// **'Set profile default'**
  String get set_profile_default;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @share_to_hermes.
  ///
  /// In en, this message translates to:
  /// **'Share to Hermes'**
  String get share_to_hermes;

  /// No description provided for @show_passphrase.
  ///
  /// In en, this message translates to:
  /// **'Show passphrase'**
  String get show_passphrase;

  /// No description provided for @show_message_metadata_description.
  ///
  /// In en, this message translates to:
  /// **'For debugging: shows each message\'s stored fields'**
  String get show_message_metadata_description;

  /// No description provided for @signal_messages.
  ///
  /// In en, this message translates to:
  /// **'Signal messages'**
  String get signal_messages;

  /// No description provided for @skills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get skills;

  /// No description provided for @skills_2.
  ///
  /// In en, this message translates to:
  /// **'Skills ({count})'**
  String skills_2(Object count);

  /// No description provided for @skills_and_tools.
  ///
  /// In en, this message translates to:
  /// **'Skills and tools'**
  String get skills_and_tools;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @slack_chats.
  ///
  /// In en, this message translates to:
  /// **'Slack chats'**
  String get slack_chats;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String source(Object source);

  /// No description provided for @space_actions.
  ///
  /// In en, this message translates to:
  /// **'Space actions'**
  String get space_actions;

  /// No description provided for @spaces.
  ///
  /// In en, this message translates to:
  /// **'Spaces'**
  String get spaces;

  /// No description provided for @speak_to_hermes.
  ///
  /// In en, this message translates to:
  /// **'Speak to Hermes'**
  String get speak_to_hermes;

  /// No description provided for @speech_recognition_is_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition is unavailable'**
  String get speech_recognition_is_unavailable;

  /// No description provided for @spoken_replies.
  ///
  /// In en, this message translates to:
  /// **'Spoken replies'**
  String get spoken_replies;

  /// No description provided for @spoken_replies_off.
  ///
  /// In en, this message translates to:
  /// **'Spoken replies off'**
  String get spoken_replies_off;

  /// No description provided for @spoken_replies_on.
  ///
  /// In en, this message translates to:
  /// **'Spoken replies on'**
  String get spoken_replies_on;

  /// No description provided for @stalled_no_update_from_hermes.
  ///
  /// In en, this message translates to:
  /// **'Stalled — no update from Hermes'**
  String get stalled_no_update_from_hermes;

  /// No description provided for @start_something_new.
  ///
  /// In en, this message translates to:
  /// **'Start something new'**
  String get start_something_new;

  /// No description provided for @start_voice_input.
  ///
  /// In en, this message translates to:
  /// **'Start voice input'**
  String get start_voice_input;

  /// No description provided for @starting_hermes.
  ///
  /// In en, this message translates to:
  /// **'Starting Hermes…'**
  String get starting_hermes;

  /// Accessible name of the chat header's Working thread counter.
  ///
  /// In en, this message translates to:
  /// **'{count} working'**
  String chat_header_working(int count);

  /// Accessible name of the chat header's Needs you thread counter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} needs you} other{{count} need you}}'**
  String chat_header_needs_you(int count);

  /// Accessible name of the chat header's Failed thread counter.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String chat_header_failed(int count);

  /// Accessible name of the chat header's Finished thread counter.
  ///
  /// In en, this message translates to:
  /// **'{count} finished'**
  String chat_header_finished(int count);

  /// No description provided for @chat_connection_reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get chat_connection_reconnecting;

  /// No description provided for @chat_connection_disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get chat_connection_disconnected;

  /// No description provided for @chat_title_project.
  ///
  /// In en, this message translates to:
  /// **'Project {name}'**
  String chat_title_project(String name);

  /// No description provided for @chat_title_show_threads.
  ///
  /// In en, this message translates to:
  /// **'Show threads'**
  String get chat_title_show_threads;

  /// No description provided for @thread_picker_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get thread_picker_manage;

  /// No description provided for @thread_picker_slots.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} slots'**
  String thread_picker_slots(int used, int limit);

  /// No description provided for @media_card_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get media_card_share;

  /// No description provided for @media_card_download.
  ///
  /// In en, this message translates to:
  /// **'Download file'**
  String get media_card_download;

  /// No description provided for @media_card_tap_to_download.
  ///
  /// In en, this message translates to:
  /// **'Tap to download'**
  String get media_card_tap_to_download;

  /// No description provided for @media_card_maximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize preview'**
  String get media_card_maximize;

  /// No description provided for @media_card_close_preview.
  ///
  /// In en, this message translates to:
  /// **'Close preview'**
  String get media_card_close_preview;

  /// Label of a durable design artifact revision card.
  ///
  /// In en, this message translates to:
  /// **'Revision {n}'**
  String design_artifact_revision(int n);

  /// Marks an artifact revision that is not the latest one.
  ///
  /// In en, this message translates to:
  /// **'Superseded'**
  String get design_artifact_superseded;

  /// No description provided for @design_artifact_latest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get design_artifact_latest;

  /// No description provided for @design_artifact_current.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get design_artifact_current;

  /// No description provided for @design_artifact_revisions.
  ///
  /// In en, this message translates to:
  /// **'Revisions'**
  String get design_artifact_revisions;

  /// No description provided for @design_artifact_open_full_view.
  ///
  /// In en, this message translates to:
  /// **'Open in full view'**
  String get design_artifact_open_full_view;

  /// No description provided for @design_artifact_based_on.
  ///
  /// In en, this message translates to:
  /// **'Based on revision {n}'**
  String design_artifact_based_on(int n);

  /// No description provided for @design_artifact_card_semantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, revision {n}'**
  String design_artifact_card_semantics(String title, int n);

  /// No description provided for @design_artifact_card_semantics_superseded.
  ///
  /// In en, this message translates to:
  /// **'{title}, revision {n}, superseded'**
  String design_artifact_card_semantics_superseded(String title, int n);

  /// Accessibility label of the reply text shown above the composer in full view.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get full_view_reply;

  /// No description provided for @still_loading_your_projects.
  ///
  /// In en, this message translates to:
  /// **'Still loading your projects.'**
  String get still_loading_your_projects;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @stop_response.
  ///
  /// In en, this message translates to:
  /// **'Stop response'**
  String get stop_response;

  /// No description provided for @stop_voice_input.
  ///
  /// In en, this message translates to:
  /// **'Stop voice input'**
  String get stop_voice_input;

  /// No description provided for @submitted_waiting_for_hermes.
  ///
  /// In en, this message translates to:
  /// **'Submitted, waiting for Hermes'**
  String get submitted_waiting_for_hermes;

  /// No description provided for @suggest_projects_and_learn_from_your_corrections.
  ///
  /// In en, this message translates to:
  /// **'Suggest Projects and learn from your corrections'**
  String get suggest_projects_and_learn_from_your_corrections;

  /// No description provided for @summarize_the_attached_content.
  ///
  /// In en, this message translates to:
  /// **'Summarize the attached content.'**
  String get summarize_the_attached_content;

  /// No description provided for @summarize_this_content.
  ///
  /// In en, this message translates to:
  /// **'Summarize this content:\n\n{text}'**
  String summarize_this_content(Object text);

  /// No description provided for @switch_profile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get switch_profile;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @take_photo.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get take_photo;

  /// No description provided for @tap_to_add_a_remote_hermes_gateway_api_server_port.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a remote Hermes Gateway\n(API Server, port 8642)'**
  String get tap_to_add_a_remote_hermes_gateway_api_server_port;

  /// No description provided for @tap_the_button_to_start_a_new_chat.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to start a new chat'**
  String get tap_the_button_to_start_a_new_chat;

  /// No description provided for @telegram_messages.
  ///
  /// In en, this message translates to:
  /// **'Telegram messages'**
  String get telegram_messages;

  /// No description provided for @terminal_sessions.
  ///
  /// In en, this message translates to:
  /// **'Terminal sessions'**
  String get terminal_sessions;

  /// No description provided for @test_notification_body.
  ///
  /// In en, this message translates to:
  /// **'If you can see this, native notifications are working.'**
  String get test_notification_body;

  /// No description provided for @test_notification_sent.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent.'**
  String get test_notification_sent;

  /// No description provided for @test_notification_title.
  ///
  /// In en, this message translates to:
  /// **'Hermes notification test'**
  String get test_notification_title;

  /// No description provided for @test_notification_unsupported.
  ///
  /// In en, this message translates to:
  /// **'Could not send the notification — check that the OS allows notifications.'**
  String get test_notification_unsupported;

  /// No description provided for @text_size.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get text_size;

  /// No description provided for @text_size_preview.
  ///
  /// In en, this message translates to:
  /// **'Text size preview'**
  String get text_size_preview;

  /// No description provided for @text_size_2.
  ///
  /// In en, this message translates to:
  /// **'Text size: {label}'**
  String text_size_2(Object label);

  /// No description provided for @the_api_key_could_not_be_stored_securely.
  ///
  /// In en, this message translates to:
  /// **'The API key could not be stored securely.'**
  String get the_api_key_could_not_be_stored_securely;

  /// No description provided for @the_project_will_move_to_archived_its_chats_and_files.
  ///
  /// In en, this message translates to:
  /// **'The Project will move to Archived. Its chats and files stay intact, and you can restore it at any time.'**
  String get the_project_will_move_to_archived_its_chats_and_files;

  /// No description provided for @the_project_will_move_to_archived_its_chats_and_files_2.
  ///
  /// In en, this message translates to:
  /// **'The Project will move to Archived. Its chats and files stay intact, and you can restore it later.'**
  String get the_project_will_move_to_archived_its_chats_and_files_2;

  /// No description provided for @the_active_profile_did_not_return_any_selectable_models.
  ///
  /// In en, this message translates to:
  /// **'The active profile did not return any selectable models.'**
  String get the_active_profile_did_not_return_any_selectable_models;

  /// No description provided for @the_backup_could_not_be_exported.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be exported.'**
  String get the_backup_could_not_be_exported;

  /// No description provided for @the_backup_could_not_be_restored.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be restored.'**
  String get the_backup_could_not_be_restored;

  /// No description provided for @the_connection_could_not_be_deleted_safely.
  ///
  /// In en, this message translates to:
  /// **'The connection could not be deleted safely.'**
  String get the_connection_could_not_be_deleted_safely;

  /// No description provided for @the_connection_could_not_be_stored_securely.
  ///
  /// In en, this message translates to:
  /// **'The connection could not be stored securely.'**
  String get the_connection_could_not_be_stored_securely;

  /// No description provided for @the_dashboard_credentials_could_not_be_stored_securely.
  ///
  /// In en, this message translates to:
  /// **'The dashboard credentials could not be stored securely.'**
  String get the_dashboard_credentials_could_not_be_stored_securely;

  /// No description provided for @the_detached_reply_failed.
  ///
  /// In en, this message translates to:
  /// **'The detached reply failed.'**
  String get the_detached_reply_failed;

  /// No description provided for @the_detached_reply_failed_2.
  ///
  /// In en, this message translates to:
  /// **'The detached reply failed: {error}'**
  String the_detached_reply_failed_2(Object error);

  /// No description provided for @the_file_contains_your_api_keys_and_dashboard_password_so.
  ///
  /// In en, this message translates to:
  /// **'The file contains your API keys and dashboard password, so it is encrypted. Without this passphrase the backup cannot be restored.'**
  String get the_file_contains_your_api_keys_and_dashboard_password_so;

  /// No description provided for @the_last_turn_failed.
  ///
  /// In en, this message translates to:
  /// **'The last turn failed'**
  String get the_last_turn_failed;

  /// No description provided for @the_local_connection_store_looks_damaged_you_can_reset_the.
  ///
  /// In en, this message translates to:
  /// **'The local connection store looks damaged ({errorType}). You can reset the saved connections and start fresh. Chats on your gateway are not affected.'**
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  );

  /// No description provided for @the_model_only_rewrites_your_question_into_a_short_full.
  ///
  /// In en, this message translates to:
  /// **'The model only rewrites your question into a short full-text query. Hermes uses the provider credentials already configured on the host.'**
  String get the_model_only_rewrites_your_question_into_a_short_full;

  /// No description provided for @the_server_has_not_reported_folders_for_this_project_yet.
  ///
  /// In en, this message translates to:
  /// **'The server has not reported folders for this project yet. Global Files stays available from More.'**
  String get the_server_has_not_reported_folders_for_this_project_yet;

  /// No description provided for @the_turn_failed.
  ///
  /// In en, this message translates to:
  /// **'The turn failed'**
  String get the_turn_failed;

  /// No description provided for @the_two_passphrases_do_not_match.
  ///
  /// In en, this message translates to:
  /// **'The two passphrases do not match.'**
  String get the_two_passphrases_do_not_match;

  /// No description provided for @the_value_is_sent_directly_to_the_active_hermes_gateway.
  ///
  /// In en, this message translates to:
  /// **'The value is sent directly to the active Hermes gateway and is not saved by this Android app.'**
  String get the_value_is_sent_directly_to_the_active_hermes_gateway;

  /// No description provided for @there_are_no_visible_files_in_this_server_folder.
  ///
  /// In en, this message translates to:
  /// **'There are no visible files in this server folder.'**
  String get there_are_no_visible_files_in_this_server_folder;

  /// No description provided for @thinking_effort.
  ///
  /// In en, this message translates to:
  /// **'Thinking effort'**
  String get thinking_effort;

  /// No description provided for @this_hermes_gateway_does_not_support_opening_a_project_yet.
  ///
  /// In en, this message translates to:
  /// **'This Hermes gateway does not support opening a project yet. Update Hermes on the server to browse a project from your phone.'**
  String get this_hermes_gateway_does_not_support_opening_a_project_yet;

  /// No description provided for @this_hermes_gateway_is_older_than_server_side_projects_so.
  ///
  /// In en, this message translates to:
  /// **'This Hermes gateway is older than server-side projects, so chats stay grouped on this device only. Update Hermes to share the same projects across your devices.'**
  String get this_hermes_gateway_is_older_than_server_side_projects_so;

  /// No description provided for @this_project_has_no_folder_to_open_the_chat_in.
  ///
  /// In en, this message translates to:
  /// **'This Project needs a folder before you can start a chat in it. Add a folder and try again.'**
  String get this_project_has_no_folder_to_open_the_chat_in;

  /// No description provided for @this_chat_has_no_messages_available_in_the_desktop_session.
  ///
  /// In en, this message translates to:
  /// **'This chat has no messages available in the Desktop session yet.'**
  String get this_chat_has_no_messages_available_in_the_desktop_session;

  /// No description provided for @this_creates_a_permanent_rule_in_hermes_review_the_full.
  ///
  /// In en, this message translates to:
  /// **'This creates a permanent rule in Hermes. Review the full command before confirming.'**
  String get this_creates_a_permanent_rule_in_hermes_review_the_full;

  /// No description provided for @this_gateway_does_not_host_projects_yet_update_the_gateway.
  ///
  /// In en, this message translates to:
  /// **'This gateway does not host projects yet. Update the gateway to organize chats across your devices.'**
  String get this_gateway_does_not_host_projects_yet_update_the_gateway;

  /// No description provided for @this_permanently_deletes_the_project_chats_will_not_be_deleted.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the Project. Chats will not be deleted; they’ll return to Unassigned.'**
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted;

  /// No description provided for @legacy_notice_live_only.
  ///
  /// In en, this message translates to:
  /// **'Replies won\'t resume in the background'**
  String get legacy_notice_live_only;

  /// No description provided for @this_week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get this_week;

  /// No description provided for @titles_previews_and_models.
  ///
  /// In en, this message translates to:
  /// **'Titles, previews, and models'**
  String get titles_previews_and_models;

  /// No description provided for @trigger_now.
  ///
  /// In en, this message translates to:
  /// **'Trigger now'**
  String get trigger_now;

  /// No description provided for @turn_completed.
  ///
  /// In en, this message translates to:
  /// **'Turn completed'**
  String get turn_completed;

  /// No description provided for @turn_failed.
  ///
  /// In en, this message translates to:
  /// **'Turn failed'**
  String get turn_failed;

  /// No description provided for @turn_failed_description.
  ///
  /// In en, this message translates to:
  /// **'A background turn ended with an error.'**
  String get turn_failed_description;

  /// No description provided for @turn_recovery_failed.
  ///
  /// In en, this message translates to:
  /// **'Turn recovery failed'**
  String get turn_recovery_failed;

  /// No description provided for @unable_to_prepare_this_file_try_another_one.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare this file. Try another one.'**
  String get unable_to_prepare_this_file_try_another_one;

  /// No description provided for @unable_to_prepare_this_image_try_another_one.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare this image. Try another one.'**
  String get unable_to_prepare_this_image_try_another_one;

  /// No description provided for @unable_to_prepare.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare {name}.'**
  String unable_to_prepare(Object name);

  /// No description provided for @unable_to_read_the_selected_image_the_selection_was_kept.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the selected image. The selection was kept.'**
  String get unable_to_read_the_selected_image_the_selection_was_kept;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @unassigned_chats.
  ///
  /// In en, this message translates to:
  /// **'Unassigned chats'**
  String get unassigned_chats;

  /// No description provided for @untitled_chat.
  ///
  /// In en, this message translates to:
  /// **'Untitled chat'**
  String get untitled_chat;

  /// No description provided for @untitled_session.
  ///
  /// In en, this message translates to:
  /// **'Untitled session'**
  String get untitled_session;

  /// No description provided for @update_api_key.
  ///
  /// In en, this message translates to:
  /// **'Update API Key'**
  String get update_api_key;

  /// No description provided for @upload_failed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get upload_failed;

  /// No description provided for @upload_failed_tap_retry.
  ///
  /// In en, this message translates to:
  /// **'Upload failed • tap retry'**
  String get upload_failed_tap_retry;

  /// No description provided for @uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {index}/{total}: {name}'**
  String uploading(Object index, Object name, Object total);

  /// No description provided for @use_as_is.
  ///
  /// In en, this message translates to:
  /// **'Use as is'**
  String get use_as_is;

  /// No description provided for @use_at_least_8_characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get use_at_least_8_characters;

  /// No description provided for @use_for_cron_jobs_backed_by_scripts.
  ///
  /// In en, this message translates to:
  /// **'Use for cron jobs backed by scripts.'**
  String get use_for_cron_jobs_backed_by_scripts;

  /// No description provided for @use_on_device.
  ///
  /// In en, this message translates to:
  /// **'Use on-device'**
  String get use_on_device;

  /// No description provided for @use_the_attached_content_to_identify_and_fill_the_relevant.
  ///
  /// In en, this message translates to:
  /// **'Use the attached content to identify and fill the relevant document or form fields. Ask before submitting anything.'**
  String get use_the_attached_content_to_identify_and_fill_the_relevant;

  /// No description provided for @use_this_content_to_identify_and_fill_the_relevant_document.
  ///
  /// In en, this message translates to:
  /// **'Use this content to identify and fill the relevant document or form fields. Ask before submitting anything:\n\n{text}'**
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  );

  /// No description provided for @used_for_hosted_path_prefixes_and_for_the_settings_memory.
  ///
  /// In en, this message translates to:
  /// **'Used for hosted path prefixes and for the Settings, Memory, Skills and Cron tabs. Leave username/password blank for an open dashboard, or enable proxied mode when your reverse proxy injects dashboard auth.'**
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory;

  /// No description provided for @username_optional.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get username_optional;

  /// No description provided for @using.
  ///
  /// In en, this message translates to:
  /// **'Using {displayName}…'**
  String using(Object displayName);

  /// No description provided for @show_message_metadata.
  ///
  /// In en, this message translates to:
  /// **'Show message metadata'**
  String get show_message_metadata;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @voice_setup_failed.
  ///
  /// In en, this message translates to:
  /// **'Voice setup failed: {error}'**
  String voice_setup_failed(Object error);

  /// No description provided for @waiting_for_your_input.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your input'**
  String get waiting_for_your_input;

  /// No description provided for @what_hermes_knows_how_to_do.
  ///
  /// In en, this message translates to:
  /// **'What Hermes knows how to do'**
  String get what_hermes_knows_how_to_do;

  /// No description provided for @what_should_the_agent_do.
  ///
  /// In en, this message translates to:
  /// **'What should the agent do?'**
  String get what_should_the_agent_do;

  /// No description provided for @whatsapp_messages.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp messages'**
  String get whatsapp_messages;

  /// No description provided for @which_project.
  ///
  /// In en, this message translates to:
  /// **'Which project?'**
  String get which_project;

  /// No description provided for @workspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspace;

  /// No description provided for @wrap_lines.
  ///
  /// In en, this message translates to:
  /// **'Wrap lines'**
  String get wrap_lines;

  /// No description provided for @you_can_attach_up_to_items.
  ///
  /// In en, this message translates to:
  /// **'You can attach up to {maxRemoteAttachmentDrafts} items.'**
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts);

  /// No description provided for @your_answer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get your_answer;

  /// No description provided for @e_g_dashboard.
  ///
  /// In en, this message translates to:
  /// **'e.g. /dashboard'**
  String get e_g_dashboard;

  /// No description provided for @e_g_dashboard_proxy_path_before_api.
  ///
  /// In en, this message translates to:
  /// **'e.g. /dashboard (proxy path before /api/)'**
  String get e_g_dashboard_proxy_path_before_api;

  /// No description provided for @e_g_profile_peter.
  ///
  /// In en, this message translates to:
  /// **'e.g. /profile/peter'**
  String get e_g_profile_peter;

  /// No description provided for @e_g_sol.
  ///
  /// In en, this message translates to:
  /// **'e.g. sol'**
  String get e_g_sol;

  /// No description provided for @e_g_0_9_or_every_2h.
  ///
  /// In en, this message translates to:
  /// **'e.g., 0 9 * * * or every 2h'**
  String get e_g_0_9_or_every_2h;

  /// No description provided for @e_g_daily_backup.
  ///
  /// In en, this message translates to:
  /// **'e.g., Daily backup'**
  String get e_g_daily_backup;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'{filename} downloaded'**
  String downloaded(Object filename);

  /// No description provided for @connection_status_label.
  ///
  /// In en, this message translates to:
  /// **'{connectionLabel} {label}'**
  String connection_status_label(Object connectionLabel, Object label);

  /// No description provided for @example_host_hint.
  ///
  /// In en, this message translates to:
  /// **'192.168.1.50, 100.x.y.z, or hermes-machine.tailnet.ts.net'**
  String get example_host_hint;

  /// No description provided for @example_profile_prefix_hint_full.
  ///
  /// In en, this message translates to:
  /// **'e.g. /profile/peter (proxy path before /api/ and /v1/)'**
  String get example_profile_prefix_hint_full;

  /// No description provided for @and_more.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String and_more(Object count);

  /// No description provided for @chats_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} chat} other{{count} chats}}'**
  String chats_count(num count);

  /// No description provided for @on_this_device_only.
  ///
  /// In en, this message translates to:
  /// **'{chats} · on this device only'**
  String on_this_device_only(Object chats);

  /// No description provided for @spaces_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} space} other{{count} spaces}}'**
  String spaces_count(num count);

  /// No description provided for @no_new_projects_needed.
  ///
  /// In en, this message translates to:
  /// **'no new projects needed'**
  String get no_new_projects_needed;

  /// No description provided for @projects_to_create.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} project to create} other{{count} projects to create}}'**
  String projects_to_create(num count);

  /// No description provided for @chats_migrated_projects_created.
  ///
  /// In en, this message translates to:
  /// **'{linkedSessions} chats migrated · {createdProjects} projects created'**
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  );

  /// No description provided for @chats_stayed_in_local_spaces.
  ///
  /// In en, this message translates to:
  /// **'{unlinkedSessions} chats stayed in local Spaces and can be retried safely.'**
  String chats_stayed_in_local_spaces(Object unlinkedSessions);

  /// No description provided for @model_recommended.
  ///
  /// In en, this message translates to:
  /// **'{provider} • Recommended: small and inexpensive'**
  String model_recommended(Object provider);

  /// No description provided for @session_meta.
  ///
  /// In en, this message translates to:
  /// **'{count} msgs • {model} • {time}'**
  String session_meta(Object count, Object model, Object time);

  /// No description provided for @this_chat.
  ///
  /// In en, this message translates to:
  /// **'this chat'**
  String get this_chat;

  /// No description provided for @profile_default.
  ///
  /// In en, this message translates to:
  /// **'profile default'**
  String get profile_default;

  /// No description provided for @minutes_ago.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String minutes_ago(Object count);

  /// No description provided for @hours_ago.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String hours_ago(Object count);

  /// No description provided for @days_ago.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String days_ago(Object count);

  /// No description provided for @now_label.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get now_label;

  /// No description provided for @latest_label.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get latest_label;

  /// Label of the scroll-to-end button when something other than a message arrived below while the reader was scrolled up.
  ///
  /// In en, this message translates to:
  /// **'New activity'**
  String get new_activity_label;

  /// No description provided for @new_count_indicator.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String new_count_indicator(Object count);

  /// No description provided for @new_messages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} new message} other{{count} new messages}}'**
  String new_messages(num count);

  /// No description provided for @delegated_tasks_completed.
  ///
  /// In en, this message translates to:
  /// **'{count} delegated task(s) completed'**
  String delegated_tasks_completed(Object count);

  /// No description provided for @delegated_tasks_active.
  ///
  /// In en, this message translates to:
  /// **'{count} delegated task(s) active'**
  String delegated_tasks_active(Object count);

  /// No description provided for @branch_main.
  ///
  /// In en, this message translates to:
  /// **'{label} · main'**
  String branch_main(Object label);

  /// No description provided for @you_heading.
  ///
  /// In en, this message translates to:
  /// **'## You'**
  String get you_heading;

  /// No description provided for @hermes_heading.
  ///
  /// In en, this message translates to:
  /// **'## Hermes'**
  String get hermes_heading;

  /// No description provided for @action_label.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get action_label;

  /// No description provided for @destination_label.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination_label;

  /// No description provided for @preview_label.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview_label;

  /// No description provided for @share_action_summarize.
  ///
  /// In en, this message translates to:
  /// **'Summarize'**
  String get share_action_summarize;

  /// No description provided for @share_action_explain.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get share_action_explain;

  /// No description provided for @share_action_research.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get share_action_research;

  /// No description provided for @share_action_remember.
  ///
  /// In en, this message translates to:
  /// **'Remember'**
  String get share_action_remember;

  /// No description provided for @text_size_small.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get text_size_small;

  /// No description provided for @text_size_default.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get text_size_default;

  /// No description provided for @text_size_large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get text_size_large;

  /// No description provided for @text_size_extra_large.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get text_size_extra_large;

  /// No description provided for @text_size_use_system_description.
  ///
  /// In en, this message translates to:
  /// **'Use Android accessibility text size exactly.'**
  String get text_size_use_system_description;

  /// No description provided for @text_size_percent_description.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the Android text size.'**
  String text_size_percent_description(Object percent);

  /// No description provided for @text_size_label_description.
  ///
  /// In en, this message translates to:
  /// **'{label} — {description}'**
  String text_size_label_description(Object description, Object label);

  /// No description provided for @files_skipped.
  ///
  /// In en, this message translates to:
  /// **'{count} file(s) skipped: limit, size, unreadable, or sensitive filename.'**
  String files_skipped(Object count);

  /// No description provided for @model_scope_applied.
  ///
  /// In en, this message translates to:
  /// **'{model} • {effort} now apply only to this chat.'**
  String model_scope_applied(Object effort, Object model);

  /// No description provided for @reasoning_minimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get reasoning_minimal;

  /// No description provided for @reasoning_low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get reasoning_low;

  /// No description provided for @reasoning_medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get reasoning_medium;

  /// No description provided for @reasoning_high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get reasoning_high;

  /// No description provided for @reasoning_max.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get reasoning_max;

  /// No description provided for @reasoning_ultra.
  ///
  /// In en, this message translates to:
  /// **'Ultra'**
  String get reasoning_ultra;

  /// No description provided for @status_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get status_running;

  /// No description provided for @status_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get status_failed;

  /// No description provided for @status_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get status_done;

  /// No description provided for @status_idle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get status_idle;

  /// No description provided for @upload_status_uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get upload_status_uploading;

  /// No description provided for @upload_status_uploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get upload_status_uploaded;

  /// No description provided for @attachment_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} attachment} other{{count} attachments}}'**
  String attachment_count(num count);

  /// No description provided for @action_create.
  ///
  /// In en, this message translates to:
  /// **'create'**
  String get action_create;

  /// No description provided for @action_rename.
  ///
  /// In en, this message translates to:
  /// **'rename'**
  String get action_rename;

  /// No description provided for @action_archive.
  ///
  /// In en, this message translates to:
  /// **'archive'**
  String get action_archive;

  /// No description provided for @action_restore.
  ///
  /// In en, this message translates to:
  /// **'restore'**
  String get action_restore;

  /// No description provided for @action_delete.
  ///
  /// In en, this message translates to:
  /// **'delete'**
  String get action_delete;

  /// No description provided for @migrate.
  ///
  /// In en, this message translates to:
  /// **'Migrate'**
  String get migrate;

  /// No description provided for @assigned_chats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} assigned chat} other{{count} assigned chats}}'**
  String assigned_chats(num count);

  /// No description provided for @date_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get date_today;

  /// No description provided for @date_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get date_yesterday;

  /// No description provided for @date_earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get date_earlier;

  /// No description provided for @nav_home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get nav_home;

  /// No description provided for @nav_more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get nav_more;

  /// No description provided for @status_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get status_completed;

  /// No description provided for @filter_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filter_all;

  /// No description provided for @filter_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get filter_recent;

  /// No description provided for @connection_address_key.
  ///
  /// In en, this message translates to:
  /// **'{address}  •  Key: {status}'**
  String connection_address_key(Object address, Object status);

  /// No description provided for @model_via_provider.
  ///
  /// In en, this message translates to:
  /// **'{model}  \nvia `{provider}`'**
  String model_via_provider(Object model, Object provider);

  /// No description provided for @deny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get deny;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @connection_section.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection_section;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version_label.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version_label(Object version);

  /// No description provided for @matched.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get matched;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @reasoning_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reasoning_off;

  /// No description provided for @hermes_response_ready.
  ///
  /// In en, this message translates to:
  /// **'Hermes response ready'**
  String get hermes_response_ready;

  /// No description provided for @admin_password_needed.
  ///
  /// In en, this message translates to:
  /// **'Administrator password needed'**
  String get admin_password_needed;

  /// No description provided for @hermes_needs_a_sudo_password_for_the_pending_terminal_command.
  ///
  /// In en, this message translates to:
  /// **'Hermes needs a sudo password for the pending terminal command.'**
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command;

  /// No description provided for @sudo_password.
  ///
  /// In en, this message translates to:
  /// **'Sudo password'**
  String get sudo_password;

  /// No description provided for @secret_needed.
  ///
  /// In en, this message translates to:
  /// **'Secret needed'**
  String get secret_needed;

  /// No description provided for @hermes_needs_a_secret_for_the_pending_skill.
  ///
  /// In en, this message translates to:
  /// **'Hermes needs a secret for the pending skill.'**
  String get hermes_needs_a_secret_for_the_pending_skill;

  /// No description provided for @secret_value.
  ///
  /// In en, this message translates to:
  /// **'Secret value'**
  String get secret_value;

  /// No description provided for @attached_file.
  ///
  /// In en, this message translates to:
  /// **'Attached file'**
  String get attached_file;

  /// No description provided for @pin_on_this_device.
  ///
  /// In en, this message translates to:
  /// **'Pin on this device'**
  String get pin_on_this_device;

  /// No description provided for @unpin_on_this_device.
  ///
  /// In en, this message translates to:
  /// **'Unpin on this device'**
  String get unpin_on_this_device;

  /// No description provided for @pinned_on_this_device.
  ///
  /// In en, this message translates to:
  /// **'Pinned on this device'**
  String get pinned_on_this_device;

  /// No description provided for @could_not_save_chat_pin.
  ///
  /// In en, this message translates to:
  /// **'Could not save chat pin on this device'**
  String get could_not_save_chat_pin;

  /// No description provided for @update_available.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get update_available;

  /// No description provided for @a_newer_hermes_android_build_is_available_on_github.
  ///
  /// In en, this message translates to:
  /// **'A newer Hermes Android build is available on GitHub.'**
  String get a_newer_hermes_android_build_is_available_on_github;

  /// No description provided for @release_notes.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get release_notes;

  /// No description provided for @view_release.
  ///
  /// In en, this message translates to:
  /// **'View release'**
  String get view_release;

  /// No description provided for @skip_this_version.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get skip_this_version;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @check_for_updates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get check_for_updates;

  /// No description provided for @check_for_updates_on_launch.
  ///
  /// In en, this message translates to:
  /// **'Check for updates on launch'**
  String get check_for_updates_on_launch;

  /// No description provided for @you_re_on_the_latest_version.
  ///
  /// In en, this message translates to:
  /// **'You’re on the latest version.'**
  String get you_re_on_the_latest_version;

  /// No description provided for @couldn_t_check_for_updates.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check for updates.'**
  String get couldn_t_check_for_updates;

  /// No description provided for @chat_density.
  ///
  /// In en, this message translates to:
  /// **'Chat density'**
  String get chat_density;

  /// No description provided for @chat_density_2.
  ///
  /// In en, this message translates to:
  /// **'Chat density: {label}'**
  String chat_density_2(Object label);

  /// No description provided for @chat_density_comfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get chat_density_comfortable;

  /// No description provided for @chat_density_compact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get chat_density_compact;

  /// No description provided for @chat_density_comfortable_description.
  ///
  /// In en, this message translates to:
  /// **'Roomier bubbles with a sender label above each message.'**
  String get chat_density_comfortable_description;

  /// No description provided for @chat_density_compact_description.
  ///
  /// In en, this message translates to:
  /// **'Tighter, unlabelled bubbles so more messages fit on screen.'**
  String get chat_density_compact_description;

  /// No description provided for @chat_density_label_description.
  ///
  /// In en, this message translates to:
  /// **'{label} — {description}'**
  String chat_density_label_description(Object description, Object label);

  /// No description provided for @compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins.
  ///
  /// In en, this message translates to:
  /// **'Compact removes the You and Hermes labels and trims bubble padding, spacing, and side margins.'**
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins;

  /// No description provided for @material_you_fork_build.
  ///
  /// In en, this message translates to:
  /// **'Material You fork'**
  String get material_you_fork_build;

  /// No description provided for @fork_repository_on_github.
  ///
  /// In en, this message translates to:
  /// **'Fork on GitHub'**
  String get fork_repository_on_github;

  /// No description provided for @upstream_project.
  ///
  /// In en, this message translates to:
  /// **'Upstream project'**
  String get upstream_project;

  /// No description provided for @color_label.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color_label;

  /// No description provided for @color_wallpaper.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get color_wallpaper;

  /// No description provided for @color_hermes_gold.
  ///
  /// In en, this message translates to:
  /// **'Hermes gold'**
  String get color_hermes_gold;

  /// No description provided for @color_blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get color_blue;

  /// No description provided for @color_green.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get color_green;

  /// No description provided for @color_purple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get color_purple;

  /// No description provided for @color_pink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get color_pink;

  /// No description provided for @color_wallpaper_description.
  ///
  /// In en, this message translates to:
  /// **'Matches your wallpaper'**
  String get color_wallpaper_description;

  /// No description provided for @color_wallpaper_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper colors need Android 12 or later'**
  String get color_wallpaper_unavailable;

  /// No description provided for @pure_black.
  ///
  /// In en, this message translates to:
  /// **'Pure black'**
  String get pure_black;

  /// No description provided for @pure_black_description.
  ///
  /// In en, this message translates to:
  /// **'Use a black background in dark theme'**
  String get pure_black_description;

  /// No description provided for @search_connection.
  ///
  /// In en, this message translates to:
  /// **'Search {label}'**
  String search_connection(String label);

  /// No description provided for @more_approval_options.
  ///
  /// In en, this message translates to:
  /// **'More ways to allow'**
  String get more_approval_options;

  /// No description provided for @appearance_summary.
  ///
  /// In en, this message translates to:
  /// **'Theme, color, text size and chat density'**
  String get appearance_summary;

  /// No description provided for @theme_label.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme_label;

  /// No description provided for @text_and_chats.
  ///
  /// In en, this message translates to:
  /// **'Text and chats'**
  String get text_and_chats;

  /// No description provided for @appearance_preview_question.
  ///
  /// In en, this message translates to:
  /// **'How will replies look?'**
  String get appearance_preview_question;

  /// No description provided for @appearance_preview_answer.
  ///
  /// In en, this message translates to:
  /// **'Like this — your colors, your text size.'**
  String get appearance_preview_answer;

  /// No description provided for @chat_icons.
  ///
  /// In en, this message translates to:
  /// **'Chat icons'**
  String get chat_icons;

  /// No description provided for @chat_icons_letter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get chat_icons_letter;

  /// No description provided for @chat_icons_on_device.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get chat_icons_on_device;

  /// No description provided for @chat_icons_by_hermes.
  ///
  /// In en, this message translates to:
  /// **'By Hermes'**
  String get chat_icons_by_hermes;

  /// No description provided for @chat_icons_letter_blurb.
  ///
  /// In en, this message translates to:
  /// **'The first letter of the chat title, on the same shape for every chat.'**
  String get chat_icons_letter_blurb;

  /// No description provided for @chat_icons_on_device_blurb.
  ///
  /// In en, this message translates to:
  /// **'An icon matched to the chat title on this phone. Instant and private, but it only knows common topics.'**
  String get chat_icons_on_device_blurb;

  /// No description provided for @chat_icons_hermes_blurb.
  ///
  /// In en, this message translates to:
  /// **'Hermes reads each chat title and picks an icon from the Material set. A new chat shows the on-device match until Hermes answers.'**
  String get chat_icons_hermes_blurb;

  /// No description provided for @chat_icons_mixed_shapes.
  ///
  /// In en, this message translates to:
  /// **'Mixed shapes'**
  String get chat_icons_mixed_shapes;

  /// No description provided for @chat_icons_mixed_shapes_description.
  ///
  /// In en, this message translates to:
  /// **'Each chat keeps a shape picked at random'**
  String get chat_icons_mixed_shapes_description;

  /// No description provided for @chat_icons_relabel.
  ///
  /// In en, this message translates to:
  /// **'Relabel all chats'**
  String get chat_icons_relabel;

  /// No description provided for @chat_icons_relabel_status.
  ///
  /// In en, this message translates to:
  /// **'{labelled} labelled by Hermes · {waiting} waiting'**
  String chat_icons_relabel_status(int labelled, int waiting);

  /// No description provided for @chat_icons_privacy.
  ///
  /// In en, this message translates to:
  /// **'Only chat titles are sent, in batches, to a hidden chat on {connection}. It uses this profile\'s default model.'**
  String chat_icons_privacy(String connection);

  /// No description provided for @agent_sudo_credential_title.
  ///
  /// In en, this message translates to:
  /// **'Agent SUDO password'**
  String get agent_sudo_credential_title;

  /// No description provided for @agent_sudo_credential_subtitle_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device (Keystore-protected). Never shown or logged.'**
  String get agent_sudo_credential_subtitle_saved;

  /// No description provided for @agent_sudo_credential_subtitle_not_saved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get agent_sudo_credential_subtitle_not_saved;

  /// No description provided for @agent_sudo_auto_answer.
  ///
  /// In en, this message translates to:
  /// **'Answer sudo automatically'**
  String get agent_sudo_auto_answer;

  /// No description provided for @agent_sudo_auto_answer_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Hermes on this connection can run sudo without asking you each time. The password is only sent to this connection\'s gateway.'**
  String get agent_sudo_auto_answer_subtitle;

  /// No description provided for @agent_sudo_save.
  ///
  /// In en, this message translates to:
  /// **'Save SUDO password'**
  String get agent_sudo_save;

  /// No description provided for @agent_sudo_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear saved password'**
  String get agent_sudo_clear;

  /// No description provided for @agent_sudo_audit_title.
  ///
  /// In en, this message translates to:
  /// **'Auto-answered requests'**
  String get agent_sudo_audit_title;

  /// No description provided for @agent_sudo_audit_empty.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get agent_sudo_audit_empty;

  /// No description provided for @agent_sudo_password_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Save SUDO password'**
  String get agent_sudo_password_dialog_title;

  /// No description provided for @agent_sudo_password_dialog_hint.
  ///
  /// In en, this message translates to:
  /// **'Mac admin (sudo) password'**
  String get agent_sudo_password_dialog_hint;

  /// No description provided for @agent_sudo_password_confirm_hint.
  ///
  /// In en, this message translates to:
  /// **'Repeat the password'**
  String get agent_sudo_password_confirm_hint;

  /// No description provided for @agent_sudo_password_mismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get agent_sudo_password_mismatch;

  /// No description provided for @agent_sudo_password_empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get agent_sudo_password_empty;

  /// No description provided for @agent_sudo_biometric_reason.
  ///
  /// In en, this message translates to:
  /// **'Confirm to enable automatic sudo answers'**
  String get agent_sudo_biometric_reason;

  /// No description provided for @agent_sudo_auto_answered_notice.
  ///
  /// In en, this message translates to:
  /// **'Sudo request answered automatically'**
  String get agent_sudo_auto_answered_notice;

  /// No description provided for @agent_sudo_clear_confirm.
  ///
  /// In en, this message translates to:
  /// **'Clear the saved SUDO password? Automatic answers stop immediately.'**
  String get agent_sudo_clear_confirm;

  /// No description provided for @agent_sudo_saved_snackbar.
  ///
  /// In en, this message translates to:
  /// **'SUDO password saved'**
  String get agent_sudo_saved_snackbar;

  /// No description provided for @agent_sudo_cleared_snackbar.
  ///
  /// In en, this message translates to:
  /// **'SUDO password cleared'**
  String get agent_sudo_cleared_snackbar;

  /// No description provided for @agent_sudo_fetch.
  ///
  /// In en, this message translates to:
  /// **'Allow Mac to fetch SUDO password'**
  String get agent_sudo_fetch;

  /// No description provided for @agent_sudo_fetch_subtitle.
  ///
  /// In en, this message translates to:
  /// **'The paired Mac\'s Hermes can request and receive the actual password on demand. Every fetch is listed below and stops immediately when you turn this off or clear the password.'**
  String get agent_sudo_fetch_subtitle;

  /// No description provided for @agent_sudo_fetch_notice.
  ///
  /// In en, this message translates to:
  /// **'Paired Mac fetched the SUDO password'**
  String get agent_sudo_fetch_notice;

  /// No description provided for @agent_sudo_audit_kind_fetch.
  ///
  /// In en, this message translates to:
  /// **'fetch'**
  String get agent_sudo_audit_kind_fetch;

  /// No description provided for @agent_sudo_audit_kind_auto.
  ///
  /// In en, this message translates to:
  /// **'auto-answer'**
  String get agent_sudo_audit_kind_auto;

  /// No description provided for @agent_sudo_enable_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Enable cancelled — the toggle stays off.'**
  String get agent_sudo_enable_cancelled;

  /// No description provided for @agent_sudo_enable_needs_password.
  ///
  /// In en, this message translates to:
  /// **'Save the SUDO password first to enable this.'**
  String get agent_sudo_enable_needs_password;

  /// No description provided for @agent_sudo_enable_biometric_error.
  ///
  /// In en, this message translates to:
  /// **'Biometric check failed ({code}) — re-enter the SUDO password to enable instead.'**
  String agent_sudo_enable_biometric_error(String code);

  /// No description provided for @activity_thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get activity_thinking;

  /// No description provided for @activity_failed_label.
  ///
  /// In en, this message translates to:
  /// **'Failed: {summary}'**
  String activity_failed_label(String summary);

  /// No description provided for @activity_stopped_label.
  ///
  /// In en, this message translates to:
  /// **'Stopped: {summary}'**
  String activity_stopped_label(String summary);

  /// No description provided for @activity_state_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get activity_state_running;

  /// No description provided for @activity_state_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get activity_state_completed;

  /// No description provided for @activity_state_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get activity_state_failed;

  /// No description provided for @activity_show_details.
  ///
  /// In en, this message translates to:
  /// **'Show details'**
  String get activity_show_details;

  /// Leading word of a one-line Hermes self-improvement review in the chat, followed by what the review changed.
  ///
  /// In en, this message translates to:
  /// **'Improvement:'**
  String get improvement_label;

  /// No description provided for @activity_hide_details.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get activity_hide_details;

  /// No description provided for @activity_completed_in.
  ///
  /// In en, this message translates to:
  /// **'Completed in {duration}'**
  String activity_completed_in(String duration);

  /// No description provided for @activity_failed_after.
  ///
  /// In en, this message translates to:
  /// **'Failed after {duration}'**
  String activity_failed_after(String duration);

  /// No description provided for @turn_fold_worked_for.
  ///
  /// In en, this message translates to:
  /// **'Worked for {duration}'**
  String turn_fold_worked_for(String duration);

  /// No description provided for @turn_fold_steps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Worked through {count} step} other{Worked through {count} steps}}'**
  String turn_fold_steps(num count);

  /// No description provided for @turn_fold_failed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} failed} other{{count} failed}}'**
  String turn_fold_failed(num count);

  /// No description provided for @turn_fold_show_steps.
  ///
  /// In en, this message translates to:
  /// **'Show steps'**
  String get turn_fold_show_steps;

  /// No description provided for @turn_fold_hide_steps.
  ///
  /// In en, this message translates to:
  /// **'Hide steps'**
  String get turn_fold_hide_steps;

  /// No description provided for @duration_hours_minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String duration_hours_minutes(int hours, int minutes);

  /// No description provided for @duration_minutes_seconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m {seconds}s'**
  String duration_minutes_seconds(int minutes, int seconds);

  /// No description provided for @duration_seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String duration_seconds(int seconds);

  /// No description provided for @activity_group_commands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Ran {count} command} other{Ran {count} commands}}'**
  String activity_group_commands(num count);

  /// No description provided for @activity_group_files_read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Read {count} file} other{Read {count} files}}'**
  String activity_group_files_read(num count);

  /// No description provided for @activity_group_files_edited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Edited {count} file} other{Edited {count} files}}'**
  String activity_group_files_edited(num count);

  /// No description provided for @activity_group_searches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Ran {count} search} other{Ran {count} searches}}'**
  String activity_group_searches(num count);

  /// No description provided for @activity_group_generic.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Used {tool} {count} time} other{Used {tool} {count} times}}'**
  String activity_group_generic(String tool, int count);

  /// No description provided for @activity_sheet_command_executions.
  ///
  /// In en, this message translates to:
  /// **'Command executions'**
  String get activity_sheet_command_executions;

  /// No description provided for @activity_sheet_arguments.
  ///
  /// In en, this message translates to:
  /// **'Arguments'**
  String get activity_sheet_arguments;

  /// No description provided for @activity_sheet_output.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get activity_sheet_output;

  /// No description provided for @activity_sheet_output_truncated.
  ///
  /// In en, this message translates to:
  /// **'Output truncated'**
  String get activity_sheet_output_truncated;

  /// No description provided for @activity_sheet_details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get activity_sheet_details;

  /// No description provided for @thread_state_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get thread_state_running;

  /// No description provided for @thread_state_needs_you.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get thread_state_needs_you;

  /// No description provided for @thread_state_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get thread_state_done;

  /// No description provided for @thread_state_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get thread_state_failed;

  /// No description provided for @thread_state_stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get thread_state_stopped;

  /// No description provided for @thread_state_queued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get thread_state_queued;

  /// No description provided for @thread_tools_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} tool} other{{count} tools}}'**
  String thread_tools_count(int count);

  /// No description provided for @thread_untitled.
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get thread_untitled;

  /// No description provided for @kanban_badge.
  ///
  /// In en, this message translates to:
  /// **'Kanban'**
  String get kanban_badge;

  /// No description provided for @kanban_status_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get kanban_status_running;

  /// No description provided for @kanban_status_queued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get kanban_status_queued;

  /// No description provided for @kanban_status_blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get kanban_status_blocked;

  /// No description provided for @kanban_status_review.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get kanban_status_review;

  /// No description provided for @kanban_status_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kanban_status_done;

  /// No description provided for @kanban_read_only.
  ///
  /// In en, this message translates to:
  /// **'Read-only here · no Steer or Stop'**
  String get kanban_read_only;

  /// No description provided for @kanban_latest_update.
  ///
  /// In en, this message translates to:
  /// **'Latest update'**
  String get kanban_latest_update;

  /// No description provided for @kanban_why_blocked.
  ///
  /// In en, this message translates to:
  /// **'Why it\'s blocked'**
  String get kanban_why_blocked;

  /// No description provided for @kanban_run_transcript.
  ///
  /// In en, this message translates to:
  /// **'Run transcript'**
  String get kanban_run_transcript;

  /// No description provided for @kanban_run_history.
  ///
  /// In en, this message translates to:
  /// **'Run history'**
  String get kanban_run_history;

  /// No description provided for @kanban_run_label.
  ///
  /// In en, this message translates to:
  /// **'Run {number} · {status}'**
  String kanban_run_label(int number, String status);

  /// No description provided for @kanban_run_interrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get kanban_run_interrupted;

  /// No description provided for @kanban_run_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get kanban_run_failed;

  /// No description provided for @kanban_run_timed_out.
  ///
  /// In en, this message translates to:
  /// **'Timed out'**
  String get kanban_run_timed_out;

  /// No description provided for @kanban_run_released.
  ///
  /// In en, this message translates to:
  /// **'Returned to queue'**
  String get kanban_run_released;

  /// No description provided for @kanban_run_unknown.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get kanban_run_unknown;

  /// No description provided for @kanban_no_run_yet.
  ///
  /// In en, this message translates to:
  /// **'No run yet'**
  String get kanban_no_run_yet;

  /// No description provided for @kanban_no_run_yet_body.
  ///
  /// In en, this message translates to:
  /// **'The task is queued. Activity will appear here when a worker starts.'**
  String get kanban_no_run_yet_body;

  /// No description provided for @kanban_no_transcript.
  ///
  /// In en, this message translates to:
  /// **'No transcript available for this run.'**
  String get kanban_no_transcript;

  /// No description provided for @kanban_transcript_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the transcript.'**
  String get kanban_transcript_failed;

  /// No description provided for @threads_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get threads_all;

  /// No description provided for @threads_paused_chip.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get threads_paused_chip;

  /// No description provided for @threads_title.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threads_title;

  /// No description provided for @threads_slots_in_use.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} slots in use'**
  String threads_slots_in_use(int used, int limit);

  /// No description provided for @threads_active_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No threads are running} one{{count} active thread} other{{count} active threads}}'**
  String threads_active_count(int count);

  /// No description provided for @threads_earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier threads'**
  String get threads_earlier;

  /// No description provided for @threads_earlier_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} finished in this chat} other{{count} finished in this chat}}'**
  String threads_earlier_count(int count);

  /// No description provided for @threads_stop_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop thread'**
  String get threads_stop_tooltip;

  /// No description provided for @threads_stop_all.
  ///
  /// In en, this message translates to:
  /// **'Stop all'**
  String get threads_stop_all;

  /// No description provided for @threads_stop_all_title.
  ///
  /// In en, this message translates to:
  /// **'Stop all threads?'**
  String get threads_stop_all_title;

  /// No description provided for @threads_stop_all_body.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{This interrupts the {count} running thread in this chat.} other{This interrupts all {count} running threads in this chat.}}'**
  String threads_stop_all_body(int count);

  /// No description provided for @threads_pause_new.
  ///
  /// In en, this message translates to:
  /// **'Pause new threads'**
  String get threads_pause_new;

  /// No description provided for @threads_resume_new.
  ///
  /// In en, this message translates to:
  /// **'Resume new threads'**
  String get threads_resume_new;

  /// No description provided for @threads_pause_gateway_wide.
  ///
  /// In en, this message translates to:
  /// **'Pauses new threads for every chat on this gateway. Running threads keep going.'**
  String get threads_pause_gateway_wide;

  /// No description provided for @threads_paused_gateway_wide.
  ///
  /// In en, this message translates to:
  /// **'New threads are paused for every chat on this gateway.'**
  String get threads_paused_gateway_wide;

  /// No description provided for @threads_action_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the gateway: {error}'**
  String threads_action_failed(String error);

  /// No description provided for @threads_already_finished.
  ///
  /// In en, this message translates to:
  /// **'That thread had already finished.'**
  String get threads_already_finished;

  /// No description provided for @thread_of_chat.
  ///
  /// In en, this message translates to:
  /// **'Thread of {chat}'**
  String thread_of_chat(String chat);

  /// No description provided for @thread_live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get thread_live;

  /// No description provided for @thread_task_title.
  ///
  /// In en, this message translates to:
  /// **'Task from the coordinator'**
  String get thread_task_title;

  /// No description provided for @thread_history_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The stored transcript could not be loaded.'**
  String get thread_history_unavailable;

  /// No description provided for @thread_history_partial.
  ///
  /// In en, this message translates to:
  /// **'Earlier steps are unavailable.'**
  String get thread_history_partial;

  /// No description provided for @thread_live_tail_truncated.
  ///
  /// In en, this message translates to:
  /// **'Showing the most recent activity. Earlier steps appear when the thread finishes.'**
  String get thread_live_tail_truncated;

  /// No description provided for @thread_no_activity_yet.
  ///
  /// In en, this message translates to:
  /// **'Nothing from this thread yet.'**
  String get thread_no_activity_yet;

  /// No description provided for @thread_live_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Live progress isn\'t available for this thread right now. Its full transcript appears when it finishes.'**
  String get thread_live_unavailable;

  /// No description provided for @thread_live_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load live progress. Trying again automatically.'**
  String get thread_live_failed;

  /// No description provided for @thread_queued_waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a free slot'**
  String get thread_queued_waiting;

  /// No description provided for @thread_queue_position.
  ///
  /// In en, this message translates to:
  /// **'Position {position} in line'**
  String thread_queue_position(int position);

  /// No description provided for @thread_steer_hint.
  ///
  /// In en, this message translates to:
  /// **'Steer this thread…'**
  String get thread_steer_hint;

  /// No description provided for @thread_steer_send.
  ///
  /// In en, this message translates to:
  /// **'Steer'**
  String get thread_steer_send;

  /// No description provided for @thread_steer_sent.
  ///
  /// In en, this message translates to:
  /// **'Steer queued for the thread\'s next step.'**
  String get thread_steer_sent;

  /// No description provided for @thread_steer_acknowledged.
  ///
  /// In en, this message translates to:
  /// **'The thread picked up your steer.'**
  String get thread_steer_acknowledged;

  /// No description provided for @thread_steer_did_not_land.
  ///
  /// In en, this message translates to:
  /// **'The thread finished before your steer landed. The text is kept so you can send it as a follow-up.'**
  String get thread_steer_did_not_land;

  /// No description provided for @thread_steer_unsupported.
  ///
  /// In en, this message translates to:
  /// **'This thread doesn\'t accept steering.'**
  String get thread_steer_unsupported;

  /// No description provided for @thread_steer_unavailable_gateway.
  ///
  /// In en, this message translates to:
  /// **'This gateway can\'t steer threads.'**
  String get thread_steer_unavailable_gateway;

  /// No description provided for @thread_steer_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the steer: {error}'**
  String thread_steer_failed(String error);

  /// No description provided for @thread_follow_up_hint.
  ///
  /// In en, this message translates to:
  /// **'Send a follow-up…'**
  String get thread_follow_up_hint;

  /// No description provided for @thread_follow_up_send.
  ///
  /// In en, this message translates to:
  /// **'Continue thread'**
  String get thread_follow_up_send;

  /// No description provided for @thread_continue_queued.
  ///
  /// In en, this message translates to:
  /// **'Follow-up queued. It starts when a slot frees.'**
  String get thread_continue_queued;

  /// No description provided for @thread_continue_started.
  ///
  /// In en, this message translates to:
  /// **'The thread is running again.'**
  String get thread_continue_started;

  /// No description provided for @thread_continue_rejected.
  ///
  /// In en, this message translates to:
  /// **'The gateway refused the follow-up: {reason}'**
  String thread_continue_rejected(String reason);

  /// No description provided for @thread_continue_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the follow-up: {error}'**
  String thread_continue_failed(String error);

  /// No description provided for @threads_started.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Started {count} thread} other{Started {count} threads}}'**
  String threads_started(int count);

  /// No description provided for @thread_report_finished.
  ///
  /// In en, this message translates to:
  /// **'{goal} · finished'**
  String thread_report_finished(String goal);

  /// No description provided for @thread_report_failed.
  ///
  /// In en, this message translates to:
  /// **'{goal} · failed'**
  String thread_report_failed(String goal);

  /// No description provided for @thread_report_stopped.
  ///
  /// In en, this message translates to:
  /// **'{goal} · stopped'**
  String thread_report_stopped(String goal);

  /// No description provided for @thread_report_no_summary.
  ///
  /// In en, this message translates to:
  /// **'The thread returned no summary.'**
  String get thread_report_no_summary;

  /// No description provided for @thread_report_show_full.
  ///
  /// In en, this message translates to:
  /// **'Show full report'**
  String get thread_report_show_full;

  /// No description provided for @thread_report_show_less.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get thread_report_show_less;

  /// No description provided for @thread_open.
  ///
  /// In en, this message translates to:
  /// **'Open thread'**
  String get thread_open;

  /// No description provided for @thread_continue_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Continue {goal}'**
  String thread_continue_dialog_title(String goal);

  /// No description provided for @thread_continue_dialog_hint.
  ///
  /// In en, this message translates to:
  /// **'What should it do next?'**
  String get thread_continue_dialog_hint;

  /// No description provided for @thread_update_title.
  ///
  /// In en, this message translates to:
  /// **'{goal} · update'**
  String thread_update_title(String goal);

  /// No description provided for @thread_question_title.
  ///
  /// In en, this message translates to:
  /// **'{goal} asks'**
  String thread_question_title(String goal);

  /// No description provided for @thread_updates_merged.
  ///
  /// In en, this message translates to:
  /// **'{count} updates merged'**
  String thread_updates_merged(int count);

  /// No description provided for @thread_reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get thread_reply;

  /// No description provided for @thread_let_coordinator_decide.
  ///
  /// In en, this message translates to:
  /// **'Let coordinator decide'**
  String get thread_let_coordinator_decide;

  /// No description provided for @thread_reply_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Reply to {goal}'**
  String thread_reply_dialog_title(String goal);

  /// No description provided for @thread_reply_hint.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get thread_reply_hint;

  /// No description provided for @thread_question_answered_by_you.
  ///
  /// In en, this message translates to:
  /// **'You answered: {answer}'**
  String thread_question_answered_by_you(String answer);

  /// No description provided for @thread_question_answered_by_coordinator.
  ///
  /// In en, this message translates to:
  /// **'The coordinator answered: {answer}'**
  String thread_question_answered_by_coordinator(String answer);

  /// No description provided for @thread_question_answered.
  ///
  /// In en, this message translates to:
  /// **'Answered.'**
  String get thread_question_answered;

  /// No description provided for @thread_question_answered_coordinator_plain.
  ///
  /// In en, this message translates to:
  /// **'The coordinator answered.'**
  String get thread_question_answered_coordinator_plain;

  /// No description provided for @thread_question_deciding.
  ///
  /// In en, this message translates to:
  /// **'Asked the coordinator to decide…'**
  String get thread_question_deciding;

  /// No description provided for @thread_question_expired.
  ///
  /// In en, this message translates to:
  /// **'Expired without an answer. The thread carried on.'**
  String get thread_question_expired;

  /// No description provided for @thread_question_cancelled.
  ///
  /// In en, this message translates to:
  /// **'The thread stopped waiting.'**
  String get thread_question_cancelled;

  /// No description provided for @thread_question_closed.
  ///
  /// In en, this message translates to:
  /// **'No longer waiting for an answer.'**
  String get thread_question_closed;

  /// No description provided for @thread_reply_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the reply: {error}'**
  String thread_reply_failed(String error);

  /// No description provided for @coordinator_mode.
  ///
  /// In en, this message translates to:
  /// **'Coordinator mode'**
  String get coordinator_mode;

  /// No description provided for @coordinator_mode_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Hand long work to threads'**
  String get coordinator_mode_subtitle;

  /// No description provided for @coordinator_mode_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The gateway must be updated'**
  String get coordinator_mode_unavailable;

  /// No description provided for @coordinator_default_new_chats.
  ///
  /// In en, this message translates to:
  /// **'New chats use coordinator mode'**
  String get coordinator_default_new_chats;

  /// No description provided for @coordinator_default_new_chats_subtitle.
  ///
  /// In en, this message translates to:
  /// **'The main chat hands longer work to background threads.'**
  String get coordinator_default_new_chats_subtitle;

  /// No description provided for @coordinator_mode_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change coordinator mode: {error}'**
  String coordinator_mode_failed(String error);

  /// No description provided for @approval_from_thread.
  ///
  /// In en, this message translates to:
  /// **'From thread: {goal}'**
  String approval_from_thread(String goal);

  /// No description provided for @thread_notification_finished_title.
  ///
  /// In en, this message translates to:
  /// **'Thread finished'**
  String get thread_notification_finished_title;

  /// No description provided for @thread_notification_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Thread failed'**
  String get thread_notification_failed_title;

  /// No description provided for @thread_notification_question_title.
  ///
  /// In en, this message translates to:
  /// **'A thread needs you'**
  String get thread_notification_question_title;

  /// No description provided for @thread_notification_private_finished.
  ///
  /// In en, this message translates to:
  /// **'A thread finished.'**
  String get thread_notification_private_finished;

  /// No description provided for @thread_notification_private_attention.
  ///
  /// In en, this message translates to:
  /// **'A thread needs your attention.'**
  String get thread_notification_private_attention;

  /// No description provided for @notification_hide_content.
  ///
  /// In en, this message translates to:
  /// **'Hide content in notifications'**
  String get notification_hide_content;

  /// No description provided for @notification_hide_content_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Thread notifications only say that a thread finished or needs attention.'**
  String get notification_hide_content_subtitle;

  /// No description provided for @surfaces_setting_title.
  ///
  /// In en, this message translates to:
  /// **'Let Hermes show interactive cards'**
  String get surfaces_setting_title;

  /// No description provided for @surfaces_setting_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Answers can arrive as cards with controls. Applies from the next connection.'**
  String get surfaces_setting_subtitle;

  /// No description provided for @surface_untitled.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get surface_untitled;

  /// No description provided for @surface_status_streaming.
  ///
  /// In en, this message translates to:
  /// **'Hermes is drawing this card…'**
  String get surface_status_streaming;

  /// No description provided for @surface_stream_drawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing…'**
  String get surface_stream_drawing;

  /// No description provided for @surface_stream_drawing_controls.
  ///
  /// In en, this message translates to:
  /// **'Drawing… buttons work when the card is finished'**
  String get surface_stream_drawing_controls;

  /// No description provided for @surface_stream_arriving.
  ///
  /// In en, this message translates to:
  /// **'Card arriving'**
  String get surface_stream_arriving;

  /// No description provided for @surface_stream_ready.
  ///
  /// In en, this message translates to:
  /// **'{title}, card ready'**
  String surface_stream_ready(Object title);

  /// No description provided for @surface_stream_failed.
  ///
  /// In en, this message translates to:
  /// **'The card couldn\'t be finished.'**
  String get surface_stream_failed;

  /// No description provided for @surface_status_waiting.
  ///
  /// In en, this message translates to:
  /// **'Hermes is waiting for your answer'**
  String get surface_status_waiting;

  /// No description provided for @surface_status_answered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get surface_status_answered;

  /// No description provided for @surface_status_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading card…'**
  String get surface_status_loading;

  /// No description provided for @surface_note_unsupported.
  ///
  /// In en, this message translates to:
  /// **'Showing text: this app can\'t draw this card yet.'**
  String get surface_note_unsupported;

  /// One line under a reply a local model gave: its cards were refused, so it answered in text only (surface-guardrails-and-baseline).
  ///
  /// In en, this message translates to:
  /// **'Answered by a local model, text only'**
  String get text_only_turn_mark;

  /// No description provided for @surface_note_failed.
  ///
  /// In en, this message translates to:
  /// **'Showing text: this card couldn\'t be drawn.'**
  String get surface_note_failed;

  /// No description provided for @surface_note_removed.
  ///
  /// In en, this message translates to:
  /// **'This card was removed.'**
  String get surface_note_removed;

  /// No description provided for @surface_note_error.
  ///
  /// In en, this message translates to:
  /// **'Hermes couldn\'t finish this card.'**
  String get surface_note_error;

  /// No description provided for @surface_note_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Showing text: the card couldn\'t be loaded.'**
  String get surface_note_unavailable;

  /// No description provided for @surface_action_failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t go through. Try again.'**
  String get surface_action_failed;

  /// No description provided for @surface_action_busy.
  ///
  /// In en, this message translates to:
  /// **'Hermes is busy. Try again in a moment.'**
  String get surface_action_busy;

  /// No description provided for @surface_action_stale.
  ///
  /// In en, this message translates to:
  /// **'This card changed. Showing the latest version.'**
  String get surface_action_stale;

  /// No description provided for @surface_action_closed.
  ///
  /// In en, this message translates to:
  /// **'This card no longer takes actions.'**
  String get surface_action_closed;

  /// No description provided for @surface_action_sent.
  ///
  /// In en, this message translates to:
  /// **'Sent to Hermes'**
  String get surface_action_sent;

  /// One line on a card whose local edits from before the app was recreated were dropped because the agent sent a newer revision (transcript-placement-and-streaming 8.3).
  ///
  /// In en, this message translates to:
  /// **'Your earlier change wasn\'t kept. The card has changed since.'**
  String get surface_local_change_not_kept;

  /// Shown on an HTML artifact card when its static poster could not be captured; expanding still opens the live view (transcript-placement-and-streaming P1, 8.5).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make a preview of this page.'**
  String get artifact_poster_capture_failed;

  /// No description provided for @surface_a11y_status_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get surface_a11y_status_ok;

  /// No description provided for @surface_a11y_status_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get surface_a11y_status_warning;

  /// No description provided for @surface_a11y_status_error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get surface_a11y_status_error;

  /// No description provided for @surface_a11y_status_info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get surface_a11y_status_info;

  /// No description provided for @surface_a11y_status_pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get surface_a11y_status_pending;

  /// No description provided for @surface_a11y_status_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get surface_a11y_status_running;

  /// No description provided for @surface_a11y_trend_up.
  ///
  /// In en, this message translates to:
  /// **'up'**
  String get surface_a11y_trend_up;

  /// No description provided for @surface_a11y_trend_down.
  ///
  /// In en, this message translates to:
  /// **'down'**
  String get surface_a11y_trend_down;

  /// No description provided for @surface_a11y_trend_flat.
  ///
  /// In en, this message translates to:
  /// **'no change'**
  String get surface_a11y_trend_flat;

  /// No description provided for @surface_a11y_progress_unknown.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get surface_a11y_progress_unknown;

  /// No description provided for @surface_expand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get surface_expand;

  /// No description provided for @canvas_empty.
  ///
  /// In en, this message translates to:
  /// **'This canvas is empty. Open it to start drawing.'**
  String get canvas_empty;

  /// No description provided for @canvas_elements_count.
  ///
  /// In en, this message translates to:
  /// **'Elements: {count}'**
  String canvas_elements_count(Object count);

  /// No description provided for @canvas_edges_count.
  ///
  /// In en, this message translates to:
  /// **'Links: {count}'**
  String canvas_edges_count(Object count);

  /// No description provided for @canvas_edited.
  ///
  /// In en, this message translates to:
  /// **'Edited {time}'**
  String canvas_edited(Object time);

  /// No description provided for @canvas_preview_partial.
  ///
  /// In en, this message translates to:
  /// **'Not shown in this preview: {count}'**
  String canvas_preview_partial(Object count);

  /// No description provided for @canvas_preview_a11y.
  ///
  /// In en, this message translates to:
  /// **'Canvas preview. {summary}'**
  String canvas_preview_a11y(Object summary);

  /// No description provided for @canvas_card_stale.
  ///
  /// In en, this message translates to:
  /// **'Stale'**
  String get canvas_card_stale;

  /// No description provided for @canvas_card_stale_since.
  ///
  /// In en, this message translates to:
  /// **'Stale · last read {time}'**
  String canvas_card_stale_since(Object time);

  /// No description provided for @canvas_card_never_read.
  ///
  /// In en, this message translates to:
  /// **'Stale · never read'**
  String get canvas_card_never_read;

  /// No description provided for @canvas_status_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get canvas_status_running;

  /// No description provided for @canvas_status_waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get canvas_status_waiting;

  /// No description provided for @canvas_status_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get canvas_status_done;

  /// No description provided for @canvas_status_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get canvas_status_failed;

  /// No description provided for @canvas_status_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get canvas_status_open;

  /// No description provided for @canvas_status_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get canvas_status_closed;

  /// No description provided for @canvas_status_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get canvas_status_unknown;

  /// No description provided for @canvas_mode_edit.
  ///
  /// In en, this message translates to:
  /// **'Editing'**
  String get canvas_mode_edit;

  /// No description provided for @canvas_mode_read.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get canvas_mode_read;

  /// No description provided for @canvas_read_unsupported.
  ///
  /// In en, this message translates to:
  /// **'This gateway can\'t save canvas edits.'**
  String get canvas_read_unsupported;

  /// No description provided for @canvas_read_closed.
  ///
  /// In en, this message translates to:
  /// **'This canvas is closed.'**
  String get canvas_read_closed;

  /// No description provided for @canvas_read_offline.
  ///
  /// In en, this message translates to:
  /// **'Offline. Reconnect to keep editing.'**
  String get canvas_read_offline;

  /// No description provided for @canvas_offline_queued.
  ///
  /// In en, this message translates to:
  /// **'Offline. Your edits will be saved when you reconnect.'**
  String get canvas_offline_queued;

  /// No description provided for @canvas_note_edits_lost.
  ///
  /// In en, this message translates to:
  /// **'Some edits could not be saved. Showing the saved canvas.'**
  String get canvas_note_edits_lost;

  /// No description provided for @canvas_note_refused.
  ///
  /// In en, this message translates to:
  /// **'That edit was refused. Showing the saved canvas.'**
  String get canvas_note_refused;

  /// No description provided for @canvas_note_limit.
  ///
  /// In en, this message translates to:
  /// **'That edit goes over a canvas limit: {limit}.'**
  String canvas_note_limit(Object limit);

  /// No description provided for @canvas_note_action_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This gateway can\'t take that from a canvas yet.'**
  String get canvas_note_action_unavailable;

  /// No description provided for @canvas_note_ref_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that.'**
  String get canvas_note_ref_unavailable;

  /// No description provided for @canvas_note_export_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export the canvas.'**
  String get canvas_note_export_failed;

  /// No description provided for @canvas_note_image_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add that image.'**
  String get canvas_note_image_failed;

  /// No description provided for @canvas_note_dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get canvas_note_dismiss;

  /// No description provided for @canvas_share.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get canvas_share;

  /// No description provided for @canvas_add_image.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get canvas_add_image;

  /// No description provided for @canvas_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The canvas can\'t be shown on this device.'**
  String get canvas_unavailable;

  /// Shown in the workspace when the MockStudio page cannot be loaded on this device; the mock's text fallback follows.
  ///
  /// In en, this message translates to:
  /// **'The Studio can\'t be shown on this device. The mock is described below.'**
  String get mock_studio_unavailable;

  /// No description provided for @canvas_selection_chip.
  ///
  /// In en, this message translates to:
  /// **'About: {label}'**
  String canvas_selection_chip(Object label);

  /// No description provided for @canvas_selection_chip_more.
  ///
  /// In en, this message translates to:
  /// **'About: {label}, +{count}'**
  String canvas_selection_chip_more(Object count, Object label);

  /// No description provided for @canvas_selection_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear canvas selection'**
  String get canvas_selection_clear;

  /// No description provided for @canvas_selection_not_sent.
  ///
  /// In en, this message translates to:
  /// **'This gateway can\'t receive a canvas selection yet. Your message is sent without it.'**
  String get canvas_selection_not_sent;

  /// No description provided for @canvas_ref_last_read.
  ///
  /// In en, this message translates to:
  /// **'Last read {time}'**
  String canvas_ref_last_read(Object time);

  /// No description provided for @canvas_ref_thread.
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get canvas_ref_thread;

  /// No description provided for @canvas_ref_bead.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get canvas_ref_bead;

  /// No description provided for @canvas_ref_session.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get canvas_ref_session;

  /// No description provided for @canvas_ref_artifact.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get canvas_ref_artifact;

  /// No description provided for @canvas_ref_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get canvas_ref_close;

  /// No description provided for @workspace_close.
  ///
  /// In en, this message translates to:
  /// **'Close workspace'**
  String get workspace_close;

  /// No description provided for @workspace_divider_label.
  ///
  /// In en, this message translates to:
  /// **'Resize panes'**
  String get workspace_divider_label;

  /// No description provided for @surface_action_chose.
  ///
  /// In en, this message translates to:
  /// **'You chose: {choice}'**
  String surface_action_chose(Object choice);

  /// No description provided for @surface_image_load.
  ///
  /// In en, this message translates to:
  /// **'Load image'**
  String get surface_image_load;

  /// No description provided for @surface_image_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get surface_image_placeholder;

  /// No description provided for @surface_table_yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get surface_table_yes;

  /// No description provided for @surface_table_no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get surface_table_no;

  /// No description provided for @surface_a11y_table.
  ///
  /// In en, this message translates to:
  /// **'Table, {rows} rows. Columns: {columns}'**
  String surface_a11y_table(Object columns, Object rows);

  /// No description provided for @surface_a11y_latest.
  ///
  /// In en, this message translates to:
  /// **'latest {value}'**
  String surface_a11y_latest(Object value);

  /// No description provided for @surface_a11y_range.
  ///
  /// In en, this message translates to:
  /// **'{count} values from {low} to {high}'**
  String surface_a11y_range(Object count, Object high, Object low);

  /// No description provided for @surface_a11y_values.
  ///
  /// In en, this message translates to:
  /// **'Values: {values}'**
  String surface_a11y_values(Object values);

  /// No description provided for @surface_source_not_stated.
  ///
  /// In en, this message translates to:
  /// **'Source not stated'**
  String get surface_source_not_stated;

  /// No description provided for @surface_provenance_estimate.
  ///
  /// In en, this message translates to:
  /// **'estimate'**
  String get surface_provenance_estimate;

  /// No description provided for @surface_provenance_illustration.
  ///
  /// In en, this message translates to:
  /// **'illustration'**
  String get surface_provenance_illustration;

  /// No description provided for @surface_a11y_estimated.
  ///
  /// In en, this message translates to:
  /// **'estimated'**
  String get surface_a11y_estimated;

  /// No description provided for @surface_a11y_illustrative.
  ///
  /// In en, this message translates to:
  /// **'illustrative'**
  String get surface_a11y_illustrative;

  /// Read after a chart series whose values carry a confidence interval. level is a percentage, e.g. 90%.
  ///
  /// In en, this message translates to:
  /// **'{level} interval'**
  String surface_a11y_interval_level(String level);

  /// No description provided for @surface_a11y_interval.
  ///
  /// In en, this message translates to:
  /// **'with an interval'**
  String get surface_a11y_interval;

  /// Read after a chart point whose value carries an interval: the interval's low and high bounds, already formatted as numbers.
  ///
  /// In en, this message translates to:
  /// **'interval {lo} to {hi}'**
  String surface_a11y_interval_bounds(String lo, String hi);

  /// One line under a chart drawn as a table because it could not be drawn as a chart. reason is one of the surface_chart_unfit_* strings.
  ///
  /// In en, this message translates to:
  /// **'Shown as a table: {reason}'**
  String surface_chart_table_note(String reason);

  /// No description provided for @surface_chart_table_x.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get surface_chart_table_x;

  /// No description provided for @surface_chart_table_value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get surface_chart_table_value;

  /// Why a pie chart is shown as a table. count is above 12.
  ///
  /// In en, this message translates to:
  /// **'{count} slices are more than a pie can show'**
  String surface_chart_unfit_slices(int count);

  /// No description provided for @surface_chart_unfit_mixed_x.
  ///
  /// In en, this message translates to:
  /// **'its x values mix numbers and text'**
  String get surface_chart_unfit_mixed_x;

  /// No description provided for @surface_chart_unfit_values.
  ///
  /// In en, this message translates to:
  /// **'some values are not numbers'**
  String get surface_chart_unfit_values;

  /// No description provided for @surface_chart_unfit_points.
  ///
  /// In en, this message translates to:
  /// **'it has more points than a chart can draw'**
  String get surface_chart_unfit_points;

  /// No description provided for @surface_chart_unfit_failed.
  ///
  /// In en, this message translates to:
  /// **'the chart could not be drawn'**
  String get surface_chart_unfit_failed;

  /// No description provided for @kanban_board_summary_as_of_fixture.
  ///
  /// In en, this message translates to:
  /// **'sample'**
  String get kanban_board_summary_as_of_fixture;

  /// No description provided for @surface_a11y_diagram_nodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes: {nodes}'**
  String surface_a11y_diagram_nodes(Object nodes);

  /// No description provided for @surface_a11y_diagram_edges.
  ///
  /// In en, this message translates to:
  /// **'Connections: {edges}'**
  String surface_a11y_diagram_edges(Object edges);

  /// No description provided for @surface_a11y_diagram_edge.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String surface_a11y_diagram_edge(Object from, Object to);

  /// No description provided for @surface_a11y_diagram_group.
  ///
  /// In en, this message translates to:
  /// **'Group {name}: {members}'**
  String surface_a11y_diagram_group(Object members, Object name);

  /// No description provided for @surface_diagram_expand.
  ///
  /// In en, this message translates to:
  /// **'Expand diagram'**
  String get surface_diagram_expand;

  /// On the card that stands for a Diagram over 40 nodes: how many nodes it has (hermes-catalog-v1-1 C3-D8).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} node} other{{count} nodes}}'**
  String surface_diagram_poster_nodes(int count);

  /// No description provided for @surface_diagram_open_in_canvas.
  ///
  /// In en, this message translates to:
  /// **'Open in canvas'**
  String get surface_diagram_open_in_canvas;

  /// No description provided for @surface_diagram_canvas_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This connection can\'t open canvases.'**
  String get surface_diagram_canvas_unavailable;

  /// No description provided for @surface_diagram_canvas_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the canvas.'**
  String get surface_diagram_canvas_failed;

  /// On the card that stands for a Diagram over 40 nodes: how many of its edges do not fit in the canvas it opens (500 elements or 256 KiB) and are left out (hermes-catalog-v1-1 C3-D8).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} connection doesn\'t fit in the canvas and is left out.} other{{count} connections don\'t fit in the canvas and are left out.}}'**
  String surface_diagram_edges_left_out(int count);

  /// Under a Sequence on a phone that shows only its first four actors: how many more the expanded view shows (hermes-catalog-v1-1 C3-D7).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} more actor} other{{count} more actors}}'**
  String surface_sequence_more_actors(int count);

  /// Tooltip of the button that opens a Sequence with every actor and full labels.
  ///
  /// In en, this message translates to:
  /// **'Show all actors'**
  String get surface_sequence_expand;

  /// Screen reader: the actors of a Sequence, in order, comma-separated.
  ///
  /// In en, this message translates to:
  /// **'Actors: {actors}'**
  String surface_a11y_sequence_actors(String actors);

  /// Screen reader: one Sequence message that waits for an answer. index is its position.
  ///
  /// In en, this message translates to:
  /// **'{index}. {from} to {to}: {label}'**
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  );

  /// Screen reader: one Sequence message sent without waiting.
  ///
  /// In en, this message translates to:
  /// **'{index}. {from} to {to}, without waiting: {label}'**
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  );

  /// Screen reader: one Sequence message that answers an earlier one.
  ///
  /// In en, this message translates to:
  /// **'{index}. {from} replies to {to}: {label}'**
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  );

  /// Screen reader: one Sequence message an actor sends to itself.
  ///
  /// In en, this message translates to:
  /// **'{index}. {from}, to itself: {label}'**
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  );

  /// Tooltip of the button under a Diagram or Sequence walkthrough that shows the previous step (hermes-catalog-v1-1 C3-D6).
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get surface_frames_previous;

  /// Tooltip of the button under a Diagram or Sequence walkthrough that shows the next step.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get surface_frames_next;

  /// The walkthrough step shown, as position over count, e.g. "2 / 5".
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String surface_frames_position(int current, int total);

  /// Screen reader, announced when a walkthrough step changes: its position, the step count and its note.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}: {note}'**
  String surface_a11y_frames_step(int current, int total, String note);

  /// Heading of the numbered list of every walkthrough note, shown under reduced motion or with a screen reader.
  ///
  /// In en, this message translates to:
  /// **'All steps'**
  String get surface_frames_list;

  /// One line of the numbered list of walkthrough notes.
  ///
  /// In en, this message translates to:
  /// **'{index}. {note}'**
  String surface_frames_list_item(int index, String note);

  /// No description provided for @surface_recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get surface_recommended;

  /// No description provided for @surface_choose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get surface_choose;

  /// No description provided for @surface_a11y_choose.
  ///
  /// In en, this message translates to:
  /// **'Choose {option}'**
  String surface_a11y_choose(Object option);

  /// No description provided for @surface_a11y_file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get surface_a11y_file;

  /// No description provided for @surface_a11y_file_image.
  ///
  /// In en, this message translates to:
  /// **'Image file'**
  String get surface_a11y_file_image;

  /// No description provided for @surface_a11y_file_artifact.
  ///
  /// In en, this message translates to:
  /// **'Artifact'**
  String get surface_a11y_file_artifact;

  /// No description provided for @surface_form_closed_interrupted.
  ///
  /// In en, this message translates to:
  /// **'This form was closed: the turn was stopped.'**
  String get surface_form_closed_interrupted;

  /// No description provided for @surface_form_closed_timeout.
  ///
  /// In en, this message translates to:
  /// **'This form was closed: it wasn\'t answered in time.'**
  String get surface_form_closed_timeout;

  /// No description provided for @surface_answer_receipt.
  ///
  /// In en, this message translates to:
  /// **'Your answer: {answer}'**
  String surface_answer_receipt(Object answer);

  /// Chip under a card Hermes drew from an MCP tool result. source is the server's display name, e.g. Fastmail.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String surface_source_mcp(String source);

  /// No description provided for @surface_inspector_setting_title.
  ///
  /// In en, this message translates to:
  /// **'Surface inspector'**
  String get surface_inspector_setting_title;

  /// No description provided for @surface_inspector_setting_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Long-press an interactive card to see its ID, revision and payload. For debugging.'**
  String get surface_inspector_setting_subtitle;

  /// No description provided for @surface_inspector_title.
  ///
  /// In en, this message translates to:
  /// **'Card details'**
  String get surface_inspector_title;

  /// No description provided for @surface_inspector_id.
  ///
  /// In en, this message translates to:
  /// **'Surface ID'**
  String get surface_inspector_id;

  /// No description provided for @surface_inspector_name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get surface_inspector_name;

  /// No description provided for @surface_inspector_renderer.
  ///
  /// In en, this message translates to:
  /// **'Renderer'**
  String get surface_inspector_renderer;

  /// No description provided for @surface_inspector_catalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get surface_inspector_catalog;

  /// No description provided for @surface_inspector_revision.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get surface_inspector_revision;

  /// No description provided for @surface_inspector_status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get surface_inspector_status;

  /// No description provided for @surface_inspector_validation.
  ///
  /// In en, this message translates to:
  /// **'Validation'**
  String get surface_inspector_validation;

  /// No description provided for @surface_inspector_valid.
  ///
  /// In en, this message translates to:
  /// **'Valid: drawn'**
  String get surface_inspector_valid;

  /// No description provided for @surface_inspector_fallback.
  ///
  /// In en, this message translates to:
  /// **'Showing fallback ({reason})'**
  String surface_inspector_fallback(Object reason);

  /// No description provided for @surface_inspector_payload.
  ///
  /// In en, this message translates to:
  /// **'Payload (JSON)'**
  String get surface_inspector_payload;

  /// No description provided for @surface_inspector_no_payload.
  ///
  /// In en, this message translates to:
  /// **'No payload is held for this card.'**
  String get surface_inspector_no_payload;

  /// No description provided for @surface_inspector_fallback_text.
  ///
  /// In en, this message translates to:
  /// **'Fallback text'**
  String get surface_inspector_fallback_text;

  /// No description provided for @surface_inspector_show_fallback.
  ///
  /// In en, this message translates to:
  /// **'Show fallback'**
  String get surface_inspector_show_fallback;

  /// No description provided for @surface_inspector_hide_fallback.
  ///
  /// In en, this message translates to:
  /// **'Hide fallback'**
  String get surface_inspector_hide_fallback;

  /// No description provided for @surface_inspector_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get surface_inspector_copy;

  /// No description provided for @surface_inspector_copied.
  ///
  /// In en, this message translates to:
  /// **'JSON copied'**
  String get surface_inspector_copied;

  /// No description provided for @surface_list_more.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String surface_list_more(Object count);

  /// No description provided for @surface_form_closed.
  ///
  /// In en, this message translates to:
  /// **'This form was closed without an answer.'**
  String get surface_form_closed;

  /// No description provided for @canvas_note_ref_stale.
  ///
  /// In en, this message translates to:
  /// **'Hermes couldn\'t read what this card points to, so there\'s nothing to open.'**
  String get canvas_note_ref_stale;

  /// No description provided for @canvas_note_action_sent.
  ///
  /// In en, this message translates to:
  /// **'Sent to Hermes. The reply is in the chat.'**
  String get canvas_note_action_sent;

  /// No description provided for @canvas_note_action_failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t go through. Try again.'**
  String get canvas_note_action_failed;

  /// No description provided for @canvas_stopped.
  ///
  /// In en, this message translates to:
  /// **'The canvas stopped. Nothing is lost: reload it to keep working.'**
  String get canvas_stopped;

  /// No description provided for @canvas_reload.
  ///
  /// In en, this message translates to:
  /// **'Reload canvas'**
  String get canvas_reload;

  /// No description provided for @canvas_ask_selection.
  ///
  /// In en, this message translates to:
  /// **'Ask about selection'**
  String get canvas_ask_selection;

  /// No description provided for @canvas_open_ref_title.
  ///
  /// In en, this message translates to:
  /// **'Open this?'**
  String get canvas_open_ref_title;

  /// No description provided for @canvas_open_ref_untitled.
  ///
  /// In en, this message translates to:
  /// **'Hermes read no title for it.'**
  String get canvas_open_ref_untitled;

  /// No description provided for @canvas_open_ref_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get canvas_open_ref_open;

  /// No description provided for @canvas_open_ref_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get canvas_open_ref_cancel;

  /// No description provided for @canvas_new.
  ///
  /// In en, this message translates to:
  /// **'New canvas'**
  String get canvas_new;

  /// No description provided for @canvas_new_title_label.
  ///
  /// In en, this message translates to:
  /// **'Canvas title'**
  String get canvas_new_title_label;

  /// No description provided for @canvas_new_create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get canvas_new_create;

  /// No description provided for @canvas_new_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the canvas.'**
  String get canvas_new_failed;

  /// No description provided for @project_folder_label.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get project_folder_label;

  /// No description provided for @project_folder_new_default.
  ///
  /// In en, this message translates to:
  /// **'New folder (created for you)'**
  String get project_folder_new_default;

  /// No description provided for @project_folder_use_existing.
  ///
  /// In en, this message translates to:
  /// **'Use an existing folder'**
  String get project_folder_use_existing;

  /// No description provided for @project_folder_clear.
  ///
  /// In en, this message translates to:
  /// **'Use a new folder instead'**
  String get project_folder_clear;

  /// No description provided for @folder_picker_title.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get folder_picker_title;

  /// No description provided for @folder_picker_use_this.
  ///
  /// In en, this message translates to:
  /// **'Use this folder'**
  String get folder_picker_use_this;

  /// No description provided for @folder_picker_up.
  ///
  /// In en, this message translates to:
  /// **'Up one level'**
  String get folder_picker_up;

  /// No description provided for @folder_picker_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No folders here'**
  String get folder_picker_empty_title;

  /// No description provided for @folder_picker_empty_message.
  ///
  /// In en, this message translates to:
  /// **'This folder has no subfolders. You can still use it.'**
  String get folder_picker_empty_message;

  /// No description provided for @folder_picker_error_title.
  ///
  /// In en, this message translates to:
  /// **'Could not load folders'**
  String get folder_picker_error_title;

  /// No description provided for @project_created_folder_not_attached.
  ///
  /// In en, this message translates to:
  /// **'Project created, but the folder could not be attached: {error}'**
  String project_created_folder_not_attached(Object error);

  /// No description provided for @model_and_effort.
  ///
  /// In en, this message translates to:
  /// **'Model and effort'**
  String get model_and_effort;

  /// No description provided for @search_models_count.
  ///
  /// In en, this message translates to:
  /// **'Search {count} models'**
  String search_models_count(Object count);

  /// No description provided for @model_default_badge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get model_default_badge;

  /// No description provided for @no_models_match_query.
  ///
  /// In en, this message translates to:
  /// **'No models match “{query}”'**
  String no_models_match_query(Object query);

  /// No description provided for @no_models_match_filters.
  ///
  /// In en, this message translates to:
  /// **'No models match these filters'**
  String get no_models_match_filters;

  /// No description provided for @clear_filters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clear_filters;

  /// No description provided for @recent_and_default.
  ///
  /// In en, this message translates to:
  /// **'Recent & default'**
  String get recent_and_default;

  /// No description provided for @project_filter_chats.
  ///
  /// In en, this message translates to:
  /// **'Filter chats'**
  String get project_filter_chats;

  /// No description provided for @project_show_all.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get project_show_all;

  /// No description provided for @project_close_search.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get project_close_search;

  /// No description provided for @project_no_filtered_chats.
  ///
  /// In en, this message translates to:
  /// **'No chats in this filter'**
  String get project_no_filtered_chats;

  /// No description provided for @project_no_filtered_chats_message.
  ///
  /// In en, this message translates to:
  /// **'Choose another filter.'**
  String get project_no_filtered_chats_message;

  /// No description provided for @project_no_reported_subfolders.
  ///
  /// In en, this message translates to:
  /// **'No reported subfolders'**
  String get project_no_reported_subfolders;

  /// No description provided for @project_no_reported_subfolders_message.
  ///
  /// In en, this message translates to:
  /// **'Files shows the folder paths the gateway reports, not the contents of the host filesystem.'**
  String get project_no_reported_subfolders_message;

  /// No description provided for @process_complete_kind.
  ///
  /// In en, this message translates to:
  /// **'Background process'**
  String get process_complete_kind;

  /// No description provided for @process_complete_fallback.
  ///
  /// In en, this message translates to:
  /// **'Background process finished'**
  String get process_complete_fallback;

  /// No description provided for @process_complete_report.
  ///
  /// In en, this message translates to:
  /// **'Report sent to Hermes'**
  String get process_complete_report;

  /// No description provided for @process_complete_report_empty.
  ///
  /// In en, this message translates to:
  /// **'No report text was stored'**
  String get process_complete_report_empty;

  /// Accessible label of a photo thumbnail the user attached; tapping opens the uncropped image.
  ///
  /// In en, this message translates to:
  /// **'Open image'**
  String get user_image_open;

  /// No description provided for @reply_branch_new_chat.
  ///
  /// In en, this message translates to:
  /// **'Branch in new chat'**
  String get reply_branch_new_chat;

  /// No description provided for @reply_branch_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This gateway cannot branch from a specific reply yet'**
  String get reply_branch_unavailable;

  /// Branch in new chat was pressed on a reply that has no stored message id yet
  ///
  /// In en, this message translates to:
  /// **'This reply is still being saved. Try again in a moment.'**
  String get reply_branch_not_saved;

  /// The gateway refused the selected reply as a branch point
  ///
  /// In en, this message translates to:
  /// **'This reply can\'t start a branch'**
  String get reply_branch_refused;

  /// A branch request ended without a confirmed result (timeout, lost connection or still in progress); tapping Branch again reuses the same request
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm the branch. Tap Branch in new chat again to open it.'**
  String get reply_branch_uncertain;

  /// No description provided for @reply_to_message.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply_to_message;

  /// No description provided for @reply_quote_label.
  ///
  /// In en, this message translates to:
  /// **'Replying to Hermes'**
  String get reply_quote_label;

  /// No description provided for @reply_quote_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove quote'**
  String get reply_quote_remove;

  /// Header of the card where Hermes asks to install or connect an MCP server, plugin or skill
  ///
  /// In en, this message translates to:
  /// **'Connection request'**
  String get connection_card_title;

  /// No description provided for @connection_card_install.
  ///
  /// In en, this message translates to:
  /// **'Install {name}?'**
  String connection_card_install(String name);

  /// No description provided for @connection_card_enable.
  ///
  /// In en, this message translates to:
  /// **'Enable {name}?'**
  String connection_card_enable(String name);

  /// No description provided for @connection_card_connect.
  ///
  /// In en, this message translates to:
  /// **'Connect {name}'**
  String connection_card_connect(String name);

  /// No description provided for @connection_kind_mcp.
  ///
  /// In en, this message translates to:
  /// **'MCP server'**
  String get connection_kind_mcp;

  /// No description provided for @connection_kind_plugin.
  ///
  /// In en, this message translates to:
  /// **'Plugin'**
  String get connection_kind_plugin;

  /// No description provided for @connection_kind_skill.
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get connection_kind_skill;

  /// No description provided for @connection_kind_connector.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get connection_kind_connector;

  /// No description provided for @connection_runs.
  ///
  /// In en, this message translates to:
  /// **'Runs: {command}'**
  String connection_runs(String command);

  /// No description provided for @connection_contacts.
  ///
  /// In en, this message translates to:
  /// **'Connects to: {url}'**
  String connection_contacts(String url);

  /// No description provided for @connection_source.
  ///
  /// In en, this message translates to:
  /// **'Source: {repo}'**
  String connection_source(String repo);

  /// No description provided for @connection_state_pending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your answer'**
  String get connection_state_pending;

  /// No description provided for @connection_state_initiated.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get connection_state_initiated;

  /// No description provided for @connection_state_connected.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get connection_state_connected;

  /// No description provided for @connection_state_skipped.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get connection_state_skipped;

  /// No description provided for @connection_state_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get connection_state_failed;

  /// No description provided for @connection_state_expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get connection_state_expired;

  /// No description provided for @connection_approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get connection_approve;

  /// No description provided for @connection_decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get connection_decline;

  /// No description provided for @connection_approve_semantics.
  ///
  /// In en, this message translates to:
  /// **'Approve {name}'**
  String connection_approve_semantics(String name);

  /// No description provided for @connection_decline_semantics.
  ///
  /// In en, this message translates to:
  /// **'Decline {name}'**
  String connection_decline_semantics(String name);

  /// No description provided for @connection_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue without connecting'**
  String get connection_continue;

  /// No description provided for @connection_unsupported_credentials.
  ///
  /// In en, this message translates to:
  /// **'This needs credentials, which Android does not collect. Finish it on the desktop, or decline here.'**
  String get connection_unsupported_credentials;

  /// No description provided for @connection_unsupported_sign_in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in for this continues on the desktop. You can decline it here.'**
  String get connection_unsupported_sign_in;

  /// No description provided for @connection_unsupported_unknown.
  ///
  /// In en, this message translates to:
  /// **'Android cannot approve this kind of request. You can decline it here.'**
  String get connection_unsupported_unknown;

  /// No description provided for @connection_directory_unsupported.
  ///
  /// In en, this message translates to:
  /// **'The connections directory is not available on Android.'**
  String get connection_directory_unsupported;

  /// No description provided for @connection_deadline.
  ///
  /// In en, this message translates to:
  /// **'Answer within {minutes} min'**
  String connection_deadline(int minutes);

  /// No description provided for @connection_timed_out.
  ///
  /// In en, this message translates to:
  /// **'Timed out. Ask Hermes again to retry.'**
  String get connection_timed_out;

  /// No description provided for @connection_settled.
  ///
  /// In en, this message translates to:
  /// **'Request finished'**
  String get connection_settled;

  /// No description provided for @connection_closed.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer open.'**
  String get connection_closed;

  /// No description provided for @connection_sending.
  ///
  /// In en, this message translates to:
  /// **'Sending your answer…'**
  String get connection_sending;

  /// No description provided for @connection_respond_failed.
  ///
  /// In en, this message translates to:
  /// **'Your answer was not delivered: {error}'**
  String connection_respond_failed(String error);

  /// No description provided for @connection_answered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get connection_answered;

  /// No description provided for @connection_waiting_gateway.
  ///
  /// In en, this message translates to:
  /// **'Not answerable here until the gateway resends it'**
  String get connection_waiting_gateway;

  /// No description provided for @connection_state_unknown.
  ///
  /// In en, this message translates to:
  /// **'Result not received'**
  String get connection_state_unknown;

  /// No description provided for @connection_outcome_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get connection_outcome_approved;

  /// No description provided for @connection_outcome_declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get connection_outcome_declined;

  /// No description provided for @connection_outcome_continued.
  ///
  /// In en, this message translates to:
  /// **'Continued'**
  String get connection_outcome_continued;

  /// No description provided for @connection_outcome_timed_out.
  ///
  /// In en, this message translates to:
  /// **'Timed out'**
  String get connection_outcome_timed_out;

  /// No description provided for @connection_outcome_closed.
  ///
  /// In en, this message translates to:
  /// **'No longer open'**
  String get connection_outcome_closed;

  /// No description provided for @connection_outcome_unanswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get connection_outcome_unanswered;

  /// No description provided for @connection_outcome_elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Not answered here'**
  String get connection_outcome_elsewhere;

  /// No description provided for @connection_outcome_semantics.
  ///
  /// In en, this message translates to:
  /// **'{outcome}: {request}'**
  String connection_outcome_semantics(String outcome, String request);

  /// No description provided for @approval_card_tool_terminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get approval_card_tool_terminal;

  /// No description provided for @approval_card_title.
  ///
  /// In en, this message translates to:
  /// **'Allow this command?'**
  String get approval_card_title;

  /// No description provided for @approval_card_title_action.
  ///
  /// In en, this message translates to:
  /// **'Allow this action?'**
  String get approval_card_title_action;

  /// No description provided for @approval_outcome_once.
  ///
  /// In en, this message translates to:
  /// **'Approved once'**
  String get approval_outcome_once;

  /// No description provided for @approval_outcome_session.
  ///
  /// In en, this message translates to:
  /// **'Approved for this session'**
  String get approval_outcome_session;

  /// No description provided for @approval_outcome_always.
  ///
  /// In en, this message translates to:
  /// **'Always allowed'**
  String get approval_outcome_always;

  /// No description provided for @approval_outcome_deny.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get approval_outcome_deny;

  /// No description provided for @approval_outcome_expired.
  ///
  /// In en, this message translates to:
  /// **'Expired — not approved'**
  String get approval_outcome_expired;

  /// No description provided for @approval_outcome_withdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn — not approved'**
  String get approval_outcome_withdrawn;

  /// Approval card outcome when another device or client answered the request; this device does not know which choice was made.
  ///
  /// In en, this message translates to:
  /// **'Answered elsewhere — choice not known here'**
  String get approval_outcome_resolved;

  /// Approval card outcome when the request ended in a way this device cannot read; never implies approved or not approved.
  ///
  /// In en, this message translates to:
  /// **'Ended — outcome unknown here'**
  String get approval_outcome_unknown;

  /// No description provided for @approval_card_inactive.
  ///
  /// In en, this message translates to:
  /// **'Not active here — no answer sent'**
  String get approval_card_inactive;

  /// No description provided for @approval_card_lines.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line} other{{count} lines}}'**
  String approval_card_lines(int count);

  /// No description provided for @approval_card_code_not_kept.
  ///
  /// In en, this message translates to:
  /// **'The code is not kept on this device'**
  String get approval_card_code_not_kept;

  /// No description provided for @approval_card_card_only.
  ///
  /// In en, this message translates to:
  /// **'Only a tap on this card answers it'**
  String get approval_card_card_only;

  /// No description provided for @approval_card_expires_at.
  ///
  /// In en, this message translates to:
  /// **'Expires {time}'**
  String approval_card_expires_at(String time);

  /// No description provided for @approval_card_reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting — Hermes is still waiting, nothing was sent'**
  String get approval_card_reconnecting;

  /// No description provided for @pending_approvals_title.
  ///
  /// In en, this message translates to:
  /// **'Pending approvals'**
  String get pending_approvals_title;

  /// No description provided for @pending_approvals_waiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 approval waiting} other{{count} approvals waiting}}'**
  String pending_approvals_waiting(int count);

  /// No description provided for @pending_approvals_reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get pending_approvals_reconnecting;

  /// No description provided for @pending_approvals_empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting for approval'**
  String get pending_approvals_empty;

  /// No description provided for @pending_approvals_review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get pending_approvals_review;

  /// No description provided for @context_window_title.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get context_window_title;

  /// No description provided for @context_window_about_left.
  ///
  /// In en, this message translates to:
  /// **'About {percent}% left'**
  String context_window_about_left(int percent);

  /// No description provided for @context_window_low_about_left.
  ///
  /// In en, this message translates to:
  /// **'Low · about {percent}% left'**
  String context_window_low_about_left(int percent);

  /// No description provided for @context_window_summarizing.
  ///
  /// In en, this message translates to:
  /// **'Summarizing now'**
  String get context_window_summarizing;

  /// No description provided for @context_window_not_reported.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get context_window_not_reported;

  /// No description provided for @context_window_room_left.
  ///
  /// In en, this message translates to:
  /// **'Room left in this chat\'s model window'**
  String get context_window_room_left;

  /// No description provided for @context_window_estimated_room_left.
  ///
  /// In en, this message translates to:
  /// **'Estimated room left in this chat\'s model window'**
  String get context_window_estimated_room_left;

  /// No description provided for @context_window_summarizing_detail.
  ///
  /// In en, this message translates to:
  /// **'Remaining space shows again when Hermes reports it'**
  String get context_window_summarizing_detail;

  /// No description provided for @context_window_not_reported_detail.
  ///
  /// In en, this message translates to:
  /// **'Hermes hasn\'t reported remaining context for this chat'**
  String get context_window_not_reported_detail;

  /// No description provided for @context_window_semantics_left.
  ///
  /// In en, this message translates to:
  /// **'Context: about {percent}% left'**
  String context_window_semantics_left(int percent);

  /// No description provided for @context_window_semantics_low.
  ///
  /// In en, this message translates to:
  /// **'Context: low, about {percent}% left'**
  String context_window_semantics_low(int percent);

  /// No description provided for @context_window_semantics_summarizing.
  ///
  /// In en, this message translates to:
  /// **'Context: summarizing conversation'**
  String get context_window_semantics_summarizing;

  /// No description provided for @context_window_semantics_not_reported.
  ///
  /// In en, this message translates to:
  /// **'Context: not reported'**
  String get context_window_semantics_not_reported;

  /// No description provided for @context_window_percent_left.
  ///
  /// In en, this message translates to:
  /// **'{percent}% left'**
  String context_window_percent_left(int percent);

  /// No description provided for @model_for_this_chat.
  ///
  /// In en, this message translates to:
  /// **'Model for this chat'**
  String get model_for_this_chat;

  /// No description provided for @model_sheet_default.
  ///
  /// In en, this message translates to:
  /// **'Default: {model}'**
  String model_sheet_default(String model);

  /// No description provided for @model_sheet_default_via.
  ///
  /// In en, this message translates to:
  /// **'via {provider}'**
  String model_sheet_default_via(String provider);

  /// No description provided for @model_sheet_thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get model_sheet_thinking;

  /// No description provided for @model_sheet_apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get model_sheet_apply;

  /// No description provided for @canvas_chat_title.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get canvas_chat_title;

  /// No description provided for @canvas_chat_waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Hermes…'**
  String get canvas_chat_waiting;

  /// No description provided for @canvas_chat_waiting_semantics.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Hermes'**
  String get canvas_chat_waiting_semantics;

  /// No description provided for @canvas_chat_new_replies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} new reply} other{{count} new replies}}'**
  String canvas_chat_new_replies(int count);

  /// No description provided for @canvas_chat_unread_semantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} unread reply} other{{count} unread replies}}'**
  String canvas_chat_unread_semantics(int count);

  /// No description provided for @canvas_chat_no_unread.
  ///
  /// In en, this message translates to:
  /// **'No unread replies'**
  String get canvas_chat_no_unread;

  /// No description provided for @canvas_chat_handle_semantics.
  ///
  /// In en, this message translates to:
  /// **'Chat. {status}. {action}'**
  String canvas_chat_handle_semantics(String status, String action);

  /// No description provided for @canvas_chat_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get canvas_chat_open;

  /// No description provided for @canvas_chat_collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get canvas_chat_collapse;

  /// No description provided for @canvas_chat_hide.
  ///
  /// In en, this message translates to:
  /// **'Hide chat'**
  String get canvas_chat_hide;

  /// No description provided for @canvas_chat_show.
  ///
  /// In en, this message translates to:
  /// **'Show chat'**
  String get canvas_chat_show;

  /// No description provided for @canvas_chat_expand.
  ///
  /// In en, this message translates to:
  /// **'Expand chat'**
  String get canvas_chat_expand;

  /// No description provided for @canvas_chat_show_less.
  ///
  /// In en, this message translates to:
  /// **'Show less of the chat'**
  String get canvas_chat_show_less;

  /// No description provided for @canvas_chat_new_divider.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get canvas_chat_new_divider;

  /// No description provided for @canvas_chat_replied.
  ///
  /// In en, this message translates to:
  /// **'Hermes replied. {status}'**
  String canvas_chat_replied(String status);

  /// No description provided for @canvas_chat_replied_read.
  ///
  /// In en, this message translates to:
  /// **'Hermes replied.'**
  String get canvas_chat_replied_read;

  /// No description provided for @canvas_chat_asked.
  ///
  /// In en, this message translates to:
  /// **'Asked Hermes about {label}. Waiting for a reply.'**
  String canvas_chat_asked(String label);

  /// Friendly tool name in muted parentheses after a tool call purpose, e.g. "Checking for an existing bug report (Terminal)".
  ///
  /// In en, this message translates to:
  /// **'({tool})'**
  String activity_tool_suffix(String tool);

  /// Exact tool identifier in a tool call detail sheet.
  ///
  /// In en, this message translates to:
  /// **'Tool: {tool}'**
  String activity_sheet_tool_id(String tool);

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get tool_name_terminal;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Read file'**
  String get tool_name_read_file;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Write file'**
  String get tool_name_write_file;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Edit file'**
  String get tool_name_edit_file;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Search files'**
  String get tool_name_search_files;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Search past chats'**
  String get tool_name_session_search;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get tool_name_web_search;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Web page'**
  String get tool_name_web_page;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get tool_name_browser;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get tool_name_code;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Read skill'**
  String get tool_name_read_skill;

  /// Friendly name of a Hermes tool shown in chat activity rows.
  ///
  /// In en, this message translates to:
  /// **'Inspect image'**
  String get tool_name_inspect_image;

  /// No description provided for @approval_action_approve_once.
  ///
  /// In en, this message translates to:
  /// **'Approve once'**
  String get approval_action_approve_once;

  /// No description provided for @approval_action_session.
  ///
  /// In en, this message translates to:
  /// **'For this session'**
  String get approval_action_session;

  /// No description provided for @approval_card_title_decided.
  ///
  /// In en, this message translates to:
  /// **'Command approval'**
  String get approval_card_title_decided;

  /// No description provided for @approval_card_title_action_decided.
  ///
  /// In en, this message translates to:
  /// **'Action approval'**
  String get approval_card_title_action_decided;

  /// No description provided for @approval_card_show_command.
  ///
  /// In en, this message translates to:
  /// **'Show command'**
  String get approval_card_show_command;

  /// No description provided for @approval_card_hide_command.
  ///
  /// In en, this message translates to:
  /// **'Hide command'**
  String get approval_card_hide_command;

  /// Under an approval card's outcome chip: who decided and when.
  ///
  /// In en, this message translates to:
  /// **'by you · {time}'**
  String approval_card_decided_by_you(String time);

  /// No description provided for @approval_notice_title.
  ///
  /// In en, this message translates to:
  /// **'Approval waiting'**
  String get approval_notice_title;

  /// Approval notice subtitle: the chat that holds the waiting approval.
  ///
  /// In en, this message translates to:
  /// **'in {chat}'**
  String approval_notice_in_chat(String chat);

  /// Eyebrow on an inline clarify-question card in the chat, and the notice title for a waiting question.
  ///
  /// In en, this message translates to:
  /// **'Hermes is asking'**
  String get inline_ask_eyebrow;

  /// Badge on the choice Hermes recommends in an inline question card.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get inline_ask_suggested;

  /// Outcome chip on a question or secret card the user skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get inline_ask_skipped;

  /// Outcome chip on a question or secret card Hermes withdrew before it was answered.
  ///
  /// In en, this message translates to:
  /// **'No longer needed'**
  String get inline_ask_closed;

  /// Eyebrow on an inline secret/password card, and the notice title for a waiting secret.
  ///
  /// In en, this message translates to:
  /// **'Hermes needs a secret'**
  String get inline_secret_eyebrow;

  /// Outcome chip after a secret was sent; the value is never shown.
  ///
  /// In en, this message translates to:
  /// **'Saved, hidden'**
  String get inline_secret_saved;

  /// Outcome chip after a sudo password was sent; the value is never shown.
  ///
  /// In en, this message translates to:
  /// **'Sent, hidden'**
  String get inline_secret_sent;

  /// Tooltip: reveal the typed secret in the field.
  ///
  /// In en, this message translates to:
  /// **'Show value'**
  String get inline_secret_show;

  /// Tooltip: mask the typed secret in the field.
  ///
  /// In en, this message translates to:
  /// **'Hide value'**
  String get inline_secret_hide;

  /// Where a secret typed into the inline card goes.
  ///
  /// In en, this message translates to:
  /// **'Sent straight to the Hermes gateway for its settings. This app never keeps it or shows it in the chat.'**
  String get inline_secret_where;

  /// Where a sudo password typed into the inline card goes.
  ///
  /// In en, this message translates to:
  /// **'Sent straight to the Hermes gateway for this command only. This app never keeps it or shows it in the chat.'**
  String get inline_secret_where_sudo;

  /// On a thread question card after the user replied inline.
  ///
  /// In en, this message translates to:
  /// **'You replied · {time}'**
  String thread_replied_at(String time);

  /// Accessibility label of the send button in a thread card reply field.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get thread_reply_send;

  /// Closes the inline SUDO password form without saving.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get agent_sudo_not_now;

  /// Notice title when several requests (approvals, questions, secrets) wait in other chats.
  ///
  /// In en, this message translates to:
  /// **'{count} requests waiting'**
  String inline_requests_waiting(int count);

  /// Status line in the reply's place while a local model loads (cold start); model is its display name.
  ///
  /// In en, this message translates to:
  /// **'Loading {model}'**
  String model_progress_loading(String model);

  /// Status line while a local model loads when the gateway did not name it.
  ///
  /// In en, this message translates to:
  /// **'Loading the model'**
  String get model_progress_loading_model;

  /// Status line in the reply's place while a local model reads the prompt before its first token.
  ///
  /// In en, this message translates to:
  /// **'Reading your message'**
  String get model_progress_reading;

  /// How far the model has loaded or read, as a whole percent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String model_progress_percent(int percent);

  /// Caption under the reading status: the size of the chat history the model reads.
  ///
  /// In en, this message translates to:
  /// **'{tokens} tokens of chat history'**
  String model_progress_history(String tokens);

  /// Part of the timing line under a reply: how long the model took to load.
  ///
  /// In en, this message translates to:
  /// **'loaded in {seconds} s'**
  String model_timing_loaded_in(String seconds);

  /// Part of the timing line under a reply: the model was already in memory.
  ///
  /// In en, this message translates to:
  /// **'already loaded'**
  String get model_timing_already_loaded;

  /// Part of the timing line under a reply: how long the model took to read the prompt.
  ///
  /// In en, this message translates to:
  /// **'read in {seconds} s'**
  String model_timing_read_in(String seconds);

  /// Part of the timing line under a reply: generation speed.
  ///
  /// In en, this message translates to:
  /// **'{rate} tokens/s'**
  String model_timing_tokens_per_second(String rate);

  /// No description provided for @project_board_title.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get project_board_title;

  /// No description provided for @project_board_open_count.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String project_board_open_count(int count);

  /// No description provided for @project_board_updated_now.
  ///
  /// In en, this message translates to:
  /// **'updated just now'**
  String get project_board_updated_now;

  /// No description provided for @project_board_updated_minutes.
  ///
  /// In en, this message translates to:
  /// **'updated {minutes} min ago'**
  String project_board_updated_minutes(int minutes);

  /// No description provided for @project_board_col_in_progress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get project_board_col_in_progress;

  /// No description provided for @project_board_col_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get project_board_col_ready;

  /// No description provided for @project_board_col_blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get project_board_col_blocked;

  /// No description provided for @project_board_col_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get project_board_col_done;

  /// No description provided for @project_board_col_other.
  ///
  /// In en, this message translates to:
  /// **'Other open'**
  String get project_board_col_other;

  /// No description provided for @project_board_run_title.
  ///
  /// In en, this message translates to:
  /// **'Epic run · {epic}'**
  String project_board_run_title(String epic);

  /// No description provided for @project_board_run_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done · {live} being worked on'**
  String project_board_run_progress(int done, int total, int live);

  /// No description provided for @project_board_run_needs_you.
  ///
  /// In en, this message translates to:
  /// **'{count} need you'**
  String project_board_run_needs_you(int count);

  /// No description provided for @project_board_run_watch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get project_board_run_watch;

  /// No description provided for @project_board_run_show_all.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get project_board_run_show_all;

  /// No description provided for @project_board_phase_queued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get project_board_phase_queued;

  /// No description provided for @project_board_phase_working.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get project_board_phase_working;

  /// No description provided for @project_board_phase_handed_off.
  ///
  /// In en, this message translates to:
  /// **'Handed off'**
  String get project_board_phase_handed_off;

  /// No description provided for @project_board_phase_verifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get project_board_phase_verifying;

  /// No description provided for @project_board_phase_landing.
  ///
  /// In en, this message translates to:
  /// **'Landing'**
  String get project_board_phase_landing;

  /// No description provided for @project_board_phase_landed.
  ///
  /// In en, this message translates to:
  /// **'Landed'**
  String get project_board_phase_landed;

  /// No description provided for @project_board_phase_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get project_board_phase_done;

  /// No description provided for @project_board_phase_needs_you.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get project_board_phase_needs_you;

  /// No description provided for @project_board_attempt.
  ///
  /// In en, this message translates to:
  /// **'attempt {n}'**
  String project_board_attempt(int n);

  /// No description provided for @project_board_minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String project_board_minutes(int minutes);

  /// No description provided for @project_board_waiting_on.
  ///
  /// In en, this message translates to:
  /// **'Waiting on {count}'**
  String project_board_waiting_on(int count);

  /// No description provided for @project_board_unlocks.
  ///
  /// In en, this message translates to:
  /// **'Unlocks {count}'**
  String project_board_unlocks(int count);

  /// No description provided for @project_board_unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get project_board_unassigned;

  /// No description provided for @project_board_unsupported_title.
  ///
  /// In en, this message translates to:
  /// **'Not available on this Hermes yet'**
  String get project_board_unsupported_title;

  /// No description provided for @project_board_unsupported_body.
  ///
  /// In en, this message translates to:
  /// **'This Hermes can\'t read project boards. Update Hermes to see this project\'s issues here.'**
  String get project_board_unsupported_body;

  /// No description provided for @project_board_no_beads_title.
  ///
  /// In en, this message translates to:
  /// **'No Beads in this project'**
  String get project_board_no_beads_title;

  /// No description provided for @project_board_no_beads_body.
  ///
  /// In en, this message translates to:
  /// **'This project\'s folder has no .beads folder. Ask Hermes to set one up, or open another project.'**
  String get project_board_no_beads_body;

  /// No description provided for @project_board_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the board'**
  String get project_board_failed_title;

  /// No description provided for @project_board_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get project_board_retry;

  /// No description provided for @project_board_stale.
  ///
  /// In en, this message translates to:
  /// **'Board from {minutes} min ago · reconnecting'**
  String project_board_stale(int minutes);

  /// No description provided for @project_board_truncated.
  ///
  /// In en, this message translates to:
  /// **'Showing the first 500 open issues'**
  String get project_board_truncated;

  /// No description provided for @project_board_empty_column.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get project_board_empty_column;

  /// No description provided for @project_board_done_newest.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {shown} of {total}'**
  String project_board_done_newest(int shown, int total);

  /// No description provided for @project_issue_now.
  ///
  /// In en, this message translates to:
  /// **'Now · {epic}'**
  String project_issue_now(String epic);

  /// No description provided for @project_issue_open_execution.
  ///
  /// In en, this message translates to:
  /// **'Open execution'**
  String get project_issue_open_execution;

  /// No description provided for @project_issue_acceptance.
  ///
  /// In en, this message translates to:
  /// **'Acceptance'**
  String get project_issue_acceptance;

  /// No description provided for @project_issue_acceptance_met.
  ///
  /// In en, this message translates to:
  /// **'{met} of {total} shown met'**
  String project_issue_acceptance_met(int met, int total);

  /// No description provided for @project_issue_no_evidence.
  ///
  /// In en, this message translates to:
  /// **'No evidence yet'**
  String get project_issue_no_evidence;

  /// No description provided for @project_issue_evidence.
  ///
  /// In en, this message translates to:
  /// **'Handoff evidence · {evidence}'**
  String project_issue_evidence(String evidence);

  /// No description provided for @project_issue_verified.
  ///
  /// In en, this message translates to:
  /// **'Verified by Hermes\'s check'**
  String get project_issue_verified;

  /// No description provided for @project_issue_check_failed.
  ///
  /// In en, this message translates to:
  /// **'Hermes\'s check failed'**
  String get project_issue_check_failed;

  /// No description provided for @project_issue_description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get project_issue_description;

  /// No description provided for @project_issue_design.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get project_issue_design;

  /// No description provided for @project_issue_notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get project_issue_notes;

  /// No description provided for @project_issue_show_more.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get project_issue_show_more;

  /// No description provided for @project_issue_show_less.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get project_issue_show_less;

  /// No description provided for @project_issue_unlocks.
  ///
  /// In en, this message translates to:
  /// **'Unlocks'**
  String get project_issue_unlocks;

  /// No description provided for @project_issue_waiting_on.
  ///
  /// In en, this message translates to:
  /// **'Waiting on'**
  String get project_issue_waiting_on;

  /// No description provided for @project_issue_part_of.
  ///
  /// In en, this message translates to:
  /// **'Part of'**
  String get project_issue_part_of;

  /// No description provided for @project_issue_details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get project_issue_details;

  /// No description provided for @project_issue_assignee.
  ///
  /// In en, this message translates to:
  /// **'Assignee'**
  String get project_issue_assignee;

  /// No description provided for @project_issue_created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get project_issue_created;

  /// No description provided for @project_issue_comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get project_issue_comments;

  /// No description provided for @project_issue_closed_because.
  ///
  /// In en, this message translates to:
  /// **'Closed: {reason}'**
  String project_issue_closed_because(String reason);

  /// No description provided for @project_issue_copy_id.
  ///
  /// In en, this message translates to:
  /// **'Copy issue ID'**
  String get project_issue_copy_id;

  /// No description provided for @project_issue_copied.
  ///
  /// In en, this message translates to:
  /// **'Issue ID copied'**
  String get project_issue_copied;

  /// No description provided for @project_issue_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this issue'**
  String get project_issue_failed;

  /// No description provided for @project_exec_title.
  ///
  /// In en, this message translates to:
  /// **'Execution'**
  String get project_exec_title;

  /// No description provided for @project_exec_so_far.
  ///
  /// In en, this message translates to:
  /// **'so far'**
  String get project_exec_so_far;

  /// No description provided for @project_exec_attempts.
  ///
  /// In en, this message translates to:
  /// **'attempts'**
  String get project_exec_attempts;

  /// No description provided for @project_exec_picked_up.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get project_exec_picked_up;

  /// No description provided for @project_exec_worked.
  ///
  /// In en, this message translates to:
  /// **'Worked'**
  String get project_exec_worked;

  /// No description provided for @project_exec_handed_off.
  ///
  /// In en, this message translates to:
  /// **'Handed off'**
  String get project_exec_handed_off;

  /// No description provided for @project_exec_verifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get project_exec_verifying;

  /// No description provided for @project_exec_verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get project_exec_verified;

  /// No description provided for @project_exec_landed.
  ///
  /// In en, this message translates to:
  /// **'Landed'**
  String get project_exec_landed;

  /// No description provided for @project_exec_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed in Beads'**
  String get project_exec_closed;

  /// No description provided for @project_exec_not_reported.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get project_exec_not_reported;

  /// No description provided for @project_exec_not_yet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get project_exec_not_yet;

  /// No description provided for @project_exec_now.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get project_exec_now;

  /// No description provided for @project_exec_attempt_row.
  ///
  /// In en, this message translates to:
  /// **'Attempt {n} · {outcome}'**
  String project_exec_attempt_row(int n, String outcome);

  /// No description provided for @project_exec_attempt_running.
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get project_exec_attempt_running;

  /// No description provided for @project_exec_files.
  ///
  /// In en, this message translates to:
  /// **'{count} files changed'**
  String project_exec_files(int count);

  /// No description provided for @project_exec_criteria.
  ///
  /// In en, this message translates to:
  /// **'{count} criteria with evidence'**
  String project_exec_criteria(int count);

  /// No description provided for @project_exec_landed_sha.
  ///
  /// In en, this message translates to:
  /// **'Integrated at {sha}'**
  String project_exec_landed_sha(String sha);

  /// No description provided for @project_exec_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {reason}'**
  String project_exec_failed(String reason);

  /// No description provided for @project_exec_from_base.
  ///
  /// In en, this message translates to:
  /// **'fresh checkout of {sha}'**
  String project_exec_from_base(String sha);

  /// No description provided for @project_exec_landing_pending.
  ///
  /// In en, this message translates to:
  /// **'Merges into the run\'s branch once verified'**
  String get project_exec_landing_pending;

  /// No description provided for @project_exec_closed_pending.
  ///
  /// In en, this message translates to:
  /// **'Hermes closes the issue in Beads only after it lands'**
  String get project_exec_closed_pending;

  /// No description provided for @project_exec_failed_read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this card'**
  String get project_exec_failed_read;

  /// No description provided for @project_board_chip_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get project_board_chip_open;

  /// No description provided for @project_board_entry.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get project_board_entry;

  /// No description provided for @now_line_working.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get now_line_working;

  /// No description provided for @now_line_tools.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} tool} other{{count} tools}}'**
  String now_line_tools(int count);

  /// No description provided for @now_line_label.
  ///
  /// In en, this message translates to:
  /// **'Current step'**
  String get now_line_label;

  /// No description provided for @now_line_stalled.
  ///
  /// In en, this message translates to:
  /// **'No progress for {minutes} min'**
  String now_line_stalled(int minutes);

  /// No description provided for @live_step_count.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String live_step_count(int current, int total);

  /// No description provided for @live_step_show_calls.
  ///
  /// In en, this message translates to:
  /// **'Show this step\'s tool calls'**
  String get live_step_show_calls;

  /// No description provided for @live_step_hide_calls.
  ///
  /// In en, this message translates to:
  /// **'Hide this step\'s tool calls'**
  String get live_step_hide_calls;

  /// No description provided for @activity_sheet_hermes_said.
  ///
  /// In en, this message translates to:
  /// **'Hermes said'**
  String get activity_sheet_hermes_said;

  /// No description provided for @activity_sheet_step_calls.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The only call in this step} other{One of {count} calls in this step}}'**
  String activity_sheet_step_calls(int count);

  /// No description provided for @thread_marker_started.
  ///
  /// In en, this message translates to:
  /// **'Started a thread: {title}'**
  String thread_marker_started(String title);

  /// No description provided for @thread_marker_needs_you.
  ///
  /// In en, this message translates to:
  /// **'Needs you: {question}'**
  String thread_marker_needs_you(String question);

  /// No description provided for @thread_marker_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String thread_marker_failed(String error);

  /// No description provided for @thread_marker_stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped by you'**
  String get thread_marker_stopped;

  /// No description provided for @thread_answer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get thread_answer;

  /// No description provided for @thread_reply_more.
  ///
  /// In en, this message translates to:
  /// **'Reply…'**
  String get thread_reply_more;

  /// No description provided for @thread_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get thread_retry;

  /// No description provided for @thread_show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get thread_show;

  /// No description provided for @thread_count_needs_you.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} needs you} other{{count} need you}}'**
  String thread_count_needs_you(int count);

  /// No description provided for @thread_count_failed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String thread_count_failed(int count);

  /// No description provided for @thread_count_running.
  ///
  /// In en, this message translates to:
  /// **'{count} running'**
  String thread_count_running(int count);

  /// No description provided for @thread_count_waiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String thread_count_waiting(int count);

  /// No description provided for @thread_count_done.
  ///
  /// In en, this message translates to:
  /// **'{count} done'**
  String thread_count_done(int count);

  /// No description provided for @thread_count_total.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread} other{{count} threads}}'**
  String thread_count_total(int count);

  /// No description provided for @thread_pill_running.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread running} other{{count} threads running}}'**
  String thread_pill_running(int count);

  /// No description provided for @thread_pill_done.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread done} other{{count} threads done}}'**
  String thread_pill_done(int count);

  /// No description provided for @thread_pill_hint.
  ///
  /// In en, this message translates to:
  /// **'Opens the threads tray'**
  String get thread_pill_hint;

  /// No description provided for @thread_tray_finished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} finished} other{{count} finished}}'**
  String thread_tray_finished(int count);

  /// No description provided for @thread_tray_close.
  ///
  /// In en, this message translates to:
  /// **'Close the threads tray'**
  String get thread_tray_close;

  /// No description provided for @thread_announce_needs_you.
  ///
  /// In en, this message translates to:
  /// **'{title} needs you'**
  String thread_announce_needs_you(String title);

  /// No description provided for @thread_announce_failed.
  ///
  /// In en, this message translates to:
  /// **'{title} failed'**
  String thread_announce_failed(String title);

  /// No description provided for @thread_filter_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get thread_filter_all;

  /// No description provided for @thread_reports_batch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread report} other{{count} thread reports}} · {outcome}'**
  String thread_reports_batch(int count, String outcome);

  /// No description provided for @thread_reports_all_done.
  ///
  /// In en, this message translates to:
  /// **'all done'**
  String get thread_reports_all_done;

  /// No description provided for @thread_reports_stopped.
  ///
  /// In en, this message translates to:
  /// **'{count} stopped'**
  String thread_reports_stopped(int count);

  /// No description provided for @thread_tray_round.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{This round · {count} thread} other{This round · {count} threads}}'**
  String thread_tray_round(int count);

  /// No description provided for @thread_tray_earlier.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Earlier in this chat · {count} finished}}'**
  String thread_tray_earlier(int count);

  /// No description provided for @thread_tray_more.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String thread_tray_more(int count);

  /// No description provided for @thread_models_header.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Models · 1 run} other{Models · {count} runs}}'**
  String thread_models_header(int count);

  /// No description provided for @thread_models_different_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} different}}'**
  String thread_models_different_count(int count);

  /// No description provided for @thread_model_different.
  ///
  /// In en, this message translates to:
  /// **'Different'**
  String get thread_model_different;

  /// No description provided for @thread_model_same.
  ///
  /// In en, this message translates to:
  /// **'Same model'**
  String get thread_model_same;

  /// No description provided for @thread_model_not_reported.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get thread_model_not_reported;

  /// No description provided for @thread_model_asked_for.
  ///
  /// In en, this message translates to:
  /// **'asked for {model}'**
  String thread_model_asked_for(String model);

  /// No description provided for @thread_model_warning_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 warning} other{{count} warnings}}'**
  String thread_model_warning_count(int count);

  /// No description provided for @thread_model_source_usage.
  ///
  /// In en, this message translates to:
  /// **'From Claude\'s usage record for this run.'**
  String get thread_model_source_usage;

  /// No description provided for @thread_model_source_response.
  ///
  /// In en, this message translates to:
  /// **'From the model name in Codex\'s server reply.'**
  String get thread_model_source_response;

  /// No description provided for @thread_model_source_store.
  ///
  /// In en, this message translates to:
  /// **'From agy\'s own record of this turn.'**
  String get thread_model_source_store;

  /// No description provided for @thread_model_source_other.
  ///
  /// In en, this message translates to:
  /// **'From the CLI\'s own record of this run.'**
  String get thread_model_source_other;

  /// No description provided for @thread_model_answered_instead.
  ///
  /// In en, this message translates to:
  /// **'{served} answered instead of {requested}.'**
  String thread_model_answered_instead(String served, String requested);

  /// No description provided for @thread_model_no_record.
  ///
  /// In en, this message translates to:
  /// **'The CLI kept no record of this run, so the model that answered is unknown. It is not assumed to be the one asked for.'**
  String get thread_model_no_record;

  /// No description provided for @thread_model_ran.
  ///
  /// In en, this message translates to:
  /// **'Ran {duration}'**
  String thread_model_ran(String duration);

  /// No description provided for @thread_model_unfinished.
  ///
  /// In en, this message translates to:
  /// **'Did not finish'**
  String get thread_model_unfinished;

  /// No description provided for @thread_worker_requested.
  ///
  /// In en, this message translates to:
  /// **'{model} (requested)'**
  String thread_worker_requested(String model);

  /// No description provided for @thread_worker_model_confirmed.
  ///
  /// In en, this message translates to:
  /// **'Model {model}, confirmed by the worker'**
  String thread_worker_model_confirmed(String model);

  /// No description provided for @thread_worker_model_default.
  ///
  /// In en, this message translates to:
  /// **'Model {model}, the worker\'s default'**
  String thread_worker_model_default(String model);

  /// No description provided for @thread_worker_model_configured.
  ///
  /// In en, this message translates to:
  /// **'Model {model}, as configured'**
  String thread_worker_model_configured(String model);

  /// No description provided for @thread_worker_model_requested_only.
  ///
  /// In en, this message translates to:
  /// **'Model {model} requested, not yet confirmed'**
  String thread_worker_model_requested_only(String model);

  /// No description provided for @thread_worker_model_plain.
  ///
  /// In en, this message translates to:
  /// **'Model {model}'**
  String thread_worker_model_plain(String model);

  /// No description provided for @thread_worker_model_requested.
  ///
  /// In en, this message translates to:
  /// **'Requested model {model}'**
  String thread_worker_model_requested(String model);

  /// No description provided for @thread_worker_effort_acknowledged.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}, acknowledged by the server'**
  String thread_worker_effort_acknowledged(String effort);

  /// No description provided for @thread_worker_effort_default.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}, the worker\'s default'**
  String thread_worker_effort_default(String effort);

  /// No description provided for @thread_worker_effort_configured.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}, as configured'**
  String thread_worker_effort_configured(String effort);

  /// No description provided for @thread_worker_effort_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The worker offers no effort setting'**
  String get thread_worker_effort_unavailable;

  /// No description provided for @thread_worker_effort_requested_only.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort} requested, not yet acknowledged'**
  String thread_worker_effort_requested_only(String effort);

  /// No description provided for @thread_worker_effort_plain.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}'**
  String thread_worker_effort_plain(String effort);

  /// No description provided for @thread_worker_effort_requested.
  ///
  /// In en, this message translates to:
  /// **'Requested effort {effort}'**
  String thread_worker_effort_requested(String effort);

  /// No description provided for @thread_tool_run.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} tool call} other{{count} tool calls}}'**
  String thread_tool_run(int count);

  /// No description provided for @thread_tool_run_kind.
  ///
  /// In en, this message translates to:
  /// **'Tool calls'**
  String get thread_tool_run_kind;

  /// No description provided for @thread_checkpoint_update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get thread_checkpoint_update;

  /// No description provided for @thread_checkpoint_question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get thread_checkpoint_question;

  /// No description provided for @kanban_board_title.
  ///
  /// In en, this message translates to:
  /// **'Kanban board'**
  String get kanban_board_title;

  /// No description provided for @kanban_board_preview_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Preview · synthetic data'**
  String get kanban_board_preview_subtitle;

  /// No description provided for @kanban_board_preview_banner_title.
  ///
  /// In en, this message translates to:
  /// **'Synthetic preview'**
  String get kanban_board_preview_banner_title;

  /// No description provided for @kanban_board_preview_banner_body.
  ///
  /// In en, this message translates to:
  /// **'These cards are made-up fixture data, not a live board. Nothing here starts, stops or changes a job.'**
  String get kanban_board_preview_banner_body;

  /// No description provided for @kanban_board_synthetic_badge.
  ///
  /// In en, this message translates to:
  /// **'Synthetic'**
  String get kanban_board_synthetic_badge;

  /// No description provided for @kanban_board_refresh.
  ///
  /// In en, this message translates to:
  /// **'Read the board again'**
  String get kanban_board_refresh;

  /// No description provided for @kanban_board_lanes_label.
  ///
  /// In en, this message translates to:
  /// **'Lanes'**
  String get kanban_board_lanes_label;

  /// No description provided for @kanban_board_lane_active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get kanban_board_lane_active;

  /// No description provided for @kanban_board_lane_queued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get kanban_board_lane_queued;

  /// No description provided for @kanban_board_column_triage.
  ///
  /// In en, this message translates to:
  /// **'Triage'**
  String get kanban_board_column_triage;

  /// No description provided for @kanban_board_column_todo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get kanban_board_column_todo;

  /// No description provided for @kanban_board_column_scheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get kanban_board_column_scheduled;

  /// No description provided for @kanban_board_column_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get kanban_board_column_ready;

  /// No description provided for @kanban_board_lane_count.
  ///
  /// In en, this message translates to:
  /// **'{lane}, {count, plural, one{{count} card} other{{count} cards}}'**
  String kanban_board_lane_count(String lane, int count);

  /// No description provided for @kanban_board_unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get kanban_board_unassigned;

  /// No description provided for @kanban_board_assigned_to.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name}'**
  String kanban_board_assigned_to(String name);

  /// No description provided for @kanban_board_block_dependency.
  ///
  /// In en, this message translates to:
  /// **'Waiting on another card'**
  String get kanban_board_block_dependency;

  /// No description provided for @kanban_board_block_needs_input.
  ///
  /// In en, this message translates to:
  /// **'Needs input'**
  String get kanban_board_block_needs_input;

  /// No description provided for @kanban_board_block_capability.
  ///
  /// In en, this message translates to:
  /// **'Missing a capability'**
  String get kanban_board_block_capability;

  /// No description provided for @kanban_board_block_transient.
  ///
  /// In en, this message translates to:
  /// **'Temporary failure'**
  String get kanban_board_block_transient;

  /// No description provided for @kanban_board_latest_handoff.
  ///
  /// In en, this message translates to:
  /// **'Latest handoff'**
  String get kanban_board_latest_handoff;

  /// No description provided for @kanban_board_last_error.
  ///
  /// In en, this message translates to:
  /// **'Last error'**
  String get kanban_board_last_error;

  /// No description provided for @kanban_board_details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get kanban_board_details;

  /// No description provided for @kanban_board_field_assignee.
  ///
  /// In en, this message translates to:
  /// **'Assignee'**
  String get kanban_board_field_assignee;

  /// No description provided for @kanban_board_field_priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get kanban_board_field_priority;

  /// No description provided for @kanban_board_field_created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get kanban_board_field_created;

  /// No description provided for @kanban_board_field_started.
  ///
  /// In en, this message translates to:
  /// **'Run started'**
  String get kanban_board_field_started;

  /// No description provided for @kanban_board_field_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get kanban_board_field_completed;

  /// No description provided for @kanban_board_field_run.
  ///
  /// In en, this message translates to:
  /// **'Current run'**
  String get kanban_board_field_run;

  /// No description provided for @kanban_board_field_subtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get kanban_board_field_subtasks;

  /// No description provided for @kanban_board_subtasks_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String kanban_board_subtasks_progress(int done, int total);

  /// No description provided for @kanban_board_field_comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get kanban_board_field_comments;

  /// No description provided for @kanban_board_field_failures.
  ///
  /// In en, this message translates to:
  /// **'Failed attempts'**
  String get kanban_board_field_failures;

  /// No description provided for @kanban_board_field_card_id.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get kanban_board_field_card_id;

  /// No description provided for @kanban_board_select_title.
  ///
  /// In en, this message translates to:
  /// **'Select a card'**
  String get kanban_board_select_title;

  /// No description provided for @kanban_board_select_body.
  ///
  /// In en, this message translates to:
  /// **'Its status, owner and latest handoff appear here.'**
  String get kanban_board_select_body;

  /// No description provided for @kanban_board_summary_title.
  ///
  /// In en, this message translates to:
  /// **'Board summary'**
  String get kanban_board_summary_title;

  /// No description provided for @kanban_board_summary_fixture_caption.
  ///
  /// In en, this message translates to:
  /// **'Synthetic fixture · not live data'**
  String get kanban_board_summary_fixture_caption;

  /// No description provided for @kanban_board_loading.
  ///
  /// In en, this message translates to:
  /// **'Reading the board…'**
  String get kanban_board_loading;

  /// No description provided for @kanban_board_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No cards yet'**
  String get kanban_board_empty_title;

  /// No description provided for @kanban_board_empty_body.
  ///
  /// In en, this message translates to:
  /// **'Cards appear here when tasks are added to the board.'**
  String get kanban_board_empty_body;

  /// No description provided for @kanban_board_lane_empty_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {lane}'**
  String kanban_board_lane_empty_title(String lane);

  /// No description provided for @kanban_board_lane_empty_body.
  ///
  /// In en, this message translates to:
  /// **'Other lanes may still have cards.'**
  String get kanban_board_lane_empty_body;

  /// No description provided for @kanban_board_show_active.
  ///
  /// In en, this message translates to:
  /// **'Show active cards'**
  String get kanban_board_show_active;

  /// No description provided for @kanban_board_unavailable_title.
  ///
  /// In en, this message translates to:
  /// **'Board not available'**
  String get kanban_board_unavailable_title;

  /// No description provided for @kanban_board_unavailable_body.
  ///
  /// In en, this message translates to:
  /// **'This connection doesn\'t offer a Kanban board the app can read yet.'**
  String get kanban_board_unavailable_body;

  /// No description provided for @kanban_board_error_title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the board'**
  String get kanban_board_error_title;

  /// No description provided for @kanban_board_error_body.
  ///
  /// In en, this message translates to:
  /// **'Check the connection and try again.'**
  String get kanban_board_error_body;

  /// No description provided for @kanban_board_ago_now.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get kanban_board_ago_now;

  /// No description provided for @kanban_board_ago_minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} min ago} other{{count} min ago}}'**
  String kanban_board_ago_minutes(int count);

  /// No description provided for @kanban_board_ago_hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} hour ago} other{{count} hours ago}}'**
  String kanban_board_ago_hours(int count);

  /// No description provided for @kanban_board_ago_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day ago} other{{count} days ago}}'**
  String kanban_board_ago_days(int count);

  /// Tooltip and TalkBack label for closing a Kanban card's detail sheet on the wide status-column board.
  ///
  /// In en, this message translates to:
  /// **'Close details'**
  String get kanban_board_close_details;

  /// Shown inside an empty status column of the wide Kanban board.
  ///
  /// In en, this message translates to:
  /// **'No cards'**
  String get kanban_board_lane_no_cards;

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of the Workflow view of the Kanban board.
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get kanban_workflow_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Button under a linked card's board details that opens the Workflow view focused on that card.
  ///
  /// In en, this message translates to:
  /// **'Open in Workflow'**
  String get kanban_workflow_open;

  /// Kanban Workflow preview (android-kanban-workflow-view): App-bar action that leaves Workflow and returns to the board.
  ///
  /// In en, this message translates to:
  /// **'Back to board'**
  String get kanban_workflow_back_to_board;

  /// Kanban Workflow preview (android-kanban-workflow-view): How many prerequisites and dependents a card has.
  ///
  /// In en, this message translates to:
  /// **'Waiting on {parents} · Unlocks {children}'**
  String kanban_workflow_links_summary(int parents, int children);

  /// Kanban Workflow preview (android-kanban-workflow-view): Note at the top of the Workflow preview.
  ///
  /// In en, this message translates to:
  /// **'Synthetic walkthrough: made-up cards and evidence. Nothing here changes a job.'**
  String get kanban_workflow_synthetic_note;

  /// Kanban Workflow preview (android-kanban-workflow-view): Shown when a refresh fails and the last read stays visible.
  ///
  /// In en, this message translates to:
  /// **'Showing an older read. Refresh failed.'**
  String get kanban_workflow_stale;

  /// Kanban Workflow preview (android-kanban-workflow-view): Shown when a refresh fails; when is a relative time such as '5 minutes ago'.
  ///
  /// In en, this message translates to:
  /// **'Showing the read from {when}. Refresh failed.'**
  String kanban_workflow_stale_at(String when);

  /// Kanban Workflow preview (android-kanban-workflow-view): Loading state for a card's details.
  ///
  /// In en, this message translates to:
  /// **'Reading card details…'**
  String get kanban_workflow_loading;

  /// Kanban Workflow preview (android-kanban-workflow-view): Toggle that shows the relationships as a list instead of a graph.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get kanban_workflow_show_list;

  /// Kanban Workflow preview (android-kanban-workflow-view): Toggle that shows the relationships as a graph.
  ///
  /// In en, this message translates to:
  /// **'Graph'**
  String get kanban_workflow_show_graph;

  /// Kanban Workflow preview (android-kanban-workflow-view): Reveals the prerequisites of the focused card's prerequisites.
  ///
  /// In en, this message translates to:
  /// **'Show earlier stages ({count})'**
  String kanban_workflow_show_earlier(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Hides the earlier stages again.
  ///
  /// In en, this message translates to:
  /// **'Hide earlier stages'**
  String get kanban_workflow_hide_earlier;

  /// Kanban Workflow preview (android-kanban-workflow-view): One-line explanation under the focused graph.
  ///
  /// In en, this message translates to:
  /// **'Arrows run from a prerequisite to the card that waits on it. Dashed arrows link other cards.'**
  String get kanban_workflow_graph_hint;

  /// Kanban Workflow preview (android-kanban-workflow-view): Group of a card's prerequisites.
  ///
  /// In en, this message translates to:
  /// **'Waiting on'**
  String get kanban_workflow_waiting_on;

  /// Kanban Workflow preview (android-kanban-workflow-view): Group of the cards that wait on this card.
  ///
  /// In en, this message translates to:
  /// **'Unlocks'**
  String get kanban_workflow_unlocks;

  /// Kanban Workflow preview (android-kanban-workflow-view): Group of cards that feed the same dependent as the focused card.
  ///
  /// In en, this message translates to:
  /// **'In parallel'**
  String get kanban_workflow_in_parallel;

  /// Kanban Workflow preview (android-kanban-workflow-view): Prerequisites the scheduler still counts as open.
  ///
  /// In en, this message translates to:
  /// **'Still open · {count}'**
  String kanban_workflow_still_open(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Expandable group of prerequisites that are done or archived.
  ///
  /// In en, this message translates to:
  /// **'Satisfied · {count}'**
  String kanban_workflow_satisfied(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Empty Waiting on group.
  ///
  /// In en, this message translates to:
  /// **'No prerequisites. Nothing to wait on.'**
  String get kanban_workflow_no_prerequisites;

  /// Kanban Workflow preview (android-kanban-workflow-view): Empty Unlocks group.
  ///
  /// In en, this message translates to:
  /// **'Nothing waits on this card.'**
  String get kanban_workflow_no_dependents;

  /// Kanban Workflow preview (android-kanban-workflow-view): The board counts more links than the details read so far name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more linked card not shown} other{{count} more linked cards not shown}}'**
  String kanban_workflow_not_shown(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Under an earlier-stage card: the prerequisites it feeds.
  ///
  /// In en, this message translates to:
  /// **'Feeds {titles}'**
  String kanban_workflow_feeds(String titles);

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a parallel card: the dependents it also feeds.
  ///
  /// In en, this message translates to:
  /// **'Also feeds {titles}'**
  String kanban_workflow_also_feeds(String titles);

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a dependent: its other prerequisites, from its details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Also waits on 1 more} other{Also waits on {count} more}}'**
  String kanban_workflow_also_waits_on(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a dependent whose only open prerequisite is the focused card.
  ///
  /// In en, this message translates to:
  /// **'Released when this card is done or archived'**
  String get kanban_workflow_released_by_this;

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a dependent whose details were not read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Its details are not loaded} one{Board counts 1 other prerequisite; details not loaded} other{Board counts {count} other prerequisites; details not loaded}}'**
  String kanban_workflow_others_not_loaded(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph row label for earlier-stage cards.
  ///
  /// In en, this message translates to:
  /// **'Earlier stages'**
  String get kanban_workflow_row_earlier;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph row label for the focused card.
  ///
  /// In en, this message translates to:
  /// **'This card'**
  String get kanban_workflow_row_focus;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph row label for the focused card and its parallel peers.
  ///
  /// In en, this message translates to:
  /// **'This card · In parallel'**
  String get kanban_workflow_row_focus_peers;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack relation of the focused graph node.
  ///
  /// In en, this message translates to:
  /// **'This card'**
  String get kanban_workflow_relation_focus;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack relation of a prerequisite node.
  ///
  /// In en, this message translates to:
  /// **'Prerequisite'**
  String get kanban_workflow_relation_prerequisite;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack relation of an earlier-stage node.
  ///
  /// In en, this message translates to:
  /// **'Earlier stage'**
  String get kanban_workflow_relation_earlier;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack relation of a dependent node.
  ///
  /// In en, this message translates to:
  /// **'Waits on this card'**
  String get kanban_workflow_relation_dependent;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack relation of a parallel peer node.
  ///
  /// In en, this message translates to:
  /// **'In parallel'**
  String get kanban_workflow_relation_peer;

  /// Kanban Workflow preview (android-kanban-workflow-view): TalkBack hint for activating a related card.
  ///
  /// In en, this message translates to:
  /// **'focus Workflow on this card'**
  String get kanban_workflow_focus_hint;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short status suffix for a card held by its intake.
  ///
  /// In en, this message translates to:
  /// **'Held at intake'**
  String get kanban_workflow_held_short;

  /// Kanban Workflow preview (android-kanban-workflow-view): Status of an archived card.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get kanban_workflow_state_archived;

  /// Kanban Workflow preview (android-kanban-workflow-view): Status that could not be read.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get kanban_workflow_state_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): A card's details read returned not found.
  ///
  /// In en, this message translates to:
  /// **'Not on this board'**
  String get kanban_workflow_card_not_found_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Body for a card that is not found.
  ///
  /// In en, this message translates to:
  /// **'This card is no longer on this board. Go back to choose another.'**
  String get kanban_workflow_card_not_found_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): A card's details read was refused.
  ///
  /// In en, this message translates to:
  /// **'No permission to read this card'**
  String get kanban_workflow_card_denied_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Body for a refused read.
  ///
  /// In en, this message translates to:
  /// **'This connection may not read this card\'s details. Its evidence reads as unknown.'**
  String get kanban_workflow_card_denied_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): A card's details read failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this card'**
  String get kanban_workflow_card_failed_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Body for a failed card read.
  ///
  /// In en, this message translates to:
  /// **'The rest of the view still works. Try again.'**
  String get kanban_workflow_card_failed_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): Tooltip for retrying one card's read.
  ///
  /// In en, this message translates to:
  /// **'Read this card again'**
  String get kanban_workflow_retry_card;

  /// Kanban Workflow preview (android-kanban-workflow-view): A card with no structured Beads link.
  ///
  /// In en, this message translates to:
  /// **'No Beads link. This is a Kanban-only card.'**
  String get kanban_workflow_no_beads_link;

  /// Kanban Workflow preview (android-kanban-workflow-view): A card that records an originating chat.
  ///
  /// In en, this message translates to:
  /// **'Started from a chat. A chat is where it came from, not a board dependency.'**
  String get kanban_workflow_chat_origin;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: the card was created held and not released yet.
  ///
  /// In en, this message translates to:
  /// **'Held at intake'**
  String get kanban_workflow_ready_intake_hold;

  /// Kanban Workflow preview (android-kanban-workflow-view): Explains an intake hold.
  ///
  /// In en, this message translates to:
  /// **'Not released yet. The coordinator releases it after checking the link on both sides.'**
  String get kanban_workflow_ready_intake_hold_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: open prerequisites.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Waiting on 1 prerequisite} other{Waiting on {count} prerequisites}}'**
  String kanban_workflow_ready_waiting(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: todo with no open prerequisites.
  ///
  /// In en, this message translates to:
  /// **'To do. Not promoted yet.'**
  String get kanban_workflow_ready_todo;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: ready and not claimed.
  ///
  /// In en, this message translates to:
  /// **'Ready. No worker has claimed it yet.'**
  String get kanban_workflow_ready_unclaimed;

  /// Kanban Workflow preview (android-kanban-workflow-view): No dispatch reason was reported.
  ///
  /// In en, this message translates to:
  /// **'The board reports no reason for the wait.'**
  String get kanban_workflow_ready_unclaimed_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: ready but dispatch paused with a reported reason.
  ///
  /// In en, this message translates to:
  /// **'Ready. Dispatch paused.'**
  String get kanban_workflow_ready_paused;

  /// Kanban Workflow preview (android-kanban-workflow-view): Reported reason for a dispatch pause.
  ///
  /// In en, this message translates to:
  /// **'Reported: rate limited.'**
  String get kanban_workflow_pause_rate_limited;

  /// Kanban Workflow preview (android-kanban-workflow-view): Reported reason for a dispatch pause.
  ///
  /// In en, this message translates to:
  /// **'Reported: a worker failed to start.'**
  String get kanban_workflow_pause_spawn_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: triage.
  ///
  /// In en, this message translates to:
  /// **'In triage. Needs sorting before it can run.'**
  String get kanban_workflow_ready_triage;

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: running, with the active attempt.
  ///
  /// In en, this message translates to:
  /// **'Running · attempt {attempt}, run #{run}'**
  String kanban_workflow_ready_running(int attempt, int run);

  /// Kanban Workflow preview (android-kanban-workflow-view): Readiness: rework after review.
  ///
  /// In en, this message translates to:
  /// **'Changes requested. Back with the implementer.'**
  String get kanban_workflow_ready_changes;

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a done integration card.
  ///
  /// In en, this message translates to:
  /// **'Card done. That is not acceptance or issue closure.'**
  String get kanban_workflow_done_not_accepted;

  /// Kanban Workflow preview (android-kanban-workflow-view): Explains an archived card.
  ///
  /// In en, this message translates to:
  /// **'Counts as finished for scheduling. Passes no handoff to the cards that wait on it.'**
  String get kanban_workflow_archived_body;

  /// Kanban Workflow preview (android-kanban-workflow-view): Under a ready integration card with an evidence gap.
  ///
  /// In en, this message translates to:
  /// **'Ready to schedule is not evidence: see the handoffs below.'**
  String get kanban_workflow_schedulable_not_evidence;

  /// Kanban Workflow preview (android-kanban-workflow-view): The profile a run actually used.
  ///
  /// In en, this message translates to:
  /// **'Ran as {profile}'**
  String kanban_workflow_ran_as(String profile);

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of the attempt history.
  ///
  /// In en, this message translates to:
  /// **'Attempts ({count})'**
  String kanban_workflow_attempts(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Empty attempt history.
  ///
  /// In en, this message translates to:
  /// **'No attempts yet.'**
  String get kanban_workflow_no_attempts;

  /// Kanban Workflow preview (android-kanban-workflow-view): Shown when a card has several attempts.
  ///
  /// In en, this message translates to:
  /// **'Same card {id} across {count} attempts'**
  String kanban_workflow_same_card(String id, int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): One attempt row.
  ///
  /// In en, this message translates to:
  /// **'Attempt {index} · run #{run}'**
  String kanban_workflow_attempt_title(int index, int run);

  /// Kanban Workflow preview (android-kanban-workflow-view): The attempt that is running now.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get kanban_workflow_attempt_active;

  /// Kanban Workflow preview (android-kanban-workflow-view): When the active attempt started.
  ///
  /// In en, this message translates to:
  /// **'started {when}'**
  String kanban_workflow_attempt_started(String when);

  /// Kanban Workflow preview (android-kanban-workflow-view): An attempt refused by its workspace or base check.
  ///
  /// In en, this message translates to:
  /// **'Workspace check failed'**
  String get kanban_workflow_workspace_refused;

  /// Kanban Workflow preview (android-kanban-workflow-view): Workspace check: the batch's expected base.
  ///
  /// In en, this message translates to:
  /// **'Expected base'**
  String get kanban_workflow_expected_base;

  /// Kanban Workflow preview (android-kanban-workflow-view): Workspace check: the base the run found.
  ///
  /// In en, this message translates to:
  /// **'Observed base'**
  String get kanban_workflow_observed_base;

  /// Kanban Workflow preview (android-kanban-workflow-view): Workspace check: whether the run wrote anything.
  ///
  /// In en, this message translates to:
  /// **'Writes'**
  String get kanban_workflow_writes;

  /// Kanban Workflow preview (android-kanban-workflow-view): The run reports it wrote nothing.
  ///
  /// In en, this message translates to:
  /// **'No write recorded'**
  String get kanban_workflow_no_write;

  /// Kanban Workflow preview (android-kanban-workflow-view): The run did not report whether it wrote.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get kanban_workflow_write_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get kanban_workflow_outcome_running;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get kanban_workflow_outcome_completed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get kanban_workflow_outcome_blocked;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Crashed'**
  String get kanban_workflow_outcome_crashed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Timed out'**
  String get kanban_workflow_outcome_timed_out;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Reclaimed'**
  String get kanban_workflow_outcome_reclaimed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Failed to start'**
  String get kanban_workflow_outcome_spawn_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Gave up'**
  String get kanban_workflow_outcome_gave_up;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Went stale'**
  String get kanban_workflow_outcome_stale;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Sent to review'**
  String get kanban_workflow_outcome_review;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Changes requested'**
  String get kanban_workflow_outcome_changes;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get kanban_workflow_outcome_scheduled;

  /// Kanban Workflow preview (android-kanban-workflow-view): Run outcome this build does not know.
  ///
  /// In en, this message translates to:
  /// **'Ended (outcome not recognized)'**
  String get kanban_workflow_outcome_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of a card's reported handoff.
  ///
  /// In en, this message translates to:
  /// **'Handoff evidence'**
  String get kanban_workflow_handoff_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff block before any completed attempt.
  ///
  /// In en, this message translates to:
  /// **'No handoff yet: no attempt has completed.'**
  String get kanban_workflow_handoff_not_yet;

  /// Kanban Workflow preview (android-kanban-workflow-view): A completed attempt without structured handoff fields.
  ///
  /// In en, this message translates to:
  /// **'No structured handoff. Any summary above is prose and is not read as evidence.'**
  String get kanban_workflow_handoff_unstructured;

  /// Kanban Workflow preview (android-kanban-workflow-view): Where the shown handoff came from.
  ///
  /// In en, this message translates to:
  /// **'From attempt {attempt} · run #{run} · proposed run metadata'**
  String kanban_workflow_provenance(int attempt, int run);

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff field.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get kanban_workflow_field_branch;

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff field: the base commit.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get kanban_workflow_field_base;

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff field: the resulting commit.
  ///
  /// In en, this message translates to:
  /// **'Result commit'**
  String get kanban_workflow_field_result;

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff field.
  ///
  /// In en, this message translates to:
  /// **'Changed paths'**
  String get kanban_workflow_field_paths;

  /// Kanban Workflow preview (android-kanban-workflow-view): Handoff field: check outcomes.
  ///
  /// In en, this message translates to:
  /// **'Checks'**
  String get kanban_workflow_field_checks;

  /// Kanban Workflow preview (android-kanban-workflow-view): A required handoff field is missing.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get kanban_workflow_not_reported;

  /// Kanban Workflow preview (android-kanban-workflow-view): Check outcome.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get kanban_workflow_check_passed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Check outcome.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get kanban_workflow_check_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Check outcome not reported.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get kanban_workflow_check_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state: every required field present.
  ///
  /// In en, this message translates to:
  /// **'Handoff reported (run #{run})'**
  String kanban_workflow_evidence_reported(int run);

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state: missing fields, named.
  ///
  /// In en, this message translates to:
  /// **'Handoff incomplete: missing {fields}'**
  String kanban_workflow_evidence_incomplete(String fields);

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state.
  ///
  /// In en, this message translates to:
  /// **'Handoff reports a failed check'**
  String get kanban_workflow_evidence_checks_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state.
  ///
  /// In en, this message translates to:
  /// **'Handoff base differs from the batch pin'**
  String get kanban_workflow_evidence_base_mismatch;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state for an archived prerequisite.
  ///
  /// In en, this message translates to:
  /// **'Archived without a handoff: satisfies scheduling only'**
  String get kanban_workflow_evidence_archived;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state.
  ///
  /// In en, this message translates to:
  /// **'Done, but no completed attempt recorded a handoff'**
  String get kanban_workflow_evidence_none;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state for an open prerequisite.
  ///
  /// In en, this message translates to:
  /// **'No handoff yet: still open'**
  String get kanban_workflow_evidence_not_yet;

  /// Kanban Workflow preview (android-kanban-workflow-view): Evidence state when the prerequisite is unreadable.
  ///
  /// In en, this message translates to:
  /// **'Evidence unknown: details could not be read'**
  String get kanban_workflow_evidence_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): Tag on values that are not canonical board fields.
  ///
  /// In en, this message translates to:
  /// **'Proposed · fixture'**
  String get kanban_workflow_tag_fixture_proposed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of the coordinator's batch record.
  ///
  /// In en, this message translates to:
  /// **'Beads batch'**
  String get kanban_workflow_batch_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get kanban_workflow_batch_issue;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get kanban_workflow_batch_batch;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field.
  ///
  /// In en, this message translates to:
  /// **'Lane'**
  String get kanban_workflow_batch_lane;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field.
  ///
  /// In en, this message translates to:
  /// **'Coordinator'**
  String get kanban_workflow_batch_coordinator;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field.
  ///
  /// In en, this message translates to:
  /// **'Pinned base'**
  String get kanban_workflow_batch_pin;

  /// Kanban Workflow preview (android-kanban-workflow-view): Batch record field: the issue-card link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get kanban_workflow_batch_link;

  /// Kanban Workflow preview (android-kanban-workflow-view): The link was read back on both sides.
  ///
  /// In en, this message translates to:
  /// **'Recorded on the issue and the card'**
  String get kanban_workflow_batch_link_verified;

  /// Kanban Workflow preview (android-kanban-workflow-view): The link is not verified on both sides.
  ///
  /// In en, this message translates to:
  /// **'Not yet recorded on the issue. The card stays held.'**
  String get kanban_workflow_batch_link_missing;

  /// Kanban Workflow preview (android-kanban-workflow-view): Lane role.
  ///
  /// In en, this message translates to:
  /// **'writer'**
  String get kanban_workflow_role_writer;

  /// Kanban Workflow preview (android-kanban-workflow-view): Lane role.
  ///
  /// In en, this message translates to:
  /// **'integration'**
  String get kanban_workflow_role_integration;

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of an integration card's evidence.
  ///
  /// In en, this message translates to:
  /// **'Integration'**
  String get kanban_workflow_integration_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Title of the A2UI checkpoint summary.
  ///
  /// In en, this message translates to:
  /// **'Integration checkpoints'**
  String get kanban_workflow_checkpoints_title;

  /// Kanban Workflow preview (android-kanban-workflow-view): Source caption of the checkpoint summary in the preview.
  ///
  /// In en, this message translates to:
  /// **'Synthetic fixture · proposed fields'**
  String get kanban_workflow_checkpoints_caption_fixture;

  /// Kanban Workflow preview (android-kanban-workflow-view): Source caption of the checkpoint summary on live data.
  ///
  /// In en, this message translates to:
  /// **'From the board\'s task and run reads'**
  String get kanban_workflow_checkpoints_caption_live;

  /// Kanban Workflow preview (android-kanban-workflow-view): Checkpoint: scheduler readiness.
  ///
  /// In en, this message translates to:
  /// **'Scheduler'**
  String get kanban_workflow_checkpoint_scheduler;

  /// Kanban Workflow preview (android-kanban-workflow-view): Checkpoint: prerequisites' handoffs.
  ///
  /// In en, this message translates to:
  /// **'Handoffs'**
  String get kanban_workflow_checkpoint_handoffs;

  /// Kanban Workflow preview (android-kanban-workflow-view): Integration section: the prerequisites it consumes.
  ///
  /// In en, this message translates to:
  /// **'Inputs'**
  String get kanban_workflow_inputs;

  /// Kanban Workflow preview (android-kanban-workflow-view): An input's scheduler state.
  ///
  /// In en, this message translates to:
  /// **'Scheduler: satisfied ({status})'**
  String kanban_workflow_scheduler_satisfied(String status);

  /// Kanban Workflow preview (android-kanban-workflow-view): An input's scheduler state.
  ///
  /// In en, this message translates to:
  /// **'Scheduler: still open ({status})'**
  String kanban_workflow_scheduler_open(String status);

  /// Kanban Workflow preview (android-kanban-workflow-view): An input the integration record does not list.
  ///
  /// In en, this message translates to:
  /// **'Not consumed by the integrator yet'**
  String get kanban_workflow_input_not_consumed;

  /// Kanban Workflow preview (android-kanban-workflow-view): An accepted input.
  ///
  /// In en, this message translates to:
  /// **'Accepted exact commit {sha} from run #{run}'**
  String kanban_workflow_input_accepted(String sha, int run);

  /// Kanban Workflow preview (android-kanban-workflow-view): A rejected input, with the recorded reason.
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {reason}'**
  String kanban_workflow_input_rejected(String reason);

  /// Kanban Workflow preview (android-kanban-workflow-view): Integration section.
  ///
  /// In en, this message translates to:
  /// **'Combined verification'**
  String get kanban_workflow_combined;

  /// Kanban Workflow preview (android-kanban-workflow-view): Label for a section's outcome line.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get kanban_workflow_outcome;

  /// Kanban Workflow preview (android-kanban-workflow-view): Combined verification has not run.
  ///
  /// In en, this message translates to:
  /// **'Not run yet'**
  String get kanban_workflow_combined_not_run;

  /// Kanban Workflow preview (android-kanban-workflow-view): The integration is running.
  ///
  /// In en, this message translates to:
  /// **'In progress; nothing recorded yet'**
  String get kanban_workflow_combined_in_progress;

  /// Kanban Workflow preview (android-kanban-workflow-view): Combined verification passed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get kanban_workflow_combined_passed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Combined verification failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get kanban_workflow_combined_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): A value that was not reported (distinct from failed).
  ///
  /// In en, this message translates to:
  /// **'Unknown: not reported'**
  String get kanban_workflow_unknown_value;

  /// Kanban Workflow preview (android-kanban-workflow-view): The integration's separate checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get kanban_workflow_checkout;

  /// Kanban Workflow preview (android-kanban-workflow-view): The combined revision.
  ///
  /// In en, this message translates to:
  /// **'Combined commit'**
  String get kanban_workflow_combined_sha;

  /// Kanban Workflow preview (android-kanban-workflow-view): A recorded conflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict'**
  String get kanban_workflow_conflict;

  /// Kanban Workflow preview (android-kanban-workflow-view): Integration section.
  ///
  /// In en, this message translates to:
  /// **'Guarded landing'**
  String get kanban_workflow_landing;

  /// Kanban Workflow preview (android-kanban-workflow-view): Landing outcome.
  ///
  /// In en, this message translates to:
  /// **'Not attempted'**
  String get kanban_workflow_landing_not_attempted;

  /// Kanban Workflow preview (android-kanban-workflow-view): Landing outcome.
  ///
  /// In en, this message translates to:
  /// **'Landed on the unchanged destination'**
  String get kanban_workflow_landing_landed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Landing outcome.
  ///
  /// In en, this message translates to:
  /// **'Refused: the destination moved'**
  String get kanban_workflow_landing_moved;

  /// Kanban Workflow preview (android-kanban-workflow-view): The destination ref.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get kanban_workflow_destination;

  /// Kanban Workflow preview (android-kanban-workflow-view): Destination's expected revision.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get kanban_workflow_expected;

  /// Kanban Workflow preview (android-kanban-workflow-view): Destination's observed revision.
  ///
  /// In en, this message translates to:
  /// **'Observed'**
  String get kanban_workflow_observed;

  /// Kanban Workflow preview (android-kanban-workflow-view): The revision landed.
  ///
  /// In en, this message translates to:
  /// **'Landed commit'**
  String get kanban_workflow_landed_sha;

  /// Kanban Workflow preview (android-kanban-workflow-view): Integration section.
  ///
  /// In en, this message translates to:
  /// **'Publication or deployment'**
  String get kanban_workflow_publication;

  /// Kanban Workflow preview (android-kanban-workflow-view): Nothing was recorded (neutral, not a failure).
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get kanban_workflow_not_recorded;

  /// Kanban Workflow preview (android-kanban-workflow-view): A recorded GitHub exact-head receipt.
  ///
  /// In en, this message translates to:
  /// **'PR exact head'**
  String get kanban_workflow_pr_head;

  /// Kanban Workflow preview (android-kanban-workflow-view): PR exact-head receipt.
  ///
  /// In en, this message translates to:
  /// **'{sha} · checks {outcome}. This is the PR head, not the combined result.'**
  String kanban_workflow_pr_head_body(String sha, String outcome);

  /// Kanban Workflow preview (android-kanban-workflow-view): Integration section owned by the coordinator.
  ///
  /// In en, this message translates to:
  /// **'Issue acceptance and closure'**
  String get kanban_workflow_issue;

  /// Kanban Workflow preview (android-kanban-workflow-view): Issue still open.
  ///
  /// In en, this message translates to:
  /// **'Open. Only the coordinator accepts and closes the issue.'**
  String get kanban_workflow_closure_open;

  /// Kanban Workflow preview (android-kanban-workflow-view): Issue accepted by the coordinator.
  ///
  /// In en, this message translates to:
  /// **'Accepted and closed by {coordinator} against {revision}'**
  String kanban_workflow_closure_accepted(String coordinator, String revision);

  /// Kanban Workflow preview (android-kanban-workflow-view): Issue state cannot be read on Android.
  ///
  /// In en, this message translates to:
  /// **'Not available here: Beads owns it'**
  String get kanban_workflow_closure_unavailable;

  /// Kanban Workflow preview (android-kanban-workflow-view): Names who owns later decisions; no control is offered.
  ///
  /// In en, this message translates to:
  /// **'Read only. The integrator lands with a guarded update; only the coordinator accepts and closes the issue.'**
  String get kanban_workflow_owners;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short A2UI checkpoint label: combined verification.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get kanban_workflow_cp_combined;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short A2UI checkpoint label: guarded landing.
  ///
  /// In en, this message translates to:
  /// **'Landing'**
  String get kanban_workflow_cp_landing;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short A2UI checkpoint label: publication or deployment.
  ///
  /// In en, this message translates to:
  /// **'Publication'**
  String get kanban_workflow_cp_publication;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short A2UI checkpoint label: issue acceptance and closure.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get kanban_workflow_cp_issue;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: open prerequisites.
  ///
  /// In en, this message translates to:
  /// **'Waiting on {count}'**
  String kanban_workflow_cp_waiting(int count);

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: held at intake.
  ///
  /// In en, this message translates to:
  /// **'Held'**
  String get kanban_workflow_cp_held;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: ready to schedule (not evidence).
  ///
  /// In en, this message translates to:
  /// **'Schedulable'**
  String get kanban_workflow_cp_schedulable;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: the card is done (not acceptance).
  ///
  /// In en, this message translates to:
  /// **'Card done'**
  String get kanban_workflow_cp_card_done;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: handoffs reported.
  ///
  /// In en, this message translates to:
  /// **'{reported} of {total}'**
  String kanban_workflow_cp_handoffs(int reported, int total);

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail when a prerequisite is unreadable.
  ///
  /// In en, this message translates to:
  /// **'{reported} of {total}, rest unknown'**
  String kanban_workflow_cp_handoffs_unknown(int reported, int total);

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: combined verification not run.
  ///
  /// In en, this message translates to:
  /// **'Not run'**
  String get kanban_workflow_cp_not_run;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: not reported (distinct from failed).
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get kanban_workflow_cp_unknown;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: landed on the unchanged destination.
  ///
  /// In en, this message translates to:
  /// **'Landed'**
  String get kanban_workflow_cp_landed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: landing refused because the destination moved (the native line says why).
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get kanban_workflow_cp_moved;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: issue open; the coordinator decides.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get kanban_workflow_cp_open;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: the coordinator accepted and closed the issue.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get kanban_workflow_cp_accepted;

  /// Kanban Workflow preview (android-kanban-workflow-view): Short checkpoint detail: issue state is not readable here.
  ///
  /// In en, this message translates to:
  /// **'Not readable'**
  String get kanban_workflow_cp_unreadable;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'Handoff reported'**
  String get kanban_workflow_ev_reported;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line: missing handoff fields.
  ///
  /// In en, this message translates to:
  /// **'Missing: {fields}'**
  String kanban_workflow_ev_missing(String fields);

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'A check failed'**
  String get kanban_workflow_ev_failed;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'Base differs from pin'**
  String get kanban_workflow_ev_base;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'Archived: no handoff'**
  String get kanban_workflow_ev_archived;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'No handoff'**
  String get kanban_workflow_ev_none;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'No handoff yet'**
  String get kanban_workflow_ev_not_yet;

  /// Kanban Workflow preview (android-kanban-workflow-view): Graph node evidence line.
  ///
  /// In en, this message translates to:
  /// **'Evidence unknown'**
  String get kanban_workflow_ev_unknown;

  /// MockStudio poster card: opens the live Studio when posters are unavailable.
  ///
  /// In en, this message translates to:
  /// **'Open Studio'**
  String get mock_open_studio;

  /// MockStudio state: the mock with its data.
  ///
  /// In en, this message translates to:
  /// **'Populated'**
  String get mock_state_populated;

  /// MockStudio state: loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get mock_state_loading;

  /// MockStudio state: empty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get mock_state_empty;

  /// MockStudio state: error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get mock_state_error;

  /// MockStudio width class below 600dp.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get mock_width_compact;

  /// MockStudio width class 600–839dp.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get mock_width_medium;

  /// MockStudio width class 840dp and wider.
  ///
  /// In en, this message translates to:
  /// **'Expanded'**
  String get mock_width_expanded;

  /// MockStudio chrome: label of the platform (pack) switcher.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get mock_platform_group;

  /// MockStudio chrome: label of the width class switcher.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get mock_width_group;

  /// MockStudio chrome: label of the state switcher.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get mock_state_group;

  /// MockStudio chrome: opens a menu to add a platform the mock does not target.
  ///
  /// In en, this message translates to:
  /// **'More platforms'**
  String get mock_more_platforms;

  /// MockStudio chrome: stores the platforms the owner added on the mock's next revision.
  ///
  /// In en, this message translates to:
  /// **'Keep platforms'**
  String get mock_keep_platforms;

  /// MockStudio Comment mode toggle; TalkBack reads it with its on/off state.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get mock_comment;

  /// MockStudio toggle between the single view and the artboard (every state and platform as frames); TalkBack reads it with its on/off state.
  ///
  /// In en, this message translates to:
  /// **'Artboard'**
  String get mock_artboard;

  /// MockStudio revision chip: revision number and the size of the patch that made it.
  ///
  /// In en, this message translates to:
  /// **'r{revision} · {bytes} B'**
  String mock_revision_chip(int revision, int bytes);

  /// MockStudio revision chip for a revision made without a patch.
  ///
  /// In en, this message translates to:
  /// **'r{revision}'**
  String mock_revision_chip_first(int revision);

  /// MockStudio inspector sheet title: lint findings and waived rules.
  ///
  /// In en, this message translates to:
  /// **'Mock details'**
  String get mock_inspector_title;

  /// MockStudio chrome: opens the lint findings of a refused revision.
  ///
  /// In en, this message translates to:
  /// **'Lint findings'**
  String get mock_findings_open;

  /// MockStudio inspector: heading of the failing lint rules of the latest refused attempt.
  ///
  /// In en, this message translates to:
  /// **'Refused by lint rules'**
  String get mock_findings_title;

  /// MockStudio lint finding: the owner waives this rule for this mock only.
  ///
  /// In en, this message translates to:
  /// **'Waive for this mock'**
  String get mock_waive;

  /// MockStudio waive dialog title; rule is a lint rule id such as SLOP-01.
  ///
  /// In en, this message translates to:
  /// **'Waive {rule}?'**
  String mock_waive_title(String rule);

  /// MockStudio waive dialog: label of the required reason field.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get mock_waive_reason;

  /// MockStudio waive dialog: hint of the reason field.
  ///
  /// In en, this message translates to:
  /// **'Why this rule doesn\'t apply here'**
  String get mock_waive_reason_hint;

  /// MockStudio waive dialog: confirm button.
  ///
  /// In en, this message translates to:
  /// **'Waive'**
  String get mock_waive_confirm;

  /// MockStudio: the waive call failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t waive the rule.'**
  String get mock_waive_failed;

  /// MockStudio inspector: heading of the rules the owner waived for this mock.
  ///
  /// In en, this message translates to:
  /// **'Waived rules'**
  String get mock_waivers_title;

  /// MockStudio inspector: no waived rules.
  ///
  /// In en, this message translates to:
  /// **'No rules are waived.'**
  String get mock_no_waivers;

  /// MockStudio inspector: removes a waiver; the next edit is linted in full.
  ///
  /// In en, this message translates to:
  /// **'Remove waiver'**
  String get mock_waiver_remove;

  /// MockStudio comment box: hint of the comment field.
  ///
  /// In en, this message translates to:
  /// **'Your comment'**
  String get mock_comment_hint;

  /// MockStudio comment box: checkbox; sends the comment at once instead of adding it to the tray.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get mock_send_now;

  /// MockStudio comment box: confirm when Send now is off.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mock_comment_add;

  /// MockStudio: sends comments as one message.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get mock_comment_send;

  /// MockStudio tray: number of unsent comments.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String mock_tray_count(int count);

  /// MockStudio tray after a revision: comments the agent closed and still open.
  ///
  /// In en, this message translates to:
  /// **'{done} done · {open} open'**
  String mock_tray_status(int done, int open);

  /// MockStudio tray: opens the Review sheet.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get mock_review;

  /// MockStudio tray: more than 20 unsent comments; Send is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Send up to 20 at a time'**
  String get mock_send_limit;

  /// MockStudio tray: the gateway does not advertise ui.mock; comments are kept.
  ///
  /// In en, this message translates to:
  /// **'This gateway can\'t take comments on a mock yet.'**
  String get mock_send_unavailable;

  /// MockStudio: a send failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send. Your comments are kept.'**
  String get mock_send_failed;

  /// MockStudio Review sheet title.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get mock_review_title;

  /// MockStudio Review: unsent comments.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get mock_review_unsent;

  /// MockStudio Review: sent comments the agent has not closed.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get mock_review_open;

  /// MockStudio Review: comments the agent closed.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mock_review_done;

  /// MockStudio Review: optional note sent before the numbered comments.
  ///
  /// In en, this message translates to:
  /// **'Note for the whole batch (optional)'**
  String get mock_review_note;

  /// MockStudio Review: switch that shows hidden done pins again until the Studio closes.
  ///
  /// In en, this message translates to:
  /// **'Show done pins'**
  String get mock_show_done_pins;

  /// MockStudio Review: opens the list of the mock's labelled parts, to comment without pointing.
  ///
  /// In en, this message translates to:
  /// **'Comment on a part…'**
  String get mock_comment_on_part;

  /// MockStudio: title of the labelled parts list.
  ///
  /// In en, this message translates to:
  /// **'Parts of this mock'**
  String get mock_parts_title;

  /// MockStudio: the parts list is empty.
  ///
  /// In en, this message translates to:
  /// **'No labelled parts in this state.'**
  String get mock_parts_empty;

  /// MockStudio Review: edit an unsent comment.
  ///
  /// In en, this message translates to:
  /// **'Edit comment'**
  String get mock_edit_comment;

  /// MockStudio Review: delete an unsent comment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get mock_delete_comment;

  /// MockStudio: an open comment whose part a later revision removed; it is sent without a part.
  ///
  /// In en, this message translates to:
  /// **'Part removed'**
  String get mock_part_removed;

  /// MockStudio: puts a done comment back in the tray.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get mock_reopen;

  /// MockStudio Review: an unsent comment that reopens done comment n.
  ///
  /// In en, this message translates to:
  /// **'Reopens {n}'**
  String mock_reopens(int n);

  /// MockStudio done pin detail: the owner's comment.
  ///
  /// In en, this message translates to:
  /// **'Your comment'**
  String get mock_done_your_comment;

  /// MockStudio done pin detail: the agent's one-line reply, shown as plain text.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get mock_done_reply;

  /// MockStudio done pin detail: comment on the same part again.
  ///
  /// In en, this message translates to:
  /// **'New comment'**
  String get mock_new_comment;

  /// MockStudio Review row title: comment number and the part's label.
  ///
  /// In en, this message translates to:
  /// **'{n}. {label}'**
  String mock_pin_label(int n, String label);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Gemini'**
  String get gemini_settings_title;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Antigravity on your subscription and the metered Gemini API'**
  String get gemini_settings_summary;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get route_label_subscription;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Metered'**
  String get route_label_metered;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get route_label_experimental;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Antigravity'**
  String get gemini_antigravity;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Gemini through the agy CLI on the Mac, paid by your Antigravity subscription.'**
  String get gemini_antigravity_summary;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get gemini_status_ready;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get gemini_status_not_signed_in;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get gemini_status_not_installed;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get gemini_status_unknown;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Hermes learns this when an Antigravity chat starts or the model list is refreshed.'**
  String get gemini_status_unknown_detail;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Run `agy` once on the Mac to sign in'**
  String get gemini_sign_in_instruction;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Install Antigravity CLI on the Mac'**
  String get gemini_install_instruction;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get gemini_default_model;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Antigravity’s own default'**
  String get gemini_agy_default;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Close an idle session after'**
  String get gemini_idle_timeout;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String gemini_minutes(int minutes);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Gemini API'**
  String get gemini_api;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Use the Gemini API'**
  String get gemini_api_switch;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Paid per call from your Google developer credit.'**
  String get gemini_paid_per_call;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Spend shown here is Hermes’ estimate, not Google’s bill.'**
  String get gemini_estimate_note;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'1Password reference'**
  String get gemini_key_ref_label;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'op://vault/item/field'**
  String get gemini_key_ref_hint;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Hermes reads the key from 1Password and keeps it in memory only.'**
  String get gemini_key_ref_helper;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Enter the key’s 1Password reference first'**
  String get gemini_key_ref_needed;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'A reference starts with op://. The key itself is never accepted.'**
  String get gemini_key_ref_invalid;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get gemini_key_test;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Key works'**
  String get gemini_key_works;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'The Gemini API key from 1Password was refused'**
  String get gemini_key_refused;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Cannot reach 1Password Connect'**
  String get gemini_key_unreachable;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Use the Gemini API for'**
  String get gemini_use_for;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get gemini_use_chats;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'A chat you set to a Gemini API model'**
  String get gemini_use_chats_detail;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Delegated tasks'**
  String get gemini_use_delegation;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Threads and workers asked to run on a Gemini API model'**
  String get gemini_use_delegation_detail;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Background tasks'**
  String get gemini_use_background;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Titles, summaries, compression and other side calls'**
  String get gemini_use_background_detail;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Monthly budget (USD)'**
  String get gemini_budget;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'From your stated Google developer credit; not checked'**
  String get gemini_budget_note;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'{spent} of {budget} this month (estimate)'**
  String gemini_budget_spent(String spent, String budget);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Gemini API budget, {spent} of {budget} used this month (estimate)'**
  String gemini_budget_semantics(String spent, String budget);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Budget reached'**
  String get gemini_budget_reached;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'{percent}% of this month’s budget used'**
  String gemini_budget_warning(int percent);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'{tokens} tokens · {calls} calls this month'**
  String gemini_tokens_this_month(int tokens, int calls);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'At the limit'**
  String get gemini_at_limit;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get gemini_at_limit_stop;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Fall back'**
  String get gemini_at_limit_fallback;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Fall back moves the chat to {model} ({provider})'**
  String gemini_fallback_model(String model, String provider);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Turn on the Gemini API in Settings'**
  String get route_reason_turn_on_gemini;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Link the Gemini API key’s 1Password reference in Settings'**
  String get route_reason_link_key;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'The Gemini API does not list this model'**
  String get route_reason_not_listed;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Antigravity is not signed in. Run `agy` once on the Mac to sign in.'**
  String get route_reason_not_signed_in;

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'{spent} of {budget} this month'**
  String model_sheet_budget_line(String spent, String budget);

  /// Gemini chat routes (openspec gemini-chat-routes).
  ///
  /// In en, this message translates to:
  /// **'Change model'**
  String get route_error_change_model;

  /// Screen reader hint on the inline poster of a Vega-Lite chart (openspec hermes-catalog-v1-1, C3-D9a): a tap opens the live view in the workspace.
  ///
  /// In en, this message translates to:
  /// **'Opens the live chart, where you can brush and filter'**
  String get vega_lite_open_live_hint;

  /// Settled project access card (hmy-06un).
  ///
  /// In en, this message translates to:
  /// **'Bound to {project}'**
  String scope_decision_receipt_bound(String project);

  /// Settled project access card (hmy-06un).
  ///
  /// In en, this message translates to:
  /// **'Switched to {project}'**
  String scope_decision_receipt_switched(String project);

  /// Settled project access card (hmy-06un).
  ///
  /// In en, this message translates to:
  /// **'Allowed once'**
  String get scope_decision_receipt_allowed_once;

  /// Settled project access card (hmy-06un).
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get scope_decision_receipt_denied;

  /// Chat header scope pill while the chat binds to its project, read by screen readers (chat-header-scope-pill).
  ///
  /// In en, this message translates to:
  /// **'Binding to {name}'**
  String chat_title_binding(String name);

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Project access request'**
  String get scope_decision_title_project;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Cross-project access request'**
  String get scope_decision_title_cross_project;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Current scope'**
  String get scope_decision_label_current_scope;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get scope_decision_label_destination;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Actor'**
  String get scope_decision_label_actor;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Worker goal'**
  String get scope_decision_label_worker_goal;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Operation'**
  String get scope_decision_label_operation;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get scope_decision_label_target;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get scope_decision_action_allow_once;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Switch project'**
  String get scope_decision_action_switch;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Bind project'**
  String get scope_decision_action_bind;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get scope_decision_action_deny;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Current project'**
  String get scope_decision_scope_current_project;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Quick Chat (unassigned)'**
  String get scope_decision_scope_quick_chat;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get scope_decision_scope_unassigned;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Main chat agent'**
  String get scope_decision_actor_main;

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Worker ({id})'**
  String scope_decision_actor_worker(String id);

  /// Project access card (hmy-a70o).
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get scope_decision_actor_worker_unnamed;

  /// Secondary text button under an MCP App result in the chat; sends the view to the attached Hermes desktop app (mcp-apps-host).
  ///
  /// In en, this message translates to:
  /// **'Open on the Mac'**
  String get mcp_app_open_on_mac;

  /// Snackbar after Open on the Mac succeeded.
  ///
  /// In en, this message translates to:
  /// **'Sent to the Mac.'**
  String get mcp_app_open_on_mac_sent;

  /// Snackbar when the desktop app detached before Open on the Mac arrived.
  ///
  /// In en, this message translates to:
  /// **'The Mac is no longer attached. The result stays here.'**
  String get mcp_app_open_on_mac_detached;

  /// Snackbar when Open on the Mac failed for another reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open it on the Mac.'**
  String get mcp_app_open_on_mac_failed;

  /// Note beside an MCP App result when the owner has not turned MCP Apps on for its server. server is the MCP server name.
  ///
  /// In en, this message translates to:
  /// **'MCP Apps are off for {server} on this phone.'**
  String mcp_app_view_off(String server);

  /// Note beside an MCP App result when its interface could not be shown.
  ///
  /// In en, this message translates to:
  /// **'The interface could not be displayed.'**
  String get mcp_app_view_failed;

  /// Note when a second MCP App view opened and closed this one (at most one live view).
  ///
  /// In en, this message translates to:
  /// **'Another app view opened, so this one was closed.'**
  String get mcp_app_view_replaced;

  /// Settings row and page title: per-server opt-in for MCP App views on the phone.
  ///
  /// In en, this message translates to:
  /// **'MCP Apps on this phone'**
  String get mcp_apps_setting_title;

  /// Settings row summary when no server is opted in.
  ///
  /// In en, this message translates to:
  /// **'Off for every server'**
  String get mcp_apps_setting_off;

  /// Settings row summary: how many MCP servers are opted in.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{On for {count} server} other{On for {count} servers}}'**
  String mcp_apps_setting_on(int count);

  /// The open-channel risk statement shown on the MCP Apps settings page and in the confirmation dialog. Keep WebRTC and preconnect untranslated.
  ///
  /// In en, this message translates to:
  /// **'An MCP App runs a server\'s own code on this phone. This phone\'s WebView cannot block WebRTC from a blank frame or preconnect, so an app could send what it shows to any host, whatever network policy it declares.'**
  String get mcp_apps_risk;

  /// Confirmation dialog title before turning MCP Apps on for one server.
  ///
  /// In en, this message translates to:
  /// **'Turn on MCP Apps for {server}?'**
  String mcp_apps_confirm_title(String server);

  /// Confirmation dialog: the opt-in applies to this server only and can be revoked.
  ///
  /// In en, this message translates to:
  /// **'This applies to {server} only, from the next connection. You can turn it off here at any time.'**
  String mcp_apps_confirm_scope(String server);

  /// Confirm button of the MCP Apps opt-in dialog.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get mcp_apps_confirm_action;

  /// Group title above the MCP server switches.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get mcp_apps_servers;

  /// MCP Apps settings page when the gateway lists no MCP servers.
  ///
  /// In en, this message translates to:
  /// **'This gateway has no MCP servers.'**
  String get mcp_apps_no_servers;

  /// MCP Apps settings page when the server list could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the gateway\'s MCP servers. Servers you turned on are still listed.'**
  String get mcp_apps_load_failed;

  /// Settings row and page title: keys and sign-ins plugins, MCP servers and providers use.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get keys_title;

  /// Settings row summary under Keys.
  ///
  /// In en, this message translates to:
  /// **'Keys and sign-ins for plugins and providers'**
  String get keys_setting_summary;

  /// Intro under the Keys page title. Keep 1Password untranslated.
  ///
  /// In en, this message translates to:
  /// **'Keys and sign-ins your plugins use. Hermes keeps them in 1Password and never shows them again.'**
  String get keys_intro;

  /// Keys page group of failing slots, listed first.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get keys_group_attention;

  /// Keys page group title.
  ///
  /// In en, this message translates to:
  /// **'Plugins and MCP servers'**
  String get keys_group_plugins;

  /// Keys page group title.
  ///
  /// In en, this message translates to:
  /// **'Model and voice providers'**
  String get keys_group_providers;

  /// Status of a key whose last use or test succeeded.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get keys_working;

  /// Row status suffix: the last four characters of a key.
  ///
  /// In en, this message translates to:
  /// **'ends in {last4}'**
  String keys_ends_in(String last4);

  /// Status of an OAuth slot with a valid token.
  ///
  /// In en, this message translates to:
  /// **'Signed in · renews on its own'**
  String get keys_signed_in;

  /// Status of a key that exists and nothing has used yet.
  ///
  /// In en, this message translates to:
  /// **'Set · not used yet'**
  String get keys_set_untested;

  /// Status or detail line of a key still read from the gateway's .env file. Keep .env untranslated.
  ///
  /// In en, this message translates to:
  /// **'Set in .env'**
  String get keys_set_in_dotenv;

  /// Status of a slot with no value from any source.
  ///
  /// In en, this message translates to:
  /// **'No key'**
  String get keys_no_key;

  /// Status of an OAuth slot without a valid token.
  ///
  /// In en, this message translates to:
  /// **'Needs a sign-in'**
  String get keys_needs_sign_in;

  /// Status of a key the owner rejected with an authentication error.
  ///
  /// In en, this message translates to:
  /// **'Key rejected'**
  String get keys_rejected;

  /// Status of a rejected key with the HTTP status code, e.g. 401.
  ///
  /// In en, this message translates to:
  /// **'Key rejected ({code})'**
  String keys_rejected_code(String code);

  /// Status of an OAuth slot whose token was rejected.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get keys_sign_in_failed;

  /// Status this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get keys_status_unknown;

  /// Trailing label on a failing key row; opens its page.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get keys_fix;

  /// Trailing label on a slot row with no key.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get keys_add;

  /// Button that starts an OAuth sign-in for a slot.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get keys_sign_in;

  /// Keys page footer. Keep 1Password untranslated.
  ///
  /// In en, this message translates to:
  /// **'Stored in 1Password'**
  String get keys_stored_in_1password;

  /// Keys page footer naming the 1Password vault.
  ///
  /// In en, this message translates to:
  /// **'Stored in 1Password · {vault} vault'**
  String keys_stored_in_vault(String vault);

  /// Keys page when the gateway lists no slots.
  ///
  /// In en, this message translates to:
  /// **'No plugin, server or provider needs a key.'**
  String get keys_empty;

  /// Keys page error title when keys.list failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the gateway\'s keys'**
  String get keys_load_failed;

  /// Keys page on a gateway without keys.list.
  ///
  /// In en, this message translates to:
  /// **'This Hermes doesn\'t list keys yet. Update the gateway to manage keys here.'**
  String get keys_unsupported;

  /// Key page subtitle: the slot's owner is an MCP server.
  ///
  /// In en, this message translates to:
  /// **'MCP server'**
  String get keys_owner_mcp;

  /// Key page subtitle: the slot's owner is a plugin.
  ///
  /// In en, this message translates to:
  /// **'Plugin'**
  String get keys_owner_plugin;

  /// Key page subtitle: the slot's owner is a model or voice provider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get keys_owner_provider;

  /// Key page group title above the key's details.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get keys_section_key;

  /// Under the masked key: it can never be shown, only replaced.
  ///
  /// In en, this message translates to:
  /// **'Hidden for good. Replace it to change it.'**
  String get keys_hidden_for_good;

  /// Masked key when the last four characters are not known.
  ///
  /// In en, this message translates to:
  /// **'•••• •••• ••••'**
  String get keys_masked_unknown;

  /// When the key was added; date is already formatted.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String keys_added_on(String date);

  /// Which device added the key.
  ///
  /// In en, this message translates to:
  /// **'From {device}'**
  String keys_added_from(String device);

  /// Where the key is stored: the 1Password item's title.
  ///
  /// In en, this message translates to:
  /// **'1Password item “{title}”'**
  String keys_item_named(String title);

  /// Where the key is stored when the item title is unknown.
  ///
  /// In en, this message translates to:
  /// **'In 1Password'**
  String get keys_in_1password;

  /// The 1Password vault holding the key.
  ///
  /// In en, this message translates to:
  /// **'{vault} vault'**
  String keys_vault(String vault);

  /// Detail under 'Set in .env'. Keep .env untranslated.
  ///
  /// In en, this message translates to:
  /// **'In the gateway\'s .env file, not yet in 1Password.'**
  String get keys_dotenv_detail;

  /// Key page button that opens the replace sheet.
  ///
  /// In en, this message translates to:
  /// **'Replace key'**
  String get keys_replace;

  /// Key page button for a slot with no key.
  ///
  /// In en, this message translates to:
  /// **'Add key'**
  String get keys_add_key;

  /// Key page button: make the owner's cheapest real call now.
  ///
  /// In en, this message translates to:
  /// **'Test now'**
  String get keys_test_now;

  /// Test now button while the test runs.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get keys_testing;

  /// Key page button that removes the key after a dialog.
  ///
  /// In en, this message translates to:
  /// **'Remove key'**
  String get keys_remove;

  /// Remove dialog title.
  ///
  /// In en, this message translates to:
  /// **'Remove the {name} key?'**
  String keys_remove_title(String name);

  /// Remove dialog body: the slot is unmapped, the vault item is kept.
  ///
  /// In en, this message translates to:
  /// **'{owner} stops using it right away. The 1Password item is kept, so you can restore the key later.'**
  String keys_remove_body(String owner);

  /// Confirm button of the remove dialog.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get keys_remove_confirm;

  /// Snackbar when Test now or Remove failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the gateway. Try again.'**
  String get keys_action_failed;

  /// Key page status line; when is a short relative time like '9m ago'.
  ///
  /// In en, this message translates to:
  /// **'Last used {when}.'**
  String keys_last_used(String when);

  /// Key page status line; time is a clock time.
  ///
  /// In en, this message translates to:
  /// **'Last checked at {time}.'**
  String keys_last_checked_at(String time);

  /// Key page subtitle: how many tools the MCP server offers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} tool} other{{count} tools}}'**
  String keys_tool_count(int count);

  /// Add/replace sheet title for a slot that has a key.
  ///
  /// In en, this message translates to:
  /// **'Replace {name} key'**
  String keys_sheet_replace_title(String name);

  /// Add/replace sheet title for a slot with no key.
  ///
  /// In en, this message translates to:
  /// **'Add {name} key'**
  String keys_sheet_add_title(String name);

  /// Sheet intro; owner is the server or provider.
  ///
  /// In en, this message translates to:
  /// **'Paste a new key from {owner}. It goes straight to Hermes and is never shown again.'**
  String keys_sheet_body(String owner);

  /// Label of the obscured key field.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get keys_sheet_field_label;

  /// Hint inside the empty key field.
  ///
  /// In en, this message translates to:
  /// **'Paste key'**
  String get keys_sheet_field_hint;

  /// Button that pastes the clipboard into the key field.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get keys_sheet_paste;

  /// Helper under the empty key field.
  ///
  /// In en, this message translates to:
  /// **'Nothing pasted yet'**
  String get keys_sheet_nothing_pasted;

  /// Helper under the key field: the last four characters of what was pasted.
  ///
  /// In en, this message translates to:
  /// **'Pasted · ends in {last4}'**
  String keys_sheet_pasted_ends_in(String last4);

  /// Sheet step while the fingerprint prompt is up.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you'**
  String get keys_confirm_title;

  /// Why the confirmation is asked.
  ///
  /// In en, this message translates to:
  /// **'Saving a key changes what Hermes can reach.'**
  String get keys_confirm_body;

  /// Under the fingerprint icon.
  ///
  /// In en, this message translates to:
  /// **'Touch the sensor'**
  String get keys_confirm_touch;

  /// Text in the system biometric prompt.
  ///
  /// In en, this message translates to:
  /// **'Confirm to change a Hermes key'**
  String get keys_confirm_reason;

  /// When no strong biometric is enrolled; a PIN is not accepted.
  ///
  /// In en, this message translates to:
  /// **'Set up a fingerprint or face unlock on this phone to change keys.'**
  String get keys_confirm_unavailable;

  /// Sheet step while keys.set runs.
  ///
  /// In en, this message translates to:
  /// **'Saving to 1Password and testing with {owner}…'**
  String keys_sheet_saving(String owner);

  /// Sheet result title after a save.
  ///
  /// In en, this message translates to:
  /// **'Key saved'**
  String get keys_sheet_saved;

  /// Sheet result when the test passed.
  ///
  /// In en, this message translates to:
  /// **'{owner} accepted it. Now ends in {last4}.'**
  String keys_sheet_accepted(String owner, String last4);

  /// Sheet result when the gateway could not test yet.
  ///
  /// In en, this message translates to:
  /// **'Saved. Now ends in {last4}. Hermes checks it the next time {owner} is used.'**
  String keys_sheet_untested(String owner, String last4);

  /// Reminder after a replace.
  ///
  /// In en, this message translates to:
  /// **'The old key is gone from Hermes; revoke it in {owner} too.'**
  String keys_sheet_revoke_old(String owner);

  /// Sheet result when the test after save failed.
  ///
  /// In en, this message translates to:
  /// **'{owner} rejected the new key'**
  String keys_sheet_rejected_title(String owner);

  /// Rejected body while the previous key can still be restored.
  ///
  /// In en, this message translates to:
  /// **'It\'s saved and ends in {last4}, but it doesn\'t work. Restore the previous key, or try another.'**
  String keys_sheet_rejected_restore(String last4);

  /// Rejected body when there is no previous key to restore.
  ///
  /// In en, this message translates to:
  /// **'It\'s saved and ends in {last4}, but it doesn\'t work. Try another key.'**
  String keys_sheet_rejected_body(String last4);

  /// Button: put back the key the save replaced (offered for 10 minutes).
  ///
  /// In en, this message translates to:
  /// **'Restore previous key'**
  String get keys_sheet_restore;

  /// Button: back to the key field.
  ///
  /// In en, this message translates to:
  /// **'Try another key'**
  String get keys_sheet_try_another;

  /// Sheet step while keys.restore_previous runs.
  ///
  /// In en, this message translates to:
  /// **'Restoring the previous key…'**
  String get keys_sheet_restoring;

  /// Sheet result after a restore.
  ///
  /// In en, this message translates to:
  /// **'Previous key restored'**
  String get keys_sheet_restored;

  /// Sheet result body after a restore.
  ///
  /// In en, this message translates to:
  /// **'It ends in {last4} again.'**
  String keys_sheet_restored_body(String last4);

  /// Button that closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get keys_done;

  /// keys.set refused a used or expired nonce.
  ///
  /// In en, this message translates to:
  /// **'The confirmation expired. Save again.'**
  String get keys_error_nonce;

  /// keys.set failed and was rolled back.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save to 1Password. Nothing changed.'**
  String get keys_error_write_failed;

  /// keys.move_to_1password failed and was rolled back; the key stays in .env. Keep 1Password and .env untranslated.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t store the key in 1Password. Nothing changed; it\'s still in .env.'**
  String get keys_error_move_failed;

  /// keys.set refused: the vault item is not tagged hermes.
  ///
  /// In en, this message translates to:
  /// **'Hermes didn\'t create this 1Password item, so it won\'t change it.'**
  String get keys_error_not_hermes;

  /// keys.restore_previous refused: the 10 minutes passed or nothing was replaced.
  ///
  /// In en, this message translates to:
  /// **'There\'s no previous key to restore any more.'**
  String get keys_error_nothing_to_restore;

  /// Gateway without the keys write methods.
  ///
  /// In en, this message translates to:
  /// **'This Hermes can\'t change keys yet. Update the gateway to change keys here.'**
  String get keys_error_unsupported;

  /// Gateway without keys.sign_in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn\'t available on this gateway yet.'**
  String get keys_sign_in_unavailable;

  /// keys.sign_in started the gateway's OAuth flow.
  ///
  /// In en, this message translates to:
  /// **'Sign-in started on the gateway.'**
  String get keys_sign_in_started;

  /// keys.sign_in returned a page this device opened.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in your browser.'**
  String get keys_sign_in_in_browser;

  /// Key page row for a key still in .env. Keep 1Password untranslated.
  ///
  /// In en, this message translates to:
  /// **'Move to 1Password'**
  String get keys_move;

  /// Under Move to 1Password. Keep .env untranslated.
  ///
  /// In en, this message translates to:
  /// **'Hermes copies it, checks {owner} still works, then removes it from .env.'**
  String keys_move_detail(String owner);

  /// Move to 1Password row while the move runs.
  ///
  /// In en, this message translates to:
  /// **'Moving…'**
  String get keys_moving;

  /// Notice after a successful move.
  ///
  /// In en, this message translates to:
  /// **'Moved to 1Password'**
  String get keys_moved;

  /// Panel title when the owner failed its check after a move.
  ///
  /// In en, this message translates to:
  /// **'Move undone'**
  String get keys_move_undone;

  /// Panel body when a move was undone. Keep .env untranslated.
  ///
  /// In en, this message translates to:
  /// **'{owner} failed its check, so the key stays in .env.'**
  String keys_move_undone_body(String owner);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'ko',
    'pt',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
