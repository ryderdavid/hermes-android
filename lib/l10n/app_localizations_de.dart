// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get all_servers => 'Alle Server';

  @override
  String server_menu(String label) {
    return 'Server $label: wechseln oder Einstellungen';
  }

  @override
  String get ask_hermes => 'Hermes fragen';

  @override
  String get search_chats_and_projects => 'Chats und Projekte durchsuchen';

  @override
  String get no_chats_or_projects_match =>
      'Keine Chats oder Projekte gefunden.';

  @override
  String get new_chat_action => 'Neuer Chat';

  @override
  String get summarizing_conversation => 'Unterhaltung wird zusammengefasst…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Eine einmalige Frage. Wird nach 72 Stunden automatisch archiviert; alles, was es wert ist, bleibt im Gedächtnis.';

  @override
  String get ai_full_text => 'KI + Volltext';

  @override
  String get ai_search_model => 'KI-Suchmodell';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'KI hat gesucht: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'KI-gestützte Ablage';

  @override
  String get api_key => 'API-Schlüssel';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY aus ~/.hermes/.env';

  @override
  String get active => 'Aktiv';

  @override
  String get activity => 'Aktivität';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'Die Aktivität liest das dauerhafte Turn-Journal, um zu wissen, was Hermes gerade tut. Prüfe, ob das Gateway erreichbar ist, und versuche es dann erneut.';

  @override
  String get add => 'Hinzufügen';

  @override
  String get add_connection => 'Verbindung hinzufügen';

  @override
  String get add_cron_job => 'Cron-Job hinzufügen';

  @override
  String get add_gateway_connection => 'Gateway-Verbindung hinzufügen';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Verbindungen aus dem Backup hinzufügen und aktualisieren, den Rest beibehalten.';

  @override
  String get add_attachment => 'Anhang hinzufügen';

  @override
  String get add_new_cron_job => 'Neuen Cron-Job hinzufügen';

  @override
  String get add_to_chat => 'Zum Chat hinzufügen';

  @override
  String get all_chats => 'Alle Chats';

  @override
  String get all_stored_message_content =>
      'Gesamter gespeicherter Nachrichteninhalt';

  @override
  String get allow_for_this_session => 'Für diese Sitzung erlauben';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Passende Befehle bis zum Ende dieser Hermes-Sitzung erlauben.';

  @override
  String get allow_once => 'Einmal erlauben';

  @override
  String get always_allow => 'Immer erlauben';

  @override
  String get apply_to_this_chat => 'Auf diesen Chat anwenden';

  @override
  String get approval_needed => 'Genehmigung erforderlich';

  @override
  String get approval_needed_description =>
      'Ein Befehl wartet auf deine Zustimmung oder Ablehnung.';

  @override
  String get approve => 'Genehmigen';

  @override
  String get archive => 'Archivieren';

  @override
  String get archive_project => 'Projekt archivieren';

  @override
  String archive_2(Object projectName) {
    return '$projectName archivieren?';
  }

  @override
  String archive_3(Object name) {
    return '$name archivieren?';
  }

  @override
  String get archived => 'Archiviert';

  @override
  String get archived_conversations_appear_here =>
      'Archivierte Unterhaltungen erscheinen hier.';

  @override
  String get archived_quick_chats => 'Archivierte Schnellchats';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artefakte, Anhänge und generierte Medien';

  @override
  String get ask_ai_to_find_a_conversation =>
      'KI bitten, eine Unterhaltung zu finden';

  @override
  String get assets => 'Assets';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Assets benötigen einen serverautoritativen Index im Hermes-Gateway, bevor sie pro Projekt angezeigt werden können.';

  @override
  String get assets_unavailable => 'Assets nicht verfügbar';

  @override
  String get attach_image_or_file => 'Bild oder Datei anhängen';

  @override
  String get attachment_drafts => 'Anhangsentwürfe';

  @override
  String attachment_of(Object index, Object total) {
    return 'Anhang $index von $total';
  }

  @override
  String get auto_device_default => 'Automatisch (Gerätestandard)';

  @override
  String get auto_archives_after_72_hours =>
      'Automatische Archivierung nach 72 Stunden';

  @override
  String get automation => 'Automatisierung';

  @override
  String get autonomous_agents => 'Autonome Agenten';

  @override
  String get legacy_notice_recovery_off =>
      'Hintergrund-Wiederherstellung ist für diesen Chat aus';

  @override
  String get background_task_completed => 'Hintergrundaufgabe abgeschlossen';

  @override
  String get background_task_completed_description =>
      'Ein Terminal-Befehl im Hintergrund ist abgeschlossen.';

  @override
  String get backup_restore => 'Backup und Wiederherstellung';

  @override
  String backup_exported(Object destination) {
    return 'Backup exportiert — $destination';
  }

  @override
  String get base_url => 'Basis-URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'Binärvorschau ist nicht verfügbar. Lade die Datei herunter, um sie zu öffnen.';

  @override
  String get branch => 'Branch';

  @override
  String get branch_chat => 'Chat verzweigen';

  @override
  String get branch_created_in_hermes_history =>
      'Branch im Hermes-Verlauf erstellt.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Durchsuche und verwalte deine Hermes-Agent-Sitzungen vom Telefon aus. Verbindet sich mit einem Hermes-Dashboard in deinem lokalen Netzwerk.';

  @override
  String get browse_server_files => 'Serverdateien durchsuchen';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Durchsuche die miniserver-Ordner hinter deinen Projekten';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get cancel_voice_input => 'Spracheingabe abbrechen';

  @override
  String cannot_reach(Object host, Object port) {
    return '$host:$port ist nicht erreichbar.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return '$host:$port ist nicht erreichbar. Prüfe Host und Port.';
  }

  @override
  String get change_ai_search_model => 'KI-Suchmodell ändern';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Ändert den Standard für $label. Nutze die Auswahl in einem Chat, um nur diese Unterhaltung zu überschreiben.';
  }

  @override
  String get chat_actions => 'Chat-Aktionen';

  @override
  String get chats => 'Chats';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Chats von diesem Gateway werden noch nicht gruppiert. Die Gruppierung bleibt auf diesem Telefon, bis das Gateway Projekte hosten kann.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Chats in diesem Projekt zeigen hier ihren Status und ihre letzte Aktivität.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Chats, die keinem Projekt zugewiesen sind';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Chats, die du in diesem Projekt startest, erscheinen hier — auf jedem Gerät, das bei diesem Hermes angemeldet ist.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Prüfe, ob das Gateway läuft und erreichbar ist, und versuche es dann erneut.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Prüfe die Dashboard-Verbindung und versuche es erneut.';

  @override
  String get check_the_connection_and_try_again =>
      'Prüfe die Verbindung und versuche es erneut.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Wähle ein kleines Modell zum Umschreiben von Anfragen';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Wähle ein KI-Suchmodell, bevor du die KI-Suche verwendest.';

  @override
  String get choose_an_active_project_next =>
      'Wähle als Nächstes ein aktives Projekt';

  @override
  String get choose_files => 'Dateien wählen';

  @override
  String get choose_image => 'Bild wählen';

  @override
  String get choose_images => 'Bilder wählen';

  @override
  String get choose_its_destination_space => 'Wähle den Zielbereich';

  @override
  String get clear_search => 'Suche löschen';

  @override
  String get close => 'Schließen';

  @override
  String get code_copied => 'Code kopiert';

  @override
  String approval_code_formatted(String language) {
    return '$language formatiert';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Original kopieren';

  @override
  String get approval_code_copied => 'Kopiert';

  @override
  String get approval_code_layout => 'Code-Layout';

  @override
  String get coming_next => 'Demnächst';

  @override
  String get command => 'Befehl';

  @override
  String get command_line_chats => 'Kommandozeilen-Chats';

  @override
  String get compatibility_mode => 'Kompatibilitätsmodus';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Konfiguriere eine gültige Desktop-Gateway-URL, bevor du Dateien anhängst.';

  @override
  String get confirm_always_allow => '„Immer erlauben“ bestätigen';

  @override
  String get confirm_passphrase => 'Passphrase bestätigen';

  @override
  String connecting_to(Object baseUrl) {
    return 'Verbindung zu $baseUrl wird hergestellt...';
  }

  @override
  String get connection_issue => 'Verbindungsproblem';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Verbindung gewechselt — die laufende Antwort wird auf dem Server fortgesetzt und automatisch wieder angehängt.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Verbindung, Darstellung und Geräteeinstellungen';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Kontext: $effectiveContextLength Token';
  }

  @override
  String get continue_label => 'Weiter';

  @override
  String get continue_working => 'Weiterarbeiten';

  @override
  String get conversations_in_this_project =>
      'Unterhaltungen in diesem Projekt';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Code kopieren';

  @override
  String get copy_message => 'Nachricht kopieren';

  @override
  String could_not_branch_chat(Object error) {
    return 'Chat konnte nicht verzweigt werden: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Sitzung konnte nicht gelöscht werden: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Befehl konnte nicht abgelehnt werden: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'KI-Suchmodelle konnten nicht geladen werden: $error';
  }

  @override
  String get could_not_load_conversations =>
      'Unterhaltungen konnten nicht geladen werden';

  @override
  String get could_not_load_files => 'Dateien konnten nicht geladen werden';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Modelle für dieses Profil konnten nicht geladen werden: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Weitere Chats konnten nicht geladen werden: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Das Hermes-Dashboard konnte nicht geöffnet werden.';

  @override
  String get could_not_open_this_project =>
      'Dieses Projekt konnte nicht geöffnet werden';

  @override
  String get could_not_preview_file =>
      'Datei konnte nicht in der Vorschau angezeigt werden';

  @override
  String get could_not_reach_hermes => 'Hermes ist nicht erreichbar';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Dashboard unter $host:$dashboardPort nicht erreichbar oder nicht authentifiziert. Prüfe Port und Zugangsdaten.';
  }

  @override
  String get could_not_read_activity => 'Aktivität konnte nicht gelesen werden';

  @override
  String could_not_rename_chat(Object error) {
    return 'Chat konnte nicht umbenannt werden: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Genehmigung konnte nicht gesendet werden: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Die Frage von Hermes konnte nicht übersprungen werden.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Projekt konnte nicht $action werden: $error';
  }

  @override
  String get couldn_t_delete_project => 'Projekt konnte nicht gelöscht werden';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Ausführungen konnten nicht geladen werden: $error';
  }

  @override
  String get couldn_t_move_conversation =>
      'Unterhaltung konnte nicht verschoben werden';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Verschieben nach $label fehlgeschlagen: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Die geteilten Dateien konnten nicht vorbereitet werden.';

  @override
  String get couldn_t_promote_conversation =>
      'Unterhaltung konnte nicht hochgestuft werden';

  @override
  String couldn_t_project(Object action) {
    return 'Projekt konnte nicht $action werden';
  }

  @override
  String get create => 'Erstellen';

  @override
  String get create_a_project => 'Projekt erstellen';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Erstelle zuerst ein Projekt; darin können dann Chats leben.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Erstelle einen Bereich, um zusammengehörige Unterhaltungen zu trennen.';

  @override
  String get create_branch => 'Branch erstellen';

  @override
  String get credit_notifications => 'Guthaben-Benachrichtigungen';

  @override
  String get credit_notifications_description =>
      'Die Guthabennutzung wurde gestoppt oder wiederhergestellt.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cron-Jobs';

  @override
  String get cron_job_added => 'Cron-Job hinzugefügt';

  @override
  String get cron_job_updated => 'Cron-Job aktualisiert';

  @override
  String get cron_run => 'Cron-Ausführung';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Geräteübergreifende Reihenfolge und umkehrbare Massenorganisation';

  @override
  String get current_profile_default => 'Aktueller Profilstandard';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Benutzerdefinierte Proxy- und Dashboard-Details';

  @override
  String get dark => 'Dunkel';

  @override
  String get dashboard_proxy_settings => 'Dashboard- / Proxy-Einstellungen';

  @override
  String get dashboard_password_optional => 'Dashboard-Passwort (optional)';

  @override
  String get dashboard_port => 'Dashboard-Port';

  @override
  String get dashboard_username_optional => 'Dashboard-Benutzername (optional)';

  @override
  String get dashboard_behind_proxy => 'Dashboard hinter Proxy';

  @override
  String get dashboard_path_prefix => 'Dashboard-Pfadpräfix';

  @override
  String delegated_task(Object goal) {
    return 'Delegierte Aufgabe: $goal';
  }

  @override
  String get delete => 'Löschen';

  @override
  String delete_2(Object name) {
    return '„$name“ löschen?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '„$title“ aus dem entfernten Hermes-Verlauf löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get delete_cron_job => 'Cron-Job löschen';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Verbindungen löschen, die nicht im Backup enthalten sind.';

  @override
  String delete_failed(Object error) {
    return 'Löschen fehlgeschlagen: $error';
  }

  @override
  String get delete_project => 'Projekt löschen';

  @override
  String get delete_session => 'Sitzung löschen?';

  @override
  String delete_3(Object projectName) {
    return '$projectName löschen?';
  }

  @override
  String deleted(Object name) {
    return '„$name“ gelöscht';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'Die Zustellung ist ungewiss; Wiederherstellung ohne erneutes Senden…';

  @override
  String get desktop_gateway_url_optional => 'Desktop-Gateway-URL (optional)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'Desktop Gateway ist für diese Verbindung nicht konfiguriert.';

  @override
  String get desktop_app => 'Desktop-App';

  @override
  String get developer_tool_calls => 'Entwickler-Tool-Aufrufe';

  @override
  String get discord_chats => 'Discord-Chats';

  @override
  String get dismiss => 'Ausblenden';

  @override
  String get do_not_run_this_command => 'Diesen Befehl nicht ausführen.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Dokumente, Archive, Audio, Video oder Daten';

  @override
  String get download => 'Herunterladen';

  @override
  String download_failed(Object error) {
    return 'Download fehlgeschlagen: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Dauerhafte Fakten, die Hermes über dich speichert';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Dauerhafte Arbeit in einem deiner Projekte, geteilt mit Desktop.';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get edit_connection => 'Verbindung bearbeiten';

  @override
  String get edit_cron_job => 'Cron-Job bearbeiten';

  @override
  String get edit_gateway_connection => 'Gateway-Verbindung bearbeiten';

  @override
  String get edit_and_resend => 'Bearbeiten und erneut senden';

  @override
  String get enable_notifications => 'Benachrichtigungen aktivieren';

  @override
  String get enable_notifications_description =>
      'Wenn du dies ausschaltest, werden alle Benachrichtigungen unten deaktiviert.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Aktiviert Dateianhänge über das Desktop-Remote-Gateway.';

  @override
  String get enter_a_name => 'Namen eingeben';

  @override
  String get enter_a_passphrase => 'Gib eine Passphrase ein.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Gib die Passphrase für dieses Backup ein.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Jede Unterhaltung ist bereits einem Projekt zugewiesen.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Alles, was noch nicht nativ ist, im authentifizierten Web-Dashboard';

  @override
  String get explain_the_attached_content_clearly =>
      'Erkläre den angehängten Inhalt verständlich.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Erkläre diesen Inhalt verständlich:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Explizite Auswahl passt die Android-Schriftgröße für Barrierefreiheit an; „System“ lässt sie unverändert.';

  @override
  String get export_label => 'Exportieren';

  @override
  String get export_share => 'Exportieren / teilen';

  @override
  String get external_api_clients => 'Externe API-Clients';

  @override
  String get extra_high => 'Sehr hoch';

  @override
  String get extract_tasks => 'Aufgaben extrahieren';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extrahiere aus dem angehängten Inhalt Entscheidungen, Fristen, Verantwortliche und umsetzbare Aufgaben.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extrahiere aus diesem Inhalt Entscheidungen, Fristen, Verantwortliche und umsetzbare Aufgaben:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Job konnte nicht hinzugefügt werden: $error';
  }

  @override
  String get failed_to_load_cron_jobs =>
      'Cron-Jobs konnten nicht geladen werden';

  @override
  String get failed_to_load_memory => 'Gedächtnis konnte nicht geladen werden';

  @override
  String get failed_to_load_messages =>
      'Nachrichten konnten nicht geladen werden';

  @override
  String get failed_to_load_settings =>
      'Einstellungen konnten nicht geladen werden';

  @override
  String get failed_to_load_skills =>
      'Fähigkeiten konnten nicht geladen werden';

  @override
  String failed_to_update_job(Object error) {
    return 'Job konnte nicht aktualisiert werden: $error';
  }

  @override
  String failed(Object error) {
    return 'Fehlgeschlagen: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Datei angehängt; die Registrierung im Dokumentkatalog steht noch aus.';

  @override
  String get file_reference_added_to_chat =>
      'Dateireferenz zum Chat hinzugefügt';

  @override
  String get files => 'Dateien';

  @override
  String get fill_from_document => 'Aus Dokument befüllen';

  @override
  String get folder_is_empty => 'Ordner ist leer';

  @override
  String get folders => 'Ordner';

  @override
  String get full_text => 'Volltext';

  @override
  String get gateway_api_access => 'Gateway-API-Zugriff';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Gateway verbunden, aber das Dashboard war nicht erreichbar oder nicht authentifiziert. Prüfe die Dashboard-Details oder lösche sie, um zu überspringen.';

  @override
  String get gateway_path_prefix => 'Gateway-Pfadpräfix';

  @override
  String get go_to_end => 'Zum Ende';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent für Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes konnte die Antwort nicht annehmen. Bitte versuche es erneut.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes konnte deine gespeicherten Verbindungen nicht laden';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes hat die Antwort nicht angenommen. Bitte versuche es erneut.';

  @override
  String get hermes_is_responding => 'Hermes antwortet…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes wartet auf deine Eingabe…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes lässt die Android-Textskalierung für Barrierefreiheit aktiv.';

  @override
  String get hermes_needs_your_input => 'Hermes braucht deine Eingabe';

  @override
  String get hermes_profile_optional => 'Hermes-Profil (optional)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Das Hermes-Profil muss ein einfacher Profilname wie „sol“ sein, kein Pfad.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermes-Wiederherstellung ist nicht verfügbar: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes hat die Wiederherstellung sicher gestoppt. Es wurde kein Prompt erneut gesendet.';

  @override
  String get hide_passphrase => 'Passphrase verbergen';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'Start braucht deine letzten Chats, um zu wissen, was deine Aufmerksamkeit verdient. Prüfe, ob das Gateway erreichbar ist, und versuche es dann erneut.';

  @override
  String get host => 'Host';

  @override
  String get image_selection_was_interrupted_try_again =>
      'Bildauswahl wurde unterbrochen. Versuche es erneut.';

  @override
  String get import_label => 'Importieren';

  @override
  String get inbox => 'Posteingang';

  @override
  String get inbox_is_clear => 'Posteingang ist leer';

  @override
  String get input_needed => 'Eingabe erforderlich';

  @override
  String get input_needed_description =>
      'Hermes hat eine Frage gestellt oder braucht ein Passwort oder Geheimnis.';

  @override
  String get insert_a_remote_file_reference =>
      'Entfernte @file-Referenz einfügen';

  @override
  String get invalid_port_number => 'Ungültige Portnummer.';

  @override
  String get job_paused => 'Job pausiert';

  @override
  String get job_resumed => 'Job fortgesetzt';

  @override
  String get job_triggered => 'Job ausgelöst';

  @override
  String get label => 'Bezeichnung';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Letzte Aktivität $day.$month.$year';
  }

  @override
  String last(Object lastRun) {
    return 'Zuletzt: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Leer lassen für Standard (8642; 443 bei https)';

  @override
  String get leave_blank_for_default_9119 => 'Leer lassen für Standard (9119)';

  @override
  String get light => 'Hell';

  @override
  String listening(Object elapsed) {
    return 'Höre zu • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Höre zu, verstrichen: $elapsed';
  }

  @override
  String get load_more => 'Mehr laden…';

  @override
  String get loading => 'Wird geladen';

  @override
  String get location => 'Standort';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Stelle sicher, dass der Gateway-API-Server läuft\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Passt zu $name · $assigned';
  }

  @override
  String get memory => 'Gedächtnis';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'Gedächtniseinträge sind sitzungsübergreifende Fakten, die sich der Agent merkt.\nSie werden in ~/.hermes/config.yaml konfiguriert';

  @override
  String get merge => 'Zusammenführen';

  @override
  String get message => 'Nachricht';

  @override
  String get message_hermes => 'Nachricht an Hermes…';

  @override
  String get composer_tap_to_type => 'Zum Schreiben tippen…';

  @override
  String get message_actions => 'Nachrichtenaktionen';

  @override
  String get message_copied => 'Nachricht kopiert';

  @override
  String get migrating => 'Migration läuft…';

  @override
  String get migration_complete => 'Migration abgeschlossen';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'Migration fehlgeschlagen. Lokale Bereiche wurden unverändert beibehalten.';

  @override
  String get migration_incomplete => 'Migration unvollständig';

  @override
  String get migration_preview => 'Migrationsvorschau';

  @override
  String get model => 'Modell';

  @override
  String get model_and_thinking_for_this_chat =>
      'Modell und Reasoning für diesen Chat';

  @override
  String model_was_not_changed(Object error) {
    return 'Modell wurde nicht geändert: $error';
  }

  @override
  String get move_attachment_next => 'Anhang nach hinten verschieben';

  @override
  String get move_attachment_previous => 'Anhang nach vorne verschieben';

  @override
  String get move_chat => 'Chat verschieben';

  @override
  String get move_conversation => 'Unterhaltung verschieben';

  @override
  String get move_to_project => 'In Projekt verschieben';

  @override
  String get move_to_space => 'In Bereich verschieben';

  @override
  String get moved_to_a_project => 'In ein Projekt verschoben';

  @override
  String moved_to(Object label) {
    return 'Nach $label verschoben';
  }

  @override
  String get name => 'Name';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Name, Prompt und Zeitplan sind erforderlich';

  @override
  String get nav_activity => 'Aktivität';

  @override
  String get nav_projects => 'Projekte';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Erfordert einen korrekturfähigen Ablagevertrag im Hermes-Gateway.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Erfordert ein erreichbares Hermes-Dashboard. Prüfe Host, Port und Zugangsdaten dieser Verbindung.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Erfordert einen serverautoritativen Assets-Index im Hermes-Gateway.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Erfordert dauerhafte Pin-Reihenfolge-, Batch-Mutations- und Undo-Verträge im Hermes-Gateway.';

  @override
  String get needs_you => 'Du wirst gebraucht';

  @override
  String get new_label => 'Neu';

  @override
  String get new_chat => 'Neuer Chat';

  @override
  String get new_chat_2 => 'Neuer Chat';

  @override
  String new_chat_3(Object projectName) {
    return 'Neuer Chat · $projectName';
  }

  @override
  String get new_project => 'Neues Projekt';

  @override
  String get new_space => 'Neuer Bereich';

  @override
  String next(Object nextRun) {
    return 'Nächste: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx injiziert die Authentifizierung — die App sendet saubere Anfragen';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'Keine TTS-Stimmen gefunden.\nInstalliere Google Text-to-Speech und lade die Sprachdaten herunter.';

  @override
  String get no_active_projects_on_this_gateway =>
      'Keine aktiven Projekte auf diesem Gateway';

  @override
  String get no_activity_yet => 'Noch keine Aktivität';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Kein Chat ist blockiert, läuft oder wartet auf Fortsetzung. Starte jederzeit einen neuen.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Keine Chats in diesem Projekt passen zu „$searchQuery“.';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'Noch keine Chats in diesem Bereich. Tippe auf +, um einen zu starten.';

  @override
  String get no_chats_yet => 'Noch keine Chats';

  @override
  String get no_connections => 'Keine Verbindungen';

  @override
  String get no_conversation_matches_this_view =>
      'Keine Unterhaltung passt zu dieser Ansicht.';

  @override
  String get no_cron_jobs => 'Keine Cron-Jobs';

  @override
  String get no_folders_yet => 'Noch keine Ordner';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'Für diese Verbindung wurden keine lokalen Bereiche gefunden; Projekte sind hier also bereits die einzige verwendete Organisation.';

  @override
  String get no_matches => 'Keine Treffer';

  @override
  String get no_memory_entries => 'Keine Gedächtniseinträge';

  @override
  String get no_message_content_matches => 'Keine Treffer im Nachrichteninhalt';

  @override
  String get no_new_messages => 'Keine neuen Nachrichten';

  @override
  String get no_projects_yet => 'Noch keine Projekte';

  @override
  String get no_runs_yet => 'Noch keine Ausführungen.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Kein Serverprojekt passt zu diesem Namen · $assigned';
  }

  @override
  String get no_sessions_yet => 'Noch keine Sitzungen';

  @override
  String get no_skills_found => 'Keine Fähigkeiten gefunden';

  @override
  String get no_spaces_on_this_device => 'Keine Bereiche auf diesem Gerät';

  @override
  String get no_text_shared => 'Kein Text geteilt';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Kein Turn ist blockiert, läuft oder wurde kürzlich abgeschlossen. Gestartete Arbeit erscheint hier.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Kein Turn braucht deine Eingabe oder ist fehlgeschlagen.';

  @override
  String get no_unassigned_chats => 'Keine nicht zugewiesenen Chats.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'In den letzten sieben Tagen hat sich nichts geändert.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Es wurde noch nichts verschoben — dies ist nur, was eine Migration tun würde.';

  @override
  String get nothing_here => 'Hier ist nichts';

  @override
  String get nothing_is_running => 'Nichts läuft';

  @override
  String get nothing_needs_you => 'Nichts braucht dich';

  @override
  String get nothing_to_migrate => 'Nichts zu migrieren';

  @override
  String get notifications => 'Benachrichtigungen';

  @override
  String get notifications_permission_denied =>
      'Benachrichtigungen sind auf Systemebene blockiert. Aktiviere sie für diese App in den Android-Einstellungen.';

  @override
  String get off_no_thinking => 'Aus (kein Reasoning)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Offline — zeige die letzte bekannte Aktivität.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Offline — zeige die letzten bekannten Chats';

  @override
  String get offline_showing_the_last_known_projects =>
      'Offline — zeige die letzten bekannten Projekte.';

  @override
  String get on_this_device => 'Auf diesem Gerät';

  @override
  String get on_device => 'Auf dem Gerät';

  @override
  String get open_inbox => 'Posteingang öffnen';

  @override
  String open_inbox_2(Object count) {
    return 'Posteingang öffnen ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Hermes-Dashboard öffnen';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Optional. Für die Tabs Gedächtnis/Cron/Fähigkeiten/Einstellungen. Leer lassen, um den Standard-Dashboard-Port (9119) ohne Anmeldung zu verwenden.';

  @override
  String get organization => 'Organisation';

  @override
  String get other_answer => 'Andere Antwort';

  @override
  String get overview => 'Übersicht';

  @override
  String get passphrase => 'Passphrase';

  @override
  String get password_optional => 'Passwort (optional)';

  @override
  String get phone_or_tablet => 'Telefon oder Tablet';

  @override
  String get pin_batch_and_undo =>
      'Anpinnen, Stapelverarbeitung und Rückgängig';

  @override
  String get plugin_notifications => 'Plugin-Benachrichtigungen';

  @override
  String get plugin_notifications_description =>
      'Das Gateway hat eine Mitteilung gesendet, während die App im Hintergrund war.';

  @override
  String get port => 'Port';

  @override
  String get preparing_attachments => 'Anhänge werden vorbereitet…';

  @override
  String get preview_truncated => 'Vorschau gekürzt';

  @override
  String get preview_unavailable => 'Vorschau nicht verfügbar';

  @override
  String get profile => 'Profil';

  @override
  String get profile_default_model => 'Standardmodell des Profils';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Profilstandard auf $selectedModel gesetzt. Chats mit eigenem Modell behalten diese Überschreibung.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Profil, mit dem diese Verbindung chattet, wenn das Dashboard mehrere Profile bedient. Leer lassen für ein isoliertes Dashboard pro Profil.';

  @override
  String get project => 'Projekt';

  @override
  String get project_actions => 'Projektaktionen';

  @override
  String get project_chat => 'Projekt-Chat';

  @override
  String get project_chats_unavailable => 'Projekt-Chats nicht verfügbar';

  @override
  String get projects => 'Projekte';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Projekte gruppieren zugehörige Chats, Dateien und Aktivitäten und bleiben mit Hermes auf deinem Computer synchron.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Projekte benötigen eine Desktop-Gateway-Verbindung. Füge die Desktop-Gateway-URL zu dieser Verbindung hinzu, um Chats geräteübergreifend zu organisieren.';

  @override
  String get projects_unavailable => 'Projekte nicht verfügbar';

  @override
  String get projects_activity_new_navigation =>
      'Projekte, Aktivität — neue Navigation';

  @override
  String get promote_to_project => 'Zu Projekt hochstufen';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Dieses Backup schützen';

  @override
  String get provider => 'Anbieter';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'Proxy injiziert die Authentifizierung; die App sendet saubere Anfragen';

  @override
  String get quick_chat => 'Schnellchat';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Schnellchats erscheinen hier nach ihrer Aufbewahrungsfrist.';

  @override
  String get read_aloud => 'Vorlesen';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'Vorlesen ist auf diesem Gerät nicht verfügbar';

  @override
  String get reading_response_aloud => 'Antwort wird vorgelesen';

  @override
  String get ready_to_upload => 'Bereit zum Hochladen';

  @override
  String get reasoning => 'Reasoning';

  @override
  String get recently_completed => 'Kürzlich abgeschlossen';

  @override
  String get recently_active => 'Kürzlich aktiv';

  @override
  String get recovering_hermes => 'Hermes wird wiederhergestellt…';

  @override
  String get refresh => 'Aktualisieren';

  @override
  String get regenerate_response => 'Antwort neu generieren';

  @override
  String get remove_attachment => 'Anhang entfernen';

  @override
  String get rename => 'Umbenennen';

  @override
  String get rename_chat => 'Chat umbenennen';

  @override
  String get rename_project => 'Projekt umbenennen';

  @override
  String get rename_space => 'Bereich umbenennen';

  @override
  String rename_2(Object projectName) {
    return '$projectName umbenennen';
  }

  @override
  String rename_3(Object name) {
    return '$name umbenennen';
  }

  @override
  String get replace => 'Ersetzen';

  @override
  String get repositories => 'Repositories';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Recherchiere den angehängten Inhalt, überprüfe die wichtigen Aussagen und gib Quellen an.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Recherchiere diesen Inhalt, überprüfe die wichtigen Aussagen und gib Quellen an:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Zurücksetzen fehlgeschlagen: $retryError. Der sichere Speicher muss möglicherweise neu installiert werden.';
  }

  @override
  String get reset_saved_connections =>
      'Gespeicherte Verbindungen zurücksetzen';

  @override
  String get responding => 'Antwortet…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Antwort lokal geschlossen; Gateway-Stopp fehlgeschlagen: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Antwort lokal geschlossen; kein aktiver Gateway-Turn gefunden.';

  @override
  String get response_complete => 'Antwort abgeschlossen';

  @override
  String get response_complete_description =>
      'Ein Durchlauf wurde abgeschlossen, während die App im Hintergrund war.';

  @override
  String get response_ready => 'Antwort bereit';

  @override
  String get response_stopped => 'Antwort gestoppt.';

  @override
  String get restore => 'Wiederherstellen';

  @override
  String get restore_configuration => 'Konfiguration wiederherstellen';

  @override
  String get restore_project => 'Projekt wiederherstellen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Erneuter Versuch für $name fehlgeschlagen. Entwurf und Prompt wurden beibehalten.';
  }

  @override
  String get retry_upload => 'Upload erneut versuchen';

  @override
  String retrying(Object name) {
    return '$name wird erneut versucht…';
  }

  @override
  String get review_local_spaces => 'Lokale Bereiche überprüfen';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Schnellchats nach ihrer Aufbewahrungsfrist überprüfen oder hochstufen';

  @override
  String get review_the_attached_content => 'Überprüfe den angehängten Inhalt.';

  @override
  String get run_only_this_command => 'Führe nur diesen Befehl aus.';

  @override
  String get running_now => 'Läuft gerade';

  @override
  String get save => 'Speichern';

  @override
  String get save_changes => 'Änderungen speichern';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Speichere eine dauerhafte Regel in der Hermes-Konfiguration.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Speichere die dauerhaften Fakten aus dem angehängten Inhalt im Gedächtnis und bestätige, was behalten wurde.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Speichere die dauerhaften Fakten aus diesem Inhalt im Gedächtnis und bestätige, was behalten wurde:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Speichere deine Verbindungen und Einstellungen in einer verschlüsselten Datei und stelle sie nach einer Neuinstallation oder auf einem anderen Gerät wieder her.';

  @override
  String save_2(Object filename) {
    return '$filename speichern';
  }

  @override
  String get schedule => 'Zeitplan';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Geplante Jobs und ihre letzten Ausführungen';

  @override
  String get scheduled_tasks => 'Geplante Aufgaben';

  @override
  String get script_only_no_agent => 'Nur Skript (kein Agent)';

  @override
  String get scroll_horizontally => 'Horizontal scrollen';

  @override
  String get search_all_chats => 'Alle Chats durchsuchen';

  @override
  String get search_all_message_content =>
      'Gesamten Nachrichteninhalt durchsuchen';

  @override
  String get search_chats => 'Chats durchsuchen';

  @override
  String get search_conversations => 'Unterhaltungen durchsuchen';

  @override
  String get search_loaded_chats => 'Geladene Chats durchsuchen';

  @override
  String get search_mode => 'Suchmodus';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Wähle eine Option oder gib eine andere Antwort ein.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Wähle eine oder mehrere Optionen und fahre dann fort.';

  @override
  String get select_text => 'Text auswählen';

  @override
  String get send => 'Senden';

  @override
  String send_failed(Object error) {
    return 'Senden fehlgeschlagen: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Gesendet — warte auf Bestätigung von Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Gesendet — Hermes arbeitet noch. Die Antwort erscheint hier, sobald sie fertig ist.';

  @override
  String get send_message => 'Nachricht senden';

  @override
  String get send_test_notification => 'Testbenachrichtigung senden';

  @override
  String get session_sources => 'Sitzungsquellen';

  @override
  String get session_deleted_from_remote_hermes =>
      'Sitzung aus dem entfernten Hermes gelöscht.';

  @override
  String session_search_failed(Object error) {
    return 'Sitzungssuche fehlgeschlagen: $error';
  }

  @override
  String get set_profile_default => 'Als Profilstandard festlegen';

  @override
  String get settings => 'Einstellungen';

  @override
  String get share_to_hermes => 'An Hermes teilen';

  @override
  String get show_passphrase => 'Passphrase anzeigen';

  @override
  String get show_message_metadata_description =>
      'Zur Fehlersuche: zeigt die gespeicherten Felder jeder Nachricht';

  @override
  String get signal_messages => 'Signal-Nachrichten';

  @override
  String get skills => 'Fähigkeiten';

  @override
  String skills_2(Object count) {
    return 'Fähigkeiten ($count)';
  }

  @override
  String get skills_and_tools => 'Fähigkeiten und Tools';

  @override
  String get skip => 'Überspringen';

  @override
  String get slack_chats => 'Slack-Chats';

  @override
  String source(Object source) {
    return 'Quelle: $source';
  }

  @override
  String get space_actions => 'Bereichsaktionen';

  @override
  String get spaces => 'Bereiche';

  @override
  String get speak_to_hermes => 'Sprich mit Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'Spracherkennung ist nicht verfügbar';

  @override
  String get spoken_replies => 'Gesprochene Antworten';

  @override
  String get spoken_replies_off => 'Gesprochene Antworten aus';

  @override
  String get spoken_replies_on => 'Gesprochene Antworten an';

  @override
  String get stalled_no_update_from_hermes =>
      'Ins Stocken geraten — kein Update von Hermes';

  @override
  String get start_something_new => 'Etwas Neues starten';

  @override
  String get start_voice_input => 'Spracheingabe starten';

  @override
  String get starting_hermes => 'Hermes wird gestartet…';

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
  String get design_artifact_superseded => 'Überholt';

  @override
  String get design_artifact_latest => 'Neueste';

  @override
  String get design_artifact_current => 'Angezeigt';

  @override
  String get design_artifact_revisions => 'Revisionen';

  @override
  String get design_artifact_open_full_view => 'In Vollansicht öffnen';

  @override
  String design_artifact_based_on(int n) {
    return 'Basiert auf Revision $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, Revision $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, Revision $n, überholt';
  }

  @override
  String get full_view_reply => 'Antwort';

  @override
  String get still_loading_your_projects =>
      'Deine Projekte werden noch geladen.';

  @override
  String get stop => 'Stoppen';

  @override
  String get stop_response => 'Antwort stoppen';

  @override
  String get stop_voice_input => 'Spracheingabe stoppen';

  @override
  String get submitted_waiting_for_hermes => 'Gesendet, warte auf Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Projekte vorschlagen und aus deinen Korrekturen lernen';

  @override
  String get summarize_the_attached_content =>
      'Fasse den angehängten Inhalt zusammen.';

  @override
  String summarize_this_content(Object text) {
    return 'Fasse diesen Inhalt zusammen:\n\n$text';
  }

  @override
  String get switch_profile => 'Profil wechseln';

  @override
  String get system => 'System';

  @override
  String get take_photo => 'Foto aufnehmen';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Tippe auf +, um ein entferntes Hermes-Gateway hinzuzufügen\n(API-Server, Port 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Tippe auf die +-Schaltfläche, um einen neuen Chat zu starten';

  @override
  String get telegram_messages => 'Telegram-Nachrichten';

  @override
  String get terminal_sessions => 'Terminal-Sitzungen';

  @override
  String get test_notification_body =>
      'Wenn du das siehst, funktionieren die Benachrichtigungen.';

  @override
  String get test_notification_sent => 'Testbenachrichtigung gesendet.';

  @override
  String get test_notification_title => 'Hermes-Benachrichtigungstest';

  @override
  String get test_notification_unsupported =>
      'Benachrichtigung konnte nicht gesendet werden — prüfe, ob das System Benachrichtigungen erlaubt.';

  @override
  String get text_size => 'Textgröße';

  @override
  String get text_size_preview => 'Textgrößen-Vorschau';

  @override
  String text_size_2(Object label) {
    return 'Textgröße: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'Der API-Schlüssel konnte nicht sicher gespeichert werden.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'Das Projekt wird nach „Archiviert“ verschoben. Seine Chats und Dateien bleiben intakt, und du kannst es jederzeit wiederherstellen.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'Das Projekt wird nach „Archiviert“ verschoben. Seine Chats und Dateien bleiben intakt, und du kannst es später wiederherstellen.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'Das aktive Profil hat keine auswählbaren Modelle zurückgegeben.';

  @override
  String get the_backup_could_not_be_exported =>
      'Das Backup konnte nicht exportiert werden.';

  @override
  String get the_backup_could_not_be_restored =>
      'Das Backup konnte nicht wiederhergestellt werden.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'Die Verbindung konnte nicht sicher gelöscht werden.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'Die Verbindung konnte nicht sicher gespeichert werden.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'Die Dashboard-Zugangsdaten konnten nicht sicher gespeichert werden.';

  @override
  String get the_detached_reply_failed =>
      'Die abgekoppelte Antwort ist fehlgeschlagen.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'Die abgekoppelte Antwort ist fehlgeschlagen: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'Die Datei enthält deine API-Schlüssel und das Dashboard-Passwort und ist daher verschlüsselt. Ohne diese Passphrase kann das Backup nicht wiederhergestellt werden.';

  @override
  String get the_last_turn_failed => 'Der letzte Turn ist fehlgeschlagen';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'Der lokale Verbindungsspeicher scheint beschädigt zu sein ($errorType). Du kannst die gespeicherten Verbindungen zurücksetzen und neu beginnen. Chats auf deinem Gateway sind nicht betroffen.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'Das Modell schreibt deine Frage nur in eine kurze Volltextanfrage um. Hermes verwendet die bereits auf dem Host konfigurierten Anbieter-Zugangsdaten.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'Der Server hat für dieses Projekt noch keine Ordner gemeldet. Globale Dateien bleibt über Mehr verfügbar.';

  @override
  String get the_turn_failed => 'Der Turn ist fehlgeschlagen';

  @override
  String get the_two_passphrases_do_not_match =>
      'Die beiden Passphrasen stimmen nicht überein.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'Der Wert wird direkt an das aktive Hermes-Gateway gesendet und nicht von dieser Android-App gespeichert.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'In diesem Serverordner sind keine sichtbaren Dateien.';

  @override
  String get thinking_effort => 'Denkaufwand';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Dieses Hermes-Gateway unterstützt das Öffnen eines Projekts noch nicht. Aktualisiere Hermes auf dem Server, um ein Projekt vom Telefon aus zu durchsuchen.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Dieses Hermes-Gateway ist älter als serverseitige Projekte, daher bleiben Chats nur auf diesem Gerät gruppiert. Aktualisiere Hermes, um dieselben Projekte geräteübergreifend zu teilen.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Dieses Projekt benötigt einen Ordner, bevor du darin einen Chat starten kannst. Füge einen Ordner hinzu und versuche es erneut.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'Dieser Chat hat noch keine Nachrichten in der Desktop-Sitzung.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Dies erstellt eine dauerhafte Regel in Hermes. Überprüfe den vollständigen Befehl, bevor du bestätigst.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Dieses Gateway hostet noch keine Projekte. Aktualisiere das Gateway, um Chats geräteübergreifend zu organisieren.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Dies löscht das Projekt dauerhaft. Chats werden nicht gelöscht; sie kehren zu „Nicht zugewiesen“ zurück.';

  @override
  String get legacy_notice_live_only =>
      'Antworten werden im Hintergrund nicht fortgesetzt';

  @override
  String get this_week => 'Diese Woche';

  @override
  String get titles_previews_and_models => 'Titel, Vorschauen und Modelle';

  @override
  String get trigger_now => 'Jetzt auslösen';

  @override
  String get turn_completed => 'Turn abgeschlossen';

  @override
  String get turn_failed => 'Durchlauf fehlgeschlagen';

  @override
  String get turn_failed_description =>
      'Ein Durchlauf im Hintergrund endete mit einem Fehler.';

  @override
  String get turn_recovery_failed => 'Turn-Wiederherstellung fehlgeschlagen';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Diese Datei konnte nicht vorbereitet werden. Versuche es mit einer anderen.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Dieses Bild konnte nicht vorbereitet werden. Versuche es mit einem anderen.';

  @override
  String unable_to_prepare(Object name) {
    return '$name konnte nicht vorbereitet werden.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Das ausgewählte Bild konnte nicht gelesen werden. Die Auswahl wurde beibehalten.';

  @override
  String get unassigned => 'Nicht zugewiesen';

  @override
  String get unassigned_chats => 'Nicht zugewiesene Chats';

  @override
  String get untitled_chat => 'Unbenannter Chat';

  @override
  String get untitled_session => 'Unbenannte Sitzung';

  @override
  String get update_api_key => 'API-Schlüssel aktualisieren';

  @override
  String get upload_failed => 'Upload fehlgeschlagen';

  @override
  String get upload_failed_tap_retry =>
      'Upload fehlgeschlagen • zum Wiederholen tippen';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Lade $index/$total hoch: $name';
  }

  @override
  String get use_as_is => 'So verwenden';

  @override
  String get use_at_least_8_characters => 'Verwende mindestens 8 Zeichen.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Für skriptbasierte Cron-Jobs verwenden.';

  @override
  String get use_on_device => 'Auf dem Gerät verwenden';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Verwende den angehängten Inhalt, um die relevanten Dokument- oder Formularfelder zu identifizieren und auszufüllen. Frage nach, bevor du etwas absendest.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Verwende diesen Inhalt, um die relevanten Dokument- oder Formularfelder zu identifizieren und auszufüllen. Frage nach, bevor du etwas absendest:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Wird für gehostete Pfadpräfixe und für die Tabs Einstellungen, Gedächtnis, Fähigkeiten und Cron verwendet. Lass Benutzername/Passwort leer für ein offenes Dashboard, oder aktiviere den Proxy-Modus, wenn dein Reverse-Proxy die Dashboard-Authentifizierung injiziert.';

  @override
  String get username_optional => 'Benutzername (optional)';

  @override
  String using(Object displayName) {
    return '$displayName wird verwendet…';
  }

  @override
  String get show_message_metadata => 'Nachrichten-Metadaten anzeigen';

  @override
  String get voice => 'Sprache';

  @override
  String voice_setup_failed(Object error) {
    return 'Spracheinrichtung fehlgeschlagen: $error';
  }

  @override
  String get waiting_for_your_input => 'Warte auf deine Eingabe';

  @override
  String get what_hermes_knows_how_to_do => 'Was Hermes kann';

  @override
  String get what_should_the_agent_do => 'Was soll der Agent tun?';

  @override
  String get whatsapp_messages => 'WhatsApp-Nachrichten';

  @override
  String get which_project => 'Welches Projekt?';

  @override
  String get workspace => 'Arbeitsbereich';

  @override
  String get wrap_lines => 'Zeilen umbrechen';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Du kannst bis zu $maxRemoteAttachmentDrafts Elemente anhängen.';
  }

  @override
  String get your_answer => 'Deine Antwort';

  @override
  String get e_g_dashboard => 'z. B. /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'z. B. /dashboard (Proxy-Pfad vor /api/)';

  @override
  String get e_g_profile_peter => 'z. B. /profile/peter';

  @override
  String get e_g_sol => 'z. B. sol';

  @override
  String get e_g_0_9_or_every_2h => 'z. B. 0 9 * * * oder every 2h';

  @override
  String get e_g_daily_backup => 'z. B. Tägliches Backup';

  @override
  String downloaded(Object filename) {
    return '$filename heruntergeladen';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z oder hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      'z. B. /profile/peter (Proxy-Pfad vor /api/ und /v1/)';

  @override
  String and_more(Object count) {
    return 'und $count weitere';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Chats',
      one: '$count Chat',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · nur auf diesem Gerät';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bereiche',
      one: '$count Bereich',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'keine neuen Projekte nötig';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zu erstellende Projekte',
      one: '$count zu erstellendes Projekt',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions Chats migriert · $createdProjects Projekte erstellt';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions Chats sind in lokalen Bereichen geblieben und können sicher erneut versucht werden.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Empfohlen: klein und günstig';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count Nachr. • $model • $time';
  }

  @override
  String get this_chat => 'dieser Chat';

  @override
  String get profile_default => 'Profilstandard';

  @override
  String minutes_ago(Object count) {
    return 'vor $count Min.';
  }

  @override
  String hours_ago(Object count) {
    return 'vor $count Std.';
  }

  @override
  String days_ago(Object count) {
    return 'vor $count T.';
  }

  @override
  String get now_label => 'jetzt';

  @override
  String get latest_label => 'Neueste';

  @override
  String get new_activity_label => 'Neue Aktivität';

  @override
  String new_count_indicator(Object count) {
    return '$count neu';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Nachrichten',
      one: '$count neue Nachricht',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count delegierte Aufgabe(n) abgeschlossen';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count delegierte Aufgabe(n) aktiv';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Du';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Aktion';

  @override
  String get destination_label => 'Ziel';

  @override
  String get preview_label => 'Vorschau';

  @override
  String get share_action_summarize => 'Zusammenfassen';

  @override
  String get share_action_explain => 'Erklären';

  @override
  String get share_action_research => 'Recherchieren';

  @override
  String get share_action_remember => 'Merken';

  @override
  String get text_size_small => 'Klein';

  @override
  String get text_size_default => 'Standard';

  @override
  String get text_size_large => 'Groß';

  @override
  String get text_size_extra_large => 'Sehr groß';

  @override
  String get text_size_use_system_description =>
      'Genau die Android-Schriftgröße für Barrierefreiheit verwenden.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent % der Android-Textgröße.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count Datei(en) übersprungen: Limit, Größe, nicht lesbar oder sensibler Dateiname.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort gelten jetzt nur für diesen Chat.';
  }

  @override
  String get reasoning_minimal => 'Minimal';

  @override
  String get reasoning_low => 'Niedrig';

  @override
  String get reasoning_medium => 'Mittel';

  @override
  String get reasoning_high => 'Hoch';

  @override
  String get reasoning_max => 'Maximal';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'Läuft';

  @override
  String get status_failed => 'Fehlgeschlagen';

  @override
  String get status_done => 'Fertig';

  @override
  String get status_idle => 'Inaktiv';

  @override
  String get upload_status_uploading => 'Wird hochgeladen';

  @override
  String get upload_status_uploaded => 'Hochgeladen';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anhänge',
      one: '$count Anhang',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'erstellt';

  @override
  String get action_rename => 'umbenannt';

  @override
  String get action_archive => 'archiviert';

  @override
  String get action_restore => 'wiederhergestellt';

  @override
  String get action_delete => 'gelöscht';

  @override
  String get migrate => 'Migrieren';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zugewiesene Chats',
      one: '$count zugewiesener Chat',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Heute';

  @override
  String get date_yesterday => 'Gestern';

  @override
  String get date_earlier => 'Früher';

  @override
  String get nav_home => 'Start';

  @override
  String get nav_more => 'Mehr';

  @override
  String get status_completed => 'Abgeschlossen';

  @override
  String get filter_all => 'Alle';

  @override
  String get filter_recent => 'Kürzlich';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Schlüssel: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nvia `$provider`';
  }

  @override
  String get deny => 'Ablehnen';

  @override
  String get connect => 'Verbinden';

  @override
  String get appearance => 'Darstellung';

  @override
  String get connection_section => 'Verbindung';

  @override
  String get about => 'Über';

  @override
  String version_label(Object version) {
    return 'Version $version';
  }

  @override
  String get matched => 'Passt';

  @override
  String get search => 'Suchen';

  @override
  String get on => 'An';

  @override
  String get off => 'Aus';

  @override
  String get reasoning_off => 'Aus';

  @override
  String get hermes_response_ready => 'Hermes-Antwort bereit';

  @override
  String get admin_password_needed => 'Administratorpasswort erforderlich';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes benötigt ein sudo-Passwort für den ausstehenden Terminal-Befehl.';

  @override
  String get sudo_password => 'sudo-Passwort';

  @override
  String get secret_needed => 'Secret erforderlich';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes benötigt ein Secret für die ausstehende Fähigkeit.';

  @override
  String get secret_value => 'Secret-Wert';

  @override
  String get attached_file => 'Angehängte Datei';

  @override
  String get pin_on_this_device => 'Auf diesem Gerät anheften';

  @override
  String get unpin_on_this_device => 'Auf diesem Gerät lösen';

  @override
  String get pinned_on_this_device => 'Auf diesem Gerät angeheftet';

  @override
  String get could_not_save_chat_pin =>
      'Chat konnte auf diesem Gerät nicht angeheftet werden';

  @override
  String get update_available => 'Update verfügbar';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'Auf GitHub ist ein neueres Hermes-Android-Build verfügbar.';

  @override
  String get release_notes => 'Versionshinweise';

  @override
  String get view_release => 'Release ansehen';

  @override
  String get skip_this_version => 'Diese Version überspringen';

  @override
  String get later => 'Später';

  @override
  String get check_for_updates => 'Nach Updates suchen';

  @override
  String get check_for_updates_on_launch => 'Beim Start nach Updates suchen';

  @override
  String get you_re_on_the_latest_version =>
      'Du hast bereits die neueste Version.';

  @override
  String get couldn_t_check_for_updates =>
      'Updates konnten nicht geprüft werden.';

  @override
  String get chat_density => 'Chat-Dichte';

  @override
  String chat_density_2(Object label) {
    return 'Chat-Dichte: $label';
  }

  @override
  String get chat_density_comfortable => 'Komfortabel';

  @override
  String get chat_density_compact => 'Kompakt';

  @override
  String get chat_density_comfortable_description =>
      'Geräumigere Blasen mit Absenderbeschriftung über jeder Nachricht.';

  @override
  String get chat_density_compact_description =>
      'Engere Blasen ohne Beschriftung, damit mehr Nachrichten auf den Bildschirm passen.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'Kompakt entfernt die Beschriftungen „You“ und „Hermes“ und verringert Blasenabstand, Abstände und Seitenränder.';

  @override
  String get material_you_fork_build => 'Material-You-Fork';

  @override
  String get fork_repository_on_github => 'Fork auf GitHub';

  @override
  String get upstream_project => 'Upstream-Projekt';

  @override
  String get color_label => 'Farbe';

  @override
  String get color_wallpaper => 'Hintergrund';

  @override
  String get color_hermes_gold => 'Hermes-Gold';

  @override
  String get color_blue => 'Blau';

  @override
  String get color_green => 'Grün';

  @override
  String get color_purple => 'Lila';

  @override
  String get color_pink => 'Pink';

  @override
  String get color_wallpaper_description => 'Passt sich deinem Hintergrund an';

  @override
  String get color_wallpaper_unavailable =>
      'Hintergrundfarben erfordern Android 12 oder höher';

  @override
  String get pure_black => 'Reines Schwarz';

  @override
  String get pure_black_description =>
      'Schwarzer Hintergrund im dunklen Design';

  @override
  String search_connection(String label) {
    return '$label durchsuchen';
  }

  @override
  String get more_approval_options => 'Weitere Freigabeoptionen';

  @override
  String get appearance_summary => 'Design, Farbe, Textgröße und Chatdichte';

  @override
  String get theme_label => 'Design';

  @override
  String get text_and_chats => 'Text und Chats';

  @override
  String get appearance_preview_question => 'Wie sehen Antworten aus?';

  @override
  String get appearance_preview_answer => 'So – deine Farben, deine Textgröße.';

  @override
  String get chat_icons => 'Chat-Symbole';

  @override
  String get chat_icons_letter => 'Buchstabe';

  @override
  String get chat_icons_on_device => 'Auf dem Gerät';

  @override
  String get chat_icons_by_hermes => 'Von Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'Der erste Buchstabe des Chat-Titels, für jeden Chat in derselben Form.';

  @override
  String get chat_icons_on_device_blurb =>
      'Ein Symbol, das auf diesem Telefon zum Chat-Titel passend gewählt wird. Sofort und privat, kennt aber nur gängige Themen.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes liest jeden Chat-Titel und wählt ein Symbol aus dem Material-Satz. Ein neuer Chat zeigt die Zuordnung auf dem Gerät, bis Hermes antwortet.';

  @override
  String get chat_icons_mixed_shapes => 'Gemischte Formen';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Jeder Chat behält eine zufällig gewählte Form';

  @override
  String get chat_icons_relabel => 'Alle Chats neu zuordnen';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled von Hermes zugeordnet · $waiting ausstehend';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Nur Chat-Titel werden gebündelt an einen verborgenen Chat auf $connection gesendet. Dabei wird das Standardmodell dieses Profils verwendet.';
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
  String get activity_thinking => 'Denkt nach';

  @override
  String activity_failed_label(String summary) {
    return 'Fehlgeschlagen: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Gestoppt: $summary';
  }

  @override
  String get activity_state_running => 'Läuft';

  @override
  String get activity_state_completed => 'Abgeschlossen';

  @override
  String get activity_state_failed => 'Fehlgeschlagen';

  @override
  String get activity_show_details => 'Details anzeigen';

  @override
  String get improvement_label => 'Verbesserung:';

  @override
  String get activity_hide_details => 'Details ausblenden';

  @override
  String activity_completed_in(String duration) {
    return 'Abgeschlossen in $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Fehlgeschlagen nach $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return '$duration gearbeitet';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schritte ausgeführt',
      one: '$count Schritt ausgeführt',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlgeschlagen',
      one: '$count fehlgeschlagen',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Schritte anzeigen';

  @override
  String get turn_fold_hide_steps => 'Schritte ausblenden';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes Min. $seconds Sek.';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Befehle ausgeführt',
      one: '$count Befehl ausgeführt',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien gelesen',
      one: '$count Datei gelesen',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien bearbeitet',
      one: '$count Datei bearbeitet',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Suchen ausgeführt',
      one: '$count Suche ausgeführt',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tool $count-mal verwendet',
      one: '$tool $count-mal verwendet',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Befehlsausführungen';

  @override
  String get activity_sheet_arguments => 'Argumente';

  @override
  String get activity_sheet_output => 'Ausgabe';

  @override
  String get activity_sheet_output_truncated => 'Ausgabe gekürzt';

  @override
  String get activity_sheet_details => 'Details';

  @override
  String get thread_state_running => 'Läuft';

  @override
  String get thread_state_needs_you => 'Braucht dich';

  @override
  String get thread_state_done => 'Fertig';

  @override
  String get thread_state_failed => 'Fehlgeschlagen';

  @override
  String get thread_state_stopped => 'Gestoppt';

  @override
  String get thread_state_queued => 'In Warteschlange';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tools',
      one: '$count Tool',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Thread';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'Läuft';

  @override
  String get kanban_status_queued => 'In Warteschlange';

  @override
  String get kanban_status_blocked => 'Blockiert';

  @override
  String get kanban_status_review => 'In Prüfung';

  @override
  String get kanban_status_done => 'Fertig';

  @override
  String get kanban_read_only => 'Hier nur lesbar · kein Steuern oder Stoppen';

  @override
  String get kanban_latest_update => 'Letztes Update';

  @override
  String get kanban_why_blocked => 'Warum es blockiert ist';

  @override
  String get kanban_run_transcript => 'Lauf-Transkript';

  @override
  String get kanban_run_history => 'Laufverlauf';

  @override
  String kanban_run_label(int number, String status) {
    return 'Lauf $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Unterbrochen';

  @override
  String get kanban_run_failed => 'Fehlgeschlagen';

  @override
  String get kanban_run_timed_out => 'Zeitüberschreitung';

  @override
  String get kanban_run_released => 'Zurück in der Warteschlange';

  @override
  String get kanban_run_unknown => 'Status unbekannt';

  @override
  String get kanban_no_run_yet => 'Noch kein Lauf';

  @override
  String get kanban_no_run_yet_body =>
      'Die Aufgabe wartet. Aktivität erscheint hier, sobald ein Worker startet.';

  @override
  String get kanban_no_transcript =>
      'Für diesen Lauf ist kein Transkript verfügbar.';

  @override
  String get kanban_transcript_failed =>
      'Das Transkript konnte nicht geladen werden.';

  @override
  String get threads_all => 'Alle';

  @override
  String get threads_paused_chip => 'Pausiert';

  @override
  String get threads_title => 'Threads';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used von $limit Plätzen belegt';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktive Threads',
      one: '$count aktiver Thread',
      zero: 'Keine Threads aktiv',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Frühere Threads';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in diesem Chat beendet',
      one: '$count in diesem Chat beendet',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Thread stoppen';

  @override
  String get threads_stop_all => 'Alle stoppen';

  @override
  String get threads_stop_all_title => 'Alle Threads stoppen?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dadurch werden alle $count laufenden Threads in diesem Chat unterbrochen.',
      one:
          'Dadurch wird der $count laufende Thread in diesem Chat unterbrochen.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Neue Threads pausieren';

  @override
  String get threads_resume_new => 'Neue Threads fortsetzen';

  @override
  String get threads_pause_gateway_wide =>
      'Pausiert neue Threads für jeden Chat auf diesem Gateway. Laufende Threads arbeiten weiter.';

  @override
  String get threads_paused_gateway_wide =>
      'Neue Threads sind für jeden Chat auf diesem Gateway pausiert.';

  @override
  String threads_action_failed(String error) {
    return 'Gateway nicht erreichbar: $error';
  }

  @override
  String get threads_already_finished => 'Dieser Thread war bereits beendet.';

  @override
  String thread_of_chat(String chat) {
    return 'Thread von $chat';
  }

  @override
  String get thread_live => 'Live';

  @override
  String get thread_task_title => 'Aufgabe vom Koordinator';

  @override
  String get thread_history_unavailable =>
      'Das gespeicherte Protokoll konnte nicht geladen werden.';

  @override
  String get thread_history_partial => 'Frühere Schritte sind nicht verfügbar.';

  @override
  String get thread_live_tail_truncated =>
      'Es wird die neueste Aktivität angezeigt. Frühere Schritte erscheinen, sobald der Thread fertig ist.';

  @override
  String get thread_no_activity_yet => 'Noch nichts von diesem Thread.';

  @override
  String get thread_live_unavailable =>
      'Der Live-Fortschritt dieses Threads ist gerade nicht verfügbar. Das vollständige Protokoll erscheint, sobald der Thread fertig ist.';

  @override
  String get thread_live_failed =>
      'Der Live-Fortschritt konnte nicht geladen werden. Es wird automatisch erneut versucht.';

  @override
  String get thread_queued_waiting => 'Wartet auf einen freien Platz';

  @override
  String thread_queue_position(int position) {
    return 'Position $position in der Warteschlange';
  }

  @override
  String get thread_steer_hint => 'Diesen Thread lenken …';

  @override
  String get thread_steer_send => 'Lenken';

  @override
  String get thread_steer_sent =>
      'Hinweis für den nächsten Schritt des Threads eingereiht.';

  @override
  String get thread_steer_acknowledged =>
      'Der Thread hat deinen Hinweis übernommen.';

  @override
  String get thread_steer_did_not_land =>
      'Der Thread war fertig, bevor dein Hinweis ankam. Der Text bleibt erhalten, damit du ihn als Folgeauftrag senden kannst.';

  @override
  String get thread_steer_unsupported =>
      'Dieser Thread nimmt keine Hinweise an.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Dieses Gateway kann Threads nicht lenken.';

  @override
  String thread_steer_failed(String error) {
    return 'Hinweis konnte nicht gesendet werden: $error';
  }

  @override
  String get thread_follow_up_hint => 'Folgeauftrag senden …';

  @override
  String get thread_follow_up_send => 'Thread fortsetzen';

  @override
  String get thread_continue_queued =>
      'Folgeauftrag eingereiht. Er startet, sobald ein Platz frei wird.';

  @override
  String get thread_continue_started => 'Der Thread läuft wieder.';

  @override
  String thread_continue_rejected(String reason) {
    return 'Das Gateway hat den Folgeauftrag abgelehnt: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Folgeauftrag konnte nicht gesendet werden: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Threads gestartet',
      one: '$count Thread gestartet',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · fertig';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · fehlgeschlagen';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · gestoppt';
  }

  @override
  String get thread_report_no_summary =>
      'Der Thread hat keine Zusammenfassung geliefert.';

  @override
  String get thread_report_show_full => 'Vollständigen Bericht anzeigen';

  @override
  String get thread_report_show_less => 'Weniger anzeigen';

  @override
  String get thread_open => 'Thread öffnen';

  @override
  String thread_continue_dialog_title(String goal) {
    return '$goal fortsetzen';
  }

  @override
  String get thread_continue_dialog_hint => 'Was soll er als Nächstes tun?';

  @override
  String thread_update_title(String goal) {
    return '$goal · Zwischenstand';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal fragt';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count Zwischenstände zusammengefasst';
  }

  @override
  String get thread_reply => 'Antworten';

  @override
  String get thread_let_coordinator_decide => 'Koordinator entscheiden lassen';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Auf $goal antworten';
  }

  @override
  String get thread_reply_hint => 'Deine Antwort';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Deine Antwort: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'Der Koordinator hat geantwortet: $answer';
  }

  @override
  String get thread_question_answered => 'Beantwortet.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'Der Koordinator hat geantwortet.';

  @override
  String get thread_question_deciding =>
      'Koordinator wurde um Entscheidung gebeten …';

  @override
  String get thread_question_expired =>
      'Ohne Antwort abgelaufen. Der Thread hat weitergemacht.';

  @override
  String get thread_question_cancelled => 'Der Thread wartet nicht mehr.';

  @override
  String get thread_question_closed => 'Wartet nicht mehr auf eine Antwort.';

  @override
  String thread_reply_failed(String error) {
    return 'Antwort konnte nicht gesendet werden: $error';
  }

  @override
  String get coordinator_mode => 'Koordinatormodus';

  @override
  String get coordinator_mode_subtitle => 'Lange Arbeit an Threads abgeben';

  @override
  String get coordinator_mode_unavailable =>
      'Das Gateway muss aktualisiert werden';

  @override
  String get coordinator_default_new_chats =>
      'Neue Chats nutzen den Koordinatormodus';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'Der Hauptchat gibt längere Arbeit an Hintergrund-Threads ab.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Koordinatormodus konnte nicht geändert werden: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'Von Thread: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Thread fertig';

  @override
  String get thread_notification_failed_title => 'Thread fehlgeschlagen';

  @override
  String get thread_notification_question_title => 'Ein Thread braucht dich';

  @override
  String get thread_notification_private_finished => 'Ein Thread ist fertig.';

  @override
  String get thread_notification_private_attention =>
      'Ein Thread braucht deine Aufmerksamkeit.';

  @override
  String get notification_hide_content =>
      'Inhalte in Benachrichtigungen ausblenden';

  @override
  String get notification_hide_content_subtitle =>
      'Thread-Benachrichtigungen melden nur, dass ein Thread fertig ist oder Aufmerksamkeit braucht.';

  @override
  String get surfaces_setting_title => 'Hermes darf interaktive Karten zeigen';

  @override
  String get surfaces_setting_subtitle =>
      'Antworten können als Karten mit Bedienelementen kommen. Gilt ab der nächsten Verbindung.';

  @override
  String get surface_untitled => 'Karte';

  @override
  String get surface_status_streaming => 'Hermes zeichnet diese Karte…';

  @override
  String get surface_stream_drawing => 'Wird gezeichnet…';

  @override
  String get surface_stream_drawing_controls =>
      'Wird gezeichnet… Schaltflächen funktionieren, sobald die Karte fertig ist';

  @override
  String get surface_stream_arriving => 'Karte kommt';

  @override
  String surface_stream_ready(Object title) {
    return '$title, Karte fertig';
  }

  @override
  String get surface_stream_failed =>
      'Die Karte konnte nicht fertiggestellt werden.';

  @override
  String get surface_status_waiting => 'Hermes wartet auf deine Antwort';

  @override
  String get surface_status_answered => 'Beantwortet';

  @override
  String get surface_status_loading => 'Karte wird geladen…';

  @override
  String get surface_note_unsupported =>
      'Text wird angezeigt: Diese App kann diese Karte noch nicht darstellen.';

  @override
  String get text_only_turn_mark =>
      'Von einem lokalen Modell beantwortet, nur Text';

  @override
  String get surface_note_failed =>
      'Text wird angezeigt: Diese Karte konnte nicht dargestellt werden.';

  @override
  String get surface_note_removed => 'Diese Karte wurde entfernt.';

  @override
  String get surface_note_error =>
      'Hermes konnte diese Karte nicht fertigstellen.';

  @override
  String get surface_note_unavailable =>
      'Text wird angezeigt: Die Karte konnte nicht geladen werden.';

  @override
  String get surface_action_failed =>
      'Das hat nicht geklappt. Versuch es noch einmal.';

  @override
  String get surface_action_busy =>
      'Hermes ist beschäftigt. Versuch es gleich noch einmal.';

  @override
  String get surface_action_stale =>
      'Diese Karte hat sich geändert. Die neueste Version wird angezeigt.';

  @override
  String get surface_action_closed =>
      'Diese Karte nimmt keine Aktionen mehr an.';

  @override
  String get surface_action_sent => 'An Hermes gesendet';

  @override
  String get surface_local_change_not_kept =>
      'Deine frühere Änderung wurde nicht übernommen. Die Karte hat sich seitdem geändert.';

  @override
  String get artifact_poster_capture_failed =>
      'Für diese Seite konnte keine Vorschau erstellt werden.';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => 'Warnung';

  @override
  String get surface_a11y_status_error => 'Fehler';

  @override
  String get surface_a11y_status_info => 'Info';

  @override
  String get surface_a11y_status_pending => 'Ausstehend';

  @override
  String get surface_a11y_status_running => 'Läuft';

  @override
  String get surface_a11y_trend_up => 'gestiegen';

  @override
  String get surface_a11y_trend_down => 'gefallen';

  @override
  String get surface_a11y_trend_flat => 'unverändert';

  @override
  String get surface_a11y_progress_unknown => 'In Arbeit';

  @override
  String get surface_expand => 'Erweitern';

  @override
  String get canvas_empty =>
      'Dieses Canvas ist leer. Öffne es, um zu zeichnen.';

  @override
  String canvas_elements_count(Object count) {
    return 'Elemente: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Verbindungen: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Bearbeitet $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'In dieser Vorschau nicht gezeigt: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Canvas-Vorschau. $summary';
  }

  @override
  String get canvas_card_stale => 'Veraltet';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Veraltet · zuletzt gelesen $time';
  }

  @override
  String get canvas_card_never_read => 'Veraltet · nie gelesen';

  @override
  String get canvas_status_running => 'Läuft';

  @override
  String get canvas_status_waiting => 'Wartet';

  @override
  String get canvas_status_done => 'Fertig';

  @override
  String get canvas_status_failed => 'Fehlgeschlagen';

  @override
  String get canvas_status_open => 'Offen';

  @override
  String get canvas_status_closed => 'Geschlossen';

  @override
  String get canvas_status_unknown => 'Unbekannt';

  @override
  String get canvas_mode_edit => 'Bearbeiten';

  @override
  String get canvas_mode_read => 'Schreibgeschützt';

  @override
  String get canvas_read_unsupported =>
      'Dieses Gateway kann Canvas-Änderungen nicht speichern.';

  @override
  String get canvas_read_closed => 'Dieses Canvas ist geschlossen.';

  @override
  String get canvas_read_offline =>
      'Offline. Verbinde dich neu, um weiterzuarbeiten.';

  @override
  String get canvas_offline_queued =>
      'Offline. Deine Änderungen werden nach dem Verbinden gespeichert.';

  @override
  String get canvas_note_edits_lost =>
      'Einige Änderungen konnten nicht gespeichert werden. Das gespeicherte Canvas wird gezeigt.';

  @override
  String get canvas_note_refused =>
      'Diese Änderung wurde abgelehnt. Das gespeicherte Canvas wird gezeigt.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Diese Änderung überschreitet ein Canvas-Limit: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Dieses Gateway kann das von einem Canvas noch nicht annehmen.';

  @override
  String get canvas_note_ref_unavailable => 'Das ließ sich nicht öffnen.';

  @override
  String get canvas_note_export_failed =>
      'Das Canvas konnte nicht exportiert werden.';

  @override
  String get canvas_note_image_failed =>
      'Das Bild konnte nicht hinzugefügt werden.';

  @override
  String get canvas_note_dismiss => 'Schließen';

  @override
  String get canvas_share => 'Als Bild teilen';

  @override
  String get canvas_add_image => 'Bild hinzufügen';

  @override
  String get canvas_unavailable =>
      'Das Canvas kann auf diesem Gerät nicht angezeigt werden.';

  @override
  String get mock_studio_unavailable =>
      'Das Studio kann auf diesem Gerät nicht angezeigt werden. Das Mock-up ist unten beschrieben.';

  @override
  String canvas_selection_chip(Object label) {
    return 'Zu: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'Zu: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Canvas-Auswahl entfernen';

  @override
  String get canvas_selection_not_sent =>
      'Dieses Gateway kann eine Canvas-Auswahl noch nicht empfangen. Deine Nachricht wird ohne sie gesendet.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Zuletzt gelesen $time';
  }

  @override
  String get canvas_ref_thread => 'Thread';

  @override
  String get canvas_ref_bead => 'Aufgabe';

  @override
  String get canvas_ref_session => 'Chat';

  @override
  String get canvas_ref_artifact => 'Datei';

  @override
  String get canvas_ref_close => 'Schließen';

  @override
  String get workspace_close => 'Arbeitsbereich schließen';

  @override
  String get workspace_divider_label => 'Bereichsgröße ändern';

  @override
  String surface_action_chose(Object choice) {
    return 'Deine Wahl: $choice';
  }

  @override
  String get surface_image_load => 'Bild laden';

  @override
  String get surface_image_placeholder => 'Bild';

  @override
  String get surface_table_yes => 'Ja';

  @override
  String get surface_table_no => 'Nein';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Tabelle, $rows Zeilen. Spalten: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return 'zuletzt $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count Werte von $low bis $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return 'Werte: $values';
  }

  @override
  String get surface_source_not_stated => 'Quelle nicht angegeben';

  @override
  String get surface_provenance_estimate => 'Schätzung';

  @override
  String get surface_provenance_illustration => 'Illustration';

  @override
  String get surface_a11y_estimated => 'geschätzt';

  @override
  String get surface_a11y_illustrative => 'illustrativ';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level-Intervall';
  }

  @override
  String get surface_a11y_interval => 'mit Intervall';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'Intervall $lo bis $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Als Tabelle gezeigt: $reason';
  }

  @override
  String get surface_chart_table_x => 'Eintrag';

  @override
  String get surface_chart_table_value => 'Wert';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count Segmente sind zu viele für ein Kreisdiagramm';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'die x-Werte mischen Zahlen und Text';

  @override
  String get surface_chart_unfit_values => 'einige Werte sind keine Zahlen';

  @override
  String get surface_chart_unfit_points =>
      'mehr Punkte, als ein Diagramm zeichnen kann';

  @override
  String get surface_chart_unfit_failed =>
      'das Diagramm konnte nicht gezeichnet werden';

  @override
  String get kanban_board_summary_as_of_fixture => 'Beispiel';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Knoten: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Verbindungen: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from nach $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Gruppe $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Diagramm vergrößern';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Knoten',
      one: '$count Knoten',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Im Canvas öffnen';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Diese Verbindung kann keine Canvas öffnen.';

  @override
  String get surface_diagram_canvas_failed =>
      'Der Canvas konnte nicht geöffnet werden.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Verbindungen passen nicht in den Canvas und fehlen dort.',
      one: '$count Verbindung passt nicht in den Canvas und fehlt dort.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Akteure',
      one: '$count weiterer Akteur',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Alle Akteure zeigen';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Akteure: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from an $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from an $to, ohne zu warten: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from antwortet $to: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, an sich selbst: $label';
  }

  @override
  String get surface_frames_previous => 'Vorheriger Schritt';

  @override
  String get surface_frames_next => 'Nächster Schritt';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Schritt $current von $total: $note';
  }

  @override
  String get surface_frames_list => 'Alle Schritte';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Empfohlen';

  @override
  String get surface_choose => 'Wählen';

  @override
  String surface_a11y_choose(Object option) {
    return '$option wählen';
  }

  @override
  String get surface_a11y_file => 'Datei';

  @override
  String get surface_a11y_file_image => 'Bilddatei';

  @override
  String get surface_a11y_file_artifact => 'Artefakt';

  @override
  String get surface_form_closed_interrupted =>
      'Dieses Formular wurde geschlossen: Der Turn wurde gestoppt.';

  @override
  String get surface_form_closed_timeout =>
      'Dieses Formular wurde geschlossen: Es wurde nicht rechtzeitig beantwortet.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Deine Antwort: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'Von $source';
  }

  @override
  String get surface_inspector_setting_title => 'Karten-Inspektor';

  @override
  String get surface_inspector_setting_subtitle =>
      'Halte eine interaktive Karte gedrückt, um ID, Revision und Payload zu sehen. Zur Fehlersuche.';

  @override
  String get surface_inspector_title => 'Kartendetails';

  @override
  String get surface_inspector_id => 'Surface-ID';

  @override
  String get surface_inspector_name => 'Name';

  @override
  String get surface_inspector_renderer => 'Renderer';

  @override
  String get surface_inspector_catalog => 'Katalog';

  @override
  String get surface_inspector_revision => 'Revision';

  @override
  String get surface_inspector_status => 'Status';

  @override
  String get surface_inspector_validation => 'Validierung';

  @override
  String get surface_inspector_valid => 'Gültig: gezeichnet';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Fallback wird gezeigt ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Payload (JSON)';

  @override
  String get surface_inspector_no_payload =>
      'Für diese Karte liegt kein Payload vor.';

  @override
  String get surface_inspector_fallback_text => 'Fallback-Text';

  @override
  String get surface_inspector_show_fallback => 'Fallback zeigen';

  @override
  String get surface_inspector_hide_fallback => 'Fallback ausblenden';

  @override
  String get surface_inspector_copy => 'JSON kopieren';

  @override
  String get surface_inspector_copied => 'JSON kopiert';

  @override
  String surface_list_more(Object count) {
    return '$count weitere anzeigen';
  }

  @override
  String get surface_form_closed =>
      'Dieses Formular wurde ohne Antwort geschlossen.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes konnte nicht lesen, worauf diese Karte verweist. Es gibt nichts zu öffnen.';

  @override
  String get canvas_note_action_sent =>
      'An Hermes gesendet. Die Antwort steht im Chat.';

  @override
  String get canvas_note_action_failed =>
      'Das hat nicht geklappt. Versuch es noch einmal.';

  @override
  String get canvas_stopped =>
      'Das Canvas wurde angehalten. Nichts ist verloren: Lade es neu, um weiterzuarbeiten.';

  @override
  String get canvas_reload => 'Canvas neu laden';

  @override
  String get canvas_ask_selection => 'Zur Auswahl fragen';

  @override
  String get canvas_open_ref_title => 'Das öffnen?';

  @override
  String get canvas_open_ref_untitled =>
      'Hermes hat dafür keinen Titel gelesen.';

  @override
  String get canvas_open_ref_open => 'Öffnen';

  @override
  String get canvas_open_ref_cancel => 'Abbrechen';

  @override
  String get canvas_new => 'Neues Canvas';

  @override
  String get canvas_new_title_label => 'Canvas-Titel';

  @override
  String get canvas_new_create => 'Erstellen';

  @override
  String get canvas_new_failed => 'Das Canvas konnte nicht erstellt werden.';

  @override
  String get project_folder_label => 'Ordner';

  @override
  String get project_folder_new_default =>
      'Neuer Ordner (wird für dich erstellt)';

  @override
  String get project_folder_use_existing => 'Vorhandenen Ordner verwenden';

  @override
  String get project_folder_clear => 'Stattdessen neuen Ordner verwenden';

  @override
  String get folder_picker_title => 'Ordner auswählen';

  @override
  String get folder_picker_use_this => 'Diesen Ordner verwenden';

  @override
  String get folder_picker_up => 'Eine Ebene nach oben';

  @override
  String get folder_picker_empty_title => 'Keine Ordner hier';

  @override
  String get folder_picker_empty_message =>
      'Dieser Ordner hat keine Unterordner. Du kannst ihn trotzdem verwenden.';

  @override
  String get folder_picker_error_title => 'Ordner konnten nicht geladen werden';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Projekt erstellt, aber der Ordner konnte nicht verknüpft werden: $error';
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
  String get project_filter_chats => 'Chats filtern';

  @override
  String get project_show_all => 'Alle anzeigen';

  @override
  String get project_close_search => 'Suche schließen';

  @override
  String get project_no_filtered_chats => 'Keine Chats in diesem Filter';

  @override
  String get project_no_filtered_chats_message => 'Wähle einen anderen Filter.';

  @override
  String get project_no_reported_subfolders => 'Keine gemeldeten Unterordner';

  @override
  String get project_no_reported_subfolders_message =>
      'Dateien zeigt die vom Gateway gemeldeten Ordnerpfade, nicht den Inhalt des Host-Dateisystems.';

  @override
  String get process_complete_kind => 'Hintergrundprozess';

  @override
  String get process_complete_fallback => 'Hintergrundprozess beendet';

  @override
  String get process_complete_report => 'An Hermes gesendeter Bericht';

  @override
  String get process_complete_report_empty =>
      'Es wurde kein Berichtstext gespeichert';

  @override
  String get user_image_open => 'Bild öffnen';

  @override
  String get reply_branch_new_chat => 'In neuem Chat abzweigen';

  @override
  String get reply_branch_unavailable =>
      'Dieses Gateway kann noch nicht ab einer bestimmten Antwort abzweigen';

  @override
  String get reply_branch_not_saved =>
      'Diese Antwort wird noch gespeichert. Versuche es gleich noch einmal.';

  @override
  String get reply_branch_refused =>
      'Von dieser Antwort kann nicht abgezweigt werden';

  @override
  String get reply_branch_uncertain =>
      'Die Abzweigung konnte nicht bestätigt werden. Tippe erneut auf „In neuem Chat abzweigen“, um sie zu öffnen.';

  @override
  String get reply_to_message => 'Antworten';

  @override
  String get reply_quote_label => 'Antwort an Hermes';

  @override
  String get reply_quote_remove => 'Zitat entfernen';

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
  String get approval_card_title => 'Diesen Befehl erlauben?';

  @override
  String get approval_card_title_action => 'Diese Aktion erlauben?';

  @override
  String get approval_outcome_once => 'Einmal erlaubt';

  @override
  String get approval_outcome_session => 'Für diese Sitzung erlaubt';

  @override
  String get approval_outcome_always => 'Immer erlaubt';

  @override
  String get approval_outcome_deny => 'Abgelehnt';

  @override
  String get approval_outcome_expired => 'Abgelaufen – nicht erlaubt';

  @override
  String get approval_outcome_withdrawn => 'Zurückgezogen – nicht erlaubt';

  @override
  String get approval_outcome_resolved =>
      'Anderswo beantwortet – Auswahl hier unbekannt';

  @override
  String get approval_outcome_unknown => 'Beendet – Ergebnis hier unbekannt';

  @override
  String get approval_card_inactive =>
      'Hier nicht aktiv – keine Antwort gesendet';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen',
      one: '1 Zeile',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'Der Code wird auf diesem Gerät nicht gespeichert';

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
  String get canvas_chat_waiting => 'Warte auf Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'Warte auf Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Antworten',
      one: '$count neue Antwort',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Antworten',
      one: '$count ungelesene Antwort',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'Keine ungelesenen Antworten';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Chat. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Öffnen';

  @override
  String get canvas_chat_collapse => 'Einklappen';

  @override
  String get canvas_chat_hide => 'Chat ausblenden';

  @override
  String get canvas_chat_show => 'Chat einblenden';

  @override
  String get canvas_chat_expand => 'Chat vergrößern';

  @override
  String get canvas_chat_show_less => 'Weniger vom Chat zeigen';

  @override
  String get canvas_chat_new_divider => 'Neu';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes hat geantwortet. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes hat geantwortet.';

  @override
  String canvas_chat_asked(String label) {
    return 'Hermes nach $label gefragt. Warte auf eine Antwort.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Werkzeug: $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Datei lesen';

  @override
  String get tool_name_write_file => 'Datei schreiben';

  @override
  String get tool_name_edit_file => 'Datei bearbeiten';

  @override
  String get tool_name_search_files => 'Dateien durchsuchen';

  @override
  String get tool_name_session_search => 'Frühere Chats durchsuchen';

  @override
  String get tool_name_web_search => 'Websuche';

  @override
  String get tool_name_web_page => 'Webseite';

  @override
  String get tool_name_browser => 'Browser';

  @override
  String get tool_name_code => 'Code';

  @override
  String get tool_name_read_skill => 'Skill lesen';

  @override
  String get tool_name_inspect_image => 'Bild prüfen';

  @override
  String get approval_action_approve_once => 'Einmal erlauben';

  @override
  String get approval_action_session => 'Für diese Sitzung';

  @override
  String get approval_card_title_decided => 'Befehlsfreigabe';

  @override
  String get approval_card_title_action_decided => 'Aktionsfreigabe';

  @override
  String get approval_card_show_command => 'Befehl anzeigen';

  @override
  String get approval_card_hide_command => 'Befehl ausblenden';

  @override
  String approval_card_decided_by_you(String time) {
    return 'von dir · $time';
  }

  @override
  String get approval_notice_title => 'Freigabe ausstehend';

  @override
  String approval_notice_in_chat(String chat) {
    return 'in $chat';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes fragt';

  @override
  String get inline_ask_suggested => 'Empfohlen';

  @override
  String get inline_ask_skipped => 'Übersprungen';

  @override
  String get inline_ask_closed => 'Nicht mehr nötig';

  @override
  String get inline_secret_eyebrow => 'Hermes braucht ein Geheimnis';

  @override
  String get inline_secret_saved => 'Gespeichert, verborgen';

  @override
  String get inline_secret_sent => 'Gesendet, verborgen';

  @override
  String get inline_secret_show => 'Wert anzeigen';

  @override
  String get inline_secret_hide => 'Wert verbergen';

  @override
  String get inline_secret_where =>
      'Wird direkt an das Hermes-Gateway für dessen Einstellungen gesendet. Diese App speichert ihn nie und zeigt ihn nie im Chat.';

  @override
  String get inline_secret_where_sudo =>
      'Wird nur für diesen Befehl direkt an das Hermes-Gateway gesendet. Diese App speichert es nie und zeigt es nie im Chat.';

  @override
  String thread_replied_at(String time) {
    return 'Du hast geantwortet · $time';
  }

  @override
  String get thread_reply_send => 'Antwort senden';

  @override
  String get agent_sudo_not_now => 'Nicht jetzt';

  @override
  String inline_requests_waiting(int count) {
    return '$count Anfragen warten';
  }

  @override
  String model_progress_loading(String model) {
    return '$model wird geladen';
  }

  @override
  String get model_progress_loading_model => 'Modell wird geladen';

  @override
  String get model_progress_reading => 'Deine Nachricht wird gelesen';

  @override
  String model_progress_percent(int percent) {
    return '$percent %';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens Token Chatverlauf';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'in $seconds s geladen';
  }

  @override
  String get model_timing_already_loaded => 'bereits geladen';

  @override
  String model_timing_read_in(String seconds) {
    return 'in $seconds s gelesen';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate Token/s';
  }

  @override
  String get project_board_title => 'Board';

  @override
  String project_board_open_count(int count) {
    return '$count offen';
  }

  @override
  String get project_board_updated_now => 'gerade aktualisiert';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'vor $minutes Min. aktualisiert';
  }

  @override
  String get project_board_col_in_progress => 'In Arbeit';

  @override
  String get project_board_col_ready => 'Bereit';

  @override
  String get project_board_col_blocked => 'Blockiert';

  @override
  String get project_board_col_done => 'Erledigt';

  @override
  String get project_board_col_other => 'Weitere offene';

  @override
  String project_board_run_title(String epic) {
    return 'Epic-Lauf · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done von $total erledigt · $live in Arbeit';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count brauchen dich';
  }

  @override
  String get project_board_run_watch => 'Ansehen';

  @override
  String get project_board_run_show_all => 'Alle anzeigen';

  @override
  String get project_board_phase_queued => 'In Warteschlange';

  @override
  String get project_board_phase_working => 'In Arbeit';

  @override
  String get project_board_phase_handed_off => 'Übergeben';

  @override
  String get project_board_phase_verifying => 'Wird geprüft';

  @override
  String get project_board_phase_landing => 'Wird integriert';

  @override
  String get project_board_phase_landed => 'Integriert';

  @override
  String get project_board_phase_done => 'Erledigt';

  @override
  String get project_board_phase_needs_you => 'Braucht dich';

  @override
  String project_board_attempt(int n) {
    return 'Versuch $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Wartet auf $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Gibt $count frei';
  }

  @override
  String get project_board_unassigned => 'Nicht zugewiesen';

  @override
  String get project_board_unsupported_title =>
      'Auf diesem Hermes noch nicht verfügbar';

  @override
  String get project_board_unsupported_body =>
      'Dieser Hermes kann keine Projekt-Boards lesen. Aktualisiere Hermes, um die Issues dieses Projekts hier zu sehen.';

  @override
  String get project_board_no_beads_title => 'Kein Beads in diesem Projekt';

  @override
  String get project_board_no_beads_body =>
      'Der Ordner dieses Projekts hat keinen .beads-Ordner. Bitte Hermes, einen einzurichten, oder öffne ein anderes Projekt.';

  @override
  String get project_board_failed_title => 'Board konnte nicht gelesen werden';

  @override
  String get project_board_retry => 'Erneut versuchen';

  @override
  String project_board_stale(int minutes) {
    return 'Board von vor $minutes Min. · verbinde neu';
  }

  @override
  String get project_board_truncated =>
      'Die ersten 500 offenen Issues werden angezeigt';

  @override
  String get project_board_empty_column => 'Nichts hier';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Die neuesten $shown von $total werden angezeigt';
  }

  @override
  String project_issue_now(String epic) {
    return 'Jetzt · $epic';
  }

  @override
  String get project_issue_open_execution => 'Ausführung öffnen';

  @override
  String get project_issue_acceptance => 'Akzeptanzkriterien';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met von $total angezeigten erfüllt';
  }

  @override
  String get project_issue_no_evidence => 'Noch keine Nachweise';

  @override
  String project_issue_evidence(String evidence) {
    return 'Übergabe-Nachweis · $evidence';
  }

  @override
  String get project_issue_verified => 'Von Hermes\' Prüfung bestätigt';

  @override
  String get project_issue_check_failed => 'Hermes\' Prüfung fehlgeschlagen';

  @override
  String get project_issue_description => 'Beschreibung';

  @override
  String get project_issue_design => 'Design';

  @override
  String get project_issue_notes => 'Notizen';

  @override
  String get project_issue_show_more => 'Mehr anzeigen';

  @override
  String get project_issue_show_less => 'Weniger anzeigen';

  @override
  String get project_issue_unlocks => 'Gibt frei';

  @override
  String get project_issue_waiting_on => 'Wartet auf';

  @override
  String get project_issue_part_of => 'Teil von';

  @override
  String get project_issue_details => 'Details';

  @override
  String get project_issue_assignee => 'Zuständig';

  @override
  String get project_issue_created => 'Erstellt';

  @override
  String get project_issue_comments => 'Kommentare';

  @override
  String project_issue_closed_because(String reason) {
    return 'Geschlossen: $reason';
  }

  @override
  String get project_issue_copy_id => 'Issue-ID kopieren';

  @override
  String get project_issue_copied => 'Issue-ID kopiert';

  @override
  String get project_issue_failed => 'Issue konnte nicht gelesen werden';

  @override
  String get project_exec_title => 'Ausführung';

  @override
  String get project_exec_so_far => 'bisher';

  @override
  String get project_exec_attempts => 'Versuche';

  @override
  String get project_exec_picked_up => 'Übernommen';

  @override
  String get project_exec_worked => 'Bearbeitet';

  @override
  String get project_exec_handed_off => 'Übergeben';

  @override
  String get project_exec_verifying => 'Wird geprüft';

  @override
  String get project_exec_verified => 'Geprüft';

  @override
  String get project_exec_landed => 'Integriert';

  @override
  String get project_exec_closed => 'In Beads geschlossen';

  @override
  String get project_exec_not_reported => 'Nicht gemeldet';

  @override
  String get project_exec_not_yet => 'Noch nicht';

  @override
  String get project_exec_now => 'jetzt';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Versuch $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'läuft';

  @override
  String project_exec_files(int count) {
    return '$count Dateien geändert';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count Kriterien mit Nachweis';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Integriert bei $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Fehlgeschlagen: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'frischer Checkout von $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'Wird nach der Prüfung in den Branch des Laufs gemergt';

  @override
  String get project_exec_closed_pending =>
      'Hermes schließt das Issue in Beads erst, nachdem es integriert ist';

  @override
  String get project_exec_failed_read => 'Karte konnte nicht gelesen werden';

  @override
  String get project_board_chip_open => 'Offen';

  @override
  String get project_board_entry => 'Board';

  @override
  String get now_line_working => 'Arbeitet';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werkzeuge',
      one: '$count Werkzeug',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Aktueller Schritt';

  @override
  String now_line_stalled(int minutes) {
    return 'Seit $minutes Min. kein Fortschritt';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current von $total';
  }

  @override
  String get live_step_show_calls => 'Werkzeugaufrufe dieses Schritts anzeigen';

  @override
  String get live_step_hide_calls =>
      'Werkzeugaufrufe dieses Schritts ausblenden';

  @override
  String get activity_sheet_hermes_said => 'Hermes sagte';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Einer von $count Aufrufen in diesem Schritt',
      one: 'Der einzige Aufruf in diesem Schritt',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Thread gestartet: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Braucht dich: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Fehlgeschlagen: $error';
  }

  @override
  String get thread_marker_stopped => 'Von dir gestoppt';

  @override
  String get thread_answer => 'Antworten';

  @override
  String get thread_reply_more => 'Antworten…';

  @override
  String get thread_retry => 'Erneut versuchen';

  @override
  String get thread_show => 'Anzeigen';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brauchen dich',
      one: '$count braucht dich',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    return '$count fehlgeschlagen';
  }

  @override
  String thread_count_running(int count) {
    return '$count laufen';
  }

  @override
  String thread_count_waiting(int count) {
    return '$count warten';
  }

  @override
  String thread_count_done(int count) {
    return '$count fertig';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Threads',
      one: '$count Thread',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Threads laufen',
      one: '$count Thread läuft',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Threads fertig',
      one: '$count Thread fertig',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Öffnet die Thread-Leiste';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fertig',
      one: '$count fertig',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Thread-Leiste schließen';

  @override
  String thread_announce_needs_you(String title) {
    return '$title braucht dich';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title ist fehlgeschlagen';
  }

  @override
  String get thread_filter_all => 'Alle';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Thread-Berichte',
      one: '$count Thread-Bericht',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'alle fertig';

  @override
  String thread_reports_stopped(int count) {
    return '$count gestoppt';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diese Runde · $count Threads',
      one: 'Diese Runde · $count Thread',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Früher in diesem Chat · $count fertig',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count weitere';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modelle · $count Läufe',
      one: 'Modelle · 1 Lauf',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count abweichend',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Abweichend';

  @override
  String get thread_model_same => 'Gleiches Modell';

  @override
  String get thread_model_not_reported => 'Nicht gemeldet';

  @override
  String thread_model_asked_for(String model) {
    return 'angefragt: $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Warnungen',
      one: '1 Warnung',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage =>
      'Aus Claudes Nutzungsdaten für diesen Lauf.';

  @override
  String get thread_model_source_response =>
      'Aus dem Modellnamen in der Serverantwort von Codex.';

  @override
  String get thread_model_source_store =>
      'Aus agys eigener Aufzeichnung dieses Durchgangs.';

  @override
  String get thread_model_source_other =>
      'Aus der eigenen Aufzeichnung der CLI für diesen Lauf.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$served hat statt $requested geantwortet.';
  }

  @override
  String get thread_model_no_record =>
      'Die CLI hat diesen Lauf nicht aufgezeichnet, daher ist unbekannt, welches Modell geantwortet hat. Es wird nicht angenommen, dass es das angefragte war.';

  @override
  String thread_model_ran(String duration) {
    return 'Lief $duration';
  }

  @override
  String get thread_model_unfinished => 'Nicht abgeschlossen';

  @override
  String thread_worker_requested(String model) {
    return '$model (angefordert)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Modell $model, vom Worker bestätigt';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Modell $model, Standard des Workers';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Modell $model, wie konfiguriert';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Modell $model angefordert, noch nicht bestätigt';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Modell $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Angefordertes Modell $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Aufwand $effort, vom Server bestätigt';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Aufwand $effort, Standard des Workers';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Aufwand $effort, wie konfiguriert';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'Der Worker bietet keine Aufwandseinstellung';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Aufwand $effort angefordert, noch nicht bestätigt';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Aufwand $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Angeforderter Aufwand $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Toolaufrufe',
      one: '$count Toolaufruf',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Toolaufrufe';

  @override
  String get thread_checkpoint_update => 'Update';

  @override
  String get thread_checkpoint_question => 'Frage';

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
  String get mock_open_studio => 'Studio öffnen';

  @override
  String get mock_state_populated => 'Gefüllt';

  @override
  String get mock_state_loading => 'Laden';

  @override
  String get mock_state_empty => 'Leer';

  @override
  String get mock_state_error => 'Fehler';

  @override
  String get mock_width_compact => 'Kompakt';

  @override
  String get mock_width_medium => 'Mittel';

  @override
  String get mock_width_expanded => 'Erweitert';

  @override
  String get mock_platform_group => 'Plattform';

  @override
  String get mock_width_group => 'Breite';

  @override
  String get mock_state_group => 'Zustand';

  @override
  String get mock_more_platforms => 'Weitere Plattformen';

  @override
  String get mock_keep_platforms => 'Plattformen behalten';

  @override
  String get mock_comment => 'Kommentieren';

  @override
  String get mock_artboard => 'Zeichenfläche';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Mock-Details';

  @override
  String get mock_findings_open => 'Lint-Befunde';

  @override
  String get mock_findings_title => 'Von Lint-Regeln abgelehnt';

  @override
  String get mock_waive => 'Für dieses Mock aussetzen';

  @override
  String mock_waive_title(String rule) {
    return '$rule aussetzen?';
  }

  @override
  String get mock_waive_reason => 'Grund';

  @override
  String get mock_waive_reason_hint => 'Warum diese Regel hier nicht gilt';

  @override
  String get mock_waive_confirm => 'Aussetzen';

  @override
  String get mock_waive_failed => 'Die Regel konnte nicht ausgesetzt werden.';

  @override
  String get mock_waivers_title => 'Ausgesetzte Regeln';

  @override
  String get mock_no_waivers => 'Keine Regeln ausgesetzt.';

  @override
  String get mock_waiver_remove => 'Aussetzung entfernen';

  @override
  String get mock_comment_hint => 'Dein Kommentar';

  @override
  String get mock_send_now => 'Sofort senden';

  @override
  String get mock_comment_add => 'Hinzufügen';

  @override
  String get mock_comment_send => 'Senden';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kommentare',
      one: '1 Kommentar',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done erledigt · $open offen';
  }

  @override
  String get mock_review => 'Prüfen';

  @override
  String get mock_send_limit => 'Bis zu 20 auf einmal senden';

  @override
  String get mock_send_unavailable =>
      'Dieses Gateway kann noch keine Kommentare zu Mocks annehmen.';

  @override
  String get mock_send_failed =>
      'Senden fehlgeschlagen. Deine Kommentare bleiben erhalten.';

  @override
  String get mock_review_title => 'Kommentare';

  @override
  String get mock_review_unsent => 'Nicht gesendet';

  @override
  String get mock_review_open => 'Offen';

  @override
  String get mock_review_done => 'Erledigt';

  @override
  String get mock_review_note => 'Notiz für alle (optional)';

  @override
  String get mock_show_done_pins => 'Erledigte Pins zeigen';

  @override
  String get mock_comment_on_part => 'Ein Element kommentieren…';

  @override
  String get mock_parts_title => 'Elemente dieses Mocks';

  @override
  String get mock_parts_empty =>
      'Keine beschrifteten Elemente in diesem Zustand.';

  @override
  String get mock_edit_comment => 'Kommentar bearbeiten';

  @override
  String get mock_delete_comment => 'Kommentar löschen';

  @override
  String get mock_part_removed => 'Element entfernt';

  @override
  String get mock_reopen => 'Wieder öffnen';

  @override
  String mock_reopens(int n) {
    return 'Öffnet $n wieder';
  }

  @override
  String get mock_done_your_comment => 'Dein Kommentar';

  @override
  String get mock_done_reply => 'Antwort';

  @override
  String get mock_new_comment => 'Neuer Kommentar';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity im Abo und die abgerechnete Gemini API';

  @override
  String get route_label_subscription => 'Abo';

  @override
  String get route_label_metered => 'Nach Verbrauch';

  @override
  String get route_label_experimental => 'Experimentell';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini über die agy-CLI auf dem Mac, bezahlt mit deinem Antigravity-Abo.';

  @override
  String get gemini_status_ready => 'Bereit';

  @override
  String get gemini_status_not_signed_in => 'Nicht angemeldet';

  @override
  String get gemini_status_not_installed => 'Nicht installiert';

  @override
  String get gemini_status_unknown => 'Noch nicht geprüft';

  @override
  String get gemini_status_unknown_detail =>
      'Hermes erfährt das, wenn ein Antigravity-Chat startet oder die Modellliste aktualisiert wird.';

  @override
  String get gemini_sign_in_instruction =>
      'Führe `agy` einmal auf dem Mac aus, um dich anzumelden';

  @override
  String get gemini_install_instruction =>
      'Installiere die Antigravity-CLI auf dem Mac';

  @override
  String get gemini_default_model => 'Standardmodell';

  @override
  String get gemini_agy_default => 'Standard von Antigravity';

  @override
  String get gemini_idle_timeout => 'Inaktive Sitzung schließen nach';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => 'Gemini API verwenden';

  @override
  String get gemini_paid_per_call =>
      'Pro Aufruf aus deinem Google-Entwicklerguthaben bezahlt.';

  @override
  String get gemini_estimate_note =>
      'Die Ausgaben hier sind Hermes’ Schätzung, nicht Googles Rechnung.';

  @override
  String get gemini_key_ref_label => '1Password-Referenz';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes liest den Schlüssel aus 1Password und hält ihn nur im Speicher.';

  @override
  String get gemini_key_ref_needed =>
      'Gib zuerst die 1Password-Referenz des Schlüssels ein';

  @override
  String get gemini_key_ref_invalid =>
      'Eine Referenz beginnt mit op://. Der Schlüssel selbst wird nie angenommen.';

  @override
  String get gemini_key_test => 'Testen';

  @override
  String get gemini_key_works => 'Schlüssel funktioniert';

  @override
  String get gemini_key_refused =>
      'Der Gemini-API-Schlüssel aus 1Password wurde abgelehnt';

  @override
  String get gemini_key_unreachable => '1Password Connect ist nicht erreichbar';

  @override
  String get gemini_use_for => 'Gemini API verwenden für';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail =>
      'Ein Chat, den du auf ein Gemini-API-Modell stellst';

  @override
  String get gemini_use_delegation => 'Delegierte Aufgaben';

  @override
  String get gemini_use_delegation_detail =>
      'Threads und Worker, die auf einem Gemini-API-Modell laufen sollen';

  @override
  String get gemini_use_background => 'Hintergrundaufgaben';

  @override
  String get gemini_use_background_detail =>
      'Titel, Zusammenfassungen, Komprimierung und andere Nebenaufrufe';

  @override
  String get gemini_budget => 'Monatsbudget (USD)';

  @override
  String get gemini_budget_note =>
      'Aus deinem angegebenen Google-Entwicklerguthaben; nicht geprüft';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent von $budget in diesem Monat (Schätzung)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini-API-Budget, $spent von $budget in diesem Monat verbraucht (Schätzung)';
  }

  @override
  String get gemini_budget_reached => 'Budget erreicht';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent % des Monatsbudgets verbraucht';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens Tokens · $calls Aufrufe in diesem Monat';
  }

  @override
  String get gemini_at_limit => 'Beim Limit';

  @override
  String get gemini_at_limit_stop => 'Stoppen';

  @override
  String get gemini_at_limit_fallback => 'Ausweichen';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Ausweichen wechselt den Chat zu $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Schalte die Gemini API in den Einstellungen ein';

  @override
  String get route_reason_link_key =>
      'Verknüpfe in den Einstellungen die 1Password-Referenz des Gemini-API-Schlüssels';

  @override
  String get route_reason_not_listed =>
      'Die Gemini API führt dieses Modell nicht';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity ist nicht angemeldet. Führe `agy` einmal auf dem Mac aus, um dich anzumelden.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent von $budget in diesem Monat';
  }

  @override
  String get route_error_change_model => 'Modell ändern';

  @override
  String get vega_lite_open_live_hint =>
      'Öffnet das Live-Diagramm, in dem du Bereiche markieren und filtern kannst';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'An $project gebunden';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Zu $project gewechselt';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Einmal erlaubt';

  @override
  String get scope_decision_receipt_denied => 'Abgelehnt';

  @override
  String chat_title_binding(String name) {
    return 'Wird an $name gebunden';
  }

  @override
  String get scope_decision_title_project => 'Projektzugriffsanfrage';

  @override
  String get scope_decision_title_cross_project =>
      'Projektübergreifende Zugriffsanfrage';

  @override
  String get scope_decision_label_current_scope => 'Aktueller Bereich';

  @override
  String get scope_decision_label_destination => 'Ziel';

  @override
  String get scope_decision_label_actor => 'Akteur';

  @override
  String get scope_decision_label_worker_goal => 'Auftrag des Workers';

  @override
  String get scope_decision_label_operation => 'Vorgang';

  @override
  String get scope_decision_label_target => 'Pfad';

  @override
  String get scope_decision_action_allow_once => 'Einmal erlauben';

  @override
  String get scope_decision_action_switch => 'Projekt wechseln';

  @override
  String get scope_decision_action_bind => 'An Projekt binden';

  @override
  String get scope_decision_action_deny => 'Ablehnen';

  @override
  String get scope_decision_scope_current_project => 'Aktuelles Projekt';

  @override
  String get scope_decision_scope_quick_chat =>
      'Schnellchat (nicht zugewiesen)';

  @override
  String get scope_decision_scope_unassigned => 'Nicht zugewiesen';

  @override
  String get scope_decision_actor_main => 'Haupt-Chat-Agent';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Auf dem Mac öffnen';

  @override
  String get mcp_app_open_on_mac_sent => 'An den Mac gesendet.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'Der Mac ist nicht mehr verbunden. Das Ergebnis bleibt hier.';

  @override
  String get mcp_app_open_on_mac_failed =>
      'Konnte nicht auf dem Mac geöffnet werden.';

  @override
  String mcp_app_view_off(String server) {
    return 'MCP-Apps sind für $server auf diesem Telefon aus.';
  }

  @override
  String get mcp_app_view_failed =>
      'Die Oberfläche konnte nicht angezeigt werden.';

  @override
  String get mcp_app_view_replaced =>
      'Eine andere App-Ansicht wurde geöffnet, daher wurde diese geschlossen.';

  @override
  String get mcp_apps_setting_title => 'MCP-Apps auf diesem Telefon';

  @override
  String get mcp_apps_setting_off => 'Für alle Server aus';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Für $count Server an',
      one: 'Für $count Server an',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'Eine MCP-App führt den eigenen Code eines Servers auf diesem Telefon aus. Die WebView dieses Telefons kann WebRTC aus einem leeren Frame und Preconnect nicht blockieren. Eine App könnte also das, was sie anzeigt, an jeden Host senden, egal welche Netzwerkregeln sie angibt.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'MCP-Apps für $server einschalten?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Das gilt nur für $server, ab der nächsten Verbindung. Du kannst es hier jederzeit ausschalten.';
  }

  @override
  String get mcp_apps_confirm_action => 'Einschalten';

  @override
  String get mcp_apps_servers => 'Server';

  @override
  String get mcp_apps_no_servers => 'Dieses Gateway hat keine MCP-Server.';

  @override
  String get mcp_apps_load_failed =>
      'Die MCP-Server des Gateways konnten nicht gelesen werden. Eingeschaltete Server werden weiter angezeigt.';

  @override
  String get keys_title => 'Schlüssel';

  @override
  String get keys_setting_summary =>
      'Schlüssel und Anmeldungen für Plugins und Anbieter';

  @override
  String get keys_intro =>
      'Schlüssel und Anmeldungen, die deine Plugins nutzen. Hermes bewahrt sie in 1Password auf und zeigt sie nie wieder an.';

  @override
  String get keys_group_attention => 'Braucht Aufmerksamkeit';

  @override
  String get keys_group_plugins => 'Plugins und MCP-Server';

  @override
  String get keys_group_providers => 'Modell- und Sprachanbieter';

  @override
  String get keys_working => 'Funktioniert';

  @override
  String keys_ends_in(String last4) {
    return 'endet auf $last4';
  }

  @override
  String get keys_signed_in => 'Angemeldet · erneuert sich selbst';

  @override
  String get keys_set_untested => 'Gesetzt · noch nicht benutzt';

  @override
  String get keys_set_in_dotenv => 'In .env gesetzt';

  @override
  String get keys_no_key => 'Kein Schlüssel';

  @override
  String get keys_needs_sign_in => 'Anmeldung nötig';

  @override
  String get keys_rejected => 'Schlüssel abgelehnt';

  @override
  String keys_rejected_code(String code) {
    return 'Schlüssel abgelehnt ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Anmeldung fehlgeschlagen';

  @override
  String get keys_status_unknown => 'Status unbekannt';

  @override
  String get keys_fix => 'Beheben';

  @override
  String get keys_add => 'Hinzufügen';

  @override
  String get keys_sign_in => 'Anmelden';

  @override
  String get keys_stored_in_1password => 'In 1Password gespeichert';

  @override
  String keys_stored_in_vault(String vault) {
    return 'In 1Password gespeichert · Tresor $vault';
  }

  @override
  String get keys_empty =>
      'Kein Plugin, Server oder Anbieter braucht einen Schlüssel.';

  @override
  String get keys_load_failed =>
      'Die Schlüssel des Gateways konnten nicht gelesen werden';

  @override
  String get keys_unsupported =>
      'Dieses Hermes listet noch keine Schlüssel. Aktualisiere das Gateway, um Schlüssel hier zu verwalten.';

  @override
  String get keys_owner_mcp => 'MCP-Server';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Anbieter';

  @override
  String get keys_section_key => 'Schlüssel';

  @override
  String get keys_hidden_for_good =>
      'Dauerhaft verborgen. Ersetze ihn, um ihn zu ändern.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Hinzugefügt am $date';
  }

  @override
  String keys_added_from(String device) {
    return 'Von $device';
  }

  @override
  String keys_item_named(String title) {
    return '1Password-Eintrag „$title“';
  }

  @override
  String get keys_in_1password => 'In 1Password';

  @override
  String keys_vault(String vault) {
    return 'Tresor $vault';
  }

  @override
  String get keys_dotenv_detail =>
      'In der .env-Datei des Gateways, noch nicht in 1Password.';

  @override
  String get keys_replace => 'Schlüssel ersetzen';

  @override
  String get keys_add_key => 'Schlüssel hinzufügen';

  @override
  String get keys_test_now => 'Jetzt testen';

  @override
  String get keys_testing => 'Wird getestet…';

  @override
  String get keys_remove => 'Schlüssel entfernen';

  @override
  String keys_remove_title(String name) {
    return 'Schlüssel für $name entfernen?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner nutzt ihn ab sofort nicht mehr. Der 1Password-Eintrag bleibt erhalten, du kannst den Schlüssel später wiederherstellen.';
  }

  @override
  String get keys_remove_confirm => 'Entfernen';

  @override
  String get keys_action_failed =>
      'Gateway nicht erreichbar. Versuche es erneut.';

  @override
  String keys_last_used(String when) {
    return 'Zuletzt benutzt: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Zuletzt geprüft um $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tools',
      one: '$count Tool',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return '$name-Schlüssel ersetzen';
  }

  @override
  String keys_sheet_add_title(String name) {
    return '$name-Schlüssel hinzufügen';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Füge einen neuen Schlüssel von $owner ein. Er geht direkt an Hermes und wird nie wieder angezeigt.';
  }

  @override
  String get keys_sheet_field_label => 'Neuer Schlüssel';

  @override
  String get keys_sheet_field_hint => 'Schlüssel einfügen';

  @override
  String get keys_sheet_paste => 'Einfügen';

  @override
  String get keys_sheet_nothing_pasted => 'Noch nichts eingefügt';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Eingefügt · endet auf $last4';
  }

  @override
  String get keys_confirm_title => 'Bestätige, dass du es bist';

  @override
  String get keys_confirm_body =>
      'Ein gespeicherter Schlüssel ändert, worauf Hermes zugreifen kann.';

  @override
  String get keys_confirm_touch => 'Berühre den Sensor';

  @override
  String get keys_confirm_reason =>
      'Bestätigen, um einen Hermes-Schlüssel zu ändern';

  @override
  String get keys_confirm_unavailable =>
      'Richte auf diesem Telefon einen Fingerabdruck oder die Gesichtsentsperrung ein, um Schlüssel zu ändern.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Wird in 1Password gespeichert und mit $owner getestet …';
  }

  @override
  String get keys_sheet_saved => 'Schlüssel gespeichert';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner hat ihn akzeptiert. Endet jetzt auf $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Gespeichert. Endet jetzt auf $last4. Hermes prüft ihn, wenn $owner das nächste Mal genutzt wird.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'Der alte Schlüssel ist aus Hermes entfernt; widerrufe ihn auch bei $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner hat den neuen Schlüssel abgelehnt';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Er ist gespeichert und endet auf $last4, funktioniert aber nicht. Stelle den vorherigen Schlüssel wieder her oder versuche einen anderen.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Er ist gespeichert und endet auf $last4, funktioniert aber nicht. Versuche einen anderen Schlüssel.';
  }

  @override
  String get keys_sheet_restore => 'Vorherigen Schlüssel wiederherstellen';

  @override
  String get keys_sheet_try_another => 'Anderen Schlüssel versuchen';

  @override
  String get keys_sheet_restoring =>
      'Vorheriger Schlüssel wird wiederhergestellt …';

  @override
  String get keys_sheet_restored => 'Vorheriger Schlüssel wiederhergestellt';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Er endet wieder auf $last4.';
  }

  @override
  String get keys_done => 'Fertig';

  @override
  String get keys_error_nonce =>
      'Die Bestätigung ist abgelaufen. Speichere erneut.';

  @override
  String get keys_error_write_failed =>
      'Speichern in 1Password fehlgeschlagen. Nichts wurde geändert.';

  @override
  String get keys_error_move_failed =>
      'Der Schlüssel konnte nicht in 1Password gespeichert werden. Nichts wurde geändert; er ist weiterhin in .env.';

  @override
  String get keys_error_not_hermes =>
      'Hermes hat diesen 1Password-Eintrag nicht erstellt und ändert ihn deshalb nicht.';

  @override
  String get keys_error_nothing_to_restore =>
      'Es gibt keinen vorherigen Schlüssel mehr zum Wiederherstellen.';

  @override
  String get keys_error_unsupported =>
      'Dieses Hermes kann noch keine Schlüssel ändern. Aktualisiere das Gateway, um Schlüssel hier zu ändern.';

  @override
  String get keys_sign_in_unavailable =>
      'Die Anmeldung ist auf diesem Gateway noch nicht verfügbar.';

  @override
  String get keys_sign_in_started => 'Anmeldung auf dem Gateway gestartet.';

  @override
  String get keys_sign_in_in_browser =>
      'Schließe die Anmeldung in deinem Browser ab.';

  @override
  String get keys_move => 'Nach 1Password verschieben';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes kopiert ihn, prüft, ob $owner noch funktioniert, und entfernt ihn dann aus .env.';
  }

  @override
  String get keys_moving => 'Wird verschoben …';

  @override
  String get keys_moved => 'Nach 1Password verschoben';

  @override
  String get keys_move_undone => 'Verschieben rückgängig gemacht';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner hat die Prüfung nicht bestanden, deshalb bleibt der Schlüssel in .env.';
  }
}
