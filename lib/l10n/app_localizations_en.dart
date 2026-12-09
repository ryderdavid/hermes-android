// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get all_servers => 'All servers';

  @override
  String server_menu(String label) {
    return 'Server $label: switch or settings';
  }

  @override
  String get ask_hermes => 'Ask Hermes';

  @override
  String get search_chats_and_projects => 'Search chats and projects';

  @override
  String get no_chats_or_projects_match => 'No chats or projects match.';

  @override
  String get new_chat_action => 'New chat';

  @override
  String get summarizing_conversation => 'Summarizing conversation…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'A one-off question. Archives itself after 72 hours; anything worth keeping is still remembered.';

  @override
  String get ai_full_text => 'AI + full-text';

  @override
  String get ai_search_model => 'AI search model';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'AI searched for: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'AI-assisted filing';

  @override
  String get api_key => 'API Key';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY from ~/.hermes/.env';

  @override
  String get active => 'Active';

  @override
  String get activity => 'Activity';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'Activity reads the durable turn journal to know what Hermes is doing. Check that the gateway is reachable, then try again.';

  @override
  String get add => 'Add';

  @override
  String get add_connection => 'Add Connection';

  @override
  String get add_cron_job => 'Add Cron Job';

  @override
  String get add_gateway_connection => 'Add Gateway Connection';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Add and update connections from the backup, keep the rest.';

  @override
  String get add_attachment => 'Add attachment';

  @override
  String get add_new_cron_job => 'Add new cron job';

  @override
  String get add_to_chat => 'Add to chat';

  @override
  String get all_chats => 'All chats';

  @override
  String get all_stored_message_content => 'All stored message content';

  @override
  String get allow_for_this_session => 'Allow for this session';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Allow matching commands until this Hermes session ends.';

  @override
  String get allow_once => 'Allow once';

  @override
  String get always_allow => 'Always allow';

  @override
  String get apply_to_this_chat => 'Apply to this chat';

  @override
  String get approval_needed => 'Approval needed';

  @override
  String get approval_needed_description =>
      'A command is waiting for your approval or denial.';

  @override
  String get approve => 'Approve';

  @override
  String get archive => 'Archive';

  @override
  String get archive_project => 'Archive project';

  @override
  String archive_2(Object projectName) {
    return 'Archive $projectName?';
  }

  @override
  String archive_3(Object name) {
    return 'Archive $name?';
  }

  @override
  String get archived => 'Archived';

  @override
  String get archived_conversations_appear_here =>
      'Archived conversations appear here.';

  @override
  String get archived_quick_chats => 'Archived quick chats';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artifacts, attachments, and generated media';

  @override
  String get ask_ai_to_find_a_conversation => 'Ask AI to find a conversation';

  @override
  String get assets => 'Assets';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Assets need a server-authoritative Assets index in the Hermes Gateway before they can be shown per project.';

  @override
  String get assets_unavailable => 'Assets unavailable';

  @override
  String get attach_image_or_file => 'Attach image or file';

  @override
  String get attachment_drafts => 'Attachment drafts';

  @override
  String attachment_of(Object index, Object total) {
    return 'Attachment $index of $total';
  }

  @override
  String get auto_device_default => 'Auto (device default)';

  @override
  String get auto_archives_after_72_hours => 'Auto-archives after 72 hours';

  @override
  String get automation => 'Automation';

  @override
  String get autonomous_agents => 'Autonomous agents';

  @override
  String get legacy_notice_recovery_off =>
      'Background recovery is off for this chat';

  @override
  String get background_task_completed => 'Background task complete';

  @override
  String get background_task_completed_description =>
      'A background terminal command finished.';

  @override
  String get backup_restore => 'Backup & restore';

  @override
  String backup_exported(Object destination) {
    return 'Backup exported — $destination';
  }

  @override
  String get base_url => 'Base URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'Binary preview is unavailable. Download the file to open it.';

  @override
  String get branch => 'Branch';

  @override
  String get branch_chat => 'Branch chat';

  @override
  String get branch_created_in_hermes_history =>
      'Branch created in Hermes history.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Browse and manage your Hermes Agent sessions from your phone. Connects to a Hermes dashboard running on your local network.';

  @override
  String get browse_server_files => 'Browse server files';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Browse the miniserver folders behind your projects';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancel_voice_input => 'Cancel voice input';

  @override
  String cannot_reach(Object host, Object port) {
    return 'Cannot reach $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'Cannot reach $host:$port. Check the host and port.';
  }

  @override
  String get change_ai_search_model => 'Change AI search model';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Changes the default for $label. Use the selector in a chat to override only that conversation.';
  }

  @override
  String get chat_actions => 'Chat actions';

  @override
  String get chats => 'Chats';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Chats from this gateway are not grouped yet. Grouping stays on this phone until the gateway can host projects.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Chats in this project will show their state and last activity here.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Chats that are not assigned to a Project';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Chats you start in this project will appear here, on every device signed in to this Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Check that the gateway is running and reachable, then try again.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Check the Dashboard connection and try again.';

  @override
  String get check_the_connection_and_try_again =>
      'Check the connection and try again.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Choose a small model to rewrite queries';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Choose an AI search model before using AI search.';

  @override
  String get choose_an_active_project_next => 'Choose an active Project next';

  @override
  String get choose_files => 'Choose files';

  @override
  String get choose_image => 'Choose image';

  @override
  String get choose_images => 'Choose images';

  @override
  String get choose_its_destination_space => 'Choose its destination space';

  @override
  String get clear_search => 'Clear search';

  @override
  String get close => 'Close';

  @override
  String get code_copied => 'Code copied';

  @override
  String approval_code_formatted(String language) {
    return '$language formatted';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Copy original';

  @override
  String get approval_code_copied => 'Copied';

  @override
  String get approval_code_layout => 'Code layout';

  @override
  String get coming_next => 'Coming next';

  @override
  String get command => 'Command';

  @override
  String get command_line_chats => 'Command-line chats';

  @override
  String get compatibility_mode => 'Compatibility mode';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Configure a valid Desktop Gateway URL before attaching files.';

  @override
  String get confirm_always_allow => 'Confirm always allow';

  @override
  String get confirm_passphrase => 'Confirm passphrase';

  @override
  String connecting_to(Object baseUrl) {
    return 'Connecting to $baseUrl...';
  }

  @override
  String get connection_issue => 'Connection issue';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Connection switched — the running reply continues on the server and will reattach automatically.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Connection, appearance, and device preferences';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Context: $effectiveContextLength tokens';
  }

  @override
  String get continue_label => 'Continue';

  @override
  String get continue_working => 'Continue working';

  @override
  String get conversations_in_this_project => 'Conversations in this project';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Copy code';

  @override
  String get copy_message => 'Copy message';

  @override
  String could_not_branch_chat(Object error) {
    return 'Could not branch chat: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Could not delete session: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Could not deny the command: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'Could not load AI search models: $error';
  }

  @override
  String get could_not_load_conversations => 'Could not load conversations';

  @override
  String get could_not_load_files => 'Could not load files';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Could not load models for this profile: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Could not load more chats: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Could not open the Hermes dashboard.';

  @override
  String get could_not_open_this_project => 'Could not open this project';

  @override
  String get could_not_preview_file => 'Could not preview file';

  @override
  String get could_not_reach_hermes => 'Could not reach Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Could not reach/authenticate the dashboard at $host:$dashboardPort. Check the port and credentials.';
  }

  @override
  String get could_not_read_activity => 'Could not read activity';

  @override
  String could_not_rename_chat(Object error) {
    return 'Could not rename chat: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Could not send the approval: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Could not skip the Hermes question.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Could not $action the project: $error';
  }

  @override
  String get couldn_t_delete_project => 'Couldn’t delete project';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Couldn’t load runs: $error';
  }

  @override
  String get couldn_t_move_conversation => 'Couldn’t move conversation';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Couldn’t move to $label: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Couldn’t prepare the shared files.';

  @override
  String get couldn_t_promote_conversation => 'Couldn’t promote conversation';

  @override
  String couldn_t_project(Object action) {
    return 'Couldn’t $action project';
  }

  @override
  String get create => 'Create';

  @override
  String get create_a_project => 'Create a project';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Create a project first, then chats can live inside it.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Create a space to separate related conversations.';

  @override
  String get create_branch => 'Create branch';

  @override
  String get credit_notifications => 'Credit notifications';

  @override
  String get credit_notifications_description =>
      'Credit usage was stopped or restored.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cron Jobs';

  @override
  String get cron_job_added => 'Cron job added';

  @override
  String get cron_job_updated => 'Cron job updated';

  @override
  String get cron_run => 'Cron run';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Cross-device ordering and reversible bulk organization';

  @override
  String get current_profile_default => 'Current profile default';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Custom proxy and dashboard details';

  @override
  String get dark => 'Dark';

  @override
  String get dashboard_proxy_settings => 'Dashboard / Proxy Settings';

  @override
  String get dashboard_password_optional => 'Dashboard Password (optional)';

  @override
  String get dashboard_port => 'Dashboard Port';

  @override
  String get dashboard_username_optional => 'Dashboard Username (optional)';

  @override
  String get dashboard_behind_proxy => 'Dashboard behind proxy';

  @override
  String get dashboard_path_prefix => 'Dashboard path prefix';

  @override
  String delegated_task(Object goal) {
    return 'Delegated task: $goal';
  }

  @override
  String get delete => 'Delete';

  @override
  String delete_2(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return 'Delete \"$title\" from the remote Hermes history? This cannot be undone.';
  }

  @override
  String get delete_cron_job => 'Delete Cron Job';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Delete connections that are not in the backup.';

  @override
  String delete_failed(Object error) {
    return 'Delete failed: $error';
  }

  @override
  String get delete_project => 'Delete project';

  @override
  String get delete_session => 'Delete session?';

  @override
  String delete_3(Object projectName) {
    return 'Delete $projectName?';
  }

  @override
  String deleted(Object name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'Delivery is uncertain; recovering without resending…';

  @override
  String get desktop_gateway_url_optional => 'Desktop Gateway URL (optional)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'Desktop Gateway is not configured for this connection.';

  @override
  String get desktop_app => 'Desktop app';

  @override
  String get developer_tool_calls => 'Developer tool calls';

  @override
  String get discord_chats => 'Discord chats';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get do_not_run_this_command => 'Do not run this command.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Documents, archives, audio, video, or data';

  @override
  String get download => 'Download';

  @override
  String download_failed(Object error) {
    return 'Download failed: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Durable facts Hermes keeps about you';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Durable work inside one of your projects, shared with Desktop.';

  @override
  String get edit => 'Edit';

  @override
  String get edit_connection => 'Edit Connection';

  @override
  String get edit_cron_job => 'Edit Cron Job';

  @override
  String get edit_gateway_connection => 'Edit Gateway Connection';

  @override
  String get edit_and_resend => 'Edit and resend';

  @override
  String get enable_notifications => 'Enable notifications';

  @override
  String get enable_notifications_description =>
      'Turning this off disables every notification below.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Enables file attachments through the Desktop remote gateway.';

  @override
  String get enter_a_name => 'Enter a name';

  @override
  String get enter_a_passphrase => 'Enter a passphrase.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Enter the passphrase for this backup.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Every conversation is already assigned to a Project.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Everything not yet native, in the authenticated web dashboard';

  @override
  String get explain_the_attached_content_clearly =>
      'Explain the attached content clearly.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Explain this content clearly:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Explicit choices adjust Android accessibility text size; System leaves it unchanged.';

  @override
  String get export_label => 'Export';

  @override
  String get export_share => 'Export / share';

  @override
  String get external_api_clients => 'External API clients';

  @override
  String get extra_high => 'Extra High';

  @override
  String get extract_tasks => 'Extract tasks';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extract the decisions, deadlines, owners, and actionable action items from the attached content.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extract the decisions, deadlines, owners, and actionable action items from this content:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Failed to add job: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Failed to load cron jobs';

  @override
  String get failed_to_load_memory => 'Failed to load memory';

  @override
  String get failed_to_load_messages => 'Failed to load messages';

  @override
  String get failed_to_load_settings => 'Failed to load settings';

  @override
  String get failed_to_load_skills => 'Failed to load skills';

  @override
  String failed_to_update_job(Object error) {
    return 'Failed to update job: $error';
  }

  @override
  String failed(Object error) {
    return 'Failed: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'File attached; document catalog registration is pending.';

  @override
  String get file_reference_added_to_chat => 'File reference added to chat';

  @override
  String get files => 'Files';

  @override
  String get fill_from_document => 'Fill from document';

  @override
  String get folder_is_empty => 'Folder is empty';

  @override
  String get folders => 'Folders';

  @override
  String get full_text => 'Full-text';

  @override
  String get gateway_api_access => 'Gateway API access';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Gateway connected, but the dashboard could not be reached or authenticated. Check the dashboard details, or clear them to skip.';

  @override
  String get gateway_path_prefix => 'Gateway path prefix';

  @override
  String get go_to_end => 'Go to end';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent for Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes could not accept the answer. Please try again.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes could not load your saved connections';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes did not accept the response. Please try again.';

  @override
  String get hermes_is_responding => 'Hermes is responding…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes is waiting for input…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes keeps Android accessibility text scaling active.';

  @override
  String get hermes_needs_your_input => 'Hermes needs your input';

  @override
  String get hermes_profile_optional => 'Hermes profile (optional)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Hermes profile must be a plain profile name such as \"sol\", not a path.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermes recovery is unavailable: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes stopped recovery safely. No prompt was resent.';

  @override
  String get hide_passphrase => 'Hide passphrase';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'Home needs your recent chats to know what deserves your attention. Check that the gateway is reachable, then try again.';

  @override
  String get host => 'Host';

  @override
  String get image_selection_was_interrupted_try_again =>
      'Image selection was interrupted. Try again.';

  @override
  String get import_label => 'Import';

  @override
  String get inbox => 'Inbox';

  @override
  String get inbox_is_clear => 'Inbox is clear';

  @override
  String get input_needed => 'Input needed';

  @override
  String get input_needed_description =>
      'Hermes asked a question or needs a password or secret.';

  @override
  String get insert_a_remote_file_reference =>
      'Insert a remote @file reference';

  @override
  String get invalid_port_number => 'Invalid port number.';

  @override
  String get job_paused => 'Job paused';

  @override
  String get job_resumed => 'Job resumed';

  @override
  String get job_triggered => 'Job triggered';

  @override
  String get label => 'Label';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Last activity $day/$month/$year';
  }

  @override
  String last(Object lastRun) {
    return 'Last: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Leave blank for default (8642; 443 with https)';

  @override
  String get leave_blank_for_default_9119 => 'Leave blank for default (9119)';

  @override
  String get light => 'Light';

  @override
  String listening(Object elapsed) {
    return 'Listening • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Listening, elapsed $elapsed';
  }

  @override
  String get load_more => 'Load more…';

  @override
  String get loading => 'Loading';

  @override
  String get location => 'Location';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Make sure the Gateway API Server is running\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Matches $name · $assigned';
  }

  @override
  String get memory => 'Memory';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'Memory entries are cross-session facts the agent remembers.\nThey are configured in ~/.hermes/config.yaml';

  @override
  String get merge => 'Merge';

  @override
  String get message => 'Message';

  @override
  String get message_hermes => 'Message Hermes…';

  @override
  String get composer_tap_to_type => 'Tap to type…';

  @override
  String get message_actions => 'Message actions';

  @override
  String get message_copied => 'Message copied';

  @override
  String get migrating => 'Migrating…';

  @override
  String get migration_complete => 'Migration complete';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'Migration failed. Local Spaces were kept unchanged.';

  @override
  String get migration_incomplete => 'Migration incomplete';

  @override
  String get migration_preview => 'Migration preview';

  @override
  String get model => 'Model';

  @override
  String get model_and_thinking_for_this_chat =>
      'Model and thinking for this chat';

  @override
  String model_was_not_changed(Object error) {
    return 'Model was not changed: $error';
  }

  @override
  String get move_attachment_next => 'Move attachment next';

  @override
  String get move_attachment_previous => 'Move attachment previous';

  @override
  String get move_chat => 'Move chat';

  @override
  String get move_conversation => 'Move conversation';

  @override
  String get move_to_project => 'Move to project';

  @override
  String get move_to_space => 'Move to space';

  @override
  String get moved_to_a_project => 'Moved to a Project';

  @override
  String moved_to(Object label) {
    return 'Moved to $label';
  }

  @override
  String get name => 'Name';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Name, prompt, and schedule are required';

  @override
  String get nav_activity => 'Activity';

  @override
  String get nav_projects => 'Projects';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Needs a correction-aware filing contract in the Hermes Gateway.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Needs a reachable Hermes dashboard. Check the host, port, and credentials of this connection.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Needs a server-authoritative Assets index in the Hermes Gateway.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Needs durable pin ordering, batch mutation, and undo contracts in the Hermes Gateway.';

  @override
  String get needs_you => 'Needs you';

  @override
  String get new_label => 'New';

  @override
  String get new_chat => 'New Chat';

  @override
  String get new_chat_2 => 'New chat';

  @override
  String new_chat_3(Object projectName) {
    return 'New chat · $projectName';
  }

  @override
  String get new_project => 'New project';

  @override
  String get new_space => 'New space';

  @override
  String next(Object nextRun) {
    return 'Next: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx injects auth — app sends clean requests';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'No TTS voices found.\nInstall Google Text-to-Speech and download voice data.';

  @override
  String get no_active_projects_on_this_gateway =>
      'No active Projects on this Gateway';

  @override
  String get no_activity_yet => 'No activity yet';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'No chat is blocked, running, or waiting to be resumed. Start a new one whenever you are ready.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'No chats in this project match “$searchQuery”.';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'No chats in this space yet. Tap + to start one.';

  @override
  String get no_chats_yet => 'No chats yet';

  @override
  String get no_connections => 'No connections';

  @override
  String get no_conversation_matches_this_view =>
      'No conversation matches this view.';

  @override
  String get no_cron_jobs => 'No cron jobs';

  @override
  String get no_folders_yet => 'No folders yet';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'No local spaces were found for this connection, so Projects are already the only organization in use here.';

  @override
  String get no_matches => 'No matches';

  @override
  String get no_memory_entries => 'No memory entries';

  @override
  String get no_message_content_matches => 'No message-content matches';

  @override
  String get no_new_messages => 'No new messages';

  @override
  String get no_projects_yet => 'No projects yet';

  @override
  String get no_runs_yet => 'No runs yet.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'No server project matches this name · $assigned';
  }

  @override
  String get no_sessions_yet => 'No sessions yet';

  @override
  String get no_skills_found => 'No skills found';

  @override
  String get no_spaces_on_this_device => 'No spaces on this device';

  @override
  String get no_text_shared => 'No text shared';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'No turn is blocked, in flight, or recently finished. Work you start will show up here.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'No turn needs your input or has failed.';

  @override
  String get no_unassigned_chats => 'No unassigned chats.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'Nothing changed in the last seven days.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Nothing has moved yet — this is only what a migration would do.';

  @override
  String get nothing_here => 'Nothing here';

  @override
  String get nothing_is_running => 'Nothing is running';

  @override
  String get nothing_needs_you => 'Nothing needs you';

  @override
  String get nothing_to_migrate => 'Nothing to migrate';

  @override
  String get notifications => 'Notifications';

  @override
  String get notifications_permission_denied =>
      'Notifications are blocked at the OS level. Enable them for this app in Android settings.';

  @override
  String get off_no_thinking => 'Off (no thinking)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Offline — showing the last known activity.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Offline — showing the last known chats';

  @override
  String get offline_showing_the_last_known_projects =>
      'Offline — showing the last known projects.';

  @override
  String get on_this_device => 'On this device';

  @override
  String get on_device => 'On-device';

  @override
  String get open_inbox => 'Open inbox';

  @override
  String open_inbox_2(Object count) {
    return 'Open inbox ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Open the Hermes dashboard';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Optional. For the Memory/Cron/Skills/Settings tabs. Leave blank to use the default dashboard port (9119) with no login.';

  @override
  String get organization => 'Organization';

  @override
  String get other_answer => 'Other answer';

  @override
  String get overview => 'Overview';

  @override
  String get passphrase => 'Passphrase';

  @override
  String get password_optional => 'Password (optional)';

  @override
  String get phone_or_tablet => 'Phone or tablet';

  @override
  String get pin_batch_and_undo => 'Pin, batch and undo';

  @override
  String get plugin_notifications => 'Plugin notifications';

  @override
  String get plugin_notifications_description =>
      'The gateway sent a notice while the app was in the background.';

  @override
  String get port => 'Port';

  @override
  String get preparing_attachments => 'Preparing attachments…';

  @override
  String get preview_truncated => 'Preview truncated';

  @override
  String get preview_unavailable => 'Preview unavailable';

  @override
  String get profile => 'Profile';

  @override
  String get profile_default_model => 'Profile default model';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Profile default set to $selectedModel. Chats with their own model keep that override.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Profile this connection chats as when the dashboard serves several profiles. Leave blank for an isolated per-profile dashboard.';

  @override
  String get project => 'Project';

  @override
  String get project_actions => 'Project actions';

  @override
  String get project_chat => 'Project chat';

  @override
  String get project_chats_unavailable => 'Project chats unavailable';

  @override
  String get projects => 'Projects';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Projects group related chats, files, and activity, and stay in sync with Hermes on your computer.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Projects need a Desktop Gateway connection. Add the Desktop Gateway URL to this connection to organize chats across your devices.';

  @override
  String get projects_unavailable => 'Projects unavailable';

  @override
  String get projects_activity_new_navigation =>
      'Projects, Activity — new navigation';

  @override
  String get promote_to_project => 'Promote to project';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Protect this backup';

  @override
  String get provider => 'Provider';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'Proxy injects auth; app sends clean requests';

  @override
  String get quick_chat => 'Quick chat';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Quick chats appear here after their retention period.';

  @override
  String get read_aloud => 'Read aloud';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'Read aloud is unavailable on this device';

  @override
  String get reading_response_aloud => 'Reading response aloud';

  @override
  String get ready_to_upload => 'Ready to upload';

  @override
  String get reasoning => 'Reasoning';

  @override
  String get recently_completed => 'Recently completed';

  @override
  String get recently_active => 'Recently active';

  @override
  String get recovering_hermes => 'Recovering Hermes…';

  @override
  String get refresh => 'Refresh';

  @override
  String get regenerate_response => 'Regenerate response';

  @override
  String get remove_attachment => 'Remove attachment';

  @override
  String get rename => 'Rename';

  @override
  String get rename_chat => 'Rename chat';

  @override
  String get rename_project => 'Rename project';

  @override
  String get rename_space => 'Rename space';

  @override
  String rename_2(Object projectName) {
    return 'Rename $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Rename $name';
  }

  @override
  String get replace => 'Replace';

  @override
  String get repositories => 'Repositories';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Research the attached content, verify the important claims, and cite sources.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Research this content, verify the important claims, and cite sources:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Reset failed: $retryError. The secure storage may need reinstall.';
  }

  @override
  String get reset_saved_connections => 'Reset saved connections';

  @override
  String get responding => 'Responding…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Response closed locally; gateway stop failed: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Response closed locally; no active gateway turn was found.';

  @override
  String get response_complete => 'Response complete';

  @override
  String get response_complete_description =>
      'A turn completed while the app was in the background.';

  @override
  String get response_ready => 'Response ready';

  @override
  String get response_stopped => 'Response stopped.';

  @override
  String get restore => 'Restore';

  @override
  String get restore_configuration => 'Restore configuration';

  @override
  String get restore_project => 'Restore project';

  @override
  String get retry => 'Retry';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Retry failed for $name. The draft and prompt were kept.';
  }

  @override
  String get retry_upload => 'Retry upload';

  @override
  String retrying(Object name) {
    return 'Retrying $name…';
  }

  @override
  String get review_local_spaces => 'Review local spaces';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Review or promote quick chats past their retention period';

  @override
  String get review_the_attached_content => 'Review the attached content.';

  @override
  String get run_only_this_command => 'Run only this command.';

  @override
  String get running_now => 'Running now';

  @override
  String get save => 'Save';

  @override
  String get save_changes => 'Save Changes';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Save a permanent rule in the Hermes configuration.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Save the durable facts from the attached content to memory, then confirm what was retained.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Save the durable facts from this content to memory, then confirm what was retained:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Save your connections and settings to an encrypted file, then restore them after reinstalling or on another device.';

  @override
  String save_2(Object filename) {
    return 'Save $filename';
  }

  @override
  String get schedule => 'Schedule';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Scheduled jobs and their last runs';

  @override
  String get scheduled_tasks => 'Scheduled tasks';

  @override
  String get script_only_no_agent => 'Script only (no agent)';

  @override
  String get scroll_horizontally => 'Scroll horizontally';

  @override
  String get search_all_chats => 'Search all chats';

  @override
  String get search_all_message_content => 'Search all message content';

  @override
  String get search_chats => 'Search chats';

  @override
  String get search_conversations => 'Search conversations';

  @override
  String get search_loaded_chats => 'Search loaded chats';

  @override
  String get search_mode => 'Search mode';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Select one option, or enter another answer.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Select one or more options, then continue.';

  @override
  String get select_text => 'Select text';

  @override
  String get send => 'Send';

  @override
  String send_failed(Object error) {
    return 'Send failed: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Sent — waiting for Hermes to confirm.';

  @override
  String get sent_hermes_is_still_working =>
      'Sent — Hermes is still working. The reply will appear here when it finishes.';

  @override
  String get send_message => 'Send message';

  @override
  String get send_test_notification => 'Send test notification';

  @override
  String get session_sources => 'Session Sources';

  @override
  String get session_deleted_from_remote_hermes =>
      'Session deleted from remote Hermes.';

  @override
  String session_search_failed(Object error) {
    return 'Session search failed: $error';
  }

  @override
  String get set_profile_default => 'Set profile default';

  @override
  String get settings => 'Settings';

  @override
  String get share_to_hermes => 'Share to Hermes';

  @override
  String get show_passphrase => 'Show passphrase';

  @override
  String get show_message_metadata_description =>
      'For debugging: shows each message\'s stored fields';

  @override
  String get signal_messages => 'Signal messages';

  @override
  String get skills => 'Skills';

  @override
  String skills_2(Object count) {
    return 'Skills ($count)';
  }

  @override
  String get skills_and_tools => 'Skills and tools';

  @override
  String get skip => 'Skip';

  @override
  String get slack_chats => 'Slack chats';

  @override
  String source(Object source) {
    return 'Source: $source';
  }

  @override
  String get space_actions => 'Space actions';

  @override
  String get spaces => 'Spaces';

  @override
  String get speak_to_hermes => 'Speak to Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'Speech recognition is unavailable';

  @override
  String get spoken_replies => 'Spoken replies';

  @override
  String get spoken_replies_off => 'Spoken replies off';

  @override
  String get spoken_replies_on => 'Spoken replies on';

  @override
  String get stalled_no_update_from_hermes => 'Stalled — no update from Hermes';

  @override
  String get start_something_new => 'Start something new';

  @override
  String get start_voice_input => 'Start voice input';

  @override
  String get starting_hermes => 'Starting Hermes…';

  @override
  String chat_header_working(int count) {
    return '$count working';
  }

  @override
  String chat_header_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need you',
      one: '$count needs you',
    );
    return '$_temp0';
  }

  @override
  String chat_header_failed(int count) {
    return '$count failed';
  }

  @override
  String chat_header_finished(int count) {
    return '$count finished';
  }

  @override
  String get chat_connection_reconnecting => 'Reconnecting';

  @override
  String get chat_connection_disconnected => 'Disconnected';

  @override
  String chat_title_project(String name) {
    return 'Project $name';
  }

  @override
  String get chat_title_show_threads => 'Show threads';

  @override
  String get thread_picker_manage => 'Manage';

  @override
  String thread_picker_slots(int used, int limit) {
    return '$used of $limit slots';
  }

  @override
  String get media_card_share => 'Share';

  @override
  String get media_card_download => 'Download file';

  @override
  String get media_card_tap_to_download => 'Tap to download';

  @override
  String get media_card_maximize => 'Maximize preview';

  @override
  String get media_card_close_preview => 'Close preview';

  @override
  String design_artifact_revision(int n) {
    return 'Revision $n';
  }

  @override
  String get design_artifact_superseded => 'Superseded';

  @override
  String get design_artifact_latest => 'Latest';

  @override
  String get design_artifact_current => 'Shown';

  @override
  String get design_artifact_revisions => 'Revisions';

  @override
  String get design_artifact_open_full_view => 'Open in full view';

  @override
  String design_artifact_based_on(int n) {
    return 'Based on revision $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, revision $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, revision $n, superseded';
  }

  @override
  String get full_view_reply => 'Reply';

  @override
  String get still_loading_your_projects => 'Still loading your projects.';

  @override
  String get stop => 'Stop';

  @override
  String get stop_response => 'Stop response';

  @override
  String get stop_voice_input => 'Stop voice input';

  @override
  String get submitted_waiting_for_hermes => 'Submitted, waiting for Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Suggest Projects and learn from your corrections';

  @override
  String get summarize_the_attached_content =>
      'Summarize the attached content.';

  @override
  String summarize_this_content(Object text) {
    return 'Summarize this content:\n\n$text';
  }

  @override
  String get switch_profile => 'Switch profile';

  @override
  String get system => 'System';

  @override
  String get take_photo => 'Take photo';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Tap + to add a remote Hermes Gateway\n(API Server, port 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Tap the + button to start a new chat';

  @override
  String get telegram_messages => 'Telegram messages';

  @override
  String get terminal_sessions => 'Terminal sessions';

  @override
  String get test_notification_body =>
      'If you can see this, native notifications are working.';

  @override
  String get test_notification_sent => 'Test notification sent.';

  @override
  String get test_notification_title => 'Hermes notification test';

  @override
  String get test_notification_unsupported =>
      'Could not send the notification — check that the OS allows notifications.';

  @override
  String get text_size => 'Text size';

  @override
  String get text_size_preview => 'Text size preview';

  @override
  String text_size_2(Object label) {
    return 'Text size: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'The API key could not be stored securely.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'The Project will move to Archived. Its chats and files stay intact, and you can restore it at any time.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'The Project will move to Archived. Its chats and files stay intact, and you can restore it later.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'The active profile did not return any selectable models.';

  @override
  String get the_backup_could_not_be_exported =>
      'The backup could not be exported.';

  @override
  String get the_backup_could_not_be_restored =>
      'The backup could not be restored.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'The connection could not be deleted safely.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'The connection could not be stored securely.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'The dashboard credentials could not be stored securely.';

  @override
  String get the_detached_reply_failed => 'The detached reply failed.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'The detached reply failed: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'The file contains your API keys and dashboard password, so it is encrypted. Without this passphrase the backup cannot be restored.';

  @override
  String get the_last_turn_failed => 'The last turn failed';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'The local connection store looks damaged ($errorType). You can reset the saved connections and start fresh. Chats on your gateway are not affected.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'The model only rewrites your question into a short full-text query. Hermes uses the provider credentials already configured on the host.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'The server has not reported folders for this project yet. Global Files stays available from More.';

  @override
  String get the_turn_failed => 'The turn failed';

  @override
  String get the_two_passphrases_do_not_match =>
      'The two passphrases do not match.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'The value is sent directly to the active Hermes gateway and is not saved by this Android app.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'There are no visible files in this server folder.';

  @override
  String get thinking_effort => 'Thinking effort';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'This Hermes gateway does not support opening a project yet. Update Hermes on the server to browse a project from your phone.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'This Hermes gateway is older than server-side projects, so chats stay grouped on this device only. Update Hermes to share the same projects across your devices.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'This Project needs a folder before you can start a chat in it. Add a folder and try again.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'This chat has no messages available in the Desktop session yet.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'This creates a permanent rule in Hermes. Review the full command before confirming.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'This gateway does not host projects yet. Update the gateway to organize chats across your devices.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'This permanently deletes the Project. Chats will not be deleted; they’ll return to Unassigned.';

  @override
  String get legacy_notice_live_only =>
      'Replies won\'t resume in the background';

  @override
  String get this_week => 'This week';

  @override
  String get titles_previews_and_models => 'Titles, previews, and models';

  @override
  String get trigger_now => 'Trigger now';

  @override
  String get turn_completed => 'Turn completed';

  @override
  String get turn_failed => 'Turn failed';

  @override
  String get turn_failed_description =>
      'A background turn ended with an error.';

  @override
  String get turn_recovery_failed => 'Turn recovery failed';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Unable to prepare this file. Try another one.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Unable to prepare this image. Try another one.';

  @override
  String unable_to_prepare(Object name) {
    return 'Unable to prepare $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Unable to read the selected image. The selection was kept.';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get unassigned_chats => 'Unassigned chats';

  @override
  String get untitled_chat => 'Untitled chat';

  @override
  String get untitled_session => 'Untitled session';

  @override
  String get update_api_key => 'Update API Key';

  @override
  String get upload_failed => 'Upload failed';

  @override
  String get upload_failed_tap_retry => 'Upload failed • tap retry';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Uploading $index/$total: $name';
  }

  @override
  String get use_as_is => 'Use as is';

  @override
  String get use_at_least_8_characters => 'Use at least 8 characters.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Use for cron jobs backed by scripts.';

  @override
  String get use_on_device => 'Use on-device';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Use the attached content to identify and fill the relevant document or form fields. Ask before submitting anything.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Use this content to identify and fill the relevant document or form fields. Ask before submitting anything:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Used for hosted path prefixes and for the Settings, Memory, Skills and Cron tabs. Leave username/password blank for an open dashboard, or enable proxied mode when your reverse proxy injects dashboard auth.';

  @override
  String get username_optional => 'Username (optional)';

  @override
  String using(Object displayName) {
    return 'Using $displayName…';
  }

  @override
  String get show_message_metadata => 'Show message metadata';

  @override
  String get voice => 'Voice';

  @override
  String voice_setup_failed(Object error) {
    return 'Voice setup failed: $error';
  }

  @override
  String get waiting_for_your_input => 'Waiting for your input';

  @override
  String get what_hermes_knows_how_to_do => 'What Hermes knows how to do';

  @override
  String get what_should_the_agent_do => 'What should the agent do?';

  @override
  String get whatsapp_messages => 'WhatsApp messages';

  @override
  String get which_project => 'Which project?';

  @override
  String get workspace => 'Workspace';

  @override
  String get wrap_lines => 'Wrap lines';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'You can attach up to $maxRemoteAttachmentDrafts items.';
  }

  @override
  String get your_answer => 'Your answer';

  @override
  String get e_g_dashboard => 'e.g. /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'e.g. /dashboard (proxy path before /api/)';

  @override
  String get e_g_profile_peter => 'e.g. /profile/peter';

  @override
  String get e_g_sol => 'e.g. sol';

  @override
  String get e_g_0_9_or_every_2h => 'e.g., 0 9 * * * or every 2h';

  @override
  String get e_g_daily_backup => 'e.g., Daily backup';

  @override
  String downloaded(Object filename) {
    return '$filename downloaded';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z, or hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      'e.g. /profile/peter (proxy path before /api/ and /v1/)';

  @override
  String and_more(Object count) {
    return 'and $count more';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chats',
      one: '$count chat',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · on this device only';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spaces',
      one: '$count space',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'no new projects needed';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects to create',
      one: '$count project to create',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions chats migrated · $createdProjects projects created';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions chats stayed in local Spaces and can be retried safely.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Recommended: small and inexpensive';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count msgs • $model • $time';
  }

  @override
  String get this_chat => 'this chat';

  @override
  String get profile_default => 'profile default';

  @override
  String minutes_ago(Object count) {
    return '${count}m ago';
  }

  @override
  String hours_ago(Object count) {
    return '${count}h ago';
  }

  @override
  String days_ago(Object count) {
    return '${count}d ago';
  }

  @override
  String get now_label => 'now';

  @override
  String get latest_label => 'Latest';

  @override
  String get new_activity_label => 'New activity';

  @override
  String new_count_indicator(Object count) {
    return '$count new';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new messages',
      one: '$count new message',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count delegated task(s) completed';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count delegated task(s) active';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## You';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Action';

  @override
  String get destination_label => 'Destination';

  @override
  String get preview_label => 'Preview';

  @override
  String get share_action_summarize => 'Summarize';

  @override
  String get share_action_explain => 'Explain';

  @override
  String get share_action_research => 'Research';

  @override
  String get share_action_remember => 'Remember';

  @override
  String get text_size_small => 'Small';

  @override
  String get text_size_default => 'Default';

  @override
  String get text_size_large => 'Large';

  @override
  String get text_size_extra_large => 'Extra large';

  @override
  String get text_size_use_system_description =>
      'Use Android accessibility text size exactly.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent% of the Android text size.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count file(s) skipped: limit, size, unreadable, or sensitive filename.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort now apply only to this chat.';
  }

  @override
  String get reasoning_minimal => 'Minimal';

  @override
  String get reasoning_low => 'Low';

  @override
  String get reasoning_medium => 'Medium';

  @override
  String get reasoning_high => 'High';

  @override
  String get reasoning_max => 'Max';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'Running';

  @override
  String get status_failed => 'Failed';

  @override
  String get status_done => 'Done';

  @override
  String get status_idle => 'Idle';

  @override
  String get upload_status_uploading => 'Uploading';

  @override
  String get upload_status_uploaded => 'Uploaded';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments',
      one: '$count attachment',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'create';

  @override
  String get action_rename => 'rename';

  @override
  String get action_archive => 'archive';

  @override
  String get action_restore => 'restore';

  @override
  String get action_delete => 'delete';

  @override
  String get migrate => 'Migrate';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assigned chats',
      one: '$count assigned chat',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Today';

  @override
  String get date_yesterday => 'Yesterday';

  @override
  String get date_earlier => 'Earlier';

  @override
  String get nav_home => 'Home';

  @override
  String get nav_more => 'More';

  @override
  String get status_completed => 'Completed';

  @override
  String get filter_all => 'All';

  @override
  String get filter_recent => 'Recent';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Key: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nvia `$provider`';
  }

  @override
  String get deny => 'Deny';

  @override
  String get connect => 'Connect';

  @override
  String get appearance => 'Appearance';

  @override
  String get connection_section => 'Connection';

  @override
  String get about => 'About';

  @override
  String version_label(Object version) {
    return 'Version $version';
  }

  @override
  String get matched => 'Matched';

  @override
  String get search => 'Search';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get reasoning_off => 'Off';

  @override
  String get hermes_response_ready => 'Hermes response ready';

  @override
  String get admin_password_needed => 'Administrator password needed';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes needs a sudo password for the pending terminal command.';

  @override
  String get sudo_password => 'Sudo password';

  @override
  String get secret_needed => 'Secret needed';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes needs a secret for the pending skill.';

  @override
  String get secret_value => 'Secret value';

  @override
  String get attached_file => 'Attached file';

  @override
  String get pin_on_this_device => 'Pin on this device';

  @override
  String get unpin_on_this_device => 'Unpin on this device';

  @override
  String get pinned_on_this_device => 'Pinned on this device';

  @override
  String get could_not_save_chat_pin =>
      'Could not save chat pin on this device';

  @override
  String get update_available => 'Update available';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'A newer Hermes Android build is available on GitHub.';

  @override
  String get release_notes => 'Release notes';

  @override
  String get view_release => 'View release';

  @override
  String get skip_this_version => 'Skip this version';

  @override
  String get later => 'Later';

  @override
  String get check_for_updates => 'Check for updates';

  @override
  String get check_for_updates_on_launch => 'Check for updates on launch';

  @override
  String get you_re_on_the_latest_version => 'You’re on the latest version.';

  @override
  String get couldn_t_check_for_updates => 'Couldn’t check for updates.';

  @override
  String get chat_density => 'Chat density';

  @override
  String chat_density_2(Object label) {
    return 'Chat density: $label';
  }

  @override
  String get chat_density_comfortable => 'Comfortable';

  @override
  String get chat_density_compact => 'Compact';

  @override
  String get chat_density_comfortable_description =>
      'Roomier bubbles with a sender label above each message.';

  @override
  String get chat_density_compact_description =>
      'Tighter, unlabelled bubbles so more messages fit on screen.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'Compact removes the You and Hermes labels and trims bubble padding, spacing, and side margins.';

  @override
  String get material_you_fork_build => 'Material You fork';

  @override
  String get fork_repository_on_github => 'Fork on GitHub';

  @override
  String get upstream_project => 'Upstream project';

  @override
  String get color_label => 'Color';

  @override
  String get color_wallpaper => 'Wallpaper';

  @override
  String get color_hermes_gold => 'Hermes gold';

  @override
  String get color_blue => 'Blue';

  @override
  String get color_green => 'Green';

  @override
  String get color_purple => 'Purple';

  @override
  String get color_pink => 'Pink';

  @override
  String get color_wallpaper_description => 'Matches your wallpaper';

  @override
  String get color_wallpaper_unavailable =>
      'Wallpaper colors need Android 12 or later';

  @override
  String get pure_black => 'Pure black';

  @override
  String get pure_black_description => 'Use a black background in dark theme';

  @override
  String search_connection(String label) {
    return 'Search $label';
  }

  @override
  String get more_approval_options => 'More ways to allow';

  @override
  String get appearance_summary => 'Theme, color, text size and chat density';

  @override
  String get theme_label => 'Theme';

  @override
  String get text_and_chats => 'Text and chats';

  @override
  String get appearance_preview_question => 'How will replies look?';

  @override
  String get appearance_preview_answer =>
      'Like this — your colors, your text size.';

  @override
  String get chat_icons => 'Chat icons';

  @override
  String get chat_icons_letter => 'Letter';

  @override
  String get chat_icons_on_device => 'On device';

  @override
  String get chat_icons_by_hermes => 'By Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'The first letter of the chat title, on the same shape for every chat.';

  @override
  String get chat_icons_on_device_blurb =>
      'An icon matched to the chat title on this phone. Instant and private, but it only knows common topics.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes reads each chat title and picks an icon from the Material set. A new chat shows the on-device match until Hermes answers.';

  @override
  String get chat_icons_mixed_shapes => 'Mixed shapes';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Each chat keeps a shape picked at random';

  @override
  String get chat_icons_relabel => 'Relabel all chats';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled labelled by Hermes · $waiting waiting';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Only chat titles are sent, in batches, to a hidden chat on $connection. It uses this profile\'s default model.';
  }

  @override
  String get agent_sudo_credential_title => 'Agent SUDO password';

  @override
  String get agent_sudo_credential_subtitle_saved =>
      'Saved on this device (Keystore-protected). Never shown or logged.';

  @override
  String get agent_sudo_credential_subtitle_not_saved => 'Not saved';

  @override
  String get agent_sudo_auto_answer => 'Answer sudo automatically';

  @override
  String get agent_sudo_auto_answer_subtitle =>
      'Hermes on this connection can run sudo without asking you each time. The password is only sent to this connection\'s gateway.';

  @override
  String get agent_sudo_save => 'Save SUDO password';

  @override
  String get agent_sudo_clear => 'Clear saved password';

  @override
  String get agent_sudo_audit_title => 'Auto-answered requests';

  @override
  String get agent_sudo_audit_empty => 'None yet';

  @override
  String get agent_sudo_password_dialog_title => 'Save SUDO password';

  @override
  String get agent_sudo_password_dialog_hint => 'Mac admin (sudo) password';

  @override
  String get agent_sudo_password_confirm_hint => 'Repeat the password';

  @override
  String get agent_sudo_password_mismatch => 'The passwords do not match';

  @override
  String get agent_sudo_password_empty => 'Enter a password';

  @override
  String get agent_sudo_biometric_reason =>
      'Confirm to enable automatic sudo answers';

  @override
  String get agent_sudo_auto_answered_notice =>
      'Sudo request answered automatically';

  @override
  String get agent_sudo_clear_confirm =>
      'Clear the saved SUDO password? Automatic answers stop immediately.';

  @override
  String get agent_sudo_saved_snackbar => 'SUDO password saved';

  @override
  String get agent_sudo_cleared_snackbar => 'SUDO password cleared';

  @override
  String get agent_sudo_fetch => 'Allow Mac to fetch SUDO password';

  @override
  String get agent_sudo_fetch_subtitle =>
      'The paired Mac\'s Hermes can request and receive the actual password on demand. Every fetch is listed below and stops immediately when you turn this off or clear the password.';

  @override
  String get agent_sudo_fetch_notice => 'Paired Mac fetched the SUDO password';

  @override
  String get agent_sudo_audit_kind_fetch => 'fetch';

  @override
  String get agent_sudo_audit_kind_auto => 'auto-answer';

  @override
  String get agent_sudo_enable_cancelled =>
      'Enable cancelled — the toggle stays off.';

  @override
  String get agent_sudo_enable_needs_password =>
      'Save the SUDO password first to enable this.';

  @override
  String agent_sudo_enable_biometric_error(String code) {
    return 'Biometric check failed ($code) — re-enter the SUDO password to enable instead.';
  }

  @override
  String get activity_thinking => 'Thinking';

  @override
  String activity_failed_label(String summary) {
    return 'Failed: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Stopped: $summary';
  }

  @override
  String get activity_state_running => 'Running';

  @override
  String get activity_state_completed => 'Completed';

  @override
  String get activity_state_failed => 'Failed';

  @override
  String get activity_show_details => 'Show details';

  @override
  String get improvement_label => 'Improvement:';

  @override
  String get activity_hide_details => 'Hide details';

  @override
  String activity_completed_in(String duration) {
    return 'Completed in $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Failed after $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'Worked for $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Worked through $count steps',
      one: 'Worked through $count step',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed',
      one: '$count failed',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Show steps';

  @override
  String get turn_fold_hide_steps => 'Hide steps';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String duration_seconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ran $count commands',
      one: 'Ran $count command',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Read $count files',
      one: 'Read $count file',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edited $count files',
      one: 'Edited $count file',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ran $count searches',
      one: 'Ran $count search',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used $tool $count times',
      one: 'Used $tool $count time',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Command executions';

  @override
  String get activity_sheet_arguments => 'Arguments';

  @override
  String get activity_sheet_output => 'Output';

  @override
  String get activity_sheet_output_truncated => 'Output truncated';

  @override
  String get activity_sheet_details => 'Details';

  @override
  String get thread_state_running => 'Running';

  @override
  String get thread_state_needs_you => 'Needs you';

  @override
  String get thread_state_done => 'Done';

  @override
  String get thread_state_failed => 'Failed';

  @override
  String get thread_state_stopped => 'Stopped';

  @override
  String get thread_state_queued => 'Queued';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '$count tool',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Thread';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'Running';

  @override
  String get kanban_status_queued => 'Queued';

  @override
  String get kanban_status_blocked => 'Blocked';

  @override
  String get kanban_status_review => 'In review';

  @override
  String get kanban_status_done => 'Done';

  @override
  String get kanban_read_only => 'Read-only here · no Steer or Stop';

  @override
  String get kanban_latest_update => 'Latest update';

  @override
  String get kanban_why_blocked => 'Why it\'s blocked';

  @override
  String get kanban_run_transcript => 'Run transcript';

  @override
  String get kanban_run_history => 'Run history';

  @override
  String kanban_run_label(int number, String status) {
    return 'Run $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Interrupted';

  @override
  String get kanban_run_failed => 'Failed';

  @override
  String get kanban_run_timed_out => 'Timed out';

  @override
  String get kanban_run_released => 'Returned to queue';

  @override
  String get kanban_run_unknown => 'Status unknown';

  @override
  String get kanban_no_run_yet => 'No run yet';

  @override
  String get kanban_no_run_yet_body =>
      'The task is queued. Activity will appear here when a worker starts.';

  @override
  String get kanban_no_transcript => 'No transcript available for this run.';

  @override
  String get kanban_transcript_failed => 'Couldn\'t load the transcript.';

  @override
  String get threads_all => 'All';

  @override
  String get threads_paused_chip => 'Paused';

  @override
  String get threads_title => 'Threads';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used of $limit slots in use';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active threads',
      one: '$count active thread',
      zero: 'No threads are running',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Earlier threads';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count finished in this chat',
      one: '$count finished in this chat',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Stop thread';

  @override
  String get threads_stop_all => 'Stop all';

  @override
  String get threads_stop_all_title => 'Stop all threads?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This interrupts all $count running threads in this chat.',
      one: 'This interrupts the $count running thread in this chat.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Pause new threads';

  @override
  String get threads_resume_new => 'Resume new threads';

  @override
  String get threads_pause_gateway_wide =>
      'Pauses new threads for every chat on this gateway. Running threads keep going.';

  @override
  String get threads_paused_gateway_wide =>
      'New threads are paused for every chat on this gateway.';

  @override
  String threads_action_failed(String error) {
    return 'Couldn\'t reach the gateway: $error';
  }

  @override
  String get threads_already_finished => 'That thread had already finished.';

  @override
  String thread_of_chat(String chat) {
    return 'Thread of $chat';
  }

  @override
  String get thread_live => 'Live';

  @override
  String get thread_task_title => 'Task from the coordinator';

  @override
  String get thread_history_unavailable =>
      'The stored transcript could not be loaded.';

  @override
  String get thread_history_partial => 'Earlier steps are unavailable.';

  @override
  String get thread_live_tail_truncated =>
      'Showing the most recent activity. Earlier steps appear when the thread finishes.';

  @override
  String get thread_no_activity_yet => 'Nothing from this thread yet.';

  @override
  String get thread_live_unavailable =>
      'Live progress isn\'t available for this thread right now. Its full transcript appears when it finishes.';

  @override
  String get thread_live_failed =>
      'Couldn\'t load live progress. Trying again automatically.';

  @override
  String get thread_queued_waiting => 'Waiting for a free slot';

  @override
  String thread_queue_position(int position) {
    return 'Position $position in line';
  }

  @override
  String get thread_steer_hint => 'Steer this thread…';

  @override
  String get thread_steer_send => 'Steer';

  @override
  String get thread_steer_sent => 'Steer queued for the thread\'s next step.';

  @override
  String get thread_steer_acknowledged => 'The thread picked up your steer.';

  @override
  String get thread_steer_did_not_land =>
      'The thread finished before your steer landed. The text is kept so you can send it as a follow-up.';

  @override
  String get thread_steer_unsupported =>
      'This thread doesn\'t accept steering.';

  @override
  String get thread_steer_unavailable_gateway =>
      'This gateway can\'t steer threads.';

  @override
  String thread_steer_failed(String error) {
    return 'Couldn\'t send the steer: $error';
  }

  @override
  String get thread_follow_up_hint => 'Send a follow-up…';

  @override
  String get thread_follow_up_send => 'Continue thread';

  @override
  String get thread_continue_queued =>
      'Follow-up queued. It starts when a slot frees.';

  @override
  String get thread_continue_started => 'The thread is running again.';

  @override
  String thread_continue_rejected(String reason) {
    return 'The gateway refused the follow-up: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Couldn\'t send the follow-up: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Started $count threads',
      one: 'Started $count thread',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · finished';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · failed';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · stopped';
  }

  @override
  String get thread_report_no_summary => 'The thread returned no summary.';

  @override
  String get thread_report_show_full => 'Show full report';

  @override
  String get thread_report_show_less => 'Show less';

  @override
  String get thread_open => 'Open thread';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Continue $goal';
  }

  @override
  String get thread_continue_dialog_hint => 'What should it do next?';

  @override
  String thread_update_title(String goal) {
    return '$goal · update';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal asks';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count updates merged';
  }

  @override
  String get thread_reply => 'Reply';

  @override
  String get thread_let_coordinator_decide => 'Let coordinator decide';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Reply to $goal';
  }

  @override
  String get thread_reply_hint => 'Your answer';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'You answered: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'The coordinator answered: $answer';
  }

  @override
  String get thread_question_answered => 'Answered.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'The coordinator answered.';

  @override
  String get thread_question_deciding => 'Asked the coordinator to decide…';

  @override
  String get thread_question_expired =>
      'Expired without an answer. The thread carried on.';

  @override
  String get thread_question_cancelled => 'The thread stopped waiting.';

  @override
  String get thread_question_closed => 'No longer waiting for an answer.';

  @override
  String thread_reply_failed(String error) {
    return 'Couldn\'t send the reply: $error';
  }

  @override
  String get coordinator_mode => 'Coordinator mode';

  @override
  String get coordinator_mode_subtitle => 'Hand long work to threads';

  @override
  String get coordinator_mode_unavailable => 'The gateway must be updated';

  @override
  String get coordinator_default_new_chats => 'New chats use coordinator mode';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'The main chat hands longer work to background threads.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Couldn\'t change coordinator mode: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'From thread: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Thread finished';

  @override
  String get thread_notification_failed_title => 'Thread failed';

  @override
  String get thread_notification_question_title => 'A thread needs you';

  @override
  String get thread_notification_private_finished => 'A thread finished.';

  @override
  String get thread_notification_private_attention =>
      'A thread needs your attention.';

  @override
  String get notification_hide_content => 'Hide content in notifications';

  @override
  String get notification_hide_content_subtitle =>
      'Thread notifications only say that a thread finished or needs attention.';

  @override
  String get surfaces_setting_title => 'Let Hermes show interactive cards';

  @override
  String get surfaces_setting_subtitle =>
      'Answers can arrive as cards with controls. Applies from the next connection.';

  @override
  String get surface_untitled => 'Card';

  @override
  String get surface_status_streaming => 'Hermes is drawing this card…';

  @override
  String get surface_stream_drawing => 'Drawing…';

  @override
  String get surface_stream_drawing_controls =>
      'Drawing… buttons work when the card is finished';

  @override
  String get surface_stream_arriving => 'Card arriving';

  @override
  String surface_stream_ready(Object title) {
    return '$title, card ready';
  }

  @override
  String get surface_stream_failed => 'The card couldn\'t be finished.';

  @override
  String get surface_status_waiting => 'Hermes is waiting for your answer';

  @override
  String get surface_status_answered => 'Answered';

  @override
  String get surface_status_loading => 'Loading card…';

  @override
  String get surface_note_unsupported =>
      'Showing text: this app can\'t draw this card yet.';

  @override
  String get text_only_turn_mark => 'Answered by a local model, text only';

  @override
  String get surface_note_failed =>
      'Showing text: this card couldn\'t be drawn.';

  @override
  String get surface_note_removed => 'This card was removed.';

  @override
  String get surface_note_error => 'Hermes couldn\'t finish this card.';

  @override
  String get surface_note_unavailable =>
      'Showing text: the card couldn\'t be loaded.';

  @override
  String get surface_action_failed => 'That didn\'t go through. Try again.';

  @override
  String get surface_action_busy => 'Hermes is busy. Try again in a moment.';

  @override
  String get surface_action_stale =>
      'This card changed. Showing the latest version.';

  @override
  String get surface_action_closed => 'This card no longer takes actions.';

  @override
  String get surface_action_sent => 'Sent to Hermes';

  @override
  String get surface_local_change_not_kept =>
      'Your earlier change wasn\'t kept. The card has changed since.';

  @override
  String get artifact_poster_capture_failed =>
      'Couldn\'t make a preview of this page.';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => 'Warning';

  @override
  String get surface_a11y_status_error => 'Error';

  @override
  String get surface_a11y_status_info => 'Info';

  @override
  String get surface_a11y_status_pending => 'Pending';

  @override
  String get surface_a11y_status_running => 'Running';

  @override
  String get surface_a11y_trend_up => 'up';

  @override
  String get surface_a11y_trend_down => 'down';

  @override
  String get surface_a11y_trend_flat => 'no change';

  @override
  String get surface_a11y_progress_unknown => 'In progress';

  @override
  String get surface_expand => 'Expand';

  @override
  String get canvas_empty => 'This canvas is empty. Open it to start drawing.';

  @override
  String canvas_elements_count(Object count) {
    return 'Elements: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Links: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Edited $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'Not shown in this preview: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Canvas preview. $summary';
  }

  @override
  String get canvas_card_stale => 'Stale';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Stale · last read $time';
  }

  @override
  String get canvas_card_never_read => 'Stale · never read';

  @override
  String get canvas_status_running => 'Running';

  @override
  String get canvas_status_waiting => 'Waiting';

  @override
  String get canvas_status_done => 'Done';

  @override
  String get canvas_status_failed => 'Failed';

  @override
  String get canvas_status_open => 'Open';

  @override
  String get canvas_status_closed => 'Closed';

  @override
  String get canvas_status_unknown => 'Unknown';

  @override
  String get canvas_mode_edit => 'Editing';

  @override
  String get canvas_mode_read => 'Read only';

  @override
  String get canvas_read_unsupported =>
      'This gateway can\'t save canvas edits.';

  @override
  String get canvas_read_closed => 'This canvas is closed.';

  @override
  String get canvas_read_offline => 'Offline. Reconnect to keep editing.';

  @override
  String get canvas_offline_queued =>
      'Offline. Your edits will be saved when you reconnect.';

  @override
  String get canvas_note_edits_lost =>
      'Some edits could not be saved. Showing the saved canvas.';

  @override
  String get canvas_note_refused =>
      'That edit was refused. Showing the saved canvas.';

  @override
  String canvas_note_limit(Object limit) {
    return 'That edit goes over a canvas limit: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'This gateway can\'t take that from a canvas yet.';

  @override
  String get canvas_note_ref_unavailable => 'Couldn\'t open that.';

  @override
  String get canvas_note_export_failed => 'Couldn\'t export the canvas.';

  @override
  String get canvas_note_image_failed => 'Couldn\'t add that image.';

  @override
  String get canvas_note_dismiss => 'Dismiss';

  @override
  String get canvas_share => 'Share as image';

  @override
  String get canvas_add_image => 'Add image';

  @override
  String get canvas_unavailable => 'The canvas can\'t be shown on this device.';

  @override
  String get mock_studio_unavailable =>
      'The Studio can\'t be shown on this device. The mock is described below.';

  @override
  String canvas_selection_chip(Object label) {
    return 'About: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'About: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Clear canvas selection';

  @override
  String get canvas_selection_not_sent =>
      'This gateway can\'t receive a canvas selection yet. Your message is sent without it.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Last read $time';
  }

  @override
  String get canvas_ref_thread => 'Thread';

  @override
  String get canvas_ref_bead => 'Task';

  @override
  String get canvas_ref_session => 'Chat';

  @override
  String get canvas_ref_artifact => 'File';

  @override
  String get canvas_ref_close => 'Close';

  @override
  String get workspace_close => 'Close workspace';

  @override
  String get workspace_divider_label => 'Resize panes';

  @override
  String surface_action_chose(Object choice) {
    return 'You chose: $choice';
  }

  @override
  String get surface_image_load => 'Load image';

  @override
  String get surface_image_placeholder => 'Image';

  @override
  String get surface_table_yes => 'Yes';

  @override
  String get surface_table_no => 'No';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Table, $rows rows. Columns: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return 'latest $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count values from $low to $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return 'Values: $values';
  }

  @override
  String get surface_source_not_stated => 'Source not stated';

  @override
  String get surface_provenance_estimate => 'estimate';

  @override
  String get surface_provenance_illustration => 'illustration';

  @override
  String get surface_a11y_estimated => 'estimated';

  @override
  String get surface_a11y_illustrative => 'illustrative';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level interval';
  }

  @override
  String get surface_a11y_interval => 'with an interval';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'interval $lo to $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Shown as a table: $reason';
  }

  @override
  String get surface_chart_table_x => 'Item';

  @override
  String get surface_chart_table_value => 'Value';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count slices are more than a pie can show';
  }

  @override
  String get surface_chart_unfit_mixed_x => 'its x values mix numbers and text';

  @override
  String get surface_chart_unfit_values => 'some values are not numbers';

  @override
  String get surface_chart_unfit_points =>
      'it has more points than a chart can draw';

  @override
  String get surface_chart_unfit_failed => 'the chart could not be drawn';

  @override
  String get kanban_board_summary_as_of_fixture => 'sample';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Nodes: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Connections: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from to $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Group $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Expand diagram';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes',
      one: '$count node',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Open in canvas';

  @override
  String get surface_diagram_canvas_unavailable =>
      'This connection can\'t open canvases.';

  @override
  String get surface_diagram_canvas_failed => 'Couldn\'t open the canvas.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connections don\'t fit in the canvas and are left out.',
      one: '$count connection doesn\'t fit in the canvas and is left out.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more actors',
      one: '$count more actor',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Show all actors';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Actors: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from to $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from to $to, without waiting: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from replies to $to: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, to itself: $label';
  }

  @override
  String get surface_frames_previous => 'Previous step';

  @override
  String get surface_frames_next => 'Next step';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Step $current of $total: $note';
  }

  @override
  String get surface_frames_list => 'All steps';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Recommended';

  @override
  String get surface_choose => 'Choose';

  @override
  String surface_a11y_choose(Object option) {
    return 'Choose $option';
  }

  @override
  String get surface_a11y_file => 'File';

  @override
  String get surface_a11y_file_image => 'Image file';

  @override
  String get surface_a11y_file_artifact => 'Artifact';

  @override
  String get surface_form_closed_interrupted =>
      'This form was closed: the turn was stopped.';

  @override
  String get surface_form_closed_timeout =>
      'This form was closed: it wasn\'t answered in time.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Your answer: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'From $source';
  }

  @override
  String get surface_inspector_setting_title => 'Surface inspector';

  @override
  String get surface_inspector_setting_subtitle =>
      'Long-press an interactive card to see its ID, revision and payload. For debugging.';

  @override
  String get surface_inspector_title => 'Card details';

  @override
  String get surface_inspector_id => 'Surface ID';

  @override
  String get surface_inspector_name => 'Name';

  @override
  String get surface_inspector_renderer => 'Renderer';

  @override
  String get surface_inspector_catalog => 'Catalog';

  @override
  String get surface_inspector_revision => 'Revision';

  @override
  String get surface_inspector_status => 'Status';

  @override
  String get surface_inspector_validation => 'Validation';

  @override
  String get surface_inspector_valid => 'Valid: drawn';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Showing fallback ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Payload (JSON)';

  @override
  String get surface_inspector_no_payload =>
      'No payload is held for this card.';

  @override
  String get surface_inspector_fallback_text => 'Fallback text';

  @override
  String get surface_inspector_show_fallback => 'Show fallback';

  @override
  String get surface_inspector_hide_fallback => 'Hide fallback';

  @override
  String get surface_inspector_copy => 'Copy JSON';

  @override
  String get surface_inspector_copied => 'JSON copied';

  @override
  String surface_list_more(Object count) {
    return 'Show $count more';
  }

  @override
  String get surface_form_closed => 'This form was closed without an answer.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes couldn\'t read what this card points to, so there\'s nothing to open.';

  @override
  String get canvas_note_action_sent =>
      'Sent to Hermes. The reply is in the chat.';

  @override
  String get canvas_note_action_failed => 'That didn\'t go through. Try again.';

  @override
  String get canvas_stopped =>
      'The canvas stopped. Nothing is lost: reload it to keep working.';

  @override
  String get canvas_reload => 'Reload canvas';

  @override
  String get canvas_ask_selection => 'Ask about selection';

  @override
  String get canvas_open_ref_title => 'Open this?';

  @override
  String get canvas_open_ref_untitled => 'Hermes read no title for it.';

  @override
  String get canvas_open_ref_open => 'Open';

  @override
  String get canvas_open_ref_cancel => 'Cancel';

  @override
  String get canvas_new => 'New canvas';

  @override
  String get canvas_new_title_label => 'Canvas title';

  @override
  String get canvas_new_create => 'Create';

  @override
  String get canvas_new_failed => 'Couldn\'t create the canvas.';

  @override
  String get project_folder_label => 'Folder';

  @override
  String get project_folder_new_default => 'New folder (created for you)';

  @override
  String get project_folder_use_existing => 'Use an existing folder';

  @override
  String get project_folder_clear => 'Use a new folder instead';

  @override
  String get folder_picker_title => 'Choose a folder';

  @override
  String get folder_picker_use_this => 'Use this folder';

  @override
  String get folder_picker_up => 'Up one level';

  @override
  String get folder_picker_empty_title => 'No folders here';

  @override
  String get folder_picker_empty_message =>
      'This folder has no subfolders. You can still use it.';

  @override
  String get folder_picker_error_title => 'Could not load folders';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Project created, but the folder could not be attached: $error';
  }

  @override
  String get model_and_effort => 'Model and effort';

  @override
  String search_models_count(Object count) {
    return 'Search $count models';
  }

  @override
  String get model_default_badge => 'Default';

  @override
  String no_models_match_query(Object query) {
    return 'No models match “$query”';
  }

  @override
  String get no_models_match_filters => 'No models match these filters';

  @override
  String get clear_filters => 'Clear filters';

  @override
  String get recent_and_default => 'Recent & default';

  @override
  String get project_filter_chats => 'Filter chats';

  @override
  String get project_show_all => 'Show all';

  @override
  String get project_close_search => 'Close search';

  @override
  String get project_no_filtered_chats => 'No chats in this filter';

  @override
  String get project_no_filtered_chats_message => 'Choose another filter.';

  @override
  String get project_no_reported_subfolders => 'No reported subfolders';

  @override
  String get project_no_reported_subfolders_message =>
      'Files shows the folder paths the gateway reports, not the contents of the host filesystem.';

  @override
  String get process_complete_kind => 'Background process';

  @override
  String get process_complete_fallback => 'Background process finished';

  @override
  String get process_complete_report => 'Report sent to Hermes';

  @override
  String get process_complete_report_empty => 'No report text was stored';

  @override
  String get user_image_open => 'Open image';

  @override
  String get reply_branch_new_chat => 'Branch in new chat';

  @override
  String get reply_branch_unavailable =>
      'This gateway cannot branch from a specific reply yet';

  @override
  String get reply_branch_not_saved =>
      'This reply is still being saved. Try again in a moment.';

  @override
  String get reply_branch_refused => 'This reply can\'t start a branch';

  @override
  String get reply_branch_uncertain =>
      'Couldn\'t confirm the branch. Tap Branch in new chat again to open it.';

  @override
  String get reply_to_message => 'Reply';

  @override
  String get reply_quote_label => 'Replying to Hermes';

  @override
  String get reply_quote_remove => 'Remove quote';

  @override
  String get connection_card_title => 'Connection request';

  @override
  String connection_card_install(String name) {
    return 'Install $name?';
  }

  @override
  String connection_card_enable(String name) {
    return 'Enable $name?';
  }

  @override
  String connection_card_connect(String name) {
    return 'Connect $name';
  }

  @override
  String get connection_kind_mcp => 'MCP server';

  @override
  String get connection_kind_plugin => 'Plugin';

  @override
  String get connection_kind_skill => 'Skill';

  @override
  String get connection_kind_connector => 'Account';

  @override
  String connection_runs(String command) {
    return 'Runs: $command';
  }

  @override
  String connection_contacts(String url) {
    return 'Connects to: $url';
  }

  @override
  String connection_source(String repo) {
    return 'Source: $repo';
  }

  @override
  String get connection_state_pending => 'Waiting for your answer';

  @override
  String get connection_state_initiated => 'Working…';

  @override
  String get connection_state_connected => 'Done';

  @override
  String get connection_state_skipped => 'Declined';

  @override
  String get connection_state_failed => 'Failed';

  @override
  String get connection_state_expired => 'Expired';

  @override
  String get connection_approve => 'Approve';

  @override
  String get connection_decline => 'Decline';

  @override
  String connection_approve_semantics(String name) {
    return 'Approve $name';
  }

  @override
  String connection_decline_semantics(String name) {
    return 'Decline $name';
  }

  @override
  String get connection_continue => 'Continue without connecting';

  @override
  String get connection_unsupported_credentials =>
      'This needs credentials, which Android does not collect. Finish it on the desktop, or decline here.';

  @override
  String get connection_unsupported_sign_in =>
      'Sign-in for this continues on the desktop. You can decline it here.';

  @override
  String get connection_unsupported_unknown =>
      'Android cannot approve this kind of request. You can decline it here.';

  @override
  String get connection_directory_unsupported =>
      'The connections directory is not available on Android.';

  @override
  String connection_deadline(int minutes) {
    return 'Answer within $minutes min';
  }

  @override
  String get connection_timed_out => 'Timed out. Ask Hermes again to retry.';

  @override
  String get connection_settled => 'Request finished';

  @override
  String get connection_closed => 'This request is no longer open.';

  @override
  String get connection_sending => 'Sending your answer…';

  @override
  String connection_respond_failed(String error) {
    return 'Your answer was not delivered: $error';
  }

  @override
  String get connection_answered => 'Answered';

  @override
  String get connection_waiting_gateway =>
      'Not answerable here until the gateway resends it';

  @override
  String get connection_state_unknown => 'Result not received';

  @override
  String get connection_outcome_approved => 'Approved';

  @override
  String get connection_outcome_declined => 'Declined';

  @override
  String get connection_outcome_continued => 'Continued';

  @override
  String get connection_outcome_timed_out => 'Timed out';

  @override
  String get connection_outcome_closed => 'No longer open';

  @override
  String get connection_outcome_unanswered => 'Not answered';

  @override
  String get connection_outcome_elsewhere => 'Not answered here';

  @override
  String connection_outcome_semantics(String outcome, String request) {
    return '$outcome: $request';
  }

  @override
  String get approval_card_tool_terminal => 'Terminal';

  @override
  String get approval_card_title => 'Allow this command?';

  @override
  String get approval_card_title_action => 'Allow this action?';

  @override
  String get approval_outcome_once => 'Approved once';

  @override
  String get approval_outcome_session => 'Approved for this session';

  @override
  String get approval_outcome_always => 'Always allowed';

  @override
  String get approval_outcome_deny => 'Denied';

  @override
  String get approval_outcome_expired => 'Expired — not approved';

  @override
  String get approval_outcome_withdrawn => 'Withdrawn — not approved';

  @override
  String get approval_outcome_resolved =>
      'Answered elsewhere — choice not known here';

  @override
  String get approval_outcome_unknown => 'Ended — outcome unknown here';

  @override
  String get approval_card_inactive => 'Not active here — no answer sent';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'The code is not kept on this device';

  @override
  String get approval_card_card_only => 'Only a tap on this card answers it';

  @override
  String approval_card_expires_at(String time) {
    return 'Expires $time';
  }

  @override
  String get approval_card_reconnecting =>
      'Reconnecting — Hermes is still waiting, nothing was sent';

  @override
  String get pending_approvals_title => 'Pending approvals';

  @override
  String pending_approvals_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count approvals waiting',
      one: '1 approval waiting',
    );
    return '$_temp0';
  }

  @override
  String get pending_approvals_reconnecting => 'Reconnecting';

  @override
  String get pending_approvals_empty => 'Nothing is waiting for approval';

  @override
  String get pending_approvals_review => 'Review';

  @override
  String get context_window_title => 'Context';

  @override
  String context_window_about_left(int percent) {
    return 'About $percent% left';
  }

  @override
  String context_window_low_about_left(int percent) {
    return 'Low · about $percent% left';
  }

  @override
  String get context_window_summarizing => 'Summarizing now';

  @override
  String get context_window_not_reported => 'Not reported';

  @override
  String get context_window_room_left =>
      'Room left in this chat\'s model window';

  @override
  String get context_window_estimated_room_left =>
      'Estimated room left in this chat\'s model window';

  @override
  String get context_window_summarizing_detail =>
      'Remaining space shows again when Hermes reports it';

  @override
  String get context_window_not_reported_detail =>
      'Hermes hasn\'t reported remaining context for this chat';

  @override
  String context_window_semantics_left(int percent) {
    return 'Context: about $percent% left';
  }

  @override
  String context_window_semantics_low(int percent) {
    return 'Context: low, about $percent% left';
  }

  @override
  String get context_window_semantics_summarizing =>
      'Context: summarizing conversation';

  @override
  String get context_window_semantics_not_reported => 'Context: not reported';

  @override
  String context_window_percent_left(int percent) {
    return '$percent% left';
  }

  @override
  String get model_for_this_chat => 'Model for this chat';

  @override
  String model_sheet_default(String model) {
    return 'Default: $model';
  }

  @override
  String model_sheet_default_via(String provider) {
    return 'via $provider';
  }

  @override
  String get model_sheet_thinking => 'Thinking';

  @override
  String get model_sheet_apply => 'Apply';

  @override
  String get canvas_chat_title => 'Chat';

  @override
  String get canvas_chat_waiting => 'Waiting for Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'Waiting for Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new replies',
      one: '$count new reply',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread replies',
      one: '$count unread reply',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'No unread replies';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Chat. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Open';

  @override
  String get canvas_chat_collapse => 'Collapse';

  @override
  String get canvas_chat_hide => 'Hide chat';

  @override
  String get canvas_chat_show => 'Show chat';

  @override
  String get canvas_chat_expand => 'Expand chat';

  @override
  String get canvas_chat_show_less => 'Show less of the chat';

  @override
  String get canvas_chat_new_divider => 'New';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes replied. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes replied.';

  @override
  String canvas_chat_asked(String label) {
    return 'Asked Hermes about $label. Waiting for a reply.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Tool: $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Read file';

  @override
  String get tool_name_write_file => 'Write file';

  @override
  String get tool_name_edit_file => 'Edit file';

  @override
  String get tool_name_search_files => 'Search files';

  @override
  String get tool_name_session_search => 'Search past chats';

  @override
  String get tool_name_web_search => 'Web search';

  @override
  String get tool_name_web_page => 'Web page';

  @override
  String get tool_name_browser => 'Browser';

  @override
  String get tool_name_code => 'Code';

  @override
  String get tool_name_read_skill => 'Read skill';

  @override
  String get tool_name_inspect_image => 'Inspect image';

  @override
  String get approval_action_approve_once => 'Approve once';

  @override
  String get approval_action_session => 'For this session';

  @override
  String get approval_card_title_decided => 'Command approval';

  @override
  String get approval_card_title_action_decided => 'Action approval';

  @override
  String get approval_card_show_command => 'Show command';

  @override
  String get approval_card_hide_command => 'Hide command';

  @override
  String approval_card_decided_by_you(String time) {
    return 'by you · $time';
  }

  @override
  String get approval_notice_title => 'Approval waiting';

  @override
  String approval_notice_in_chat(String chat) {
    return 'in $chat';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes is asking';

  @override
  String get inline_ask_suggested => 'Suggested';

  @override
  String get inline_ask_skipped => 'Skipped';

  @override
  String get inline_ask_closed => 'No longer needed';

  @override
  String get inline_secret_eyebrow => 'Hermes needs a secret';

  @override
  String get inline_secret_saved => 'Saved, hidden';

  @override
  String get inline_secret_sent => 'Sent, hidden';

  @override
  String get inline_secret_show => 'Show value';

  @override
  String get inline_secret_hide => 'Hide value';

  @override
  String get inline_secret_where =>
      'Sent straight to the Hermes gateway for its settings. This app never keeps it or shows it in the chat.';

  @override
  String get inline_secret_where_sudo =>
      'Sent straight to the Hermes gateway for this command only. This app never keeps it or shows it in the chat.';

  @override
  String thread_replied_at(String time) {
    return 'You replied · $time';
  }

  @override
  String get thread_reply_send => 'Send reply';

  @override
  String get agent_sudo_not_now => 'Not now';

  @override
  String inline_requests_waiting(int count) {
    return '$count requests waiting';
  }

  @override
  String model_progress_loading(String model) {
    return 'Loading $model';
  }

  @override
  String get model_progress_loading_model => 'Loading the model';

  @override
  String get model_progress_reading => 'Reading your message';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens tokens of chat history';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'loaded in $seconds s';
  }

  @override
  String get model_timing_already_loaded => 'already loaded';

  @override
  String model_timing_read_in(String seconds) {
    return 'read in $seconds s';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate tokens/s';
  }

  @override
  String get project_board_title => 'Board';

  @override
  String project_board_open_count(int count) {
    return '$count open';
  }

  @override
  String get project_board_updated_now => 'updated just now';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'updated $minutes min ago';
  }

  @override
  String get project_board_col_in_progress => 'In progress';

  @override
  String get project_board_col_ready => 'Ready';

  @override
  String get project_board_col_blocked => 'Blocked';

  @override
  String get project_board_col_done => 'Done';

  @override
  String get project_board_col_other => 'Other open';

  @override
  String project_board_run_title(String epic) {
    return 'Epic run · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done of $total done · $live being worked on';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count need you';
  }

  @override
  String get project_board_run_watch => 'Watch';

  @override
  String get project_board_run_show_all => 'Show all';

  @override
  String get project_board_phase_queued => 'Queued';

  @override
  String get project_board_phase_working => 'Working';

  @override
  String get project_board_phase_handed_off => 'Handed off';

  @override
  String get project_board_phase_verifying => 'Verifying';

  @override
  String get project_board_phase_landing => 'Landing';

  @override
  String get project_board_phase_landed => 'Landed';

  @override
  String get project_board_phase_done => 'Done';

  @override
  String get project_board_phase_needs_you => 'Needs you';

  @override
  String project_board_attempt(int n) {
    return 'attempt $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Waiting on $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Unlocks $count';
  }

  @override
  String get project_board_unassigned => 'Unassigned';

  @override
  String get project_board_unsupported_title =>
      'Not available on this Hermes yet';

  @override
  String get project_board_unsupported_body =>
      'This Hermes can\'t read project boards. Update Hermes to see this project\'s issues here.';

  @override
  String get project_board_no_beads_title => 'No Beads in this project';

  @override
  String get project_board_no_beads_body =>
      'This project\'s folder has no .beads folder. Ask Hermes to set one up, or open another project.';

  @override
  String get project_board_failed_title => 'Couldn\'t read the board';

  @override
  String get project_board_retry => 'Retry';

  @override
  String project_board_stale(int minutes) {
    return 'Board from $minutes min ago · reconnecting';
  }

  @override
  String get project_board_truncated => 'Showing the first 500 open issues';

  @override
  String get project_board_empty_column => 'Nothing here';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Showing the newest $shown of $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Now · $epic';
  }

  @override
  String get project_issue_open_execution => 'Open execution';

  @override
  String get project_issue_acceptance => 'Acceptance';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met of $total shown met';
  }

  @override
  String get project_issue_no_evidence => 'No evidence yet';

  @override
  String project_issue_evidence(String evidence) {
    return 'Handoff evidence · $evidence';
  }

  @override
  String get project_issue_verified => 'Verified by Hermes\'s check';

  @override
  String get project_issue_check_failed => 'Hermes\'s check failed';

  @override
  String get project_issue_description => 'Description';

  @override
  String get project_issue_design => 'Design';

  @override
  String get project_issue_notes => 'Notes';

  @override
  String get project_issue_show_more => 'Show more';

  @override
  String get project_issue_show_less => 'Show less';

  @override
  String get project_issue_unlocks => 'Unlocks';

  @override
  String get project_issue_waiting_on => 'Waiting on';

  @override
  String get project_issue_part_of => 'Part of';

  @override
  String get project_issue_details => 'Details';

  @override
  String get project_issue_assignee => 'Assignee';

  @override
  String get project_issue_created => 'Created';

  @override
  String get project_issue_comments => 'Comments';

  @override
  String project_issue_closed_because(String reason) {
    return 'Closed: $reason';
  }

  @override
  String get project_issue_copy_id => 'Copy issue ID';

  @override
  String get project_issue_copied => 'Issue ID copied';

  @override
  String get project_issue_failed => 'Couldn\'t read this issue';

  @override
  String get project_exec_title => 'Execution';

  @override
  String get project_exec_so_far => 'so far';

  @override
  String get project_exec_attempts => 'attempts';

  @override
  String get project_exec_picked_up => 'Picked up';

  @override
  String get project_exec_worked => 'Worked';

  @override
  String get project_exec_handed_off => 'Handed off';

  @override
  String get project_exec_verifying => 'Verifying';

  @override
  String get project_exec_verified => 'Verified';

  @override
  String get project_exec_landed => 'Landed';

  @override
  String get project_exec_closed => 'Closed in Beads';

  @override
  String get project_exec_not_reported => 'Not reported';

  @override
  String get project_exec_not_yet => 'Not yet';

  @override
  String get project_exec_now => 'now';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Attempt $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'running';

  @override
  String project_exec_files(int count) {
    return '$count files changed';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count criteria with evidence';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Integrated at $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Failed: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'fresh checkout of $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'Merges into the run\'s branch once verified';

  @override
  String get project_exec_closed_pending =>
      'Hermes closes the issue in Beads only after it lands';

  @override
  String get project_exec_failed_read => 'Couldn\'t read this card';

  @override
  String get project_board_chip_open => 'Open';

  @override
  String get project_board_entry => 'Board';

  @override
  String get now_line_working => 'Working';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '$count tool',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Current step';

  @override
  String now_line_stalled(int minutes) {
    return 'No progress for $minutes min';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current of $total';
  }

  @override
  String get live_step_show_calls => 'Show this step\'s tool calls';

  @override
  String get live_step_hide_calls => 'Hide this step\'s tool calls';

  @override
  String get activity_sheet_hermes_said => 'Hermes said';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'One of $count calls in this step',
      one: 'The only call in this step',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Started a thread: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Needs you: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Failed: $error';
  }

  @override
  String get thread_marker_stopped => 'Stopped by you';

  @override
  String get thread_answer => 'Answer';

  @override
  String get thread_reply_more => 'Reply…';

  @override
  String get thread_retry => 'Retry';

  @override
  String get thread_show => 'Show';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need you',
      one: '$count needs you',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    return '$count failed';
  }

  @override
  String thread_count_running(int count) {
    return '$count running';
  }

  @override
  String thread_count_waiting(int count) {
    return '$count waiting';
  }

  @override
  String thread_count_done(int count) {
    return '$count done';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads',
      one: '$count thread',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads running',
      one: '$count thread running',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads done',
      one: '$count thread done',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Opens the threads tray';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count finished',
      one: '$count finished',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Close the threads tray';

  @override
  String thread_announce_needs_you(String title) {
    return '$title needs you';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title failed';
  }

  @override
  String get thread_filter_all => 'All';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thread reports',
      one: '$count thread report',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'all done';

  @override
  String thread_reports_stopped(int count) {
    return '$count stopped';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This round · $count threads',
      one: 'This round · $count thread',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Earlier in this chat · $count finished',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count more';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Models · $count runs',
      one: 'Models · 1 run',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count different',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Different';

  @override
  String get thread_model_same => 'Same model';

  @override
  String get thread_model_not_reported => 'Not reported';

  @override
  String thread_model_asked_for(String model) {
    return 'asked for $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warnings',
      one: '1 warning',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage =>
      'From Claude\'s usage record for this run.';

  @override
  String get thread_model_source_response =>
      'From the model name in Codex\'s server reply.';

  @override
  String get thread_model_source_store =>
      'From agy\'s own record of this turn.';

  @override
  String get thread_model_source_other =>
      'From the CLI\'s own record of this run.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$served answered instead of $requested.';
  }

  @override
  String get thread_model_no_record =>
      'The CLI kept no record of this run, so the model that answered is unknown. It is not assumed to be the one asked for.';

  @override
  String thread_model_ran(String duration) {
    return 'Ran $duration';
  }

  @override
  String get thread_model_unfinished => 'Did not finish';

  @override
  String thread_worker_requested(String model) {
    return '$model (requested)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Model $model, confirmed by the worker';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Model $model, the worker\'s default';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Model $model, as configured';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Model $model requested, not yet confirmed';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Model $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Requested model $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Effort $effort, acknowledged by the server';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Effort $effort, the worker\'s default';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Effort $effort, as configured';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'The worker offers no effort setting';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Effort $effort requested, not yet acknowledged';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Effort $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Requested effort $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tool calls',
      one: '$count tool call',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Tool calls';

  @override
  String get thread_checkpoint_update => 'Update';

  @override
  String get thread_checkpoint_question => 'Question';

  @override
  String get kanban_board_title => 'Kanban board';

  @override
  String get kanban_board_preview_subtitle => 'Preview · synthetic data';

  @override
  String get kanban_board_preview_banner_title => 'Synthetic preview';

  @override
  String get kanban_board_preview_banner_body =>
      'These cards are made-up fixture data, not a live board. Nothing here starts, stops or changes a job.';

  @override
  String get kanban_board_synthetic_badge => 'Synthetic';

  @override
  String get kanban_board_refresh => 'Read the board again';

  @override
  String get kanban_board_lanes_label => 'Lanes';

  @override
  String get kanban_board_lane_active => 'Active';

  @override
  String get kanban_board_lane_queued => 'Queued';

  @override
  String get kanban_board_column_triage => 'Triage';

  @override
  String get kanban_board_column_todo => 'To do';

  @override
  String get kanban_board_column_scheduled => 'Scheduled';

  @override
  String get kanban_board_column_ready => 'Ready';

  @override
  String kanban_board_lane_count(String lane, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '$count card',
    );
    return '$lane, $_temp0';
  }

  @override
  String get kanban_board_unassigned => 'Unassigned';

  @override
  String kanban_board_assigned_to(String name) {
    return 'Assigned to $name';
  }

  @override
  String get kanban_board_block_dependency => 'Waiting on another card';

  @override
  String get kanban_board_block_needs_input => 'Needs input';

  @override
  String get kanban_board_block_capability => 'Missing a capability';

  @override
  String get kanban_board_block_transient => 'Temporary failure';

  @override
  String get kanban_board_latest_handoff => 'Latest handoff';

  @override
  String get kanban_board_last_error => 'Last error';

  @override
  String get kanban_board_details => 'Details';

  @override
  String get kanban_board_field_assignee => 'Assignee';

  @override
  String get kanban_board_field_priority => 'Priority';

  @override
  String get kanban_board_field_created => 'Created';

  @override
  String get kanban_board_field_started => 'Run started';

  @override
  String get kanban_board_field_completed => 'Completed';

  @override
  String get kanban_board_field_run => 'Current run';

  @override
  String get kanban_board_field_subtasks => 'Subtasks';

  @override
  String kanban_board_subtasks_progress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get kanban_board_field_comments => 'Comments';

  @override
  String get kanban_board_field_failures => 'Failed attempts';

  @override
  String get kanban_board_field_card_id => 'Card';

  @override
  String get kanban_board_select_title => 'Select a card';

  @override
  String get kanban_board_select_body =>
      'Its status, owner and latest handoff appear here.';

  @override
  String get kanban_board_summary_title => 'Board summary';

  @override
  String get kanban_board_summary_fixture_caption =>
      'Synthetic fixture · not live data';

  @override
  String get kanban_board_loading => 'Reading the board…';

  @override
  String get kanban_board_empty_title => 'No cards yet';

  @override
  String get kanban_board_empty_body =>
      'Cards appear here when tasks are added to the board.';

  @override
  String kanban_board_lane_empty_title(String lane) {
    return 'Nothing in $lane';
  }

  @override
  String get kanban_board_lane_empty_body =>
      'Other lanes may still have cards.';

  @override
  String get kanban_board_show_active => 'Show active cards';

  @override
  String get kanban_board_unavailable_title => 'Board not available';

  @override
  String get kanban_board_unavailable_body =>
      'This connection doesn\'t offer a Kanban board the app can read yet.';

  @override
  String get kanban_board_error_title => 'Couldn\'t read the board';

  @override
  String get kanban_board_error_body => 'Check the connection and try again.';

  @override
  String get kanban_board_ago_now => 'Just now';

  @override
  String kanban_board_ago_minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min ago',
      one: '$count min ago',
    );
    return '$_temp0';
  }

  @override
  String kanban_board_ago_hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '$count hour ago',
    );
    return '$_temp0';
  }

  @override
  String kanban_board_ago_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String get kanban_board_close_details => 'Close details';

  @override
  String get kanban_board_lane_no_cards => 'No cards';

  @override
  String get kanban_workflow_title => 'Workflow';

  @override
  String get kanban_workflow_open => 'Open in Workflow';

  @override
  String get kanban_workflow_back_to_board => 'Back to board';

  @override
  String kanban_workflow_links_summary(int parents, int children) {
    return 'Waiting on $parents · Unlocks $children';
  }

  @override
  String get kanban_workflow_synthetic_note =>
      'Synthetic walkthrough: made-up cards and evidence. Nothing here changes a job.';

  @override
  String get kanban_workflow_stale => 'Showing an older read. Refresh failed.';

  @override
  String kanban_workflow_stale_at(String when) {
    return 'Showing the read from $when. Refresh failed.';
  }

  @override
  String get kanban_workflow_loading => 'Reading card details…';

  @override
  String get kanban_workflow_show_list => 'List';

  @override
  String get kanban_workflow_show_graph => 'Graph';

  @override
  String kanban_workflow_show_earlier(int count) {
    return 'Show earlier stages ($count)';
  }

  @override
  String get kanban_workflow_hide_earlier => 'Hide earlier stages';

  @override
  String get kanban_workflow_graph_hint =>
      'Arrows run from a prerequisite to the card that waits on it. Dashed arrows link other cards.';

  @override
  String get kanban_workflow_waiting_on => 'Waiting on';

  @override
  String get kanban_workflow_unlocks => 'Unlocks';

  @override
  String get kanban_workflow_in_parallel => 'In parallel';

  @override
  String kanban_workflow_still_open(int count) {
    return 'Still open · $count';
  }

  @override
  String kanban_workflow_satisfied(int count) {
    return 'Satisfied · $count';
  }

  @override
  String get kanban_workflow_no_prerequisites =>
      'No prerequisites. Nothing to wait on.';

  @override
  String get kanban_workflow_no_dependents => 'Nothing waits on this card.';

  @override
  String kanban_workflow_not_shown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more linked cards not shown',
      one: '1 more linked card not shown',
    );
    return '$_temp0';
  }

  @override
  String kanban_workflow_feeds(String titles) {
    return 'Feeds $titles';
  }

  @override
  String kanban_workflow_also_feeds(String titles) {
    return 'Also feeds $titles';
  }

  @override
  String kanban_workflow_also_waits_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Also waits on $count more',
      one: 'Also waits on 1 more',
    );
    return '$_temp0';
  }

  @override
  String get kanban_workflow_released_by_this =>
      'Released when this card is done or archived';

  @override
  String kanban_workflow_others_not_loaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Board counts $count other prerequisites; details not loaded',
      one: 'Board counts 1 other prerequisite; details not loaded',
      zero: 'Its details are not loaded',
    );
    return '$_temp0';
  }

  @override
  String get kanban_workflow_row_earlier => 'Earlier stages';

  @override
  String get kanban_workflow_row_focus => 'This card';

  @override
  String get kanban_workflow_row_focus_peers => 'This card · In parallel';

  @override
  String get kanban_workflow_relation_focus => 'This card';

  @override
  String get kanban_workflow_relation_prerequisite => 'Prerequisite';

  @override
  String get kanban_workflow_relation_earlier => 'Earlier stage';

  @override
  String get kanban_workflow_relation_dependent => 'Waits on this card';

  @override
  String get kanban_workflow_relation_peer => 'In parallel';

  @override
  String get kanban_workflow_focus_hint => 'focus Workflow on this card';

  @override
  String get kanban_workflow_held_short => 'Held at intake';

  @override
  String get kanban_workflow_state_archived => 'Archived';

  @override
  String get kanban_workflow_state_unknown => 'Status unknown';

  @override
  String get kanban_workflow_card_not_found_title => 'Not on this board';

  @override
  String get kanban_workflow_card_not_found_body =>
      'This card is no longer on this board. Go back to choose another.';

  @override
  String get kanban_workflow_card_denied_title =>
      'No permission to read this card';

  @override
  String get kanban_workflow_card_denied_body =>
      'This connection may not read this card\'s details. Its evidence reads as unknown.';

  @override
  String get kanban_workflow_card_failed_title => 'Couldn\'t read this card';

  @override
  String get kanban_workflow_card_failed_body =>
      'The rest of the view still works. Try again.';

  @override
  String get kanban_workflow_retry_card => 'Read this card again';

  @override
  String get kanban_workflow_no_beads_link =>
      'No Beads link. This is a Kanban-only card.';

  @override
  String get kanban_workflow_chat_origin =>
      'Started from a chat. A chat is where it came from, not a board dependency.';

  @override
  String get kanban_workflow_ready_intake_hold => 'Held at intake';

  @override
  String get kanban_workflow_ready_intake_hold_body =>
      'Not released yet. The coordinator releases it after checking the link on both sides.';

  @override
  String kanban_workflow_ready_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Waiting on $count prerequisites',
      one: 'Waiting on 1 prerequisite',
    );
    return '$_temp0';
  }

  @override
  String get kanban_workflow_ready_todo => 'To do. Not promoted yet.';

  @override
  String get kanban_workflow_ready_unclaimed =>
      'Ready. No worker has claimed it yet.';

  @override
  String get kanban_workflow_ready_unclaimed_body =>
      'The board reports no reason for the wait.';

  @override
  String get kanban_workflow_ready_paused => 'Ready. Dispatch paused.';

  @override
  String get kanban_workflow_pause_rate_limited => 'Reported: rate limited.';

  @override
  String get kanban_workflow_pause_spawn_failed =>
      'Reported: a worker failed to start.';

  @override
  String get kanban_workflow_ready_triage =>
      'In triage. Needs sorting before it can run.';

  @override
  String kanban_workflow_ready_running(int attempt, int run) {
    return 'Running · attempt $attempt, run #$run';
  }

  @override
  String get kanban_workflow_ready_changes =>
      'Changes requested. Back with the implementer.';

  @override
  String get kanban_workflow_done_not_accepted =>
      'Card done. That is not acceptance or issue closure.';

  @override
  String get kanban_workflow_archived_body =>
      'Counts as finished for scheduling. Passes no handoff to the cards that wait on it.';

  @override
  String get kanban_workflow_schedulable_not_evidence =>
      'Ready to schedule is not evidence: see the handoffs below.';

  @override
  String kanban_workflow_ran_as(String profile) {
    return 'Ran as $profile';
  }

  @override
  String kanban_workflow_attempts(int count) {
    return 'Attempts ($count)';
  }

  @override
  String get kanban_workflow_no_attempts => 'No attempts yet.';

  @override
  String kanban_workflow_same_card(String id, int count) {
    return 'Same card $id across $count attempts';
  }

  @override
  String kanban_workflow_attempt_title(int index, int run) {
    return 'Attempt $index · run #$run';
  }

  @override
  String get kanban_workflow_attempt_active => 'Active';

  @override
  String kanban_workflow_attempt_started(String when) {
    return 'started $when';
  }

  @override
  String get kanban_workflow_workspace_refused => 'Workspace check failed';

  @override
  String get kanban_workflow_expected_base => 'Expected base';

  @override
  String get kanban_workflow_observed_base => 'Observed base';

  @override
  String get kanban_workflow_writes => 'Writes';

  @override
  String get kanban_workflow_no_write => 'No write recorded';

  @override
  String get kanban_workflow_write_unknown => 'Not reported';

  @override
  String get kanban_workflow_outcome_running => 'Running';

  @override
  String get kanban_workflow_outcome_completed => 'Completed';

  @override
  String get kanban_workflow_outcome_blocked => 'Blocked';

  @override
  String get kanban_workflow_outcome_crashed => 'Crashed';

  @override
  String get kanban_workflow_outcome_timed_out => 'Timed out';

  @override
  String get kanban_workflow_outcome_reclaimed => 'Reclaimed';

  @override
  String get kanban_workflow_outcome_spawn_failed => 'Failed to start';

  @override
  String get kanban_workflow_outcome_gave_up => 'Gave up';

  @override
  String get kanban_workflow_outcome_stale => 'Went stale';

  @override
  String get kanban_workflow_outcome_review => 'Sent to review';

  @override
  String get kanban_workflow_outcome_changes => 'Changes requested';

  @override
  String get kanban_workflow_outcome_scheduled => 'Scheduled';

  @override
  String get kanban_workflow_outcome_unknown =>
      'Ended (outcome not recognized)';

  @override
  String get kanban_workflow_handoff_title => 'Handoff evidence';

  @override
  String get kanban_workflow_handoff_not_yet =>
      'No handoff yet: no attempt has completed.';

  @override
  String get kanban_workflow_handoff_unstructured =>
      'No structured handoff. Any summary above is prose and is not read as evidence.';

  @override
  String kanban_workflow_provenance(int attempt, int run) {
    return 'From attempt $attempt · run #$run · proposed run metadata';
  }

  @override
  String get kanban_workflow_field_branch => 'Branch';

  @override
  String get kanban_workflow_field_base => 'Base';

  @override
  String get kanban_workflow_field_result => 'Result commit';

  @override
  String get kanban_workflow_field_paths => 'Changed paths';

  @override
  String get kanban_workflow_field_checks => 'Checks';

  @override
  String get kanban_workflow_not_reported => 'Not reported';

  @override
  String get kanban_workflow_check_passed => 'Passed';

  @override
  String get kanban_workflow_check_failed => 'Failed';

  @override
  String get kanban_workflow_check_unknown => 'Unknown';

  @override
  String kanban_workflow_evidence_reported(int run) {
    return 'Handoff reported (run #$run)';
  }

  @override
  String kanban_workflow_evidence_incomplete(String fields) {
    return 'Handoff incomplete: missing $fields';
  }

  @override
  String get kanban_workflow_evidence_checks_failed =>
      'Handoff reports a failed check';

  @override
  String get kanban_workflow_evidence_base_mismatch =>
      'Handoff base differs from the batch pin';

  @override
  String get kanban_workflow_evidence_archived =>
      'Archived without a handoff: satisfies scheduling only';

  @override
  String get kanban_workflow_evidence_none =>
      'Done, but no completed attempt recorded a handoff';

  @override
  String get kanban_workflow_evidence_not_yet => 'No handoff yet: still open';

  @override
  String get kanban_workflow_evidence_unknown =>
      'Evidence unknown: details could not be read';

  @override
  String get kanban_workflow_tag_fixture_proposed => 'Proposed · fixture';

  @override
  String get kanban_workflow_batch_title => 'Beads batch';

  @override
  String get kanban_workflow_batch_issue => 'Issue';

  @override
  String get kanban_workflow_batch_batch => 'Batch';

  @override
  String get kanban_workflow_batch_lane => 'Lane';

  @override
  String get kanban_workflow_batch_coordinator => 'Coordinator';

  @override
  String get kanban_workflow_batch_pin => 'Pinned base';

  @override
  String get kanban_workflow_batch_link => 'Link';

  @override
  String get kanban_workflow_batch_link_verified =>
      'Recorded on the issue and the card';

  @override
  String get kanban_workflow_batch_link_missing =>
      'Not yet recorded on the issue. The card stays held.';

  @override
  String get kanban_workflow_role_writer => 'writer';

  @override
  String get kanban_workflow_role_integration => 'integration';

  @override
  String get kanban_workflow_integration_title => 'Integration';

  @override
  String get kanban_workflow_checkpoints_title => 'Integration checkpoints';

  @override
  String get kanban_workflow_checkpoints_caption_fixture =>
      'Synthetic fixture · proposed fields';

  @override
  String get kanban_workflow_checkpoints_caption_live =>
      'From the board\'s task and run reads';

  @override
  String get kanban_workflow_checkpoint_scheduler => 'Scheduler';

  @override
  String get kanban_workflow_checkpoint_handoffs => 'Handoffs';

  @override
  String get kanban_workflow_inputs => 'Inputs';

  @override
  String kanban_workflow_scheduler_satisfied(String status) {
    return 'Scheduler: satisfied ($status)';
  }

  @override
  String kanban_workflow_scheduler_open(String status) {
    return 'Scheduler: still open ($status)';
  }

  @override
  String get kanban_workflow_input_not_consumed =>
      'Not consumed by the integrator yet';

  @override
  String kanban_workflow_input_accepted(String sha, int run) {
    return 'Accepted exact commit $sha from run #$run';
  }

  @override
  String kanban_workflow_input_rejected(String reason) {
    return 'Not accepted: $reason';
  }

  @override
  String get kanban_workflow_combined => 'Combined verification';

  @override
  String get kanban_workflow_outcome => 'Outcome';

  @override
  String get kanban_workflow_combined_not_run => 'Not run yet';

  @override
  String get kanban_workflow_combined_in_progress =>
      'In progress; nothing recorded yet';

  @override
  String get kanban_workflow_combined_passed => 'Passed';

  @override
  String get kanban_workflow_combined_failed => 'Failed';

  @override
  String get kanban_workflow_unknown_value => 'Unknown: not reported';

  @override
  String get kanban_workflow_checkout => 'Checkout';

  @override
  String get kanban_workflow_combined_sha => 'Combined commit';

  @override
  String get kanban_workflow_conflict => 'Conflict';

  @override
  String get kanban_workflow_landing => 'Guarded landing';

  @override
  String get kanban_workflow_landing_not_attempted => 'Not attempted';

  @override
  String get kanban_workflow_landing_landed =>
      'Landed on the unchanged destination';

  @override
  String get kanban_workflow_landing_moved => 'Refused: the destination moved';

  @override
  String get kanban_workflow_destination => 'Destination';

  @override
  String get kanban_workflow_expected => 'Expected';

  @override
  String get kanban_workflow_observed => 'Observed';

  @override
  String get kanban_workflow_landed_sha => 'Landed commit';

  @override
  String get kanban_workflow_publication => 'Publication or deployment';

  @override
  String get kanban_workflow_not_recorded => 'Not recorded';

  @override
  String get kanban_workflow_pr_head => 'PR exact head';

  @override
  String kanban_workflow_pr_head_body(String sha, String outcome) {
    return '$sha · checks $outcome. This is the PR head, not the combined result.';
  }

  @override
  String get kanban_workflow_issue => 'Issue acceptance and closure';

  @override
  String get kanban_workflow_closure_open =>
      'Open. Only the coordinator accepts and closes the issue.';

  @override
  String kanban_workflow_closure_accepted(String coordinator, String revision) {
    return 'Accepted and closed by $coordinator against $revision';
  }

  @override
  String get kanban_workflow_closure_unavailable =>
      'Not available here: Beads owns it';

  @override
  String get kanban_workflow_owners =>
      'Read only. The integrator lands with a guarded update; only the coordinator accepts and closes the issue.';

  @override
  String get kanban_workflow_cp_combined => 'Combined';

  @override
  String get kanban_workflow_cp_landing => 'Landing';

  @override
  String get kanban_workflow_cp_publication => 'Publication';

  @override
  String get kanban_workflow_cp_issue => 'Issue';

  @override
  String kanban_workflow_cp_waiting(int count) {
    return 'Waiting on $count';
  }

  @override
  String get kanban_workflow_cp_held => 'Held';

  @override
  String get kanban_workflow_cp_schedulable => 'Schedulable';

  @override
  String get kanban_workflow_cp_card_done => 'Card done';

  @override
  String kanban_workflow_cp_handoffs(int reported, int total) {
    return '$reported of $total';
  }

  @override
  String kanban_workflow_cp_handoffs_unknown(int reported, int total) {
    return '$reported of $total, rest unknown';
  }

  @override
  String get kanban_workflow_cp_not_run => 'Not run';

  @override
  String get kanban_workflow_cp_unknown => 'Unknown';

  @override
  String get kanban_workflow_cp_landed => 'Landed';

  @override
  String get kanban_workflow_cp_moved => 'Refused';

  @override
  String get kanban_workflow_cp_open => 'Open';

  @override
  String get kanban_workflow_cp_accepted => 'Accepted';

  @override
  String get kanban_workflow_cp_unreadable => 'Not readable';

  @override
  String get kanban_workflow_ev_reported => 'Handoff reported';

  @override
  String kanban_workflow_ev_missing(String fields) {
    return 'Missing: $fields';
  }

  @override
  String get kanban_workflow_ev_failed => 'A check failed';

  @override
  String get kanban_workflow_ev_base => 'Base differs from pin';

  @override
  String get kanban_workflow_ev_archived => 'Archived: no handoff';

  @override
  String get kanban_workflow_ev_none => 'No handoff';

  @override
  String get kanban_workflow_ev_not_yet => 'No handoff yet';

  @override
  String get kanban_workflow_ev_unknown => 'Evidence unknown';

  @override
  String get mock_open_studio => 'Open Studio';

  @override
  String get mock_state_populated => 'Populated';

  @override
  String get mock_state_loading => 'Loading';

  @override
  String get mock_state_empty => 'Empty';

  @override
  String get mock_state_error => 'Error';

  @override
  String get mock_width_compact => 'Compact';

  @override
  String get mock_width_medium => 'Medium';

  @override
  String get mock_width_expanded => 'Expanded';

  @override
  String get mock_platform_group => 'Platform';

  @override
  String get mock_width_group => 'Width';

  @override
  String get mock_state_group => 'State';

  @override
  String get mock_more_platforms => 'More platforms';

  @override
  String get mock_keep_platforms => 'Keep platforms';

  @override
  String get mock_comment => 'Comment';

  @override
  String get mock_artboard => 'Artboard';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Mock details';

  @override
  String get mock_findings_open => 'Lint findings';

  @override
  String get mock_findings_title => 'Refused by lint rules';

  @override
  String get mock_waive => 'Waive for this mock';

  @override
  String mock_waive_title(String rule) {
    return 'Waive $rule?';
  }

  @override
  String get mock_waive_reason => 'Reason';

  @override
  String get mock_waive_reason_hint => 'Why this rule doesn\'t apply here';

  @override
  String get mock_waive_confirm => 'Waive';

  @override
  String get mock_waive_failed => 'Couldn\'t waive the rule.';

  @override
  String get mock_waivers_title => 'Waived rules';

  @override
  String get mock_no_waivers => 'No rules are waived.';

  @override
  String get mock_waiver_remove => 'Remove waiver';

  @override
  String get mock_comment_hint => 'Your comment';

  @override
  String get mock_send_now => 'Send now';

  @override
  String get mock_comment_add => 'Add';

  @override
  String get mock_comment_send => 'Send';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done done · $open open';
  }

  @override
  String get mock_review => 'Review';

  @override
  String get mock_send_limit => 'Send up to 20 at a time';

  @override
  String get mock_send_unavailable =>
      'This gateway can\'t take comments on a mock yet.';

  @override
  String get mock_send_failed => 'Couldn\'t send. Your comments are kept.';

  @override
  String get mock_review_title => 'Comments';

  @override
  String get mock_review_unsent => 'Not sent';

  @override
  String get mock_review_open => 'Open';

  @override
  String get mock_review_done => 'Done';

  @override
  String get mock_review_note => 'Note for the whole batch (optional)';

  @override
  String get mock_show_done_pins => 'Show done pins';

  @override
  String get mock_comment_on_part => 'Comment on a part…';

  @override
  String get mock_parts_title => 'Parts of this mock';

  @override
  String get mock_parts_empty => 'No labelled parts in this state.';

  @override
  String get mock_edit_comment => 'Edit comment';

  @override
  String get mock_delete_comment => 'Delete comment';

  @override
  String get mock_part_removed => 'Part removed';

  @override
  String get mock_reopen => 'Reopen';

  @override
  String mock_reopens(int n) {
    return 'Reopens $n';
  }

  @override
  String get mock_done_your_comment => 'Your comment';

  @override
  String get mock_done_reply => 'Reply';

  @override
  String get mock_new_comment => 'New comment';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity on your subscription and the metered Gemini API';

  @override
  String get route_label_subscription => 'Subscription';

  @override
  String get route_label_metered => 'Metered';

  @override
  String get route_label_experimental => 'Experimental';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini through the agy CLI on the Mac, paid by your Antigravity subscription.';

  @override
  String get gemini_status_ready => 'Ready';

  @override
  String get gemini_status_not_signed_in => 'Not signed in';

  @override
  String get gemini_status_not_installed => 'Not installed';

  @override
  String get gemini_status_unknown => 'Not checked yet';

  @override
  String get gemini_status_unknown_detail =>
      'Hermes learns this when an Antigravity chat starts or the model list is refreshed.';

  @override
  String get gemini_sign_in_instruction =>
      'Run `agy` once on the Mac to sign in';

  @override
  String get gemini_install_instruction => 'Install Antigravity CLI on the Mac';

  @override
  String get gemini_default_model => 'Default model';

  @override
  String get gemini_agy_default => 'Antigravity’s own default';

  @override
  String get gemini_idle_timeout => 'Close an idle session after';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => 'Use the Gemini API';

  @override
  String get gemini_paid_per_call =>
      'Paid per call from your Google developer credit.';

  @override
  String get gemini_estimate_note =>
      'Spend shown here is Hermes’ estimate, not Google’s bill.';

  @override
  String get gemini_key_ref_label => '1Password reference';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes reads the key from 1Password and keeps it in memory only.';

  @override
  String get gemini_key_ref_needed =>
      'Enter the key’s 1Password reference first';

  @override
  String get gemini_key_ref_invalid =>
      'A reference starts with op://. The key itself is never accepted.';

  @override
  String get gemini_key_test => 'Test';

  @override
  String get gemini_key_works => 'Key works';

  @override
  String get gemini_key_refused =>
      'The Gemini API key from 1Password was refused';

  @override
  String get gemini_key_unreachable => 'Cannot reach 1Password Connect';

  @override
  String get gemini_use_for => 'Use the Gemini API for';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail => 'A chat you set to a Gemini API model';

  @override
  String get gemini_use_delegation => 'Delegated tasks';

  @override
  String get gemini_use_delegation_detail =>
      'Threads and workers asked to run on a Gemini API model';

  @override
  String get gemini_use_background => 'Background tasks';

  @override
  String get gemini_use_background_detail =>
      'Titles, summaries, compression and other side calls';

  @override
  String get gemini_budget => 'Monthly budget (USD)';

  @override
  String get gemini_budget_note =>
      'From your stated Google developer credit; not checked';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent of $budget this month (estimate)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini API budget, $spent of $budget used this month (estimate)';
  }

  @override
  String get gemini_budget_reached => 'Budget reached';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent% of this month’s budget used';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens tokens · $calls calls this month';
  }

  @override
  String get gemini_at_limit => 'At the limit';

  @override
  String get gemini_at_limit_stop => 'Stop';

  @override
  String get gemini_at_limit_fallback => 'Fall back';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Fall back moves the chat to $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Turn on the Gemini API in Settings';

  @override
  String get route_reason_link_key =>
      'Link the Gemini API key’s 1Password reference in Settings';

  @override
  String get route_reason_not_listed =>
      'The Gemini API does not list this model';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity is not signed in. Run `agy` once on the Mac to sign in.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent of $budget this month';
  }

  @override
  String get route_error_change_model => 'Change model';

  @override
  String get vega_lite_open_live_hint =>
      'Opens the live chart, where you can brush and filter';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Bound to $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Switched to $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Allowed once';

  @override
  String get scope_decision_receipt_denied => 'Denied';

  @override
  String chat_title_binding(String name) {
    return 'Binding to $name';
  }

  @override
  String get scope_decision_title_project => 'Project access request';

  @override
  String get scope_decision_title_cross_project =>
      'Cross-project access request';

  @override
  String get scope_decision_label_current_scope => 'Current scope';

  @override
  String get scope_decision_label_destination => 'Destination';

  @override
  String get scope_decision_label_actor => 'Actor';

  @override
  String get scope_decision_label_worker_goal => 'Worker goal';

  @override
  String get scope_decision_label_operation => 'Operation';

  @override
  String get scope_decision_label_target => 'Target';

  @override
  String get scope_decision_action_allow_once => 'Allow once';

  @override
  String get scope_decision_action_switch => 'Switch project';

  @override
  String get scope_decision_action_bind => 'Bind project';

  @override
  String get scope_decision_action_deny => 'Deny';

  @override
  String get scope_decision_scope_current_project => 'Current project';

  @override
  String get scope_decision_scope_quick_chat => 'Quick Chat (unassigned)';

  @override
  String get scope_decision_scope_unassigned => 'Unassigned';

  @override
  String get scope_decision_actor_main => 'Main chat agent';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Open on the Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Sent to the Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'The Mac is no longer attached. The result stays here.';

  @override
  String get mcp_app_open_on_mac_failed => 'Couldn\'t open it on the Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'MCP Apps are off for $server on this phone.';
  }

  @override
  String get mcp_app_view_failed => 'The interface could not be displayed.';

  @override
  String get mcp_app_view_replaced =>
      'Another app view opened, so this one was closed.';

  @override
  String get mcp_apps_setting_title => 'MCP Apps on this phone';

  @override
  String get mcp_apps_setting_off => 'Off for every server';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'On for $count servers',
      one: 'On for $count server',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'An MCP App runs a server\'s own code on this phone. This phone\'s WebView cannot block WebRTC from a blank frame or preconnect, so an app could send what it shows to any host, whatever network policy it declares.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'Turn on MCP Apps for $server?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'This applies to $server only, from the next connection. You can turn it off here at any time.';
  }

  @override
  String get mcp_apps_confirm_action => 'Turn on';

  @override
  String get mcp_apps_servers => 'Servers';

  @override
  String get mcp_apps_no_servers => 'This gateway has no MCP servers.';

  @override
  String get mcp_apps_load_failed =>
      'Couldn\'t read the gateway\'s MCP servers. Servers you turned on are still listed.';

  @override
  String get keys_title => 'Keys';

  @override
  String get keys_setting_summary =>
      'Keys and sign-ins for plugins and providers';

  @override
  String get keys_intro =>
      'Keys and sign-ins your plugins use. Hermes keeps them in 1Password and never shows them again.';

  @override
  String get keys_group_attention => 'Needs attention';

  @override
  String get keys_group_plugins => 'Plugins and MCP servers';

  @override
  String get keys_group_providers => 'Model and voice providers';

  @override
  String get keys_working => 'Working';

  @override
  String keys_ends_in(String last4) {
    return 'ends in $last4';
  }

  @override
  String get keys_signed_in => 'Signed in · renews on its own';

  @override
  String get keys_set_untested => 'Set · not used yet';

  @override
  String get keys_set_in_dotenv => 'Set in .env';

  @override
  String get keys_no_key => 'No key';

  @override
  String get keys_needs_sign_in => 'Needs a sign-in';

  @override
  String get keys_rejected => 'Key rejected';

  @override
  String keys_rejected_code(String code) {
    return 'Key rejected ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Sign-in failed';

  @override
  String get keys_status_unknown => 'Status unknown';

  @override
  String get keys_fix => 'Fix';

  @override
  String get keys_add => 'Add';

  @override
  String get keys_sign_in => 'Sign in';

  @override
  String get keys_stored_in_1password => 'Stored in 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Stored in 1Password · $vault vault';
  }

  @override
  String get keys_empty => 'No plugin, server or provider needs a key.';

  @override
  String get keys_load_failed => 'Couldn\'t read the gateway\'s keys';

  @override
  String get keys_unsupported =>
      'This Hermes doesn\'t list keys yet. Update the gateway to manage keys here.';

  @override
  String get keys_owner_mcp => 'MCP server';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Provider';

  @override
  String get keys_section_key => 'Key';

  @override
  String get keys_hidden_for_good =>
      'Hidden for good. Replace it to change it.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Added $date';
  }

  @override
  String keys_added_from(String device) {
    return 'From $device';
  }

  @override
  String keys_item_named(String title) {
    return '1Password item “$title”';
  }

  @override
  String get keys_in_1password => 'In 1Password';

  @override
  String keys_vault(String vault) {
    return '$vault vault';
  }

  @override
  String get keys_dotenv_detail =>
      'In the gateway\'s .env file, not yet in 1Password.';

  @override
  String get keys_replace => 'Replace key';

  @override
  String get keys_add_key => 'Add key';

  @override
  String get keys_test_now => 'Test now';

  @override
  String get keys_testing => 'Testing…';

  @override
  String get keys_remove => 'Remove key';

  @override
  String keys_remove_title(String name) {
    return 'Remove the $name key?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner stops using it right away. The 1Password item is kept, so you can restore the key later.';
  }

  @override
  String get keys_remove_confirm => 'Remove';

  @override
  String get keys_action_failed => 'Couldn\'t reach the gateway. Try again.';

  @override
  String keys_last_used(String when) {
    return 'Last used $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Last checked at $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '$count tool',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Replace $name key';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Add $name key';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Paste a new key from $owner. It goes straight to Hermes and is never shown again.';
  }

  @override
  String get keys_sheet_field_label => 'New key';

  @override
  String get keys_sheet_field_hint => 'Paste key';

  @override
  String get keys_sheet_paste => 'Paste';

  @override
  String get keys_sheet_nothing_pasted => 'Nothing pasted yet';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Pasted · ends in $last4';
  }

  @override
  String get keys_confirm_title => 'Confirm it\'s you';

  @override
  String get keys_confirm_body => 'Saving a key changes what Hermes can reach.';

  @override
  String get keys_confirm_touch => 'Touch the sensor';

  @override
  String get keys_confirm_reason => 'Confirm to change a Hermes key';

  @override
  String get keys_confirm_unavailable =>
      'Set up a fingerprint or face unlock on this phone to change keys.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Saving to 1Password and testing with $owner…';
  }

  @override
  String get keys_sheet_saved => 'Key saved';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner accepted it. Now ends in $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Saved. Now ends in $last4. Hermes checks it the next time $owner is used.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'The old key is gone from Hermes; revoke it in $owner too.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner rejected the new key';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'It\'s saved and ends in $last4, but it doesn\'t work. Restore the previous key, or try another.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'It\'s saved and ends in $last4, but it doesn\'t work. Try another key.';
  }

  @override
  String get keys_sheet_restore => 'Restore previous key';

  @override
  String get keys_sheet_try_another => 'Try another key';

  @override
  String get keys_sheet_restoring => 'Restoring the previous key…';

  @override
  String get keys_sheet_restored => 'Previous key restored';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'It ends in $last4 again.';
  }

  @override
  String get keys_done => 'Done';

  @override
  String get keys_error_nonce => 'The confirmation expired. Save again.';

  @override
  String get keys_error_write_failed =>
      'Couldn\'t save to 1Password. Nothing changed.';

  @override
  String get keys_error_move_failed =>
      'Couldn\'t store the key in 1Password. Nothing changed; it\'s still in .env.';

  @override
  String get keys_error_not_hermes =>
      'Hermes didn\'t create this 1Password item, so it won\'t change it.';

  @override
  String get keys_error_nothing_to_restore =>
      'There\'s no previous key to restore any more.';

  @override
  String get keys_error_unsupported =>
      'This Hermes can\'t change keys yet. Update the gateway to change keys here.';

  @override
  String get keys_sign_in_unavailable =>
      'Sign-in isn\'t available on this gateway yet.';

  @override
  String get keys_sign_in_started => 'Sign-in started on the gateway.';

  @override
  String get keys_sign_in_in_browser => 'Finish signing in in your browser.';

  @override
  String get keys_move => 'Move to 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes copies it, checks $owner still works, then removes it from .env.';
  }

  @override
  String get keys_moving => 'Moving…';

  @override
  String get keys_moved => 'Moved to 1Password';

  @override
  String get keys_move_undone => 'Move undone';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner failed its check, so the key stays in .env.';
  }
}
