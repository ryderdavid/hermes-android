// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get all_servers => 'Tous les serveurs';

  @override
  String server_menu(String label) {
    return 'Serveur $label : changer ou paramètres';
  }

  @override
  String get ask_hermes => 'Demander à Hermes';

  @override
  String get search_chats_and_projects =>
      'Rechercher des discussions et des projets';

  @override
  String get no_chats_or_projects_match =>
      'Aucune discussion ni aucun projet ne correspond.';

  @override
  String get new_chat_action => 'Nouvelle discussion';

  @override
  String get summarizing_conversation => 'Résumé de la conversation en cours…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Une question ponctuelle. S\'archive automatiquement après 72 heures ; tout ce qui mérite d\'être conservé reste en mémoire.';

  @override
  String get ai_full_text => 'IA + texte intégral';

  @override
  String get ai_search_model => 'Modèle de recherche IA';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'L\'IA a recherché : $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'Classement assisté par IA';

  @override
  String get api_key => 'Clé API';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY depuis ~/.hermes/.env';

  @override
  String get active => 'Actif';

  @override
  String get activity => 'Activité';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'L\'activité lit le journal durable des tours pour savoir ce que fait Hermes. Vérifiez que la passerelle est accessible, puis réessayez.';

  @override
  String get add => 'Ajouter';

  @override
  String get add_connection => 'Ajouter une connexion';

  @override
  String get add_cron_job => 'Ajouter une tâche Cron';

  @override
  String get add_gateway_connection => 'Ajouter une connexion passerelle';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Ajouter et mettre à jour les connexions depuis la sauvegarde, conserver les autres.';

  @override
  String get add_attachment => 'Ajouter une pièce jointe';

  @override
  String get add_new_cron_job => 'Ajouter une nouvelle tâche Cron';

  @override
  String get add_to_chat => 'Ajouter à la discussion';

  @override
  String get all_chats => 'Toutes les discussions';

  @override
  String get all_stored_message_content =>
      'Tout le contenu des messages stocké';

  @override
  String get allow_for_this_session => 'Autoriser pour cette session';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Autoriser les commandes correspondantes jusqu\'à la fin de cette session Hermes.';

  @override
  String get allow_once => 'Autoriser une fois';

  @override
  String get always_allow => 'Toujours autoriser';

  @override
  String get apply_to_this_chat => 'Appliquer à cette discussion';

  @override
  String get approval_needed => 'Approbation requise';

  @override
  String get approval_needed_description =>
      'Une commande attend votre approbation ou votre refus.';

  @override
  String get approve => 'Approuver';

  @override
  String get archive => 'Archiver';

  @override
  String get archive_project => 'Archiver le projet';

  @override
  String archive_2(Object projectName) {
    return 'Archiver $projectName ?';
  }

  @override
  String archive_3(Object name) {
    return 'Archiver $name ?';
  }

  @override
  String get archived => 'Archivé';

  @override
  String get archived_conversations_appear_here =>
      'Les discussions archivées apparaissent ici.';

  @override
  String get archived_quick_chats => 'Discussions rapides archivées';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artefacts, pièces jointes et médias générés';

  @override
  String get ask_ai_to_find_a_conversation =>
      'Demander à l\'IA de trouver une discussion';

  @override
  String get assets => 'Ressources';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Les ressources nécessitent un index faisant autorité côté serveur dans la passerelle Hermes avant de pouvoir être affichées par projet.';

  @override
  String get assets_unavailable => 'Ressources indisponibles';

  @override
  String get attach_image_or_file => 'Joindre une image ou un fichier';

  @override
  String get attachment_drafts => 'Brouillons de pièces jointes';

  @override
  String attachment_of(Object index, Object total) {
    return 'Pièce jointe $index sur $total';
  }

  @override
  String get auto_device_default => 'Automatique (par défaut de l\'appareil)';

  @override
  String get auto_archives_after_72_hours =>
      'Archivage automatique après 72 heures';

  @override
  String get automation => 'Automatisation';

  @override
  String get autonomous_agents => 'Agents autonomes';

  @override
  String get legacy_notice_recovery_off =>
      'La reprise en arrière-plan est désactivée pour ce chat';

  @override
  String get background_task_completed => 'Tâche en arrière-plan terminée';

  @override
  String get background_task_completed_description =>
      'Une commande de terminal en arrière-plan est terminée.';

  @override
  String get backup_restore => 'Sauvegarde et restauration';

  @override
  String backup_exported(Object destination) {
    return 'Sauvegarde exportée — $destination';
  }

  @override
  String get base_url => 'URL de base';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'L\'aperçu binaire n\'est pas disponible. Téléchargez le fichier pour l\'ouvrir.';

  @override
  String get branch => 'Branche';

  @override
  String get branch_chat => 'Créer une branche de la discussion';

  @override
  String get branch_created_in_hermes_history =>
      'Branche créée dans l\'historique Hermes.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Parcourez et gérez vos sessions Hermes Agent depuis votre téléphone. Se connecte à un tableau de bord Hermes exécuté sur votre réseau local.';

  @override
  String get browse_server_files => 'Parcourir les fichiers du serveur';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Parcourez les dossiers miniserver derrière vos projets';

  @override
  String get cancel => 'Annuler';

  @override
  String get cancel_voice_input => 'Annuler la saisie vocale';

  @override
  String cannot_reach(Object host, Object port) {
    return 'Impossible d\'atteindre $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'Impossible d\'atteindre $host:$port. Vérifiez l\'hôte et le port.';
  }

  @override
  String get change_ai_search_model => 'Changer le modèle de recherche IA';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Modifie la valeur par défaut de $label. Utilisez le sélecteur dans une discussion pour ne remplacer que celle-ci.';
  }

  @override
  String get chat_actions => 'Actions de la discussion';

  @override
  String get chats => 'Discussions';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Les discussions de cette passerelle ne sont pas encore regroupées. Le regroupement reste sur ce téléphone tant que la passerelle ne peut pas héberger de projets.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Les discussions de ce projet afficheront ici leur état et leur dernière activité.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Discussions non affectées à un projet';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Les discussions que vous démarrez dans ce projet apparaîtront ici, sur tous les appareils connectés à ce Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Vérifiez que la passerelle est en cours d\'exécution et accessible, puis réessayez.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Vérifiez la connexion au tableau de bord, puis réessayez.';

  @override
  String get check_the_connection_and_try_again =>
      'Vérifiez la connexion, puis réessayez.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Choisissez un petit modèle pour reformuler les requêtes';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Choisissez un modèle de recherche IA avant d\'utiliser la recherche IA.';

  @override
  String get choose_an_active_project_next =>
      'Choisissez ensuite un projet actif';

  @override
  String get choose_files => 'Choisir des fichiers';

  @override
  String get choose_image => 'Choisir une image';

  @override
  String get choose_images => 'Choisir des images';

  @override
  String get choose_its_destination_space =>
      'Choisissez son espace de destination';

  @override
  String get clear_search => 'Effacer la recherche';

  @override
  String get close => 'Fermer';

  @override
  String get code_copied => 'Code copié';

  @override
  String approval_code_formatted(String language) {
    return '$language mis en forme';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Copier l’original';

  @override
  String get approval_code_copied => 'Copié';

  @override
  String get approval_code_layout => 'Mise en page du code';

  @override
  String get coming_next => 'Bientôt disponible';

  @override
  String get command => 'Commande';

  @override
  String get command_line_chats => 'Discussions en ligne de commande';

  @override
  String get compatibility_mode => 'Mode de compatibilité';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Configurez une URL de Desktop Gateway valide avant de joindre des fichiers.';

  @override
  String get confirm_always_allow => 'Confirmer « Toujours autoriser »';

  @override
  String get confirm_passphrase => 'Confirmer la phrase de passe';

  @override
  String connecting_to(Object baseUrl) {
    return 'Connexion à $baseUrl...';
  }

  @override
  String get connection_issue => 'Problème de connexion';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Connexion basculée — la réponse en cours continue sur le serveur et se rattachera automatiquement.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Connexion, apparence et préférences de l\'appareil';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Contexte : $effectiveContextLength tokens';
  }

  @override
  String get continue_label => 'Continuer';

  @override
  String get continue_working => 'Continuer le travail';

  @override
  String get conversations_in_this_project => 'Discussions de ce projet';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Copier le code';

  @override
  String get copy_message => 'Copier le message';

  @override
  String could_not_branch_chat(Object error) {
    return 'Impossible de créer une branche de la discussion : $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Impossible de supprimer la session : $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Impossible de refuser la commande : $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'Impossible de charger les modèles de recherche IA : $error';
  }

  @override
  String get could_not_load_conversations =>
      'Impossible de charger les discussions';

  @override
  String get could_not_load_files => 'Impossible de charger les fichiers';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Impossible de charger les modèles de ce profil : $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Impossible de charger plus de discussions : $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Impossible d\'ouvrir le tableau de bord Hermes.';

  @override
  String get could_not_open_this_project => 'Impossible d\'ouvrir ce projet';

  @override
  String get could_not_preview_file => 'Impossible de prévisualiser le fichier';

  @override
  String get could_not_reach_hermes => 'Impossible d\'atteindre Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Impossible d\'atteindre ou d\'authentifier le tableau de bord sur $host:$dashboardPort. Vérifiez le port et les identifiants.';
  }

  @override
  String get could_not_read_activity => 'Impossible de lire l\'activité';

  @override
  String could_not_rename_chat(Object error) {
    return 'Impossible de renommer la discussion : $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Impossible d\'envoyer l\'approbation : $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Impossible d\'ignorer la question de Hermes.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Impossible de $action le projet : $error';
  }

  @override
  String get couldn_t_delete_project => 'Impossible de supprimer le projet';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Impossible de charger les exécutions : $error';
  }

  @override
  String get couldn_t_move_conversation =>
      'Impossible de déplacer la discussion';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Impossible de déplacer vers $label : $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Impossible de préparer les fichiers partagés.';

  @override
  String get couldn_t_promote_conversation =>
      'Impossible de promouvoir la discussion';

  @override
  String couldn_t_project(Object action) {
    return 'Impossible de $action le projet';
  }

  @override
  String get create => 'Créer';

  @override
  String get create_a_project => 'Créer un projet';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Créez d\'abord un projet ; les discussions pourront y vivre.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Créez un espace pour séparer les discussions liées.';

  @override
  String get create_branch => 'Créer une branche';

  @override
  String get credit_notifications => 'Notifications de crédit';

  @override
  String get credit_notifications_description =>
      'L’utilisation du crédit a été arrêtée ou rétablie.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Tâches Cron';

  @override
  String get cron_job_added => 'Tâche Cron ajoutée';

  @override
  String get cron_job_updated => 'Tâche Cron mise à jour';

  @override
  String get cron_run => 'Exécution Cron';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Ordre entre appareils et organisation en masse réversible';

  @override
  String get current_profile_default => 'Valeur par défaut du profil actuel';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Détails personnalisés du proxy et du tableau de bord';

  @override
  String get dark => 'Sombre';

  @override
  String get dashboard_proxy_settings =>
      'Paramètres du tableau de bord / proxy';

  @override
  String get dashboard_password_optional =>
      'Mot de passe du tableau de bord (facultatif)';

  @override
  String get dashboard_port => 'Port du tableau de bord';

  @override
  String get dashboard_username_optional =>
      'Nom d\'utilisateur du tableau de bord (facultatif)';

  @override
  String get dashboard_behind_proxy => 'Tableau de bord derrière un proxy';

  @override
  String get dashboard_path_prefix => 'Préfixe de chemin du tableau de bord';

  @override
  String delegated_task(Object goal) {
    return 'Tâche déléguée : $goal';
  }

  @override
  String get delete => 'Supprimer';

  @override
  String delete_2(Object name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return 'Supprimer « $title » de l\'historique Hermes distant ? Cette action est irréversible.';
  }

  @override
  String get delete_cron_job => 'Supprimer la tâche Cron';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Supprimer les connexions absentes de la sauvegarde.';

  @override
  String delete_failed(Object error) {
    return 'Échec de la suppression : $error';
  }

  @override
  String get delete_project => 'Supprimer le projet';

  @override
  String get delete_session => 'Supprimer la session ?';

  @override
  String delete_3(Object projectName) {
    return 'Supprimer $projectName ?';
  }

  @override
  String deleted(Object name) {
    return '« $name » supprimé';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'La livraison est incertaine ; récupération sans renvoi…';

  @override
  String get desktop_gateway_url_optional =>
      'URL de Desktop Gateway (facultatif)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'Desktop Gateway n\'est pas configuré pour cette connexion.';

  @override
  String get desktop_app => 'Application de bureau';

  @override
  String get developer_tool_calls => 'Appels d\'outils du développeur';

  @override
  String get discord_chats => 'Discussions Discord';

  @override
  String get dismiss => 'Ignorer';

  @override
  String get do_not_run_this_command => 'N\'exécutez pas cette commande.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Documents, archives, audio, vidéo ou données';

  @override
  String get download => 'Télécharger';

  @override
  String download_failed(Object error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Faits durables que Hermes conserve à votre sujet';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Travail durable au sein de l\'un de vos projets, partagé avec Desktop.';

  @override
  String get edit => 'Modifier';

  @override
  String get edit_connection => 'Modifier la connexion';

  @override
  String get edit_cron_job => 'Modifier la tâche Cron';

  @override
  String get edit_gateway_connection => 'Modifier la connexion passerelle';

  @override
  String get edit_and_resend => 'Modifier et renvoyer';

  @override
  String get enable_notifications => 'Activer les notifications';

  @override
  String get enable_notifications_description =>
      'Désactiver ceci désactive toutes les notifications ci-dessous.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Active les pièces jointes via la passerelle distante Desktop.';

  @override
  String get enter_a_name => 'Saisissez un nom';

  @override
  String get enter_a_passphrase => 'Saisissez une phrase de passe.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Saisissez la phrase de passe de cette sauvegarde.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Chaque discussion est déjà affectée à un projet.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Tout ce qui n\'est pas encore natif, dans le tableau de bord web authentifié';

  @override
  String get explain_the_attached_content_clearly =>
      'Expliquez clairement le contenu joint.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Expliquez clairement ce contenu :\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Les choix explicites ajustent la taille de texte d\'accessibilité Android ; « Système » la laisse inchangée.';

  @override
  String get export_label => 'Exporter';

  @override
  String get export_share => 'Exporter / partager';

  @override
  String get external_api_clients => 'Clients API externes';

  @override
  String get extra_high => 'Très élevé';

  @override
  String get extract_tasks => 'Extraire les tâches';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extrayez du contenu joint les décisions, les échéances, les responsables et les actions concrètes.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extrayez de ce contenu les décisions, les échéances, les responsables et les actions concrètes :\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Échec de l\'ajout de la tâche : $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Échec du chargement des tâches Cron';

  @override
  String get failed_to_load_memory => 'Échec du chargement de la mémoire';

  @override
  String get failed_to_load_messages => 'Échec du chargement des messages';

  @override
  String get failed_to_load_settings => 'Échec du chargement des paramètres';

  @override
  String get failed_to_load_skills => 'Échec du chargement des compétences';

  @override
  String failed_to_update_job(Object error) {
    return 'Échec de la mise à jour de la tâche : $error';
  }

  @override
  String failed(Object error) {
    return 'Échec : $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Fichier joint ; l\'enregistrement au catalogue de documents est en attente.';

  @override
  String get file_reference_added_to_chat =>
      'Référence de fichier ajoutée à la discussion';

  @override
  String get files => 'Fichiers';

  @override
  String get fill_from_document => 'Remplir depuis le document';

  @override
  String get folder_is_empty => 'Le dossier est vide';

  @override
  String get folders => 'Dossiers';

  @override
  String get full_text => 'Texte intégral';

  @override
  String get gateway_api_access => 'Accès à l\'API de la passerelle';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Passerelle connectée, mais le tableau de bord est inaccessible ou non authentifié. Vérifiez les détails du tableau de bord, ou effacez-les pour ignorer.';

  @override
  String get gateway_path_prefix => 'Préfixe de chemin de la passerelle';

  @override
  String get go_to_end => 'Aller à la fin';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent pour Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes n\'a pas pu accepter la réponse. Veuillez réessayer.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes n\'a pas pu charger vos connexions enregistrées';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes n\'a pas accepté la réponse. Veuillez réessayer.';

  @override
  String get hermes_is_responding => 'Hermes répond…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes attend votre saisie…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes maintient la mise à l\'échelle du texte d\'accessibilité Android active.';

  @override
  String get hermes_needs_your_input => 'Hermes a besoin de votre saisie';

  @override
  String get hermes_profile_optional => 'Profil Hermes (facultatif)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Le profil Hermes doit être un simple nom de profil tel que « sol », pas un chemin.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'La récupération Hermes est indisponible : $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes a arrêté la récupération en toute sécurité. Aucun prompt n\'a été renvoyé.';

  @override
  String get hide_passphrase => 'Masquer la phrase de passe';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'L\'accueil a besoin de vos discussions récentes pour savoir ce qui mérite votre attention. Vérifiez que la passerelle est accessible, puis réessayez.';

  @override
  String get host => 'Hôte';

  @override
  String get image_selection_was_interrupted_try_again =>
      'La sélection d\'image a été interrompue. Réessayez.';

  @override
  String get import_label => 'Importer';

  @override
  String get inbox => 'Boîte de réception';

  @override
  String get inbox_is_clear => 'La boîte de réception est vide';

  @override
  String get input_needed => 'Réponse requise';

  @override
  String get input_needed_description =>
      'Hermes a posé une question ou a besoin d’un mot de passe ou d’un secret.';

  @override
  String get insert_a_remote_file_reference =>
      'Insérer une référence @file distante';

  @override
  String get invalid_port_number => 'Numéro de port invalide.';

  @override
  String get job_paused => 'Tâche en pause';

  @override
  String get job_resumed => 'Tâche reprise';

  @override
  String get job_triggered => 'Tâche déclenchée';

  @override
  String get label => 'Libellé';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Dernière activité $day/$month/$year';
  }

  @override
  String last(Object lastRun) {
    return 'Dernière : $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Laissez vide pour la valeur par défaut (8642 ; 443 avec https)';

  @override
  String get leave_blank_for_default_9119 =>
      'Laissez vide pour la valeur par défaut (9119)';

  @override
  String get light => 'Clair';

  @override
  String listening(Object elapsed) {
    return 'Écoute • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Écoute, écoulé : $elapsed';
  }

  @override
  String get load_more => 'Charger plus…';

  @override
  String get loading => 'Chargement';

  @override
  String get location => 'Emplacement';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Assurez-vous que le serveur API de la passerelle est en cours d\'exécution\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Correspond à $name · $assigned';
  }

  @override
  String get memory => 'Mémoire';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'Les entrées de mémoire sont des faits inter-sessions que l\'agent retient.\nElles se configurent dans ~/.hermes/config.yaml';

  @override
  String get merge => 'Fusionner';

  @override
  String get message => 'Message';

  @override
  String get message_hermes => 'Écrire à Hermes…';

  @override
  String get composer_tap_to_type => 'Touchez pour écrire…';

  @override
  String get message_actions => 'Actions du message';

  @override
  String get message_copied => 'Message copié';

  @override
  String get migrating => 'Migration…';

  @override
  String get migration_complete => 'Migration terminée';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'La migration a échoué. Les espaces locaux n\'ont pas été modifiés.';

  @override
  String get migration_incomplete => 'Migration incomplète';

  @override
  String get migration_preview => 'Aperçu de la migration';

  @override
  String get model => 'Modèle';

  @override
  String get model_and_thinking_for_this_chat =>
      'Modèle et raisonnement pour cette discussion';

  @override
  String model_was_not_changed(Object error) {
    return 'Le modèle n\'a pas été modifié : $error';
  }

  @override
  String get move_attachment_next =>
      'Déplacer la pièce jointe vers la suivante';

  @override
  String get move_attachment_previous =>
      'Déplacer la pièce jointe vers la précédente';

  @override
  String get move_chat => 'Déplacer la discussion';

  @override
  String get move_conversation => 'Déplacer la discussion';

  @override
  String get move_to_project => 'Déplacer vers un projet';

  @override
  String get move_to_space => 'Déplacer vers un espace';

  @override
  String get moved_to_a_project => 'Déplacé vers un projet';

  @override
  String moved_to(Object label) {
    return 'Déplacé vers $label';
  }

  @override
  String get name => 'Nom';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Le nom, le prompt et la planification sont obligatoires';

  @override
  String get nav_activity => 'Activité';

  @override
  String get nav_projects => 'Projets';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Nécessite un contrat de classement tenant compte des corrections dans la passerelle Hermes.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Nécessite un tableau de bord Hermes accessible. Vérifiez l\'hôte, le port et les identifiants de cette connexion.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Nécessite un index de ressources faisant autorité côté serveur dans la passerelle Hermes.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Nécessite des contrats d\'ordre d\'épinglage durable, de mutation par lots et d\'annulation dans la passerelle Hermes.';

  @override
  String get needs_you => 'Nécessite votre attention';

  @override
  String get new_label => 'Nouveau';

  @override
  String get new_chat => 'Nouvelle discussion';

  @override
  String get new_chat_2 => 'Nouvelle discussion';

  @override
  String new_chat_3(Object projectName) {
    return 'Nouvelle discussion · $projectName';
  }

  @override
  String get new_project => 'Nouveau projet';

  @override
  String get new_space => 'Nouvel espace';

  @override
  String next(Object nextRun) {
    return 'Prochaine : $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx injecte l\'authentification — l\'application envoie des requêtes propres';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'Aucune voix TTS trouvée.\nInstallez Google Text-to-Speech et téléchargez les données vocales.';

  @override
  String get no_active_projects_on_this_gateway =>
      'Aucun projet actif sur cette passerelle';

  @override
  String get no_activity_yet => 'Aucune activité pour l\'instant';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Aucune discussion bloquée, en cours ou en attente de reprise. Lancez-en une nouvelle quand vous voulez.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Aucune discussion de ce projet ne correspond à « $searchQuery ».';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'Aucune discussion dans cet espace pour l\'instant. Touchez + pour en lancer une.';

  @override
  String get no_chats_yet => 'Aucune discussion pour l\'instant';

  @override
  String get no_connections => 'Aucune connexion';

  @override
  String get no_conversation_matches_this_view =>
      'Aucune discussion ne correspond à cette vue.';

  @override
  String get no_cron_jobs => 'Aucune tâche Cron';

  @override
  String get no_folders_yet => 'Aucun dossier pour l\'instant';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'Aucun espace local n\'a été trouvé pour cette connexion ; les projets sont donc déjà la seule organisation utilisée ici.';

  @override
  String get no_matches => 'Aucune correspondance';

  @override
  String get no_memory_entries => 'Aucune entrée de mémoire';

  @override
  String get no_message_content_matches =>
      'Aucune correspondance dans le contenu des messages';

  @override
  String get no_new_messages => 'Aucun nouveau message';

  @override
  String get no_projects_yet => 'Aucun projet pour l\'instant';

  @override
  String get no_runs_yet => 'Aucune exécution pour l\'instant.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Aucun projet serveur ne correspond à ce nom · $assigned';
  }

  @override
  String get no_sessions_yet => 'Aucune session pour l\'instant';

  @override
  String get no_skills_found => 'Aucune compétence trouvée';

  @override
  String get no_spaces_on_this_device => 'Aucun espace sur cet appareil';

  @override
  String get no_text_shared => 'Aucun texte partagé';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Aucun tour bloqué, en cours ou récemment terminé. Le travail que vous lancez apparaîtra ici.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Aucun tour n\'attend votre saisie ni n\'a échoué.';

  @override
  String get no_unassigned_chats => 'Aucune discussion non affectée.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'Rien n\'a changé ces sept derniers jours.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Rien n\'a encore été déplacé — ceci n\'est que ce que ferait une migration.';

  @override
  String get nothing_here => 'Rien ici';

  @override
  String get nothing_is_running => 'Rien en cours d\'exécution';

  @override
  String get nothing_needs_you => 'Rien ne nécessite votre attention';

  @override
  String get nothing_to_migrate => 'Rien à migrer';

  @override
  String get notifications => 'Notifications';

  @override
  String get notifications_permission_denied =>
      'Les notifications sont bloquées par le système. Activez-les pour cette application dans les réglages Android.';

  @override
  String get off_no_thinking => 'Désactivé (sans raisonnement)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Hors ligne — affichage de la dernière activité connue.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Hors ligne — affichage des dernières discussions connues';

  @override
  String get offline_showing_the_last_known_projects =>
      'Hors ligne — affichage des derniers projets connus.';

  @override
  String get on_this_device => 'Sur cet appareil';

  @override
  String get on_device => 'Sur l\'appareil';

  @override
  String get open_inbox => 'Ouvrir la boîte de réception';

  @override
  String open_inbox_2(Object count) {
    return 'Ouvrir la boîte de réception ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Ouvrir le tableau de bord Hermes';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Facultatif. Pour les onglets Mémoire/Cron/Compétences/Paramètres. Laissez vide pour utiliser le port par défaut du tableau de bord (9119) sans connexion.';

  @override
  String get organization => 'Organisation';

  @override
  String get other_answer => 'Autre réponse';

  @override
  String get overview => 'Vue d\'ensemble';

  @override
  String get passphrase => 'Phrase de passe';

  @override
  String get password_optional => 'Mot de passe (facultatif)';

  @override
  String get phone_or_tablet => 'Téléphone ou tablette';

  @override
  String get pin_batch_and_undo => 'Épingler, par lots et annuler';

  @override
  String get plugin_notifications => 'Notifications d’extensions';

  @override
  String get plugin_notifications_description =>
      'La passerelle a envoyé une notification pendant que l’application était en arrière-plan.';

  @override
  String get port => 'Port';

  @override
  String get preparing_attachments => 'Préparation des pièces jointes…';

  @override
  String get preview_truncated => 'Aperçu tronqué';

  @override
  String get preview_unavailable => 'Aperçu indisponible';

  @override
  String get profile => 'Profil';

  @override
  String get profile_default_model => 'Modèle par défaut du profil';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Valeur par défaut du profil définie sur $selectedModel. Les discussions avec leur propre modèle conservent ce remplacement.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Profil avec lequel cette connexion discute lorsque le tableau de bord sert plusieurs profils. Laissez vide pour un tableau de bord isolé par profil.';

  @override
  String get project => 'Projet';

  @override
  String get project_actions => 'Actions du projet';

  @override
  String get project_chat => 'Discussion de projet';

  @override
  String get project_chats_unavailable => 'Discussions de projet indisponibles';

  @override
  String get projects => 'Projets';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Les projets regroupent les discussions, fichiers et activités liés, et restent synchronisés avec Hermes sur votre ordinateur.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Les projets nécessitent une connexion Desktop Gateway. Ajoutez l\'URL de Desktop Gateway à cette connexion pour organiser les discussions sur tous vos appareils.';

  @override
  String get projects_unavailable => 'Projets indisponibles';

  @override
  String get projects_activity_new_navigation =>
      'Projets, Activité — nouvelle navigation';

  @override
  String get promote_to_project => 'Promouvoir en projet';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Protéger cette sauvegarde';

  @override
  String get provider => 'Fournisseur';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'Le proxy injecte l\'authentification ; l\'application envoie des requêtes propres';

  @override
  String get quick_chat => 'Discussion rapide';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Les discussions rapides apparaissent ici après leur période de conservation.';

  @override
  String get read_aloud => 'Lire à voix haute';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'La lecture à voix haute est indisponible sur cet appareil';

  @override
  String get reading_response_aloud => 'Lecture de la réponse à voix haute';

  @override
  String get ready_to_upload => 'Prêt à envoyer';

  @override
  String get reasoning => 'Raisonnement';

  @override
  String get recently_completed => 'Terminé récemment';

  @override
  String get recently_active => 'Actif récemment';

  @override
  String get recovering_hermes => 'Récupération de Hermes…';

  @override
  String get refresh => 'Actualiser';

  @override
  String get regenerate_response => 'Régénérer la réponse';

  @override
  String get remove_attachment => 'Retirer la pièce jointe';

  @override
  String get rename => 'Renommer';

  @override
  String get rename_chat => 'Renommer la discussion';

  @override
  String get rename_project => 'Renommer le projet';

  @override
  String get rename_space => 'Renommer l\'espace';

  @override
  String rename_2(Object projectName) {
    return 'Renommer $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Renommer $name';
  }

  @override
  String get replace => 'Remplacer';

  @override
  String get repositories => 'Dépôts';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Analysez le contenu joint, vérifiez les affirmations importantes et citez vos sources.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Analysez ce contenu, vérifiez les affirmations importantes et citez vos sources :\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Échec de la réinitialisation : $retryError. Le stockage sécurisé devra peut-être être réinstallé.';
  }

  @override
  String get reset_saved_connections =>
      'Réinitialiser les connexions enregistrées';

  @override
  String get responding => 'Réponse en cours…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Réponse fermée localement ; échec de l\'arrêt de la passerelle : $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Réponse fermée localement ; aucun tour de passerelle actif trouvé.';

  @override
  String get response_complete => 'Réponse terminée';

  @override
  String get response_complete_description =>
      'Un tour s’est terminé pendant que l’application était en arrière-plan.';

  @override
  String get response_ready => 'Réponse prête';

  @override
  String get response_stopped => 'Réponse arrêtée.';

  @override
  String get restore => 'Restaurer';

  @override
  String get restore_configuration => 'Restaurer la configuration';

  @override
  String get restore_project => 'Restaurer le projet';

  @override
  String get retry => 'Réessayer';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Échec de la nouvelle tentative pour $name. Le brouillon et le prompt ont été conservés.';
  }

  @override
  String get retry_upload => 'Réessayer l\'envoi';

  @override
  String retrying(Object name) {
    return 'Nouvelle tentative pour $name…';
  }

  @override
  String get review_local_spaces => 'Examiner les espaces locaux';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Examiner ou promouvoir les discussions rapides au-delà de leur période de conservation';

  @override
  String get review_the_attached_content => 'Examinez le contenu joint.';

  @override
  String get run_only_this_command => 'N\'exécutez que cette commande.';

  @override
  String get running_now => 'En cours d\'exécution';

  @override
  String get save => 'Enregistrer';

  @override
  String get save_changes => 'Enregistrer les modifications';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Enregistrez une règle permanente dans la configuration Hermes.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Enregistrez les faits durables du contenu joint en mémoire, puis confirmez ce qui a été conservé.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Enregistrez les faits durables de ce contenu en mémoire, puis confirmez ce qui a été conservé :\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Enregistrez vos connexions et paramètres dans un fichier chiffré, puis restaurez-les après une réinstallation ou sur un autre appareil.';

  @override
  String save_2(Object filename) {
    return 'Enregistrer $filename';
  }

  @override
  String get schedule => 'Planification';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Tâches planifiées et leurs dernières exécutions';

  @override
  String get scheduled_tasks => 'Tâches planifiées';

  @override
  String get script_only_no_agent => 'Script uniquement (sans agent)';

  @override
  String get scroll_horizontally => 'Défiler horizontalement';

  @override
  String get search_all_chats => 'Rechercher dans toutes les discussions';

  @override
  String get search_all_message_content =>
      'Rechercher dans tout le contenu des messages';

  @override
  String get search_chats => 'Rechercher des discussions';

  @override
  String get search_conversations => 'Rechercher des discussions';

  @override
  String get search_loaded_chats => 'Rechercher dans les discussions chargées';

  @override
  String get search_mode => 'Mode de recherche';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Sélectionnez une option ou saisissez une autre réponse.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Sélectionnez une ou plusieurs options, puis continuez.';

  @override
  String get select_text => 'Sélectionner le texte';

  @override
  String get send => 'Envoyer';

  @override
  String send_failed(Object error) {
    return 'Échec de l\'envoi : $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Envoyé — en attente de la confirmation de Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Envoyé — Hermes travaille encore. La réponse apparaîtra ici une fois terminée.';

  @override
  String get send_message => 'Envoyer le message';

  @override
  String get send_test_notification => 'Envoyer une notification de test';

  @override
  String get session_sources => 'Sources des sessions';

  @override
  String get session_deleted_from_remote_hermes =>
      'Session supprimée du Hermes distant.';

  @override
  String session_search_failed(Object error) {
    return 'Échec de la recherche de sessions : $error';
  }

  @override
  String get set_profile_default => 'Définir par défaut du profil';

  @override
  String get settings => 'Paramètres';

  @override
  String get share_to_hermes => 'Partager avec Hermes';

  @override
  String get show_passphrase => 'Afficher la phrase de passe';

  @override
  String get show_message_metadata_description =>
      'Pour le débogage : affiche les champs enregistrés de chaque message';

  @override
  String get signal_messages => 'Messages Signal';

  @override
  String get skills => 'Compétences';

  @override
  String skills_2(Object count) {
    return 'Compétences ($count)';
  }

  @override
  String get skills_and_tools => 'Compétences et outils';

  @override
  String get skip => 'Ignorer';

  @override
  String get slack_chats => 'Discussions Slack';

  @override
  String source(Object source) {
    return 'Source : $source';
  }

  @override
  String get space_actions => 'Actions de l\'espace';

  @override
  String get spaces => 'Espaces';

  @override
  String get speak_to_hermes => 'Parler à Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'La reconnaissance vocale est indisponible';

  @override
  String get spoken_replies => 'Réponses vocales';

  @override
  String get spoken_replies_off => 'Réponses vocales désactivées';

  @override
  String get spoken_replies_on => 'Réponses vocales activées';

  @override
  String get stalled_no_update_from_hermes =>
      'Bloqué — aucune mise à jour de Hermes';

  @override
  String get start_something_new => 'Lancer quelque chose de nouveau';

  @override
  String get start_voice_input => 'Démarrer la saisie vocale';

  @override
  String get starting_hermes => 'Démarrage de Hermes…';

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
    return 'Révision $n';
  }

  @override
  String get design_artifact_superseded => 'Remplacée';

  @override
  String get design_artifact_latest => 'La plus récente';

  @override
  String get design_artifact_current => 'Affichée';

  @override
  String get design_artifact_revisions => 'Révisions';

  @override
  String get design_artifact_open_full_view => 'Ouvrir en vue complète';

  @override
  String design_artifact_based_on(int n) {
    return 'Basée sur la révision $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, révision $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, révision $n, remplacée';
  }

  @override
  String get full_view_reply => 'Réponse';

  @override
  String get still_loading_your_projects =>
      'Chargement de vos projets en cours.';

  @override
  String get stop => 'Arrêter';

  @override
  String get stop_response => 'Arrêter la réponse';

  @override
  String get stop_voice_input => 'Arrêter la saisie vocale';

  @override
  String get submitted_waiting_for_hermes => 'Envoyé, en attente de Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Suggérer des projets et apprendre de vos corrections';

  @override
  String get summarize_the_attached_content => 'Résumez le contenu joint.';

  @override
  String summarize_this_content(Object text) {
    return 'Résumez ce contenu :\n\n$text';
  }

  @override
  String get switch_profile => 'Changer de profil';

  @override
  String get system => 'Système';

  @override
  String get take_photo => 'Prendre une photo';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Touchez + pour ajouter une passerelle Hermes distante\n(serveur API, port 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Touchez le bouton + pour démarrer une nouvelle discussion';

  @override
  String get telegram_messages => 'Messages Telegram';

  @override
  String get terminal_sessions => 'Sessions de terminal';

  @override
  String get test_notification_body =>
      'Si vous voyez ceci, les notifications fonctionnent.';

  @override
  String get test_notification_sent => 'Notification de test envoyée.';

  @override
  String get test_notification_title => 'Test des notifications Hermes';

  @override
  String get test_notification_unsupported =>
      'Impossible d’envoyer la notification — vérifiez que le système autorise les notifications.';

  @override
  String get text_size => 'Taille du texte';

  @override
  String get text_size_preview => 'Aperçu de la taille du texte';

  @override
  String text_size_2(Object label) {
    return 'Taille du texte : $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'La clé API n\'a pas pu être stockée en toute sécurité.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'Le projet passera dans « Archivé ». Ses discussions et fichiers restent intacts, et vous pourrez le restaurer à tout moment.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'Le projet passera dans « Archivé ». Ses discussions et fichiers restent intacts, et vous pourrez le restaurer plus tard.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'Le profil actif n\'a renvoyé aucun modèle sélectionnable.';

  @override
  String get the_backup_could_not_be_exported =>
      'La sauvegarde n\'a pas pu être exportée.';

  @override
  String get the_backup_could_not_be_restored =>
      'La sauvegarde n\'a pas pu être restaurée.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'La connexion n\'a pas pu être supprimée en toute sécurité.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'La connexion n\'a pas pu être stockée en toute sécurité.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'Les identifiants du tableau de bord n\'ont pas pu être stockés en toute sécurité.';

  @override
  String get the_detached_reply_failed => 'La réponse détachée a échoué.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'La réponse détachée a échoué : $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'Le fichier contient vos clés API et le mot de passe du tableau de bord ; il est donc chiffré. Sans cette phrase de passe, la sauvegarde ne peut pas être restaurée.';

  @override
  String get the_last_turn_failed => 'Le dernier tour a échoué';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'Le stockage local des connexions semble endommagé ($errorType). Vous pouvez réinitialiser les connexions enregistrées et repartir de zéro. Les discussions de votre passerelle ne sont pas affectées.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'Le modèle ne fait que reformuler votre question en une courte requête de texte intégral. Hermes utilise les identifiants du fournisseur déjà configurés sur l\'hôte.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'Le serveur n\'a pas encore signalé de dossiers pour ce projet. Fichiers globaux reste disponible depuis Plus.';

  @override
  String get the_turn_failed => 'Le tour a échoué';

  @override
  String get the_two_passphrases_do_not_match =>
      'Les deux phrases de passe ne correspondent pas.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'La valeur est envoyée directement à la passerelle Hermes active et n\'est pas enregistrée par cette application Android.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'Aucun fichier visible dans ce dossier du serveur.';

  @override
  String get thinking_effort => 'Effort de raisonnement';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Cette passerelle Hermes ne prend pas encore en charge l\'ouverture d\'un projet. Mettez à jour Hermes sur le serveur pour parcourir un projet depuis votre téléphone.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Cette passerelle Hermes est antérieure aux projets côté serveur ; les discussions ne sont donc regroupées que sur cet appareil. Mettez à jour Hermes pour partager les mêmes projets entre vos appareils.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Ce projet a besoin d\'un dossier avant de pouvoir y démarrer une discussion. Ajoutez un dossier, puis réessayez.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'Cette discussion n\'a pas encore de messages disponibles dans la session Desktop.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Cela crée une règle permanente dans Hermes. Examinez la commande complète avant de confirmer.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Cette passerelle n\'héberge pas encore de projets. Mettez à jour la passerelle pour organiser les discussions sur tous vos appareils.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Cela supprime définitivement le projet. Les discussions ne seront pas supprimées ; elles reviendront dans « Non affecté ».';

  @override
  String get legacy_notice_live_only =>
      'Les réponses ne reprennent pas en arrière-plan';

  @override
  String get this_week => 'Cette semaine';

  @override
  String get titles_previews_and_models => 'Titres, aperçus et modèles';

  @override
  String get trigger_now => 'Déclencher maintenant';

  @override
  String get turn_completed => 'Tour terminé';

  @override
  String get turn_failed => 'Échec du tour';

  @override
  String get turn_failed_description =>
      'Un tour en arrière-plan s’est terminé par une erreur.';

  @override
  String get turn_recovery_failed => 'Échec de la récupération du tour';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Impossible de préparer ce fichier. Essayez-en un autre.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Impossible de préparer cette image. Essayez-en une autre.';

  @override
  String unable_to_prepare(Object name) {
    return 'Impossible de préparer $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Impossible de lire l\'image sélectionnée. La sélection a été conservée.';

  @override
  String get unassigned => 'Non affecté';

  @override
  String get unassigned_chats => 'Discussions non affectées';

  @override
  String get untitled_chat => 'Discussion sans titre';

  @override
  String get untitled_session => 'Session sans titre';

  @override
  String get update_api_key => 'Mettre à jour la clé API';

  @override
  String get upload_failed => 'Échec de l\'envoi';

  @override
  String get upload_failed_tap_retry =>
      'Échec de l\'envoi • touchez pour réessayer';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Envoi de $index/$total : $name';
  }

  @override
  String get use_as_is => 'Utiliser tel quel';

  @override
  String get use_at_least_8_characters => 'Utilisez au moins 8 caractères.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'À utiliser pour les tâches Cron basées sur des scripts.';

  @override
  String get use_on_device => 'Utiliser sur l\'appareil';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Utilisez le contenu joint pour identifier et remplir les champs pertinents du document ou du formulaire. Demandez avant d\'envoyer quoi que ce soit.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Utilisez ce contenu pour identifier et remplir les champs pertinents du document ou du formulaire. Demandez avant d\'envoyer quoi que ce soit :\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Utilisé pour les préfixes de chemins hébergés et pour les onglets Paramètres, Mémoire, Compétences et Cron. Laissez le nom d\'utilisateur et le mot de passe vides pour un tableau de bord ouvert, ou activez le mode proxy lorsque votre reverse proxy injecte l\'authentification du tableau de bord.';

  @override
  String get username_optional => 'Nom d\'utilisateur (facultatif)';

  @override
  String using(Object displayName) {
    return 'Utilisation de $displayName…';
  }

  @override
  String get show_message_metadata => 'Afficher les métadonnées des messages';

  @override
  String get voice => 'Voix';

  @override
  String voice_setup_failed(Object error) {
    return 'Échec de la configuration vocale : $error';
  }

  @override
  String get waiting_for_your_input => 'En attente de votre saisie';

  @override
  String get what_hermes_knows_how_to_do => 'Ce que Hermes sait faire';

  @override
  String get what_should_the_agent_do => 'Que doit faire l\'agent ?';

  @override
  String get whatsapp_messages => 'Messages WhatsApp';

  @override
  String get which_project => 'Quel projet ?';

  @override
  String get workspace => 'Espace de travail';

  @override
  String get wrap_lines => 'Renvoi à la ligne';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Vous pouvez joindre jusqu\'à $maxRemoteAttachmentDrafts éléments.';
  }

  @override
  String get your_answer => 'Votre réponse';

  @override
  String get e_g_dashboard => 'p. ex. /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'p. ex. /dashboard (chemin proxy avant /api/)';

  @override
  String get e_g_profile_peter => 'p. ex. /profile/peter';

  @override
  String get e_g_sol => 'p. ex. sol';

  @override
  String get e_g_0_9_or_every_2h => 'p. ex. 0 9 * * * ou every 2h';

  @override
  String get e_g_daily_backup => 'p. ex. Sauvegarde quotidienne';

  @override
  String downloaded(Object filename) {
    return '$filename téléchargé';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z ou hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      'p. ex. /profile/peter (chemin proxy avant /api/ et /v1/)';

  @override
  String and_more(Object count) {
    return 'et $count de plus';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count discussions',
      one: '$count discussion',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · sur cet appareil uniquement';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espaces',
      one: '$count espace',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'aucun nouveau projet nécessaire';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projets à créer',
      one: '$count projet à créer',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions discussions migrées · $createdProjects projets créés';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions discussions sont restées dans les espaces locaux et peuvent être réessayées sans risque.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Recommandé : petit et économique';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count msgs • $model • $time';
  }

  @override
  String get this_chat => 'cette discussion';

  @override
  String get profile_default => 'par défaut du profil';

  @override
  String minutes_ago(Object count) {
    return 'il y a $count min';
  }

  @override
  String hours_ago(Object count) {
    return 'il y a $count h';
  }

  @override
  String days_ago(Object count) {
    return 'il y a $count j';
  }

  @override
  String get now_label => 'maintenant';

  @override
  String get latest_label => 'Dernier';

  @override
  String get new_activity_label => 'Nouvelle activité';

  @override
  String new_count_indicator(Object count) {
    return '$count nouveaux';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux messages',
      one: '$count nouveau message',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count tâche(s) déléguée(s) terminée(s)';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count tâche(s) déléguée(s) active(s)';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Vous';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Action';

  @override
  String get destination_label => 'Destination';

  @override
  String get preview_label => 'Aperçu';

  @override
  String get share_action_summarize => 'Résumer';

  @override
  String get share_action_explain => 'Expliquer';

  @override
  String get share_action_research => 'Rechercher';

  @override
  String get share_action_remember => 'Mémoriser';

  @override
  String get text_size_small => 'Petit';

  @override
  String get text_size_default => 'Par défaut';

  @override
  String get text_size_large => 'Grand';

  @override
  String get text_size_extra_large => 'Très grand';

  @override
  String get text_size_use_system_description =>
      'Utiliser exactement la taille de texte d\'accessibilité Android.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent % de la taille de texte Android.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count fichier(s) ignoré(s) : limite, taille, illisible ou nom de fichier sensible.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort ne s\'appliquent désormais qu\'à cette discussion.';
  }

  @override
  String get reasoning_minimal => 'Minimal';

  @override
  String get reasoning_low => 'Faible';

  @override
  String get reasoning_medium => 'Moyen';

  @override
  String get reasoning_high => 'Élevé';

  @override
  String get reasoning_max => 'Maximal';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'En cours';

  @override
  String get status_failed => 'Échec';

  @override
  String get status_done => 'Terminé';

  @override
  String get status_idle => 'Inactif';

  @override
  String get upload_status_uploading => 'Envoi en cours';

  @override
  String get upload_status_uploaded => 'Envoyé';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pièces jointes',
      one: '$count pièce jointe',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'créer';

  @override
  String get action_rename => 'renommer';

  @override
  String get action_archive => 'archiver';

  @override
  String get action_restore => 'restaurer';

  @override
  String get action_delete => 'supprimer';

  @override
  String get migrate => 'Migrer';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count discussions affectées',
      one: '$count discussion affectée',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Aujourd\'hui';

  @override
  String get date_yesterday => 'Hier';

  @override
  String get date_earlier => 'Plus tôt';

  @override
  String get nav_home => 'Accueil';

  @override
  String get nav_more => 'Plus';

  @override
  String get status_completed => 'Terminé';

  @override
  String get filter_all => 'Tout';

  @override
  String get filter_recent => 'Récent';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Clé : $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nvia `$provider`';
  }

  @override
  String get deny => 'Refuser';

  @override
  String get connect => 'Se connecter';

  @override
  String get appearance => 'Apparence';

  @override
  String get connection_section => 'Connexion';

  @override
  String get about => 'À propos';

  @override
  String version_label(Object version) {
    return 'Version $version';
  }

  @override
  String get matched => 'Correspondance';

  @override
  String get search => 'Rechercher';

  @override
  String get on => 'Activé';

  @override
  String get off => 'Désactivé';

  @override
  String get reasoning_off => 'Désactivé';

  @override
  String get hermes_response_ready => 'Réponse de Hermes prête';

  @override
  String get admin_password_needed => 'Mot de passe administrateur requis';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes a besoin d\'un mot de passe sudo pour la commande de terminal en attente.';

  @override
  String get sudo_password => 'Mot de passe sudo';

  @override
  String get secret_needed => 'Secret requis';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes a besoin d\'un secret pour la compétence en attente.';

  @override
  String get secret_value => 'Valeur du secret';

  @override
  String get attached_file => 'Fichier joint';

  @override
  String get pin_on_this_device => 'Épingler sur cet appareil';

  @override
  String get unpin_on_this_device => 'Désépingler sur cet appareil';

  @override
  String get pinned_on_this_device => 'Épinglés sur cet appareil';

  @override
  String get could_not_save_chat_pin =>
      'Impossible d\'enregistrer l\'épinglage sur cet appareil';

  @override
  String get update_available => 'Mise à jour disponible';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'Une version plus récente de Hermes Android est disponible sur GitHub.';

  @override
  String get release_notes => 'Notes de version';

  @override
  String get view_release => 'Voir la version';

  @override
  String get skip_this_version => 'Ignorer cette version';

  @override
  String get later => 'Plus tard';

  @override
  String get check_for_updates => 'Rechercher des mises à jour';

  @override
  String get check_for_updates_on_launch =>
      'Rechercher des mises à jour au démarrage';

  @override
  String get you_re_on_the_latest_version =>
      'Vous avez déjà la dernière version.';

  @override
  String get couldn_t_check_for_updates =>
      'Impossible de rechercher des mises à jour.';

  @override
  String get chat_density => 'Densité de la conversation';

  @override
  String chat_density_2(Object label) {
    return 'Densité de la conversation : $label';
  }

  @override
  String get chat_density_comfortable => 'Confortable';

  @override
  String get chat_density_compact => 'Compacte';

  @override
  String get chat_density_comfortable_description =>
      'Bulles plus spacieuses avec une étiquette d’expéditeur au-dessus de chaque message.';

  @override
  String get chat_density_compact_description =>
      'Bulles plus serrées et sans étiquette pour afficher plus de messages à l’écran.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'Le mode compacte supprime les étiquettes « You » et « Hermes » et réduit les marges internes, l’espacement et les marges latérales des bulles.';

  @override
  String get material_you_fork_build => 'Fork Material You';

  @override
  String get fork_repository_on_github => 'Fork sur GitHub';

  @override
  String get upstream_project => 'Projet d’origine';

  @override
  String get color_label => 'Couleur';

  @override
  String get color_wallpaper => 'Fond d’écran';

  @override
  String get color_hermes_gold => 'Or Hermes';

  @override
  String get color_blue => 'Bleu';

  @override
  String get color_green => 'Vert';

  @override
  String get color_purple => 'Violet';

  @override
  String get color_pink => 'Rose';

  @override
  String get color_wallpaper_description => 'S’accorde à votre fond d’écran';

  @override
  String get color_wallpaper_unavailable =>
      'Les couleurs du fond d’écran nécessitent Android 12 ou version ultérieure';

  @override
  String get pure_black => 'Noir pur';

  @override
  String get pure_black_description =>
      'Utiliser un fond noir avec le thème sombre';

  @override
  String search_connection(String label) {
    return 'Rechercher dans $label';
  }

  @override
  String get more_approval_options => 'Autres façons d\'autoriser';

  @override
  String get appearance_summary =>
      'Thème, couleur, taille du texte et densité du chat';

  @override
  String get theme_label => 'Thème';

  @override
  String get text_and_chats => 'Texte et chats';

  @override
  String get appearance_preview_question =>
      'À quoi ressembleront les réponses ?';

  @override
  String get appearance_preview_answer =>
      'Comme ceci : vos couleurs, votre taille de texte.';

  @override
  String get chat_icons => 'Icônes des chats';

  @override
  String get chat_icons_letter => 'Lettre';

  @override
  String get chat_icons_on_device => 'Sur l\'appareil';

  @override
  String get chat_icons_by_hermes => 'Par Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'La première lettre du titre du chat, dans la même forme pour tous les chats.';

  @override
  String get chat_icons_on_device_blurb =>
      'Une icône choisie d\'après le titre du chat sur ce téléphone. Instantané et privé, mais ne connaît que les sujets courants.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes lit chaque titre et choisit une icône Material. Un nouveau chat affiche l\'icône de l\'appareil jusqu\'à la réponse de Hermes.';

  @override
  String get chat_icons_mixed_shapes => 'Formes variées';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Chaque chat garde une forme choisie au hasard';

  @override
  String get chat_icons_relabel => 'Réattribuer toutes les icônes';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled attribuées par Hermes · $waiting en attente';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Seuls les titres sont envoyés, par lots, à un chat masqué sur $connection. Le modèle par défaut de ce profil est utilisé.';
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
  String get activity_thinking => 'Réflexion';

  @override
  String activity_failed_label(String summary) {
    return 'Échec : $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Arrêté : $summary';
  }

  @override
  String get activity_state_running => 'En cours';

  @override
  String get activity_state_completed => 'Terminé';

  @override
  String get activity_state_failed => 'Échec';

  @override
  String get activity_show_details => 'Afficher les détails';

  @override
  String get improvement_label => 'Amélioration :';

  @override
  String get activity_hide_details => 'Masquer les détails';

  @override
  String activity_completed_in(String duration) {
    return 'Terminé en $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Échec après $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'A travaillé pendant $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étapes effectuées',
      one: '$count étape effectuée',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échecs',
      one: '$count échec',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Afficher les étapes';

  @override
  String get turn_fold_hide_steps => 'Masquer les étapes';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds s';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commandes exécutées',
      one: '$count commande exécutée',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers lus',
      one: '$count fichier lu',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers modifiés',
      one: '$count fichier modifié',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recherches effectuées',
      one: '$count recherche effectuée',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tool utilisé $count fois',
      one: '$tool utilisé $count fois',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Exécutions de commandes';

  @override
  String get activity_sheet_arguments => 'Arguments';

  @override
  String get activity_sheet_output => 'Sortie';

  @override
  String get activity_sheet_output_truncated => 'Sortie tronquée';

  @override
  String get activity_sheet_details => 'Détails';

  @override
  String get thread_state_running => 'En cours';

  @override
  String get thread_state_needs_you => 'Vous attend';

  @override
  String get thread_state_done => 'Terminé';

  @override
  String get thread_state_failed => 'Échec';

  @override
  String get thread_state_stopped => 'Arrêté';

  @override
  String get thread_state_queued => 'En file d’attente';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outils',
      one: '$count outil',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Fil';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'En cours';

  @override
  String get kanban_status_queued => 'En file';

  @override
  String get kanban_status_blocked => 'Bloquée';

  @override
  String get kanban_status_review => 'En revue';

  @override
  String get kanban_status_done => 'Terminée';

  @override
  String get kanban_read_only => 'Lecture seule ici · ni guidage ni arrêt';

  @override
  String get kanban_latest_update => 'Dernière mise à jour';

  @override
  String get kanban_why_blocked => 'Pourquoi elle est bloquée';

  @override
  String get kanban_run_transcript => 'Transcription de l’exécution';

  @override
  String get kanban_run_history => 'Historique des exécutions';

  @override
  String kanban_run_label(int number, String status) {
    return 'Exécution $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Interrompue';

  @override
  String get kanban_run_failed => 'Échouée';

  @override
  String get kanban_run_timed_out => 'Délai dépassé';

  @override
  String get kanban_run_released => 'Remise en file';

  @override
  String get kanban_run_unknown => 'Statut inconnu';

  @override
  String get kanban_no_run_yet => 'Pas encore d’exécution';

  @override
  String get kanban_no_run_yet_body =>
      'La tâche est en file. L’activité apparaîtra ici quand un worker démarrera.';

  @override
  String get kanban_no_transcript =>
      'Aucune transcription disponible pour cette exécution.';

  @override
  String get kanban_transcript_failed =>
      'Impossible de charger la transcription.';

  @override
  String get threads_all => 'Tous';

  @override
  String get threads_paused_chip => 'En pause';

  @override
  String get threads_title => 'Fils';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used emplacements utilisés sur $limit';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fils actifs',
      one: '$count fil actif',
      zero: 'Aucun fil en cours',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Fils précédents';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminés dans cette discussion',
      one: '$count terminé dans cette discussion',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Arrêter le fil';

  @override
  String get threads_stop_all => 'Tout arrêter';

  @override
  String get threads_stop_all_title => 'Arrêter tous les fils ?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cela interrompt les $count fils en cours de cette discussion.',
      one: 'Cela interrompt le $count fil en cours de cette discussion.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Suspendre les nouveaux fils';

  @override
  String get threads_resume_new => 'Reprendre les nouveaux fils';

  @override
  String get threads_pause_gateway_wide =>
      'Suspend les nouveaux fils pour toutes les discussions de cette passerelle. Les fils en cours continuent.';

  @override
  String get threads_paused_gateway_wide =>
      'Les nouveaux fils sont suspendus pour toutes les discussions de cette passerelle.';

  @override
  String threads_action_failed(String error) {
    return 'Impossible de joindre la passerelle : $error';
  }

  @override
  String get threads_already_finished => 'Ce fil était déjà terminé.';

  @override
  String thread_of_chat(String chat) {
    return 'Fil de $chat';
  }

  @override
  String get thread_live => 'En direct';

  @override
  String get thread_task_title => 'Tâche confiée par le coordinateur';

  @override
  String get thread_history_unavailable =>
      'La transcription enregistrée n’a pas pu être chargée.';

  @override
  String get thread_history_partial =>
      'Les étapes précédentes ne sont pas disponibles.';

  @override
  String get thread_live_tail_truncated =>
      'Affichage de l’activité la plus récente. Les étapes précédentes apparaissent une fois le fil terminé.';

  @override
  String get thread_no_activity_yet => 'Rien pour l’instant dans ce fil.';

  @override
  String get thread_live_unavailable =>
      'La progression en direct de ce fil n’est pas disponible pour le moment. La transcription complète apparaît une fois le fil terminé.';

  @override
  String get thread_live_failed =>
      'Impossible de charger la progression en direct. Nouvel essai automatique.';

  @override
  String get thread_queued_waiting => 'En attente d’un emplacement libre';

  @override
  String thread_queue_position(int position) {
    return 'Position $position dans la file';
  }

  @override
  String get thread_steer_hint => 'Orienter ce fil…';

  @override
  String get thread_steer_send => 'Orienter';

  @override
  String get thread_steer_sent =>
      'Consigne mise en attente pour la prochaine étape du fil.';

  @override
  String get thread_steer_acknowledged =>
      'Le fil a pris en compte votre consigne.';

  @override
  String get thread_steer_did_not_land =>
      'Le fil s’est terminé avant que votre consigne n’arrive. Le texte est conservé pour que vous puissiez l’envoyer en suivi.';

  @override
  String get thread_steer_unsupported => 'Ce fil n’accepte pas de consignes.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Cette passerelle ne peut pas orienter les fils.';

  @override
  String thread_steer_failed(String error) {
    return 'Impossible d’envoyer la consigne : $error';
  }

  @override
  String get thread_follow_up_hint => 'Envoyer un suivi…';

  @override
  String get thread_follow_up_send => 'Poursuivre le fil';

  @override
  String get thread_continue_queued =>
      'Suivi mis en file d’attente. Il démarre dès qu’un emplacement se libère.';

  @override
  String get thread_continue_started => 'Le fil est de nouveau en cours.';

  @override
  String thread_continue_rejected(String reason) {
    return 'La passerelle a refusé le suivi : $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Impossible d’envoyer le suivi : $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fils lancés',
      one: '$count fil lancé',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · terminé';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · échec';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · arrêté';
  }

  @override
  String get thread_report_no_summary => 'Le fil n’a renvoyé aucun résumé.';

  @override
  String get thread_report_show_full => 'Afficher le rapport complet';

  @override
  String get thread_report_show_less => 'Afficher moins';

  @override
  String get thread_open => 'Ouvrir le fil';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Poursuivre $goal';
  }

  @override
  String get thread_continue_dialog_hint => 'Que doit-il faire ensuite ?';

  @override
  String thread_update_title(String goal) {
    return '$goal · point d’étape';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal demande';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count points d’étape regroupés';
  }

  @override
  String get thread_reply => 'Répondre';

  @override
  String get thread_let_coordinator_decide => 'Laisser le coordinateur décider';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Répondre à $goal';
  }

  @override
  String get thread_reply_hint => 'Votre réponse';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Vous avez répondu : $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'Le coordinateur a répondu : $answer';
  }

  @override
  String get thread_question_answered => 'Répondu.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'Le coordinateur a répondu.';

  @override
  String get thread_question_deciding => 'Décision demandée au coordinateur…';

  @override
  String get thread_question_expired =>
      'Expirée sans réponse. Le fil a continué.';

  @override
  String get thread_question_cancelled => 'Le fil a cessé d’attendre.';

  @override
  String get thread_question_closed => 'N’attend plus de réponse.';

  @override
  String thread_reply_failed(String error) {
    return 'Impossible d’envoyer la réponse : $error';
  }

  @override
  String get coordinator_mode => 'Mode coordinateur';

  @override
  String get coordinator_mode_subtitle =>
      'Confier les longs travaux à des fils';

  @override
  String get coordinator_mode_unavailable =>
      'La passerelle doit être mise à jour';

  @override
  String get coordinator_default_new_chats =>
      'Les nouvelles discussions utilisent le mode coordinateur';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'La discussion principale confie les travaux plus longs à des fils en arrière-plan.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Impossible de changer le mode coordinateur : $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'Du fil : $goal';
  }

  @override
  String get thread_notification_finished_title => 'Fil terminé';

  @override
  String get thread_notification_failed_title => 'Échec du fil';

  @override
  String get thread_notification_question_title => 'Un fil vous attend';

  @override
  String get thread_notification_private_finished => 'Un fil est terminé.';

  @override
  String get thread_notification_private_attention =>
      'Un fil requiert votre attention.';

  @override
  String get notification_hide_content =>
      'Masquer le contenu des notifications';

  @override
  String get notification_hide_content_subtitle =>
      'Les notifications de fils indiquent seulement qu’un fil est terminé ou requiert votre attention.';

  @override
  String get surfaces_setting_title =>
      'Autoriser Hermes à afficher des cartes interactives';

  @override
  String get surfaces_setting_subtitle =>
      'Les réponses peuvent arriver sous forme de cartes avec des commandes. S’applique à la prochaine connexion.';

  @override
  String get surface_untitled => 'Carte';

  @override
  String get surface_status_streaming => 'Hermes dessine cette carte…';

  @override
  String get surface_stream_drawing => 'Dessin en cours…';

  @override
  String get surface_stream_drawing_controls =>
      'Dessin en cours… les boutons fonctionneront une fois la carte terminée';

  @override
  String get surface_stream_arriving => 'Une carte arrive';

  @override
  String surface_stream_ready(Object title) {
    return '$title, carte prête';
  }

  @override
  String get surface_stream_failed => 'La carte n\'a pas pu être terminée.';

  @override
  String get surface_status_waiting => 'Hermes attend votre réponse';

  @override
  String get surface_status_answered => 'Répondu';

  @override
  String get surface_status_loading => 'Chargement de la carte…';

  @override
  String get surface_note_unsupported =>
      'Texte affiché : cette appli ne sait pas encore dessiner cette carte.';

  @override
  String get text_only_turn_mark =>
      'Réponse d’un modèle local, texte uniquement';

  @override
  String get surface_note_failed =>
      'Texte affiché : cette carte n’a pas pu être dessinée.';

  @override
  String get surface_note_removed => 'Cette carte a été supprimée.';

  @override
  String get surface_note_error => 'Hermes n’a pas pu terminer cette carte.';

  @override
  String get surface_note_unavailable =>
      'Texte affiché : la carte n’a pas pu être chargée.';

  @override
  String get surface_action_failed => 'Échec de l’envoi. Réessayez.';

  @override
  String get surface_action_busy =>
      'Hermes est occupé. Réessayez dans un instant.';

  @override
  String get surface_action_stale =>
      'Cette carte a changé. La dernière version est affichée.';

  @override
  String get surface_action_closed => 'Cette carte n’accepte plus d’actions.';

  @override
  String get surface_action_sent => 'Envoyé à Hermes';

  @override
  String get surface_local_change_not_kept =>
      'Votre modification précédente n\'a pas été conservée. La carte a changé depuis.';

  @override
  String get artifact_poster_capture_failed =>
      'Impossible de créer un aperçu de cette page.';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => 'Avertissement';

  @override
  String get surface_a11y_status_error => 'Erreur';

  @override
  String get surface_a11y_status_info => 'Info';

  @override
  String get surface_a11y_status_pending => 'En attente';

  @override
  String get surface_a11y_status_running => 'En cours';

  @override
  String get surface_a11y_trend_up => 'en hausse';

  @override
  String get surface_a11y_trend_down => 'en baisse';

  @override
  String get surface_a11y_trend_flat => 'stable';

  @override
  String get surface_a11y_progress_unknown => 'En cours';

  @override
  String get surface_expand => 'Agrandir';

  @override
  String get canvas_empty =>
      'Ce canevas est vide. Ouvrez-le pour commencer à dessiner.';

  @override
  String canvas_elements_count(Object count) {
    return 'Éléments : $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Liens : $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Modifié $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'Non affichés dans cet aperçu : $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Aperçu du canevas. $summary';
  }

  @override
  String get canvas_card_stale => 'Obsolète';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Obsolète · dernière lecture $time';
  }

  @override
  String get canvas_card_never_read => 'Obsolète · jamais lu';

  @override
  String get canvas_status_running => 'En cours';

  @override
  String get canvas_status_waiting => 'En attente';

  @override
  String get canvas_status_done => 'Terminé';

  @override
  String get canvas_status_failed => 'Échec';

  @override
  String get canvas_status_open => 'Ouvert';

  @override
  String get canvas_status_closed => 'Fermé';

  @override
  String get canvas_status_unknown => 'Inconnu';

  @override
  String get canvas_mode_edit => 'Modification';

  @override
  String get canvas_mode_read => 'Lecture seule';

  @override
  String get canvas_read_unsupported =>
      'Cette passerelle ne peut pas enregistrer les modifications du canevas.';

  @override
  String get canvas_read_closed => 'Ce canevas est fermé.';

  @override
  String get canvas_read_offline =>
      'Hors ligne. Reconnectez-vous pour continuer.';

  @override
  String get canvas_offline_queued =>
      'Hors ligne. Vos modifications seront enregistrées à la reconnexion.';

  @override
  String get canvas_note_edits_lost =>
      'Certaines modifications n\'ont pas pu être enregistrées. Le canevas enregistré est affiché.';

  @override
  String get canvas_note_refused =>
      'Cette modification a été refusée. Le canevas enregistré est affiché.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Cette modification dépasse une limite du canevas : $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Cette passerelle ne prend pas encore cela en charge depuis un canevas.';

  @override
  String get canvas_note_ref_unavailable => 'Impossible d\'ouvrir cet élément.';

  @override
  String get canvas_note_export_failed => 'Impossible d\'exporter le canevas.';

  @override
  String get canvas_note_image_failed => 'Impossible d\'ajouter cette image.';

  @override
  String get canvas_note_dismiss => 'Ignorer';

  @override
  String get canvas_share => 'Partager comme image';

  @override
  String get canvas_add_image => 'Ajouter une image';

  @override
  String get canvas_unavailable =>
      'Le canevas ne peut pas être affiché sur cet appareil.';

  @override
  String get mock_studio_unavailable =>
      'Le Studio ne peut pas s\'afficher sur cet appareil. La maquette est décrite ci-dessous.';

  @override
  String canvas_selection_chip(Object label) {
    return 'À propos de : $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'À propos de : $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Retirer la sélection du canevas';

  @override
  String get canvas_selection_not_sent =>
      'Cette passerelle ne peut pas encore recevoir une sélection du canevas. Votre message est envoyé sans elle.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Dernière lecture $time';
  }

  @override
  String get canvas_ref_thread => 'Fil';

  @override
  String get canvas_ref_bead => 'Tâche';

  @override
  String get canvas_ref_session => 'Discussion';

  @override
  String get canvas_ref_artifact => 'Fichier';

  @override
  String get canvas_ref_close => 'Fermer';

  @override
  String get workspace_close => 'Fermer l’espace de travail';

  @override
  String get workspace_divider_label => 'Redimensionner les volets';

  @override
  String surface_action_chose(Object choice) {
    return 'Votre choix : $choice';
  }

  @override
  String get surface_image_load => 'Charger l’image';

  @override
  String get surface_image_placeholder => 'Image';

  @override
  String get surface_table_yes => 'Oui';

  @override
  String get surface_table_no => 'Non';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Tableau, $rows lignes. Colonnes : $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return 'dernière valeur $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count valeurs de $low à $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return 'Valeurs : $values';
  }

  @override
  String get surface_source_not_stated => 'Source non indiquée';

  @override
  String get surface_provenance_estimate => 'estimation';

  @override
  String get surface_provenance_illustration => 'illustration';

  @override
  String get surface_a11y_estimated => 'estimé';

  @override
  String get surface_a11y_illustrative => 'illustratif';

  @override
  String surface_a11y_interval_level(String level) {
    return 'intervalle à $level';
  }

  @override
  String get surface_a11y_interval => 'avec intervalle';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'intervalle de $lo à $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Affiché sous forme de tableau : $reason';
  }

  @override
  String get surface_chart_table_x => 'Élément';

  @override
  String get surface_chart_table_value => 'Valeur';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count parts, c\'est trop pour un camembert';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'les valeurs x mélangent nombres et texte';

  @override
  String get surface_chart_unfit_values =>
      'certaines valeurs ne sont pas des nombres';

  @override
  String get surface_chart_unfit_points =>
      'il a plus de points qu\'un graphique ne peut en tracer';

  @override
  String get surface_chart_unfit_failed =>
      'le graphique n\'a pas pu être tracé';

  @override
  String get kanban_board_summary_as_of_fixture => 'exemple';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Nœuds : $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Liens : $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from vers $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Groupe $name : $members';
  }

  @override
  String get surface_diagram_expand => 'Agrandir le diagramme';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nœuds',
      one: '$count nœud',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Ouvrir dans le canevas';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Cette connexion ne peut pas ouvrir de canevas.';

  @override
  String get surface_diagram_canvas_failed =>
      'Impossible d\'ouvrir le canevas.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count liens ne tiennent pas dans le canevas et sont omis.',
      one: '$count lien ne tient pas dans le canevas et est omis.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acteurs de plus',
      one: '$count acteur de plus',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Afficher tous les acteurs';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Acteurs : $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from vers $to : $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from vers $to, sans attendre : $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from répond à $to : $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, vers lui-même : $label';
  }

  @override
  String get surface_frames_previous => 'Étape précédente';

  @override
  String get surface_frames_next => 'Étape suivante';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Étape $current sur $total : $note';
  }

  @override
  String get surface_frames_list => 'Toutes les étapes';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Recommandé';

  @override
  String get surface_choose => 'Choisir';

  @override
  String surface_a11y_choose(Object option) {
    return 'Choisir $option';
  }

  @override
  String get surface_a11y_file => 'Fichier';

  @override
  String get surface_a11y_file_image => 'Fichier image';

  @override
  String get surface_a11y_file_artifact => 'Artefact';

  @override
  String get surface_form_closed_interrupted =>
      'Ce formulaire a été fermé : le tour a été arrêté.';

  @override
  String get surface_form_closed_timeout =>
      'Ce formulaire a été fermé : il n’a pas reçu de réponse à temps.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Votre réponse : $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'Source : $source';
  }

  @override
  String get surface_inspector_setting_title => 'Inspecteur de cartes';

  @override
  String get surface_inspector_setting_subtitle =>
      'Appuyez longuement sur une carte interactive pour voir son ID, sa révision et ses données. Pour le débogage.';

  @override
  String get surface_inspector_title => 'Détails de la carte';

  @override
  String get surface_inspector_id => 'ID de surface';

  @override
  String get surface_inspector_name => 'Nom';

  @override
  String get surface_inspector_renderer => 'Moteur de rendu';

  @override
  String get surface_inspector_catalog => 'Catalogue';

  @override
  String get surface_inspector_revision => 'Révision';

  @override
  String get surface_inspector_status => 'État';

  @override
  String get surface_inspector_validation => 'Validation';

  @override
  String get surface_inspector_valid => 'Valide : dessinée';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Texte de repli affiché ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Données (JSON)';

  @override
  String get surface_inspector_no_payload =>
      'Aucune donnée n’est disponible pour cette carte.';

  @override
  String get surface_inspector_fallback_text => 'Texte de repli';

  @override
  String get surface_inspector_show_fallback => 'Afficher le repli';

  @override
  String get surface_inspector_hide_fallback => 'Masquer le repli';

  @override
  String get surface_inspector_copy => 'Copier le JSON';

  @override
  String get surface_inspector_copied => 'JSON copié';

  @override
  String surface_list_more(Object count) {
    return 'Afficher $count de plus';
  }

  @override
  String get surface_form_closed => 'Ce formulaire a été fermé sans réponse.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes n\'a pas pu lire ce vers quoi pointe cette carte : il n\'y a rien à ouvrir.';

  @override
  String get canvas_note_action_sent =>
      'Envoyé à Hermes. La réponse est dans la discussion.';

  @override
  String get canvas_note_action_failed => 'Cela n\'a pas abouti. Réessayez.';

  @override
  String get canvas_stopped =>
      'Le canevas s\'est arrêté. Rien n\'est perdu : rechargez-le pour continuer.';

  @override
  String get canvas_reload => 'Recharger le canevas';

  @override
  String get canvas_ask_selection => 'Poser une question sur la sélection';

  @override
  String get canvas_open_ref_title => 'Ouvrir ceci ?';

  @override
  String get canvas_open_ref_untitled => 'Hermes n\'a lu aucun titre.';

  @override
  String get canvas_open_ref_open => 'Ouvrir';

  @override
  String get canvas_open_ref_cancel => 'Annuler';

  @override
  String get canvas_new => 'Nouveau canevas';

  @override
  String get canvas_new_title_label => 'Titre du canevas';

  @override
  String get canvas_new_create => 'Créer';

  @override
  String get canvas_new_failed => 'Impossible de créer le canevas.';

  @override
  String get project_folder_label => 'Dossier';

  @override
  String get project_folder_new_default => 'Nouveau dossier (créé pour vous)';

  @override
  String get project_folder_use_existing => 'Utiliser un dossier existant';

  @override
  String get project_folder_clear => 'Utiliser plutôt un nouveau dossier';

  @override
  String get folder_picker_title => 'Choisir un dossier';

  @override
  String get folder_picker_use_this => 'Utiliser ce dossier';

  @override
  String get folder_picker_up => 'Remonter d\'un niveau';

  @override
  String get folder_picker_empty_title => 'Aucun dossier ici';

  @override
  String get folder_picker_empty_message =>
      'Ce dossier n\'a pas de sous-dossiers. Vous pouvez quand même l\'utiliser.';

  @override
  String get folder_picker_error_title => 'Impossible de charger les dossiers';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Projet créé, mais le dossier n\'a pas pu être associé : $error';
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
  String get project_filter_chats => 'Filtrer les discussions';

  @override
  String get project_show_all => 'Tout afficher';

  @override
  String get project_close_search => 'Fermer la recherche';

  @override
  String get project_no_filtered_chats => 'Aucune discussion dans ce filtre';

  @override
  String get project_no_filtered_chats_message => 'Choisissez un autre filtre.';

  @override
  String get project_no_reported_subfolders => 'Aucun sous-dossier signalé';

  @override
  String get project_no_reported_subfolders_message =>
      'Fichiers affiche les chemins de dossiers signalés par la passerelle, pas le contenu du système de fichiers de l\'hôte.';

  @override
  String get process_complete_kind => 'Processus en arrière-plan';

  @override
  String get process_complete_fallback => 'Processus en arrière-plan terminé';

  @override
  String get process_complete_report => 'Rapport envoyé à Hermes';

  @override
  String get process_complete_report_empty =>
      'Aucun texte de rapport n\'a été enregistré';

  @override
  String get user_image_open => 'Ouvrir l\'image';

  @override
  String get reply_branch_new_chat => 'Dériver dans un nouveau chat';

  @override
  String get reply_branch_unavailable =>
      'Cette passerelle ne peut pas encore dériver depuis une réponse précise';

  @override
  String get reply_branch_not_saved =>
      'Cette réponse est encore en cours d\'enregistrement. Réessayez dans un instant.';

  @override
  String get reply_branch_refused =>
      'Impossible de dériver depuis cette réponse';

  @override
  String get reply_branch_uncertain =>
      'Impossible de confirmer la dérivation. Touchez à nouveau « Dériver dans un nouveau chat » pour l\'ouvrir.';

  @override
  String get reply_to_message => 'Répondre';

  @override
  String get reply_quote_label => 'Réponse à Hermes';

  @override
  String get reply_quote_remove => 'Retirer la citation';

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
  String get approval_card_title => 'Autoriser cette commande ?';

  @override
  String get approval_card_title_action => 'Autoriser cette action ?';

  @override
  String get approval_outcome_once => 'Autorisé une fois';

  @override
  String get approval_outcome_session => 'Autorisé pour cette session';

  @override
  String get approval_outcome_always => 'Toujours autorisé';

  @override
  String get approval_outcome_deny => 'Refusé';

  @override
  String get approval_outcome_expired => 'Expiré — non autorisé';

  @override
  String get approval_outcome_withdrawn => 'Retiré — non autorisé';

  @override
  String get approval_outcome_resolved =>
      'Répondu ailleurs — choix inconnu ici';

  @override
  String get approval_outcome_unknown => 'Terminé — résultat inconnu ici';

  @override
  String get approval_card_inactive => 'Inactif ici — aucune réponse envoyée';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes',
      one: '1 ligne',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'Le code n\'est pas conservé sur cet appareil';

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
  String get canvas_chat_title => 'Discussion';

  @override
  String get canvas_chat_waiting => 'En attente de Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'En attente de Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles réponses',
      one: '$count nouvelle réponse',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réponses non lues',
      one: '$count réponse non lue',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'Aucune réponse non lue';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Discussion. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Ouvrir';

  @override
  String get canvas_chat_collapse => 'Réduire';

  @override
  String get canvas_chat_hide => 'Masquer la discussion';

  @override
  String get canvas_chat_show => 'Afficher la discussion';

  @override
  String get canvas_chat_expand => 'Agrandir la discussion';

  @override
  String get canvas_chat_show_less => 'Afficher moins de la discussion';

  @override
  String get canvas_chat_new_divider => 'Nouveau';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes a répondu. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes a répondu.';

  @override
  String canvas_chat_asked(String label) {
    return 'Question posée à Hermes sur $label. En attente d’une réponse.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Outil : $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Lire un fichier';

  @override
  String get tool_name_write_file => 'Écrire un fichier';

  @override
  String get tool_name_edit_file => 'Modifier un fichier';

  @override
  String get tool_name_search_files => 'Rechercher des fichiers';

  @override
  String get tool_name_session_search => 'Rechercher dans les discussions';

  @override
  String get tool_name_web_search => 'Recherche web';

  @override
  String get tool_name_web_page => 'Page web';

  @override
  String get tool_name_browser => 'Navigateur';

  @override
  String get tool_name_code => 'Code';

  @override
  String get tool_name_read_skill => 'Lire une compétence';

  @override
  String get tool_name_inspect_image => 'Examiner une image';

  @override
  String get approval_action_approve_once => 'Approuver une fois';

  @override
  String get approval_action_session => 'Pour cette session';

  @override
  String get approval_card_title_decided => 'Approbation de commande';

  @override
  String get approval_card_title_action_decided => 'Approbation d’action';

  @override
  String get approval_card_show_command => 'Afficher la commande';

  @override
  String get approval_card_hide_command => 'Masquer la commande';

  @override
  String approval_card_decided_by_you(String time) {
    return 'par vous · $time';
  }

  @override
  String get approval_notice_title => 'Approbation en attente';

  @override
  String approval_notice_in_chat(String chat) {
    return 'dans $chat';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes demande';

  @override
  String get inline_ask_suggested => 'Suggéré';

  @override
  String get inline_ask_skipped => 'Ignoré';

  @override
  String get inline_ask_closed => 'Plus nécessaire';

  @override
  String get inline_secret_eyebrow => 'Hermes a besoin d’un secret';

  @override
  String get inline_secret_saved => 'Enregistré, masqué';

  @override
  String get inline_secret_sent => 'Envoyé, masqué';

  @override
  String get inline_secret_show => 'Afficher la valeur';

  @override
  String get inline_secret_hide => 'Masquer la valeur';

  @override
  String get inline_secret_where =>
      'Envoyé directement à la passerelle Hermes pour ses réglages. Cette app ne le conserve jamais et ne l’affiche jamais dans le chat.';

  @override
  String get inline_secret_where_sudo =>
      'Envoyé directement à la passerelle Hermes pour cette commande uniquement. Cette app ne le conserve jamais et ne l’affiche jamais dans le chat.';

  @override
  String thread_replied_at(String time) {
    return 'Vous avez répondu · $time';
  }

  @override
  String get thread_reply_send => 'Envoyer la réponse';

  @override
  String get agent_sudo_not_now => 'Pas maintenant';

  @override
  String inline_requests_waiting(int count) {
    return '$count demandes en attente';
  }

  @override
  String model_progress_loading(String model) {
    return 'Chargement de $model';
  }

  @override
  String get model_progress_loading_model => 'Chargement du modèle';

  @override
  String get model_progress_reading => 'Lecture de votre message';

  @override
  String model_progress_percent(int percent) {
    return '$percent %';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens jetons d’historique de discussion';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'chargé en $seconds s';
  }

  @override
  String get model_timing_already_loaded => 'déjà chargé';

  @override
  String model_timing_read_in(String seconds) {
    return 'lu en $seconds s';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate jetons/s';
  }

  @override
  String get project_board_title => 'Tableau';

  @override
  String project_board_open_count(int count) {
    return '$count ouverts';
  }

  @override
  String get project_board_updated_now => 'mis à jour à l\'instant';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'mis à jour il y a $minutes min';
  }

  @override
  String get project_board_col_in_progress => 'En cours';

  @override
  String get project_board_col_ready => 'Prêt';

  @override
  String get project_board_col_blocked => 'Bloqué';

  @override
  String get project_board_col_done => 'Terminé';

  @override
  String get project_board_col_other => 'Autres ouverts';

  @override
  String project_board_run_title(String epic) {
    return 'Exécution d\'epic · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done sur $total terminés · $live en cours';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count vous attendent';
  }

  @override
  String get project_board_run_watch => 'Suivre';

  @override
  String get project_board_run_show_all => 'Tout afficher';

  @override
  String get project_board_phase_queued => 'En file';

  @override
  String get project_board_phase_working => 'En cours';

  @override
  String get project_board_phase_handed_off => 'Transmis';

  @override
  String get project_board_phase_verifying => 'Vérification';

  @override
  String get project_board_phase_landing => 'Intégration';

  @override
  String get project_board_phase_landed => 'Intégré';

  @override
  String get project_board_phase_done => 'Terminé';

  @override
  String get project_board_phase_needs_you => 'Vous attend';

  @override
  String project_board_attempt(int n) {
    return 'tentative $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Attend $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Débloque $count';
  }

  @override
  String get project_board_unassigned => 'Non attribué';

  @override
  String get project_board_unsupported_title =>
      'Pas encore disponible sur ce Hermes';

  @override
  String get project_board_unsupported_body =>
      'Ce Hermes ne peut pas lire les tableaux de projet. Mettez Hermes à jour pour voir ici les tickets de ce projet.';

  @override
  String get project_board_no_beads_title => 'Aucun Beads dans ce projet';

  @override
  String get project_board_no_beads_body =>
      'Le dossier de ce projet n\'a pas de dossier .beads. Demandez à Hermes d\'en créer un, ou ouvrez un autre projet.';

  @override
  String get project_board_failed_title => 'Impossible de lire le tableau';

  @override
  String get project_board_retry => 'Réessayer';

  @override
  String project_board_stale(int minutes) {
    return 'Tableau d\'il y a $minutes min · reconnexion';
  }

  @override
  String get project_board_truncated =>
      'Affichage des 500 premiers tickets ouverts';

  @override
  String get project_board_empty_column => 'Rien ici';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Affichage des $shown plus récents sur $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Maintenant · $epic';
  }

  @override
  String get project_issue_open_execution => 'Ouvrir l\'exécution';

  @override
  String get project_issue_acceptance => 'Critères d\'acceptation';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met sur $total affichés remplis';
  }

  @override
  String get project_issue_no_evidence => 'Pas encore de preuve';

  @override
  String project_issue_evidence(String evidence) {
    return 'Preuve de transmission · $evidence';
  }

  @override
  String get project_issue_verified => 'Vérifié par le contrôle de Hermes';

  @override
  String get project_issue_check_failed => 'Échec du contrôle de Hermes';

  @override
  String get project_issue_description => 'Description';

  @override
  String get project_issue_design => 'Conception';

  @override
  String get project_issue_notes => 'Notes';

  @override
  String get project_issue_show_more => 'Afficher plus';

  @override
  String get project_issue_show_less => 'Afficher moins';

  @override
  String get project_issue_unlocks => 'Débloque';

  @override
  String get project_issue_waiting_on => 'Attend';

  @override
  String get project_issue_part_of => 'Fait partie de';

  @override
  String get project_issue_details => 'Détails';

  @override
  String get project_issue_assignee => 'Responsable';

  @override
  String get project_issue_created => 'Créé';

  @override
  String get project_issue_comments => 'Commentaires';

  @override
  String project_issue_closed_because(String reason) {
    return 'Fermé : $reason';
  }

  @override
  String get project_issue_copy_id => 'Copier l\'ID du ticket';

  @override
  String get project_issue_copied => 'ID du ticket copié';

  @override
  String get project_issue_failed => 'Impossible de lire ce ticket';

  @override
  String get project_exec_title => 'Exécution';

  @override
  String get project_exec_so_far => 'jusqu\'ici';

  @override
  String get project_exec_attempts => 'tentatives';

  @override
  String get project_exec_picked_up => 'Pris en charge';

  @override
  String get project_exec_worked => 'Travail effectué';

  @override
  String get project_exec_handed_off => 'Transmis';

  @override
  String get project_exec_verifying => 'Vérification';

  @override
  String get project_exec_verified => 'Vérifié';

  @override
  String get project_exec_landed => 'Intégré';

  @override
  String get project_exec_closed => 'Fermé dans Beads';

  @override
  String get project_exec_not_reported => 'Non signalé';

  @override
  String get project_exec_not_yet => 'Pas encore';

  @override
  String get project_exec_now => 'maintenant';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Tentative $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'en cours';

  @override
  String project_exec_files(int count) {
    return '$count fichiers modifiés';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count critères avec preuve';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Intégré à $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Échec : $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'checkout propre de $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'Fusionné dans la branche de l\'exécution une fois vérifié';

  @override
  String get project_exec_closed_pending =>
      'Hermes ne ferme le ticket dans Beads qu\'après son intégration';

  @override
  String get project_exec_failed_read => 'Impossible de lire cette carte';

  @override
  String get project_board_chip_open => 'Ouvert';

  @override
  String get project_board_entry => 'Tableau';

  @override
  String get now_line_working => 'En cours';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outils',
      one: '$count outil',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Étape en cours';

  @override
  String now_line_stalled(int minutes) {
    return 'Aucun progrès depuis $minutes min';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get live_step_show_calls => 'Afficher les appels de cette étape';

  @override
  String get live_step_hide_calls => 'Masquer les appels de cette étape';

  @override
  String get activity_sheet_hermes_said => 'Hermes a dit';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Un des $count appels de cette étape',
      one: 'Le seul appel de cette étape',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Fil lancé : $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'A besoin de vous : $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Échec : $error';
  }

  @override
  String get thread_marker_stopped => 'Arrêté par vous';

  @override
  String get thread_answer => 'Répondre';

  @override
  String get thread_reply_more => 'Répondre…';

  @override
  String get thread_retry => 'Réessayer';

  @override
  String get thread_show => 'Afficher';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ont besoin de vous',
      one: '$count a besoin de vous',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en échec',
      one: '$count en échec',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en cours',
      one: '$count en cours',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en attente',
      one: '$count en attente',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminés',
      one: '$count terminé',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fils',
      one: '$count fil',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fils en cours',
      one: '$count fil en cours',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fils terminés',
      one: '$count fil terminé',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Ouvre le panneau des fils';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminés',
      one: '$count terminé',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Fermer le panneau des fils';

  @override
  String thread_announce_needs_you(String title) {
    return '$title a besoin de vous';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title a échoué';
  }

  @override
  String get thread_filter_all => 'Tous';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rapports de fils',
      one: '$count rapport de fil',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'tous terminés';

  @override
  String thread_reports_stopped(int count) {
    return '$count arrêtés';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce tour · $count fils',
      one: 'Ce tour · $count fil',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plus tôt dans ce chat · $count terminés',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count de plus';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modèles · $count exécutions',
      one: 'Modèles · 1 exécution',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count différents',
      one: '1 différent',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Différent';

  @override
  String get thread_model_same => 'Même modèle';

  @override
  String get thread_model_not_reported => 'Non signalé';

  @override
  String thread_model_asked_for(String model) {
    return 'demandé : $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avertissements',
      one: '1 avertissement',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage =>
      'D’après le relevé d’utilisation de Claude pour cette exécution.';

  @override
  String get thread_model_source_response =>
      'D’après le nom du modèle dans la réponse du serveur de Codex.';

  @override
  String get thread_model_source_store =>
      'D’après l’historique propre à agy pour ce tour.';

  @override
  String get thread_model_source_other =>
      'D’après l’historique propre à la CLI pour cette exécution.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$served a répondu à la place de $requested.';
  }

  @override
  String get thread_model_no_record =>
      'La CLI n’a gardé aucune trace de cette exécution : le modèle qui a répondu est inconnu. Il n’est pas supposé être celui demandé.';

  @override
  String thread_model_ran(String duration) {
    return 'Durée : $duration';
  }

  @override
  String get thread_model_unfinished => 'Non terminé';

  @override
  String thread_worker_requested(String model) {
    return '$model (demandé)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Modèle $model, confirmé par le worker';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Modèle $model, valeur par défaut du worker';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Modèle $model, selon la configuration';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Modèle $model demandé, pas encore confirmé';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Modèle $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Modèle demandé $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Effort $effort, accusé par le serveur';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Effort $effort, valeur par défaut du worker';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Effort $effort, selon la configuration';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'Le worker ne propose pas de réglage d\'effort';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Effort $effort demandé, pas encore accusé';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Effort $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Effort demandé $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appels d\'outils',
      one: '$count appel d\'outil',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Appels d\'outils';

  @override
  String get thread_checkpoint_update => 'Mise à jour';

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
  String get mock_open_studio => 'Ouvrir le Studio';

  @override
  String get mock_state_populated => 'Rempli';

  @override
  String get mock_state_loading => 'Chargement';

  @override
  String get mock_state_empty => 'Vide';

  @override
  String get mock_state_error => 'Erreur';

  @override
  String get mock_width_compact => 'Compact';

  @override
  String get mock_width_medium => 'Moyen';

  @override
  String get mock_width_expanded => 'Étendu';

  @override
  String get mock_platform_group => 'Plateforme';

  @override
  String get mock_width_group => 'Largeur';

  @override
  String get mock_state_group => 'État';

  @override
  String get mock_more_platforms => 'Autres plateformes';

  @override
  String get mock_keep_platforms => 'Garder les plateformes';

  @override
  String get mock_comment => 'Commenter';

  @override
  String get mock_artboard => 'Plan de travail';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes o';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Détails de la maquette';

  @override
  String get mock_findings_open => 'Résultats du lint';

  @override
  String get mock_findings_title => 'Refusé par les règles du lint';

  @override
  String get mock_waive => 'Ignorer pour cette maquette';

  @override
  String mock_waive_title(String rule) {
    return 'Ignorer $rule ?';
  }

  @override
  String get mock_waive_reason => 'Raison';

  @override
  String get mock_waive_reason_hint =>
      'Pourquoi cette règle ne s\'applique pas ici';

  @override
  String get mock_waive_confirm => 'Ignorer';

  @override
  String get mock_waive_failed => 'Impossible d\'ignorer la règle.';

  @override
  String get mock_waivers_title => 'Règles ignorées';

  @override
  String get mock_no_waivers => 'Aucune règle ignorée.';

  @override
  String get mock_waiver_remove => 'Retirer l\'exception';

  @override
  String get mock_comment_hint => 'Votre commentaire';

  @override
  String get mock_send_now => 'Envoyer maintenant';

  @override
  String get mock_comment_add => 'Ajouter';

  @override
  String get mock_comment_send => 'Envoyer';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commentaires',
      one: '1 commentaire',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done faits · $open ouverts';
  }

  @override
  String get mock_review => 'Revoir';

  @override
  String get mock_send_limit => 'Envoyez-en 20 au maximum à la fois';

  @override
  String get mock_send_unavailable =>
      'Cette passerelle n\'accepte pas encore de commentaires sur une maquette.';

  @override
  String get mock_send_failed =>
      'Envoi impossible. Vos commentaires sont conservés.';

  @override
  String get mock_review_title => 'Commentaires';

  @override
  String get mock_review_unsent => 'Non envoyés';

  @override
  String get mock_review_open => 'Ouverts';

  @override
  String get mock_review_done => 'Faits';

  @override
  String get mock_review_note => 'Note pour tout le lot (facultatif)';

  @override
  String get mock_show_done_pins => 'Afficher les repères faits';

  @override
  String get mock_comment_on_part => 'Commenter un élément…';

  @override
  String get mock_parts_title => 'Éléments de cette maquette';

  @override
  String get mock_parts_empty => 'Aucun élément étiqueté dans cet état.';

  @override
  String get mock_edit_comment => 'Modifier le commentaire';

  @override
  String get mock_delete_comment => 'Supprimer le commentaire';

  @override
  String get mock_part_removed => 'Élément supprimé';

  @override
  String get mock_reopen => 'Rouvrir';

  @override
  String mock_reopens(int n) {
    return 'Rouvre $n';
  }

  @override
  String get mock_done_your_comment => 'Votre commentaire';

  @override
  String get mock_done_reply => 'Réponse';

  @override
  String get mock_new_comment => 'Nouveau commentaire';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity avec votre abonnement et l’API Gemini facturée à l’usage';

  @override
  String get route_label_subscription => 'Abonnement';

  @override
  String get route_label_metered => 'À l’usage';

  @override
  String get route_label_experimental => 'Expérimental';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini via la CLI agy sur le Mac, payé par votre abonnement Antigravity.';

  @override
  String get gemini_status_ready => 'Prêt';

  @override
  String get gemini_status_not_signed_in => 'Non connecté';

  @override
  String get gemini_status_not_installed => 'Non installé';

  @override
  String get gemini_status_unknown => 'Pas encore vérifié';

  @override
  String get gemini_status_unknown_detail =>
      'Hermes le saura au démarrage d’un chat Antigravity ou à l’actualisation de la liste des modèles.';

  @override
  String get gemini_sign_in_instruction =>
      'Lancez `agy` une fois sur le Mac pour vous connecter';

  @override
  String get gemini_install_instruction =>
      'Installez la CLI Antigravity sur le Mac';

  @override
  String get gemini_default_model => 'Modèle par défaut';

  @override
  String get gemini_agy_default => 'Celui d’Antigravity par défaut';

  @override
  String get gemini_idle_timeout => 'Fermer une session inactive après';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gemini_api => 'API Gemini';

  @override
  String get gemini_api_switch => 'Utiliser l’API Gemini';

  @override
  String get gemini_paid_per_call =>
      'Payé à l’appel sur votre crédit développeur Google.';

  @override
  String get gemini_estimate_note =>
      'Les dépenses affichées sont une estimation de Hermes, pas la facture de Google.';

  @override
  String get gemini_key_ref_label => 'Référence 1Password';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes lit la clé dans 1Password et la garde seulement en mémoire.';

  @override
  String get gemini_key_ref_needed =>
      'Saisissez d’abord la référence 1Password de la clé';

  @override
  String get gemini_key_ref_invalid =>
      'Une référence commence par op://. La clé elle-même n’est jamais acceptée.';

  @override
  String get gemini_key_test => 'Tester';

  @override
  String get gemini_key_works => 'La clé fonctionne';

  @override
  String get gemini_key_refused =>
      'La clé API Gemini de 1Password a été refusée';

  @override
  String get gemini_key_unreachable =>
      'Impossible de joindre 1Password Connect';

  @override
  String get gemini_use_for => 'Utiliser l’API Gemini pour';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail =>
      'Un chat que vous réglez sur un modèle de l’API Gemini';

  @override
  String get gemini_use_delegation => 'Tâches déléguées';

  @override
  String get gemini_use_delegation_detail =>
      'Fils et workers lancés sur un modèle de l’API Gemini';

  @override
  String get gemini_use_background => 'Tâches en arrière-plan';

  @override
  String get gemini_use_background_detail =>
      'Titres, résumés, compression et autres appels annexes';

  @override
  String get gemini_budget => 'Budget mensuel (USD)';

  @override
  String get gemini_budget_note =>
      'D’après le crédit développeur Google indiqué ; non vérifié';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent sur $budget ce mois-ci (estimation)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Budget API Gemini, $spent sur $budget utilisés ce mois-ci (estimation)';
  }

  @override
  String get gemini_budget_reached => 'Budget atteint';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent % du budget du mois utilisé';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens jetons · $calls appels ce mois-ci';
  }

  @override
  String get gemini_at_limit => 'À la limite';

  @override
  String get gemini_at_limit_stop => 'Arrêter';

  @override
  String get gemini_at_limit_fallback => 'Basculer';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Basculer fait passer le chat sur $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Activez l’API Gemini dans les paramètres';

  @override
  String get route_reason_link_key =>
      'Liez dans les paramètres la référence 1Password de la clé API Gemini';

  @override
  String get route_reason_not_listed => 'L’API Gemini ne propose pas ce modèle';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity n’est pas connecté. Lancez `agy` une fois sur le Mac pour vous connecter.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent sur $budget ce mois-ci';
  }

  @override
  String get route_error_change_model => 'Changer de modèle';

  @override
  String get vega_lite_open_live_hint =>
      'Ouvre le graphique interactif, où vous pouvez sélectionner et filtrer';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Lié à $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Passé à $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Autorisé une fois';

  @override
  String get scope_decision_receipt_denied => 'Refusé';

  @override
  String chat_title_binding(String name) {
    return 'Liaison à $name';
  }

  @override
  String get scope_decision_title_project => 'Demande d’accès au projet';

  @override
  String get scope_decision_title_cross_project =>
      'Demande d’accès inter-projets';

  @override
  String get scope_decision_label_current_scope => 'Portée actuelle';

  @override
  String get scope_decision_label_destination => 'Destination';

  @override
  String get scope_decision_label_actor => 'Demandeur';

  @override
  String get scope_decision_label_worker_goal => 'Objectif du worker';

  @override
  String get scope_decision_label_operation => 'Opération';

  @override
  String get scope_decision_label_target => 'Chemin';

  @override
  String get scope_decision_action_allow_once => 'Autoriser une fois';

  @override
  String get scope_decision_action_switch => 'Changer de projet';

  @override
  String get scope_decision_action_bind => 'Lier le projet';

  @override
  String get scope_decision_action_deny => 'Refuser';

  @override
  String get scope_decision_scope_current_project => 'Projet actuel';

  @override
  String get scope_decision_scope_quick_chat =>
      'Discussion rapide (non affectée)';

  @override
  String get scope_decision_scope_unassigned => 'Non affecté';

  @override
  String get scope_decision_actor_main => 'Agent de la discussion principale';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Ouvrir sur le Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Envoyé au Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'Le Mac n\'est plus connecté. Le résultat reste ici.';

  @override
  String get mcp_app_open_on_mac_failed =>
      'Impossible de l\'ouvrir sur le Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'Les apps MCP sont désactivées pour $server sur ce téléphone.';
  }

  @override
  String get mcp_app_view_failed => 'L\'interface n\'a pas pu être affichée.';

  @override
  String get mcp_app_view_replaced =>
      'Une autre vue d\'app s\'est ouverte, celle-ci a donc été fermée.';

  @override
  String get mcp_apps_setting_title => 'Apps MCP sur ce téléphone';

  @override
  String get mcp_apps_setting_off => 'Désactivées pour tous les serveurs';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Activées pour $count serveurs',
      one: 'Activées pour $count serveur',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'Une app MCP exécute le code propre d\'un serveur sur ce téléphone. La WebView de ce téléphone ne peut pas bloquer WebRTC depuis un cadre vide ni le preconnect : une app pourrait donc envoyer ce qu\'elle affiche à n\'importe quel hôte, quelle que soit la politique réseau qu\'elle déclare.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'Activer les apps MCP pour $server ?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Cela s\'applique à $server seulement, dès la prochaine connexion. Vous pouvez le désactiver ici à tout moment.';
  }

  @override
  String get mcp_apps_confirm_action => 'Activer';

  @override
  String get mcp_apps_servers => 'Serveurs';

  @override
  String get mcp_apps_no_servers => 'Cette passerelle n\'a aucun serveur MCP.';

  @override
  String get mcp_apps_load_failed =>
      'Impossible de lire les serveurs MCP de la passerelle. Les serveurs activés restent listés.';

  @override
  String get keys_title => 'Clés';

  @override
  String get keys_setting_summary =>
      'Clés et connexions des plugins et fournisseurs';

  @override
  String get keys_intro =>
      'Clés et connexions utilisées par vos plugins. Hermes les garde dans 1Password et ne les affiche plus jamais.';

  @override
  String get keys_group_attention => 'À vérifier';

  @override
  String get keys_group_plugins => 'Plugins et serveurs MCP';

  @override
  String get keys_group_providers => 'Fournisseurs de modèles et de voix';

  @override
  String get keys_working => 'Fonctionne';

  @override
  String keys_ends_in(String last4) {
    return 'se termine par $last4';
  }

  @override
  String get keys_signed_in => 'Connecté · se renouvelle seul';

  @override
  String get keys_set_untested => 'Définie · pas encore utilisée';

  @override
  String get keys_set_in_dotenv => 'Définie dans .env';

  @override
  String get keys_no_key => 'Aucune clé';

  @override
  String get keys_needs_sign_in => 'Connexion requise';

  @override
  String get keys_rejected => 'Clé refusée';

  @override
  String keys_rejected_code(String code) {
    return 'Clé refusée ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Échec de la connexion';

  @override
  String get keys_status_unknown => 'État inconnu';

  @override
  String get keys_fix => 'Corriger';

  @override
  String get keys_add => 'Ajouter';

  @override
  String get keys_sign_in => 'Se connecter';

  @override
  String get keys_stored_in_1password => 'Stockées dans 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Stockées dans 1Password · coffre $vault';
  }

  @override
  String get keys_empty =>
      'Aucun plugin, serveur ou fournisseur n\'a besoin de clé.';

  @override
  String get keys_load_failed => 'Impossible de lire les clés du gateway';

  @override
  String get keys_unsupported =>
      'Ce Hermes n\'affiche pas encore les clés. Mettez à jour le gateway pour les gérer ici.';

  @override
  String get keys_owner_mcp => 'Serveur MCP';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Fournisseur';

  @override
  String get keys_section_key => 'Clé';

  @override
  String get keys_hidden_for_good =>
      'Masquée pour de bon. Remplacez-la pour la changer.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Ajoutée le $date';
  }

  @override
  String keys_added_from(String device) {
    return 'Depuis $device';
  }

  @override
  String keys_item_named(String title) {
    return 'Élément 1Password « $title »';
  }

  @override
  String get keys_in_1password => 'Dans 1Password';

  @override
  String keys_vault(String vault) {
    return 'Coffre $vault';
  }

  @override
  String get keys_dotenv_detail =>
      'Dans le fichier .env du gateway, pas encore dans 1Password.';

  @override
  String get keys_replace => 'Remplacer la clé';

  @override
  String get keys_add_key => 'Ajouter une clé';

  @override
  String get keys_test_now => 'Tester maintenant';

  @override
  String get keys_testing => 'Test en cours…';

  @override
  String get keys_remove => 'Supprimer la clé';

  @override
  String keys_remove_title(String name) {
    return 'Supprimer la clé de $name ?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner cesse de l\'utiliser immédiatement. L\'élément 1Password est conservé : vous pourrez restaurer la clé plus tard.';
  }

  @override
  String get keys_remove_confirm => 'Supprimer';

  @override
  String get keys_action_failed =>
      'Impossible de joindre le gateway. Réessayez.';

  @override
  String keys_last_used(String when) {
    return 'Dernière utilisation : $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Dernière vérification à $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outils',
      one: '$count outil',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Remplacer la clé $name';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Ajouter la clé $name';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Collez une nouvelle clé de $owner. Elle va directement à Hermes et n\'est plus jamais affichée.';
  }

  @override
  String get keys_sheet_field_label => 'Nouvelle clé';

  @override
  String get keys_sheet_field_hint => 'Collez la clé';

  @override
  String get keys_sheet_paste => 'Coller';

  @override
  String get keys_sheet_nothing_pasted => 'Rien n\'a encore été collé';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Collée · se termine par $last4';
  }

  @override
  String get keys_confirm_title => 'Confirmez votre identité';

  @override
  String get keys_confirm_body =>
      'Enregistrer une clé change ce à quoi Hermes peut accéder.';

  @override
  String get keys_confirm_touch => 'Touchez le capteur';

  @override
  String get keys_confirm_reason => 'Confirmez pour modifier une clé Hermes';

  @override
  String get keys_confirm_unavailable =>
      'Configurez une empreinte ou le déverrouillage par le visage sur ce téléphone pour modifier les clés.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Enregistrement dans 1Password et test avec $owner…';
  }

  @override
  String get keys_sheet_saved => 'Clé enregistrée';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner l\'a acceptée. Elle se termine maintenant par $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Enregistrée. Elle se termine maintenant par $last4. Hermes la vérifiera à la prochaine utilisation de $owner.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'L\'ancienne clé a disparu de Hermes ; révoquez-la aussi dans $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner a refusé la nouvelle clé';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Elle est enregistrée et se termine par $last4, mais elle ne fonctionne pas. Restaurez la clé précédente ou essayez-en une autre.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Elle est enregistrée et se termine par $last4, mais elle ne fonctionne pas. Essayez une autre clé.';
  }

  @override
  String get keys_sheet_restore => 'Restaurer la clé précédente';

  @override
  String get keys_sheet_try_another => 'Essayer une autre clé';

  @override
  String get keys_sheet_restoring => 'Restauration de la clé précédente…';

  @override
  String get keys_sheet_restored => 'Clé précédente restaurée';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Elle se termine de nouveau par $last4.';
  }

  @override
  String get keys_done => 'OK';

  @override
  String get keys_error_nonce =>
      'La confirmation a expiré. Enregistrez de nouveau.';

  @override
  String get keys_error_write_failed =>
      'Impossible d\'enregistrer dans 1Password. Rien n\'a changé.';

  @override
  String get keys_error_move_failed =>
      'Impossible d\'enregistrer la clé dans 1Password. Rien n\'a changé ; elle est toujours dans .env.';

  @override
  String get keys_error_not_hermes =>
      'Hermes n\'a pas créé cet élément 1Password ; il ne le modifiera donc pas.';

  @override
  String get keys_error_nothing_to_restore =>
      'Il n\'y a plus de clé précédente à restaurer.';

  @override
  String get keys_error_unsupported =>
      'Ce Hermes ne peut pas encore modifier les clés. Mettez à jour la passerelle pour les modifier ici.';

  @override
  String get keys_sign_in_unavailable =>
      'La connexion n\'est pas encore disponible sur cette passerelle.';

  @override
  String get keys_sign_in_started => 'Connexion lancée sur la passerelle.';

  @override
  String get keys_sign_in_in_browser =>
      'Terminez la connexion dans votre navigateur.';

  @override
  String get keys_move => 'Déplacer vers 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes la copie, vérifie que $owner fonctionne toujours, puis la retire de .env.';
  }

  @override
  String get keys_moving => 'Déplacement…';

  @override
  String get keys_moved => 'Déplacée vers 1Password';

  @override
  String get keys_move_undone => 'Déplacement annulé';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner a échoué à la vérification ; la clé reste donc dans .env.';
  }
}
