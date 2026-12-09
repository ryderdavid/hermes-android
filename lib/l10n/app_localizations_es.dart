// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get all_servers => 'Todos los servidores';

  @override
  String server_menu(String label) {
    return 'Servidor $label: cambiar o ajustes';
  }

  @override
  String get ask_hermes => 'Pregunta a Hermes';

  @override
  String get search_chats_and_projects => 'Buscar chats y proyectos';

  @override
  String get no_chats_or_projects_match => 'Ningún chat ni proyecto coincide.';

  @override
  String get new_chat_action => 'Nuevo chat';

  @override
  String get summarizing_conversation => 'Resumiendo la conversación…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Una pregunta puntual. Se archiva sola a las 72 horas; lo que valga la pena conservar seguirá en la memoria.';

  @override
  String get ai_full_text => 'IA + texto completo';

  @override
  String get ai_search_model => 'Modelo de búsqueda con IA';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'La IA buscó: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'Archivado asistido por IA';

  @override
  String get api_key => 'Clave de API';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY de ~/.hermes/.env';

  @override
  String get active => 'Activo';

  @override
  String get activity => 'Actividad';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'La actividad lee el diario de turnos persistente para saber qué está haciendo Hermes. Comprueba que el Gateway sea accesible y vuelve a intentarlo.';

  @override
  String get add => 'Agregar';

  @override
  String get add_connection => 'Agregar conexión';

  @override
  String get add_cron_job => 'Agregar tarea de Cron';

  @override
  String get add_gateway_connection => 'Agregar conexión de Gateway';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Agregar y actualizar conexiones desde la copia de seguridad; conservar las demás.';

  @override
  String get add_attachment => 'Agregar adjunto';

  @override
  String get add_new_cron_job => 'Agregar nueva tarea de Cron';

  @override
  String get add_to_chat => 'Agregar al chat';

  @override
  String get all_chats => 'Todos los chats';

  @override
  String get all_stored_message_content =>
      'Todo el contenido de mensajes almacenado';

  @override
  String get allow_for_this_session => 'Permitir durante esta sesión';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Permitir los comandos coincidentes hasta que finalice esta sesión de Hermes.';

  @override
  String get allow_once => 'Permitir una vez';

  @override
  String get always_allow => 'Permitir siempre';

  @override
  String get apply_to_this_chat => 'Aplicar a este chat';

  @override
  String get approval_needed => 'Se requiere aprobación';

  @override
  String get approval_needed_description =>
      'Un comando espera tu aprobación o rechazo.';

  @override
  String get approve => 'Aprobar';

  @override
  String get archive => 'Archivar';

  @override
  String get archive_project => 'Archivar proyecto';

  @override
  String archive_2(Object projectName) {
    return '¿Archivar $projectName?';
  }

  @override
  String archive_3(Object name) {
    return '¿Archivar $name?';
  }

  @override
  String get archived => 'Archivado';

  @override
  String get archived_conversations_appear_here =>
      'Las conversaciones archivadas aparecen aquí.';

  @override
  String get archived_quick_chats => 'Chats rápidos archivados';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artefactos, adjuntos y contenido generado';

  @override
  String get ask_ai_to_find_a_conversation =>
      'Pedir a la IA que busque una conversación';

  @override
  String get assets => 'Recursos';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Los recursos necesitan un índice autoritativo del servidor en el Gateway de Hermes para poder mostrarse por proyecto.';

  @override
  String get assets_unavailable => 'Recursos no disponibles';

  @override
  String get attach_image_or_file => 'Adjuntar imagen o archivo';

  @override
  String get attachment_drafts => 'Borradores de adjuntos';

  @override
  String attachment_of(Object index, Object total) {
    return 'Adjunto $index de $total';
  }

  @override
  String get auto_device_default =>
      'Automático (predeterminado del dispositivo)';

  @override
  String get auto_archives_after_72_hours => 'Se archiva solo a las 72 horas';

  @override
  String get automation => 'Automatización';

  @override
  String get autonomous_agents => 'Agentes autónomos';

  @override
  String get legacy_notice_recovery_off =>
      'La recuperación en segundo plano está desactivada en este chat';

  @override
  String get background_task_completed => 'Tarea en segundo plano completada';

  @override
  String get background_task_completed_description =>
      'Un comando de terminal en segundo plano ha terminado.';

  @override
  String get backup_restore => 'Copia de seguridad y restauración';

  @override
  String backup_exported(Object destination) {
    return 'Copia de seguridad exportada: $destination';
  }

  @override
  String get base_url => 'URL base';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'La vista previa binaria no está disponible. Descarga el archivo para abrirlo.';

  @override
  String get branch => 'Rama';

  @override
  String get branch_chat => 'Bifurcar chat';

  @override
  String get branch_created_in_hermes_history =>
      'Rama creada en el historial de Hermes.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Explora y administra tus sesiones de Hermes Agent desde el teléfono. Se conecta a un panel de Hermes que se ejecuta en tu red local.';

  @override
  String get browse_server_files => 'Explorar archivos del servidor';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Explora las carpetas de miniserver detrás de tus proyectos';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cancel_voice_input => 'Cancelar entrada de voz';

  @override
  String cannot_reach(Object host, Object port) {
    return 'No se puede conectar con $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'No se puede conectar con $host:$port. Comprueba el host y el puerto.';
  }

  @override
  String get change_ai_search_model => 'Cambiar el modelo de búsqueda con IA';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Cambia el valor predeterminado de $label. Usa el selector dentro de un chat para anularlo solo en esa conversación.';
  }

  @override
  String get chat_actions => 'Acciones del chat';

  @override
  String get chats => 'Chats';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Los chats de este Gateway aún no se agrupan. La agrupación permanece en este teléfono hasta que el Gateway pueda alojar proyectos.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Los chats de este proyecto mostrarán aquí su estado y su última actividad.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Chats que no están asignados a un proyecto';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Los chats que inicies en este proyecto aparecerán aquí, en todos los dispositivos conectados a este Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Comprueba que el Gateway esté en ejecución y sea accesible, y vuelve a intentarlo.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Comprueba la conexión del panel y vuelve a intentarlo.';

  @override
  String get check_the_connection_and_try_again =>
      'Comprueba la conexión y vuelve a intentarlo.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Elige un modelo pequeño para reescribir las consultas';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Elige un modelo de búsqueda con IA antes de usar la búsqueda con IA.';

  @override
  String get choose_an_active_project_next =>
      'A continuación, elige un proyecto activo';

  @override
  String get choose_files => 'Elegir archivos';

  @override
  String get choose_image => 'Elegir imagen';

  @override
  String get choose_images => 'Elegir imágenes';

  @override
  String get choose_its_destination_space => 'Elige su espacio de destino';

  @override
  String get clear_search => 'Borrar búsqueda';

  @override
  String get close => 'Cerrar';

  @override
  String get code_copied => 'Código copiado';

  @override
  String approval_code_formatted(String language) {
    return '$language formateado';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Copiar original';

  @override
  String get approval_code_copied => 'Copiado';

  @override
  String get approval_code_layout => 'Diseño del código';

  @override
  String get coming_next => 'Próximamente';

  @override
  String get command => 'Comando';

  @override
  String get command_line_chats => 'Chats de línea de comandos';

  @override
  String get compatibility_mode => 'Modo de compatibilidad';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Configura una URL válida del Desktop Gateway antes de adjuntar archivos.';

  @override
  String get confirm_always_allow => 'Confirmar permitir siempre';

  @override
  String get confirm_passphrase => 'Confirmar frase de contraseña';

  @override
  String connecting_to(Object baseUrl) {
    return 'Conectando con $baseUrl...';
  }

  @override
  String get connection_issue => 'Problema de conexión';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Conexión cambiada: la respuesta en curso continúa en el servidor y se volverá a adjuntar automáticamente.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Conexión, apariencia y preferencias del dispositivo';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Contexto: $effectiveContextLength tokens';
  }

  @override
  String get continue_label => 'Continuar';

  @override
  String get continue_working => 'Seguir trabajando';

  @override
  String get conversations_in_this_project => 'Conversaciones en este proyecto';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Copiar código';

  @override
  String get copy_message => 'Copiar mensaje';

  @override
  String could_not_branch_chat(Object error) {
    return 'No se pudo bifurcar el chat: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'No se pudo eliminar la sesión: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'No se pudo denegar el comando: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'No se pudieron cargar los modelos de búsqueda con IA: $error';
  }

  @override
  String get could_not_load_conversations =>
      'No se pudieron cargar las conversaciones';

  @override
  String get could_not_load_files => 'No se pudieron cargar los archivos';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'No se pudieron cargar los modelos de este perfil: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'No se pudieron cargar más chats: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'No se pudo abrir el panel de Hermes.';

  @override
  String get could_not_open_this_project => 'No se pudo abrir este proyecto';

  @override
  String get could_not_preview_file => 'No se pudo previsualizar el archivo';

  @override
  String get could_not_reach_hermes => 'No se pudo conectar con Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'No se pudo conectar o autenticar con el panel en $host:$dashboardPort. Comprueba el puerto y las credenciales.';
  }

  @override
  String get could_not_read_activity => 'No se pudo leer la actividad';

  @override
  String could_not_rename_chat(Object error) {
    return 'No se pudo cambiar el nombre del chat: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'No se pudo enviar la aprobación: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'No se pudo omitir la pregunta de Hermes.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'No se pudo $action el proyecto: $error';
  }

  @override
  String get couldn_t_delete_project => 'No se pudo eliminar el proyecto';

  @override
  String couldn_t_load_runs(Object error) {
    return 'No se pudieron cargar las ejecuciones: $error';
  }

  @override
  String get couldn_t_move_conversation => 'No se pudo mover la conversación';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'No se pudo mover a $label: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'No se pudieron preparar los archivos compartidos.';

  @override
  String get couldn_t_promote_conversation =>
      'No se pudo promover la conversación';

  @override
  String couldn_t_project(Object action) {
    return 'No se pudo $action el proyecto';
  }

  @override
  String get create => 'Crear';

  @override
  String get create_a_project => 'Crear un proyecto';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Crea primero un proyecto; los chats podrán vivir dentro de él.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Crea un espacio para separar conversaciones relacionadas.';

  @override
  String get create_branch => 'Crear rama';

  @override
  String get credit_notifications => 'Notificaciones de crédito';

  @override
  String get credit_notifications_description =>
      'El uso de crédito se detuvo o se restableció.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Tareas de Cron';

  @override
  String get cron_job_added => 'Tarea de Cron agregada';

  @override
  String get cron_job_updated => 'Tarea de Cron actualizada';

  @override
  String get cron_run => 'Ejecución de Cron';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Ordenación entre dispositivos y organización masiva reversible';

  @override
  String get current_profile_default =>
      'Valor predeterminado del perfil actual';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Detalles personalizados de proxy y panel';

  @override
  String get dark => 'Oscuro';

  @override
  String get dashboard_proxy_settings => 'Configuración del panel / proxy';

  @override
  String get dashboard_password_optional => 'Contraseña del panel (opcional)';

  @override
  String get dashboard_port => 'Puerto del panel';

  @override
  String get dashboard_username_optional =>
      'Nombre de usuario del panel (opcional)';

  @override
  String get dashboard_behind_proxy => 'Panel detrás de un proxy';

  @override
  String get dashboard_path_prefix => 'Prefijo de ruta del panel';

  @override
  String delegated_task(Object goal) {
    return 'Tarea delegada: $goal';
  }

  @override
  String get delete => 'Eliminar';

  @override
  String delete_2(Object name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '¿Eliminar «$title» del historial remoto de Hermes? Esta acción no se puede deshacer.';
  }

  @override
  String get delete_cron_job => 'Eliminar tarea de Cron';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Eliminar las conexiones que no estén en la copia de seguridad.';

  @override
  String delete_failed(Object error) {
    return 'Error al eliminar: $error';
  }

  @override
  String get delete_project => 'Eliminar proyecto';

  @override
  String get delete_session => '¿Eliminar la sesión?';

  @override
  String delete_3(Object projectName) {
    return '¿Eliminar $projectName?';
  }

  @override
  String deleted(Object name) {
    return 'Se eliminó «$name»';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'La entrega es incierta; se está recuperando sin reenviar…';

  @override
  String get desktop_gateway_url_optional =>
      'URL del Desktop Gateway (opcional)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'Desktop Gateway no está configurado para esta conexión.';

  @override
  String get desktop_app => 'Aplicación de escritorio';

  @override
  String get developer_tool_calls =>
      'Llamadas a herramientas del desarrollador';

  @override
  String get discord_chats => 'Chats de Discord';

  @override
  String get dismiss => 'Descartar';

  @override
  String get do_not_run_this_command => 'No ejecutes este comando.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Documentos, archivos comprimidos, audio, vídeo o datos';

  @override
  String get download => 'Descargar';

  @override
  String download_failed(Object error) {
    return 'Error de descarga: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Datos duraderos que Hermes guarda sobre ti';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Trabajo duradero dentro de uno de tus proyectos, compartido con Desktop.';

  @override
  String get edit => 'Editar';

  @override
  String get edit_connection => 'Editar conexión';

  @override
  String get edit_cron_job => 'Editar tarea de Cron';

  @override
  String get edit_gateway_connection => 'Editar conexión de Gateway';

  @override
  String get edit_and_resend => 'Editar y reenviar';

  @override
  String get enable_notifications => 'Activar notificaciones';

  @override
  String get enable_notifications_description =>
      'Si lo desactivas, se desactivan todas las notificaciones siguientes.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Habilita los archivos adjuntos a través del Gateway remoto de Desktop.';

  @override
  String get enter_a_name => 'Escribe un nombre';

  @override
  String get enter_a_passphrase => 'Escribe una frase de contraseña.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Escribe la frase de contraseña de esta copia de seguridad.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Todas las conversaciones ya están asignadas a un proyecto.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Todo lo que aún no es nativo, en el panel web autenticado';

  @override
  String get explain_the_attached_content_clearly =>
      'Explica claramente el contenido adjunto.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Explica claramente este contenido:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Las opciones explícitas ajustan el tamaño de texto de accesibilidad de Android; «Sistema» lo deja sin cambios.';

  @override
  String get export_label => 'Exportar';

  @override
  String get export_share => 'Exportar / compartir';

  @override
  String get external_api_clients => 'Clientes externos de la API';

  @override
  String get extra_high => 'Muy alto';

  @override
  String get extract_tasks => 'Extraer tareas';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extrae del contenido adjunto las decisiones, los plazos, los responsables y las tareas accionables.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extrae de este contenido las decisiones, los plazos, los responsables y las tareas accionables:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'No se pudo agregar la tarea: $error';
  }

  @override
  String get failed_to_load_cron_jobs =>
      'No se pudieron cargar las tareas de Cron';

  @override
  String get failed_to_load_memory => 'No se pudo cargar la memoria';

  @override
  String get failed_to_load_messages => 'No se pudieron cargar los mensajes';

  @override
  String get failed_to_load_settings => 'No se pudieron cargar los ajustes';

  @override
  String get failed_to_load_skills => 'No se pudieron cargar las habilidades';

  @override
  String failed_to_update_job(Object error) {
    return 'No se pudo actualizar la tarea: $error';
  }

  @override
  String failed(Object error) {
    return 'Error: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Archivo adjuntado; el registro en el catálogo de documentos está pendiente.';

  @override
  String get file_reference_added_to_chat =>
      'Referencia de archivo agregada al chat';

  @override
  String get files => 'Archivos';

  @override
  String get fill_from_document => 'Rellenar desde el documento';

  @override
  String get folder_is_empty => 'La carpeta está vacía';

  @override
  String get folders => 'Carpetas';

  @override
  String get full_text => 'Texto completo';

  @override
  String get gateway_api_access => 'Acceso a la API del Gateway';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Gateway conectado, pero no se pudo alcanzar o autenticar el panel. Revisa los detalles del panel o bórralos para omitirlo.';

  @override
  String get gateway_path_prefix => 'Prefijo de ruta del Gateway';

  @override
  String get go_to_end => 'Ir al final';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent para Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes no pudo aceptar la respuesta. Inténtalo de nuevo.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes no pudo cargar tus conexiones guardadas';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes no aceptó la respuesta. Inténtalo de nuevo.';

  @override
  String get hermes_is_responding => 'Hermes está respondiendo…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes está esperando tu entrada…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes mantiene activo el escalado de texto de accesibilidad de Android.';

  @override
  String get hermes_needs_your_input => 'Hermes necesita tu entrada';

  @override
  String get hermes_profile_optional => 'Perfil de Hermes (opcional)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'El perfil de Hermes debe ser un nombre de perfil simple como «sol», no una ruta.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'La recuperación de Hermes no está disponible: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes detuvo la recuperación de forma segura. No se reenvió ningún prompt.';

  @override
  String get hide_passphrase => 'Ocultar frase de contraseña';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'El inicio necesita tus chats recientes para saber qué merece tu atención. Comprueba que el Gateway sea accesible y vuelve a intentarlo.';

  @override
  String get host => 'Host';

  @override
  String get image_selection_was_interrupted_try_again =>
      'La selección de imagen se interrumpió. Inténtalo de nuevo.';

  @override
  String get import_label => 'Importar';

  @override
  String get inbox => 'Bandeja de entrada';

  @override
  String get inbox_is_clear => 'La bandeja de entrada está vacía';

  @override
  String get input_needed => 'Se necesita tu respuesta';

  @override
  String get input_needed_description =>
      'Hermes hizo una pregunta o necesita una contraseña o secreto.';

  @override
  String get insert_a_remote_file_reference =>
      'Insertar una referencia remota a @file';

  @override
  String get invalid_port_number => 'Número de puerto no válido.';

  @override
  String get job_paused => 'Tarea en pausa';

  @override
  String get job_resumed => 'Tarea reanudada';

  @override
  String get job_triggered => 'Tarea activada';

  @override
  String get label => 'Etiqueta';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Última actividad $day/$month/$year';
  }

  @override
  String last(Object lastRun) {
    return 'Última: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Déjalo en blanco para usar el valor predeterminado (8642; 443 con https)';

  @override
  String get leave_blank_for_default_9119 =>
      'Déjalo en blanco para usar el valor predeterminado (9119)';

  @override
  String get light => 'Claro';

  @override
  String listening(Object elapsed) {
    return 'Escuchando • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Escuchando, tiempo transcurrido: $elapsed';
  }

  @override
  String get load_more => 'Cargar más…';

  @override
  String get loading => 'Cargando';

  @override
  String get location => 'Ubicación';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Asegúrate de que el servidor de la API del Gateway esté en ejecución\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Coincide con $name · $assigned';
  }

  @override
  String get memory => 'Memoria';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'Las entradas de memoria son datos entre sesiones que el agente recuerda.\nSe configuran en ~/.hermes/config.yaml';

  @override
  String get merge => 'Combinar';

  @override
  String get message => 'Mensaje';

  @override
  String get message_hermes => 'Enviar un mensaje a Hermes…';

  @override
  String get composer_tap_to_type => 'Toca para escribir…';

  @override
  String get message_actions => 'Acciones del mensaje';

  @override
  String get message_copied => 'Mensaje copiado';

  @override
  String get migrating => 'Migrando…';

  @override
  String get migration_complete => 'Migración completada';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'La migración falló. Los espacios locales no se modificaron.';

  @override
  String get migration_incomplete => 'Migración incompleta';

  @override
  String get migration_preview => 'Vista previa de la migración';

  @override
  String get model => 'Modelo';

  @override
  String get model_and_thinking_for_this_chat =>
      'Modelo y razonamiento para este chat';

  @override
  String model_was_not_changed(Object error) {
    return 'El modelo no cambió: $error';
  }

  @override
  String get move_attachment_next => 'Mover el adjunto al siguiente';

  @override
  String get move_attachment_previous => 'Mover el adjunto al anterior';

  @override
  String get move_chat => 'Mover chat';

  @override
  String get move_conversation => 'Mover conversación';

  @override
  String get move_to_project => 'Mover a un proyecto';

  @override
  String get move_to_space => 'Mover a un espacio';

  @override
  String get moved_to_a_project => 'Movido a un proyecto';

  @override
  String moved_to(Object label) {
    return 'Movido a $label';
  }

  @override
  String get name => 'Nombre';

  @override
  String get name_prompt_and_schedule_are_required =>
      'El nombre, el prompt y la programación son obligatorios';

  @override
  String get nav_activity => 'Actividad';

  @override
  String get nav_projects => 'Proyectos';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Requiere un contrato de archivado con corrección de errores en el Gateway de Hermes.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Requiere un panel de Hermes accesible. Comprueba el host, el puerto y las credenciales de esta conexión.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Requiere un índice de recursos autoritativo del servidor en el Gateway de Hermes.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Requiere contratos de orden de fijados, mutación por lotes y deshacer en el Gateway de Hermes.';

  @override
  String get needs_you => 'Te necesita';

  @override
  String get new_label => 'Nuevo';

  @override
  String get new_chat => 'Nuevo chat';

  @override
  String get new_chat_2 => 'Nuevo chat';

  @override
  String new_chat_3(Object projectName) {
    return 'Nuevo chat · $projectName';
  }

  @override
  String get new_project => 'Nuevo proyecto';

  @override
  String get new_space => 'Nuevo espacio';

  @override
  String next(Object nextRun) {
    return 'Próxima: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx inyecta la autenticación; la aplicación envía solicitudes limpias';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'No se encontraron voces de TTS.\nInstala Google Text-to-Speech y descarga los datos de voz.';

  @override
  String get no_active_projects_on_this_gateway =>
      'No hay proyectos activos en este Gateway';

  @override
  String get no_activity_yet => 'Aún no hay actividad';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Ningún chat está bloqueado, en ejecución o esperando reanudarse. Inicia uno nuevo cuando quieras.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Ningún chat de este proyecto coincide con «$searchQuery».';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'Aún no hay chats en este espacio. Toca + para iniciar uno.';

  @override
  String get no_chats_yet => 'Aún no hay chats';

  @override
  String get no_connections => 'Sin conexiones';

  @override
  String get no_conversation_matches_this_view =>
      'Ninguna conversación coincide con esta vista.';

  @override
  String get no_cron_jobs => 'No hay tareas de Cron';

  @override
  String get no_folders_yet => 'Aún no hay carpetas';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'No se encontraron espacios locales para esta conexión, así que los proyectos ya son la única forma de organización en uso.';

  @override
  String get no_matches => 'Sin coincidencias';

  @override
  String get no_memory_entries => 'No hay entradas de memoria';

  @override
  String get no_message_content_matches =>
      'No hay coincidencias en el contenido de los mensajes';

  @override
  String get no_new_messages => 'No hay mensajes nuevos';

  @override
  String get no_projects_yet => 'Aún no hay proyectos';

  @override
  String get no_runs_yet => 'Aún no hay ejecuciones.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Ningún proyecto del servidor coincide con este nombre · $assigned';
  }

  @override
  String get no_sessions_yet => 'Aún no hay sesiones';

  @override
  String get no_skills_found => 'No se encontraron habilidades';

  @override
  String get no_spaces_on_this_device => 'No hay espacios en este dispositivo';

  @override
  String get no_text_shared => 'No se compartió texto';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Ningún turno está bloqueado, en curso o finalizado recientemente. El trabajo que inicies aparecerá aquí.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Ningún turno necesita tu entrada ni ha fallado.';

  @override
  String get no_unassigned_chats => 'No hay chats sin asignar.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'Nada cambió en los últimos siete días.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Todavía no se ha movido nada; esto es solo lo que haría una migración.';

  @override
  String get nothing_here => 'No hay nada aquí';

  @override
  String get nothing_is_running => 'No hay nada en ejecución';

  @override
  String get nothing_needs_you => 'Nada te necesita';

  @override
  String get nothing_to_migrate => 'Nada que migrar';

  @override
  String get notifications => 'Notificaciones';

  @override
  String get notifications_permission_denied =>
      'Las notificaciones están bloqueadas por el sistema. Actívalas para esta app en los ajustes de Android.';

  @override
  String get off_no_thinking => 'Desactivado (sin razonamiento)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Sin conexión: se muestra la última actividad conocida.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Sin conexión: se muestran los últimos chats conocidos';

  @override
  String get offline_showing_the_last_known_projects =>
      'Sin conexión: se muestran los últimos proyectos conocidos.';

  @override
  String get on_this_device => 'En este dispositivo';

  @override
  String get on_device => 'En el dispositivo';

  @override
  String get open_inbox => 'Abrir bandeja de entrada';

  @override
  String open_inbox_2(Object count) {
    return 'Abrir bandeja de entrada ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Abrir el panel de Hermes';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Opcional. Para las pestañas Memoria/Cron/Habilidades/Ajustes. Déjalo en blanco para usar el puerto predeterminado del panel (9119) sin inicio de sesión.';

  @override
  String get organization => 'Organización';

  @override
  String get other_answer => 'Otra respuesta';

  @override
  String get overview => 'Resumen';

  @override
  String get passphrase => 'Frase de contraseña';

  @override
  String get password_optional => 'Contraseña (opcional)';

  @override
  String get phone_or_tablet => 'Teléfono o tableta';

  @override
  String get pin_batch_and_undo => 'Fijar, por lotes y deshacer';

  @override
  String get plugin_notifications => 'Notificaciones de complementos';

  @override
  String get plugin_notifications_description =>
      'La puerta de enlace envió un aviso mientras la app estaba en segundo plano.';

  @override
  String get port => 'Puerto';

  @override
  String get preparing_attachments => 'Preparando adjuntos…';

  @override
  String get preview_truncated => 'Vista previa truncada';

  @override
  String get preview_unavailable => 'Vista previa no disponible';

  @override
  String get profile => 'Perfil';

  @override
  String get profile_default_model => 'Modelo predeterminado del perfil';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Valor predeterminado del perfil establecido en $selectedModel. Los chats con su propio modelo conservan esa anulación.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Perfil con el que chatea esta conexión cuando el panel sirve varios perfiles. Déjalo en blanco para un panel aislado por perfil.';

  @override
  String get project => 'Proyecto';

  @override
  String get project_actions => 'Acciones del proyecto';

  @override
  String get project_chat => 'Chat del proyecto';

  @override
  String get project_chats_unavailable => 'Chats del proyecto no disponibles';

  @override
  String get projects => 'Proyectos';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Los proyectos agrupan chats, archivos y actividad relacionados, y se mantienen sincronizados con Hermes en tu computadora.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Los proyectos necesitan una conexión con Desktop Gateway. Agrega la URL del Desktop Gateway a esta conexión para organizar chats en todos tus dispositivos.';

  @override
  String get projects_unavailable => 'Proyectos no disponibles';

  @override
  String get projects_activity_new_navigation =>
      'Proyectos, Actividad: nueva navegación';

  @override
  String get promote_to_project => 'Promover a proyecto';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Protege esta copia de seguridad';

  @override
  String get provider => 'Proveedor';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'El proxy inyecta la autenticación; la aplicación envía solicitudes limpias';

  @override
  String get quick_chat => 'Chat rápido';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Los chats rápidos aparecen aquí después de su período de retención.';

  @override
  String get read_aloud => 'Leer en voz alta';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'Leer en voz alta no está disponible en este dispositivo';

  @override
  String get reading_response_aloud => 'Leyendo la respuesta en voz alta';

  @override
  String get ready_to_upload => 'Listo para subir';

  @override
  String get reasoning => 'Razonamiento';

  @override
  String get recently_completed => 'Completado recientemente';

  @override
  String get recently_active => 'Actividad reciente';

  @override
  String get recovering_hermes => 'Recuperando Hermes…';

  @override
  String get refresh => 'Actualizar';

  @override
  String get regenerate_response => 'Regenerar respuesta';

  @override
  String get remove_attachment => 'Quitar adjunto';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get rename_chat => 'Cambiar nombre del chat';

  @override
  String get rename_project => 'Cambiar nombre del proyecto';

  @override
  String get rename_space => 'Cambiar nombre del espacio';

  @override
  String rename_2(Object projectName) {
    return 'Cambiar nombre de $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Cambiar nombre de $name';
  }

  @override
  String get replace => 'Reemplazar';

  @override
  String get repositories => 'Repositorios';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Investiga el contenido adjunto, verifica las afirmaciones importantes y cita las fuentes.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Investiga este contenido, verifica las afirmaciones importantes y cita las fuentes:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Error al restablecer: $retryError. Es posible que haya que reinstalar el almacenamiento seguro.';
  }

  @override
  String get reset_saved_connections => 'Restablecer conexiones guardadas';

  @override
  String get responding => 'Respondiendo…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Respuesta cerrada localmente; error al detener el Gateway: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Respuesta cerrada localmente; no se encontró ningún turno activo del Gateway.';

  @override
  String get response_complete => 'Respuesta completada';

  @override
  String get response_complete_description =>
      'Un turno se completó mientras la app estaba en segundo plano.';

  @override
  String get response_ready => 'Respuesta lista';

  @override
  String get response_stopped => 'Respuesta detenida.';

  @override
  String get restore => 'Restaurar';

  @override
  String get restore_configuration => 'Restaurar configuración';

  @override
  String get restore_project => 'Restaurar proyecto';

  @override
  String get retry => 'Reintentar';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Error al reintentar $name. El borrador y el prompt se conservaron.';
  }

  @override
  String get retry_upload => 'Reintentar subida';

  @override
  String retrying(Object name) {
    return 'Reintentando $name…';
  }

  @override
  String get review_local_spaces => 'Revisar espacios locales';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Revisar o promover chats rápidos que superaron su período de retención';

  @override
  String get review_the_attached_content => 'Revisa el contenido adjunto.';

  @override
  String get run_only_this_command => 'Ejecuta solo este comando.';

  @override
  String get running_now => 'En ejecución';

  @override
  String get save => 'Guardar';

  @override
  String get save_changes => 'Guardar cambios';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Guarda una regla permanente en la configuración de Hermes.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Guarda los datos duraderos del contenido adjunto en la memoria y confirma qué se conservó.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Guarda los datos duraderos de este contenido en la memoria y confirma qué se conservó:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Guarda tus conexiones y ajustes en un archivo cifrado y restáuralos tras reinstalar o en otro dispositivo.';

  @override
  String save_2(Object filename) {
    return 'Guardar $filename';
  }

  @override
  String get schedule => 'Programación';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Tareas programadas y sus últimas ejecuciones';

  @override
  String get scheduled_tasks => 'Tareas programadas';

  @override
  String get script_only_no_agent => 'Solo script (sin agente)';

  @override
  String get scroll_horizontally => 'Desplazar horizontalmente';

  @override
  String get search_all_chats => 'Buscar en todos los chats';

  @override
  String get search_all_message_content =>
      'Buscar en todo el contenido de los mensajes';

  @override
  String get search_chats => 'Buscar chats';

  @override
  String get search_conversations => 'Buscar conversaciones';

  @override
  String get search_loaded_chats => 'Buscar en los chats cargados';

  @override
  String get search_mode => 'Modo de búsqueda';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Selecciona una opción o escribe otra respuesta.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Selecciona una o más opciones y continúa.';

  @override
  String get select_text => 'Seleccionar texto';

  @override
  String get send => 'Enviar';

  @override
  String send_failed(Object error) {
    return 'Error de envío: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Enviado — esperando la confirmación de Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Enviado — Hermes sigue trabajando. La respuesta aparecerá aquí cuando termine.';

  @override
  String get send_message => 'Enviar mensaje';

  @override
  String get send_test_notification => 'Enviar notificación de prueba';

  @override
  String get session_sources => 'Fuentes de sesiones';

  @override
  String get session_deleted_from_remote_hermes =>
      'Sesión eliminada del Hermes remoto.';

  @override
  String session_search_failed(Object error) {
    return 'Error en la búsqueda de sesiones: $error';
  }

  @override
  String get set_profile_default => 'Establecer como predeterminado del perfil';

  @override
  String get settings => 'Ajustes';

  @override
  String get share_to_hermes => 'Compartir con Hermes';

  @override
  String get show_passphrase => 'Mostrar frase de contraseña';

  @override
  String get show_message_metadata_description =>
      'Para depuración: muestra los campos almacenados de cada mensaje';

  @override
  String get signal_messages => 'Mensajes de Signal';

  @override
  String get skills => 'Habilidades';

  @override
  String skills_2(Object count) {
    return 'Habilidades ($count)';
  }

  @override
  String get skills_and_tools => 'Habilidades y herramientas';

  @override
  String get skip => 'Omitir';

  @override
  String get slack_chats => 'Chats de Slack';

  @override
  String source(Object source) {
    return 'Origen: $source';
  }

  @override
  String get space_actions => 'Acciones del espacio';

  @override
  String get spaces => 'Espacios';

  @override
  String get speak_to_hermes => 'Habla con Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'El reconocimiento de voz no está disponible';

  @override
  String get spoken_replies => 'Respuestas habladas';

  @override
  String get spoken_replies_off => 'Respuestas habladas desactivadas';

  @override
  String get spoken_replies_on => 'Respuestas habladas activadas';

  @override
  String get stalled_no_update_from_hermes =>
      'Estancado: sin actualizaciones de Hermes';

  @override
  String get start_something_new => 'Empezar algo nuevo';

  @override
  String get start_voice_input => 'Iniciar entrada de voz';

  @override
  String get starting_hermes => 'Iniciando Hermes…';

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
    return 'Revisión $n';
  }

  @override
  String get design_artifact_superseded => 'Sustituida';

  @override
  String get design_artifact_latest => 'Más reciente';

  @override
  String get design_artifact_current => 'Mostrada';

  @override
  String get design_artifact_revisions => 'Revisiones';

  @override
  String get design_artifact_open_full_view => 'Abrir en vista completa';

  @override
  String design_artifact_based_on(int n) {
    return 'Basada en la revisión $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, revisión $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, revisión $n, sustituida';
  }

  @override
  String get full_view_reply => 'Respuesta';

  @override
  String get still_loading_your_projects => 'Todavía cargando tus proyectos.';

  @override
  String get stop => 'Detener';

  @override
  String get stop_response => 'Detener respuesta';

  @override
  String get stop_voice_input => 'Detener entrada de voz';

  @override
  String get submitted_waiting_for_hermes => 'Enviado, esperando a Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Sugerir proyectos y aprender de tus correcciones';

  @override
  String get summarize_the_attached_content => 'Resume el contenido adjunto.';

  @override
  String summarize_this_content(Object text) {
    return 'Resume este contenido:\n\n$text';
  }

  @override
  String get switch_profile => 'Cambiar de perfil';

  @override
  String get system => 'Sistema';

  @override
  String get take_photo => 'Tomar foto';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Toca + para agregar un Gateway de Hermes remoto\n(servidor de API, puerto 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Toca el botón + para iniciar un chat nuevo';

  @override
  String get telegram_messages => 'Mensajes de Telegram';

  @override
  String get terminal_sessions => 'Sesiones de terminal';

  @override
  String get test_notification_body =>
      'Si ves esto, las notificaciones funcionan correctamente.';

  @override
  String get test_notification_sent => 'Notificación de prueba enviada.';

  @override
  String get test_notification_title => 'Prueba de notificaciones de Hermes';

  @override
  String get test_notification_unsupported =>
      'No se pudo enviar la notificación; comprueba que el sistema permita notificaciones.';

  @override
  String get text_size => 'Tamaño del texto';

  @override
  String get text_size_preview => 'Vista previa del tamaño del texto';

  @override
  String text_size_2(Object label) {
    return 'Tamaño del texto: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'No se pudo almacenar la clave de API de forma segura.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'El proyecto pasará a «Archivado». Sus chats y archivos se conservarán intactos y podrás restaurarlo cuando quieras.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'El proyecto pasará a «Archivado». Sus chats y archivos se conservarán intactos y podrás restaurarlo más adelante.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'El perfil activo no devolvió ningún modelo seleccionable.';

  @override
  String get the_backup_could_not_be_exported =>
      'No se pudo exportar la copia de seguridad.';

  @override
  String get the_backup_could_not_be_restored =>
      'No se pudo restaurar la copia de seguridad.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'No se pudo eliminar la conexión de forma segura.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'No se pudo almacenar la conexión de forma segura.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'No se pudieron almacenar las credenciales del panel de forma segura.';

  @override
  String get the_detached_reply_failed => 'La respuesta desacoplada falló.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'La respuesta desacoplada falló: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'El archivo contiene tus claves de API y la contraseña del panel, por lo que está cifrado. Sin esta frase de contraseña no se puede restaurar la copia de seguridad.';

  @override
  String get the_last_turn_failed => 'El último turno falló';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'El almacén local de conexiones parece dañado ($errorType). Puedes restablecer las conexiones guardadas y empezar de cero. Los chats de tu Gateway no se ven afectados.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'El modelo solo reescribe tu pregunta como una consulta breve de texto completo. Hermes usa las credenciales del proveedor ya configuradas en el host.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'El servidor aún no ha informado carpetas para este proyecto. Archivos globales sigue disponible en Más.';

  @override
  String get the_turn_failed => 'El turno falló';

  @override
  String get the_two_passphrases_do_not_match =>
      'Las dos frases de contraseña no coinciden.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'El valor se envía directamente al Gateway de Hermes activo y esta aplicación de Android no lo guarda.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'No hay archivos visibles en esta carpeta del servidor.';

  @override
  String get thinking_effort => 'Esfuerzo de razonamiento';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Este Gateway de Hermes aún no admite abrir proyectos. Actualiza Hermes en el servidor para explorar un proyecto desde el teléfono.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Este Gateway de Hermes es anterior a los proyectos del servidor, por lo que los chats se agrupan solo en este dispositivo. Actualiza Hermes para compartir los mismos proyectos entre tus dispositivos.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Este proyecto necesita una carpeta antes de iniciar un chat en él. Agrega una carpeta e inténtalo de nuevo.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'Este chat aún no tiene mensajes disponibles en la sesión de Desktop.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Esto crea una regla permanente en Hermes. Revisa el comando completo antes de confirmar.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Este Gateway aún no aloja proyectos. Actualiza el Gateway para organizar chats en todos tus dispositivos.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Esto elimina el proyecto de forma permanente. Los chats no se eliminarán; volverán a «Sin asignar».';

  @override
  String get legacy_notice_live_only =>
      'Las respuestas no se reanudan en segundo plano';

  @override
  String get this_week => 'Esta semana';

  @override
  String get titles_previews_and_models => 'Títulos, vistas previas y modelos';

  @override
  String get trigger_now => 'Ejecutar ahora';

  @override
  String get turn_completed => 'Turno completado';

  @override
  String get turn_failed => 'Turno fallido';

  @override
  String get turn_failed_description =>
      'Un turno en segundo plano terminó con un error.';

  @override
  String get turn_recovery_failed => 'Error en la recuperación del turno';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'No se pudo preparar este archivo. Prueba con otro.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'No se pudo preparar esta imagen. Prueba con otra.';

  @override
  String unable_to_prepare(Object name) {
    return 'No se pudo preparar $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'No se pudo leer la imagen seleccionada. La selección se conservó.';

  @override
  String get unassigned => 'Sin asignar';

  @override
  String get unassigned_chats => 'Chats sin asignar';

  @override
  String get untitled_chat => 'Chat sin título';

  @override
  String get untitled_session => 'Sesión sin título';

  @override
  String get update_api_key => 'Actualizar clave de API';

  @override
  String get upload_failed => 'Error de subida';

  @override
  String get upload_failed_tap_retry =>
      'Error de subida • toca para reintentar';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Subiendo $index/$total: $name';
  }

  @override
  String get use_as_is => 'Usar tal cual';

  @override
  String get use_at_least_8_characters => 'Usa al menos 8 caracteres.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Úsalo para tareas de Cron respaldadas por scripts.';

  @override
  String get use_on_device => 'Usar en el dispositivo';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Usa el contenido adjunto para identificar y rellenar los campos relevantes del documento o formulario. Pregunta antes de enviar cualquier cosa.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Usa este contenido para identificar y rellenar los campos relevantes del documento o formulario. Pregunta antes de enviar cualquier cosa:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Se usa para prefijos de rutas alojadas y para las pestañas Ajustes, Memoria, Habilidades y Cron. Deja el usuario y la contraseña en blanco para un panel abierto, o activa el modo de proxy cuando tu proxy inverso inyecte la autenticación del panel.';

  @override
  String get username_optional => 'Nombre de usuario (opcional)';

  @override
  String using(Object displayName) {
    return 'Usando $displayName…';
  }

  @override
  String get show_message_metadata => 'Mostrar metadatos de mensajes';

  @override
  String get voice => 'Voz';

  @override
  String voice_setup_failed(Object error) {
    return 'Error al configurar la voz: $error';
  }

  @override
  String get waiting_for_your_input => 'Esperando tu entrada';

  @override
  String get what_hermes_knows_how_to_do => 'Lo que Hermes sabe hacer';

  @override
  String get what_should_the_agent_do => '¿Qué debe hacer el agente?';

  @override
  String get whatsapp_messages => 'Mensajes de WhatsApp';

  @override
  String get which_project => '¿Qué proyecto?';

  @override
  String get workspace => 'Espacio de trabajo';

  @override
  String get wrap_lines => 'Ajustar líneas';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Puedes adjuntar hasta $maxRemoteAttachmentDrafts elementos.';
  }

  @override
  String get your_answer => 'Tu respuesta';

  @override
  String get e_g_dashboard => 'p. ej., /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'p. ej., /dashboard (ruta del proxy antes de /api/)';

  @override
  String get e_g_profile_peter => 'p. ej., /profile/peter';

  @override
  String get e_g_sol => 'p. ej., sol';

  @override
  String get e_g_0_9_or_every_2h => 'p. ej., 0 9 * * * o every 2h';

  @override
  String get e_g_daily_backup => 'p. ej., copia diaria';

  @override
  String downloaded(Object filename) {
    return '$filename descargado';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z o hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      'p. ej., /profile/peter (ruta del proxy antes de /api/ y /v1/)';

  @override
  String and_more(Object count) {
    return 'y $count más';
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
    return '$chats · solo en este dispositivo';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espacios',
      one: '$count espacio',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'no se necesitan proyectos nuevos';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyectos por crear',
      one: '$count proyecto por crear',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions chats migrados · $createdProjects proyectos creados';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions chats permanecieron en espacios locales y se pueden reintentar sin riesgo.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Recomendado: pequeño y económico';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count mensajes • $model • $time';
  }

  @override
  String get this_chat => 'este chat';

  @override
  String get profile_default => 'predeterminado del perfil';

  @override
  String minutes_ago(Object count) {
    return 'hace $count min';
  }

  @override
  String hours_ago(Object count) {
    return 'hace $count h';
  }

  @override
  String days_ago(Object count) {
    return 'hace $count d';
  }

  @override
  String get now_label => 'ahora';

  @override
  String get latest_label => 'Último';

  @override
  String get new_activity_label => 'Nueva actividad';

  @override
  String new_count_indicator(Object count) {
    return '$count nuevos';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes nuevos',
      one: '$count mensaje nuevo',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count tarea(s) delegada(s) completada(s)';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count tarea(s) delegada(s) activa(s)';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Tú';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Acción';

  @override
  String get destination_label => 'Destino';

  @override
  String get preview_label => 'Vista previa';

  @override
  String get share_action_summarize => 'Resumir';

  @override
  String get share_action_explain => 'Explicar';

  @override
  String get share_action_research => 'Investigar';

  @override
  String get share_action_remember => 'Recordar';

  @override
  String get text_size_small => 'Pequeño';

  @override
  String get text_size_default => 'Predeterminado';

  @override
  String get text_size_large => 'Grande';

  @override
  String get text_size_extra_large => 'Muy grande';

  @override
  String get text_size_use_system_description =>
      'Usar exactamente el tamaño de texto de accesibilidad de Android.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent% del tamaño de texto de Android.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count archivo(s) omitido(s): límite, tamaño, ilegible o nombre de archivo sensible.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort ahora se aplican solo a este chat.';
  }

  @override
  String get reasoning_minimal => 'Mínimo';

  @override
  String get reasoning_low => 'Bajo';

  @override
  String get reasoning_medium => 'Medio';

  @override
  String get reasoning_high => 'Alto';

  @override
  String get reasoning_max => 'Máximo';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'En ejecución';

  @override
  String get status_failed => 'Fallido';

  @override
  String get status_done => 'Listo';

  @override
  String get status_idle => 'Inactivo';

  @override
  String get upload_status_uploading => 'Subiendo';

  @override
  String get upload_status_uploaded => 'Subido';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos',
      one: '$count adjunto',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'crear';

  @override
  String get action_rename => 'cambiar el nombre de';

  @override
  String get action_archive => 'archivar';

  @override
  String get action_restore => 'restaurar';

  @override
  String get action_delete => 'eliminar';

  @override
  String get migrate => 'Migrar';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chats asignados',
      one: '$count chat asignado',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Hoy';

  @override
  String get date_yesterday => 'Ayer';

  @override
  String get date_earlier => 'Anterior';

  @override
  String get nav_home => 'Inicio';

  @override
  String get nav_more => 'Más';

  @override
  String get status_completed => 'Completado';

  @override
  String get filter_all => 'Todos';

  @override
  String get filter_recent => 'Recientes';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Clave: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nmediante `$provider`';
  }

  @override
  String get deny => 'Denegar';

  @override
  String get connect => 'Conectar';

  @override
  String get appearance => 'Apariencia';

  @override
  String get connection_section => 'Conexión';

  @override
  String get about => 'Acerca de';

  @override
  String version_label(Object version) {
    return 'Versión $version';
  }

  @override
  String get matched => 'Coincidencia';

  @override
  String get search => 'Buscar';

  @override
  String get on => 'Activado';

  @override
  String get off => 'Desactivado';

  @override
  String get reasoning_off => 'Desactivado';

  @override
  String get hermes_response_ready => 'Respuesta de Hermes lista';

  @override
  String get admin_password_needed =>
      'Se necesita la contraseña de administrador';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes necesita una contraseña de sudo para el comando de terminal pendiente.';

  @override
  String get sudo_password => 'Contraseña de sudo';

  @override
  String get secret_needed => 'Se necesita un secreto';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes necesita un secreto para la habilidad pendiente.';

  @override
  String get secret_value => 'Valor del secreto';

  @override
  String get attached_file => 'Archivo adjunto';

  @override
  String get pin_on_this_device => 'Fijar en este dispositivo';

  @override
  String get unpin_on_this_device => 'Dejar de fijar en este dispositivo';

  @override
  String get pinned_on_this_device => 'Fijados en este dispositivo';

  @override
  String get could_not_save_chat_pin =>
      'No se pudo guardar el chat fijado en este dispositivo';

  @override
  String get update_available => 'Actualización disponible';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'Hay una compilación más reciente de Hermes Android en GitHub.';

  @override
  String get release_notes => 'Notas de la versión';

  @override
  String get view_release => 'Ver la versión';

  @override
  String get skip_this_version => 'Omitir esta versión';

  @override
  String get later => 'Más tarde';

  @override
  String get check_for_updates => 'Buscar actualizaciones';

  @override
  String get check_for_updates_on_launch => 'Buscar actualizaciones al iniciar';

  @override
  String get you_re_on_the_latest_version => 'Ya tienes la última versión.';

  @override
  String get couldn_t_check_for_updates =>
      'No se pudieron buscar actualizaciones.';

  @override
  String get chat_density => 'Densidad del chat';

  @override
  String chat_density_2(Object label) {
    return 'Densidad del chat: $label';
  }

  @override
  String get chat_density_comfortable => 'Cómoda';

  @override
  String get chat_density_compact => 'Compacta';

  @override
  String get chat_density_comfortable_description =>
      'Burbujas más amplias con una etiqueta de remitente sobre cada mensaje.';

  @override
  String get chat_density_compact_description =>
      'Burbujas más ajustadas y sin etiqueta para que quepan más mensajes en pantalla.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'Compacta quita las etiquetas «You» y «Hermes» y reduce el relleno, el espaciado y los márgenes laterales de las burbujas.';

  @override
  String get material_you_fork_build => 'Fork Material You';

  @override
  String get fork_repository_on_github => 'Fork en GitHub';

  @override
  String get upstream_project => 'Proyecto original';

  @override
  String get color_label => 'Color';

  @override
  String get color_wallpaper => 'Fondo';

  @override
  String get color_hermes_gold => 'Oro Hermes';

  @override
  String get color_blue => 'Azul';

  @override
  String get color_green => 'Verde';

  @override
  String get color_purple => 'Morado';

  @override
  String get color_pink => 'Rosa';

  @override
  String get color_wallpaper_description => 'Se adapta a tu fondo de pantalla';

  @override
  String get color_wallpaper_unavailable =>
      'Los colores del fondo requieren Android 12 o posterior';

  @override
  String get pure_black => 'Negro puro';

  @override
  String get pure_black_description => 'Usa un fondo negro en el tema oscuro';

  @override
  String search_connection(String label) {
    return 'Buscar en $label';
  }

  @override
  String get more_approval_options => 'Más formas de permitir';

  @override
  String get appearance_summary =>
      'Tema, color, tamaño del texto y densidad del chat';

  @override
  String get theme_label => 'Tema';

  @override
  String get text_and_chats => 'Texto y chats';

  @override
  String get appearance_preview_question => '¿Cómo se verán las respuestas?';

  @override
  String get appearance_preview_answer =>
      'Así: tus colores, tu tamaño de texto.';

  @override
  String get chat_icons => 'Iconos de chat';

  @override
  String get chat_icons_letter => 'Letra';

  @override
  String get chat_icons_on_device => 'En el dispositivo';

  @override
  String get chat_icons_by_hermes => 'Por Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'La primera letra del título del chat, con la misma forma para todos.';

  @override
  String get chat_icons_on_device_blurb =>
      'Un icono elegido según el título del chat en este teléfono. Instantáneo y privado, pero solo conoce temas comunes.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes lee cada título y elige un icono del conjunto Material. Un chat nuevo muestra el icono del dispositivo hasta que Hermes responde.';

  @override
  String get chat_icons_mixed_shapes => 'Formas variadas';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Cada chat conserva una forma elegida al azar';

  @override
  String get chat_icons_relabel => 'Volver a etiquetar todos los chats';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled etiquetados por Hermes · $waiting pendientes';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Solo se envían los títulos, por lotes, a un chat oculto en $connection. Usa el modelo predeterminado de este perfil.';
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
  String get activity_thinking => 'Pensando';

  @override
  String activity_failed_label(String summary) {
    return 'Falló: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Detenido: $summary';
  }

  @override
  String get activity_state_running => 'En curso';

  @override
  String get activity_state_completed => 'Completado';

  @override
  String get activity_state_failed => 'Fallido';

  @override
  String get activity_show_details => 'Mostrar detalles';

  @override
  String get improvement_label => 'Mejora:';

  @override
  String get activity_hide_details => 'Ocultar detalles';

  @override
  String activity_completed_in(String duration) {
    return 'Completado en $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Falló tras $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'Trabajó durante $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Completó $count pasos',
      one: 'Completó $count paso',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallos',
      one: '$count fallo',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Mostrar pasos';

  @override
  String get turn_fold_hide_steps => 'Ocultar pasos';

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
      other: 'Ejecutó $count comandos',
      one: 'Ejecutó $count comando',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leyó $count archivos',
      one: 'Leyó $count archivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editó $count archivos',
      one: 'Editó $count archivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hizo $count búsquedas',
      one: 'Hizo $count búsqueda',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usó $tool $count veces',
      one: 'Usó $tool $count vez',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Ejecuciones de comandos';

  @override
  String get activity_sheet_arguments => 'Argumentos';

  @override
  String get activity_sheet_output => 'Salida';

  @override
  String get activity_sheet_output_truncated => 'Salida truncada';

  @override
  String get activity_sheet_details => 'Detalles';

  @override
  String get thread_state_running => 'En curso';

  @override
  String get thread_state_needs_you => 'Te necesita';

  @override
  String get thread_state_done => 'Terminado';

  @override
  String get thread_state_failed => 'Falló';

  @override
  String get thread_state_stopped => 'Detenido';

  @override
  String get thread_state_queued => 'En cola';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count herramientas',
      one: '$count herramienta',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Hilo';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'En curso';

  @override
  String get kanban_status_queued => 'En cola';

  @override
  String get kanban_status_blocked => 'Bloqueada';

  @override
  String get kanban_status_review => 'En revisión';

  @override
  String get kanban_status_done => 'Hecha';

  @override
  String get kanban_read_only => 'Solo lectura aquí · sin dirigir ni detener';

  @override
  String get kanban_latest_update => 'Última actualización';

  @override
  String get kanban_why_blocked => 'Por qué está bloqueada';

  @override
  String get kanban_run_transcript => 'Transcripción de la ejecución';

  @override
  String get kanban_run_history => 'Historial de ejecuciones';

  @override
  String kanban_run_label(int number, String status) {
    return 'Ejecución $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Interrumpida';

  @override
  String get kanban_run_failed => 'Fallida';

  @override
  String get kanban_run_timed_out => 'Tiempo agotado';

  @override
  String get kanban_run_released => 'Devuelta a la cola';

  @override
  String get kanban_run_unknown => 'Estado desconocido';

  @override
  String get kanban_no_run_yet => 'Aún sin ejecución';

  @override
  String get kanban_no_run_yet_body =>
      'La tarea está en cola. La actividad aparecerá aquí cuando empiece un worker.';

  @override
  String get kanban_no_transcript =>
      'No hay transcripción disponible para esta ejecución.';

  @override
  String get kanban_transcript_failed => 'No se pudo cargar la transcripción.';

  @override
  String get threads_all => 'Todos';

  @override
  String get threads_paused_chip => 'En pausa';

  @override
  String get threads_title => 'Hilos';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used de $limit espacios en uso';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hilos activos',
      one: '$count hilo activo',
      zero: 'No hay hilos en curso',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Hilos anteriores';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminados en este chat',
      one: '$count terminado en este chat',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Detener hilo';

  @override
  String get threads_stop_all => 'Detener todos';

  @override
  String get threads_stop_all_title => '¿Detener todos los hilos?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esto interrumpe los $count hilos en curso de este chat.',
      one: 'Esto interrumpe el $count hilo en curso de este chat.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Pausar hilos nuevos';

  @override
  String get threads_resume_new => 'Reanudar hilos nuevos';

  @override
  String get threads_pause_gateway_wide =>
      'Pausa los hilos nuevos en todos los chats de esta pasarela. Los hilos en curso continúan.';

  @override
  String get threads_paused_gateway_wide =>
      'Los hilos nuevos están en pausa en todos los chats de esta pasarela.';

  @override
  String threads_action_failed(String error) {
    return 'No se pudo contactar con la pasarela: $error';
  }

  @override
  String get threads_already_finished => 'Ese hilo ya había terminado.';

  @override
  String thread_of_chat(String chat) {
    return 'Hilo de $chat';
  }

  @override
  String get thread_live => 'En vivo';

  @override
  String get thread_task_title => 'Tarea del coordinador';

  @override
  String get thread_history_unavailable =>
      'No se pudo cargar la transcripción guardada.';

  @override
  String get thread_history_partial =>
      'Los pasos anteriores no están disponibles.';

  @override
  String get thread_live_tail_truncated =>
      'Se muestra la actividad más reciente. Los pasos anteriores aparecen cuando el hilo termina.';

  @override
  String get thread_no_activity_yet => 'Aún no hay nada de este hilo.';

  @override
  String get thread_live_unavailable =>
      'El progreso en directo de este hilo no está disponible ahora. La transcripción completa aparece cuando el hilo termina.';

  @override
  String get thread_live_failed =>
      'No se pudo cargar el progreso en directo. Se volverá a intentar automáticamente.';

  @override
  String get thread_queued_waiting => 'Esperando un espacio libre';

  @override
  String thread_queue_position(int position) {
    return 'Posición $position en la cola';
  }

  @override
  String get thread_steer_hint => 'Guiar este hilo…';

  @override
  String get thread_steer_send => 'Guiar';

  @override
  String get thread_steer_sent =>
      'Indicación en cola para el siguiente paso del hilo.';

  @override
  String get thread_steer_acknowledged => 'El hilo recibió tu indicación.';

  @override
  String get thread_steer_did_not_land =>
      'El hilo terminó antes de que llegara tu indicación. El texto se conserva para que puedas enviarlo como seguimiento.';

  @override
  String get thread_steer_unsupported => 'Este hilo no acepta indicaciones.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Esta pasarela no puede guiar hilos.';

  @override
  String thread_steer_failed(String error) {
    return 'No se pudo enviar la indicación: $error';
  }

  @override
  String get thread_follow_up_hint => 'Enviar un seguimiento…';

  @override
  String get thread_follow_up_send => 'Continuar hilo';

  @override
  String get thread_continue_queued =>
      'Seguimiento en cola. Empieza cuando se libere un espacio.';

  @override
  String get thread_continue_started => 'El hilo está en curso otra vez.';

  @override
  String thread_continue_rejected(String reason) {
    return 'La pasarela rechazó el seguimiento: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'No se pudo enviar el seguimiento: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se iniciaron $count hilos',
      one: 'Se inició $count hilo',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · terminado';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · falló';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · detenido';
  }

  @override
  String get thread_report_no_summary => 'El hilo no devolvió ningún resumen.';

  @override
  String get thread_report_show_full => 'Mostrar informe completo';

  @override
  String get thread_report_show_less => 'Mostrar menos';

  @override
  String get thread_open => 'Abrir hilo';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Continuar $goal';
  }

  @override
  String get thread_continue_dialog_hint => '¿Qué debe hacer ahora?';

  @override
  String thread_update_title(String goal) {
    return '$goal · novedad';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal pregunta';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count novedades combinadas';
  }

  @override
  String get thread_reply => 'Responder';

  @override
  String get thread_let_coordinator_decide => 'Que decida el coordinador';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Responder a $goal';
  }

  @override
  String get thread_reply_hint => 'Tu respuesta';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Respondiste: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'El coordinador respondió: $answer';
  }

  @override
  String get thread_question_answered => 'Respondida.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'El coordinador respondió.';

  @override
  String get thread_question_deciding => 'Se pidió al coordinador que decida…';

  @override
  String get thread_question_expired =>
      'Caducó sin respuesta. El hilo siguió adelante.';

  @override
  String get thread_question_cancelled => 'El hilo dejó de esperar.';

  @override
  String get thread_question_closed => 'Ya no espera respuesta.';

  @override
  String thread_reply_failed(String error) {
    return 'No se pudo enviar la respuesta: $error';
  }

  @override
  String get coordinator_mode => 'Modo coordinador';

  @override
  String get coordinator_mode_subtitle => 'Delegar el trabajo largo en hilos';

  @override
  String get coordinator_mode_unavailable => 'Hay que actualizar la pasarela';

  @override
  String get coordinator_default_new_chats =>
      'Los chats nuevos usan el modo coordinador';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'El chat principal delega el trabajo más largo en hilos en segundo plano.';

  @override
  String coordinator_mode_failed(String error) {
    return 'No se pudo cambiar el modo coordinador: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'Del hilo: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Hilo terminado';

  @override
  String get thread_notification_failed_title => 'El hilo falló';

  @override
  String get thread_notification_question_title => 'Un hilo te necesita';

  @override
  String get thread_notification_private_finished => 'Un hilo terminó.';

  @override
  String get thread_notification_private_attention =>
      'Un hilo necesita tu atención.';

  @override
  String get notification_hide_content =>
      'Ocultar el contenido en las notificaciones';

  @override
  String get notification_hide_content_subtitle =>
      'Las notificaciones de hilos solo indican que un hilo terminó o necesita atención.';

  @override
  String get surfaces_setting_title =>
      'Permitir que Hermes muestre tarjetas interactivas';

  @override
  String get surfaces_setting_subtitle =>
      'Las respuestas pueden llegar como tarjetas con controles. Se aplica desde la próxima conexión.';

  @override
  String get surface_untitled => 'Tarjeta';

  @override
  String get surface_status_streaming => 'Hermes está dibujando esta tarjeta…';

  @override
  String get surface_stream_drawing => 'Dibujando…';

  @override
  String get surface_stream_drawing_controls =>
      'Dibujando… los botones funcionarán cuando la tarjeta esté terminada';

  @override
  String get surface_stream_arriving => 'Llega una tarjeta';

  @override
  String surface_stream_ready(Object title) {
    return '$title, tarjeta lista';
  }

  @override
  String get surface_stream_failed => 'No se pudo terminar la tarjeta.';

  @override
  String get surface_status_waiting => 'Hermes espera tu respuesta';

  @override
  String get surface_status_answered => 'Respondido';

  @override
  String get surface_status_loading => 'Cargando tarjeta…';

  @override
  String get surface_note_unsupported =>
      'Se muestra el texto: esta app aún no puede dibujar esta tarjeta.';

  @override
  String get text_only_turn_mark =>
      'Respondido por un modelo local, solo texto';

  @override
  String get surface_note_failed =>
      'Se muestra el texto: no se pudo dibujar esta tarjeta.';

  @override
  String get surface_note_removed => 'Esta tarjeta se eliminó.';

  @override
  String get surface_note_error => 'Hermes no pudo terminar esta tarjeta.';

  @override
  String get surface_note_unavailable =>
      'Se muestra el texto: no se pudo cargar la tarjeta.';

  @override
  String get surface_action_failed => 'No se pudo enviar. Inténtalo de nuevo.';

  @override
  String get surface_action_busy =>
      'Hermes está ocupado. Inténtalo en un momento.';

  @override
  String get surface_action_stale =>
      'Esta tarjeta cambió. Se muestra la versión más reciente.';

  @override
  String get surface_action_closed => 'Esta tarjeta ya no admite acciones.';

  @override
  String get surface_action_sent => 'Enviado a Hermes';

  @override
  String get surface_local_change_not_kept =>
      'Tu cambio anterior no se conservó. La tarjeta ha cambiado desde entonces.';

  @override
  String get artifact_poster_capture_failed =>
      'No se pudo crear una vista previa de esta página.';

  @override
  String get surface_a11y_status_ok => 'Correcto';

  @override
  String get surface_a11y_status_warning => 'Advertencia';

  @override
  String get surface_a11y_status_error => 'Error';

  @override
  String get surface_a11y_status_info => 'Información';

  @override
  String get surface_a11y_status_pending => 'Pendiente';

  @override
  String get surface_a11y_status_running => 'En curso';

  @override
  String get surface_a11y_trend_up => 'sube';

  @override
  String get surface_a11y_trend_down => 'baja';

  @override
  String get surface_a11y_trend_flat => 'sin cambios';

  @override
  String get surface_a11y_progress_unknown => 'En curso';

  @override
  String get surface_expand => 'Ampliar';

  @override
  String get canvas_empty =>
      'Este lienzo está vacío. Ábrelo para empezar a dibujar.';

  @override
  String canvas_elements_count(Object count) {
    return 'Elementos: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Enlaces: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Editado $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'No se muestran en esta vista previa: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Vista previa del lienzo. $summary';
  }

  @override
  String get canvas_card_stale => 'Desactualizado';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Desactualizado · última lectura $time';
  }

  @override
  String get canvas_card_never_read => 'Desactualizado · nunca leído';

  @override
  String get canvas_status_running => 'En curso';

  @override
  String get canvas_status_waiting => 'En espera';

  @override
  String get canvas_status_done => 'Hecho';

  @override
  String get canvas_status_failed => 'Fallido';

  @override
  String get canvas_status_open => 'Abierto';

  @override
  String get canvas_status_closed => 'Cerrado';

  @override
  String get canvas_status_unknown => 'Desconocido';

  @override
  String get canvas_mode_edit => 'Editando';

  @override
  String get canvas_mode_read => 'Solo lectura';

  @override
  String get canvas_read_unsupported =>
      'Este gateway no puede guardar cambios del lienzo.';

  @override
  String get canvas_read_closed => 'Este lienzo está cerrado.';

  @override
  String get canvas_read_offline =>
      'Sin conexión. Vuelve a conectar para seguir editando.';

  @override
  String get canvas_offline_queued =>
      'Sin conexión. Tus cambios se guardarán al reconectar.';

  @override
  String get canvas_note_edits_lost =>
      'Algunos cambios no se pudieron guardar. Se muestra el lienzo guardado.';

  @override
  String get canvas_note_refused =>
      'Ese cambio fue rechazado. Se muestra el lienzo guardado.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Ese cambio supera un límite del lienzo: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Este gateway aún no admite eso desde un lienzo.';

  @override
  String get canvas_note_ref_unavailable => 'No se pudo abrir.';

  @override
  String get canvas_note_export_failed => 'No se pudo exportar el lienzo.';

  @override
  String get canvas_note_image_failed => 'No se pudo añadir la imagen.';

  @override
  String get canvas_note_dismiss => 'Descartar';

  @override
  String get canvas_share => 'Compartir como imagen';

  @override
  String get canvas_add_image => 'Añadir imagen';

  @override
  String get canvas_unavailable =>
      'El lienzo no se puede mostrar en este dispositivo.';

  @override
  String get mock_studio_unavailable =>
      'El Studio no se puede mostrar en este dispositivo. La maqueta se describe abajo.';

  @override
  String canvas_selection_chip(Object label) {
    return 'Sobre: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'Sobre: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Quitar selección del lienzo';

  @override
  String get canvas_selection_not_sent =>
      'Este gateway aún no puede recibir una selección del lienzo. Tu mensaje se envía sin ella.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Última lectura $time';
  }

  @override
  String get canvas_ref_thread => 'Hilo';

  @override
  String get canvas_ref_bead => 'Tarea';

  @override
  String get canvas_ref_session => 'Chat';

  @override
  String get canvas_ref_artifact => 'Archivo';

  @override
  String get canvas_ref_close => 'Cerrar';

  @override
  String get workspace_close => 'Cerrar el espacio de trabajo';

  @override
  String get workspace_divider_label => 'Cambiar el tamaño de los paneles';

  @override
  String surface_action_chose(Object choice) {
    return 'Elegiste: $choice';
  }

  @override
  String get surface_image_load => 'Cargar imagen';

  @override
  String get surface_image_placeholder => 'Imagen';

  @override
  String get surface_table_yes => 'Sí';

  @override
  String get surface_table_no => 'No';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Tabla, $rows filas. Columnas: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return 'último valor $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count valores de $low a $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return 'Valores: $values';
  }

  @override
  String get surface_source_not_stated => 'Fuente no indicada';

  @override
  String get surface_provenance_estimate => 'estimación';

  @override
  String get surface_provenance_illustration => 'ilustración';

  @override
  String get surface_a11y_estimated => 'estimado';

  @override
  String get surface_a11y_illustrative => 'ilustrativo';

  @override
  String surface_a11y_interval_level(String level) {
    return 'intervalo del $level';
  }

  @override
  String get surface_a11y_interval => 'con intervalo';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'intervalo de $lo a $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Se muestra como tabla: $reason';
  }

  @override
  String get surface_chart_table_x => 'Elemento';

  @override
  String get surface_chart_table_value => 'Valor';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count porciones son demasiadas para un gráfico circular';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'los valores x mezclan números y texto';

  @override
  String get surface_chart_unfit_values => 'algunos valores no son números';

  @override
  String get surface_chart_unfit_points =>
      'tiene más puntos de los que un gráfico puede dibujar';

  @override
  String get surface_chart_unfit_failed => 'no se pudo dibujar el gráfico';

  @override
  String get kanban_board_summary_as_of_fixture => 'muestra';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Nodos: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Conexiones: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from a $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Grupo $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Ampliar diagrama';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodos',
      one: '$count nodo',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Abrir en el lienzo';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Esta conexión no puede abrir lienzos.';

  @override
  String get surface_diagram_canvas_failed => 'No se pudo abrir el lienzo.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conexiones no caben en el lienzo y se omiten.',
      one: '$count conexión no cabe en el lienzo y se omite.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actores más',
      one: '$count actor más',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Mostrar todos los actores';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Actores: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from a $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from a $to, sin esperar: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from responde a $to: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, a sí mismo: $label';
  }

  @override
  String get surface_frames_previous => 'Paso anterior';

  @override
  String get surface_frames_next => 'Paso siguiente';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Paso $current de $total: $note';
  }

  @override
  String get surface_frames_list => 'Todos los pasos';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Recomendado';

  @override
  String get surface_choose => 'Elegir';

  @override
  String surface_a11y_choose(Object option) {
    return 'Elegir $option';
  }

  @override
  String get surface_a11y_file => 'Archivo';

  @override
  String get surface_a11y_file_image => 'Archivo de imagen';

  @override
  String get surface_a11y_file_artifact => 'Artefacto';

  @override
  String get surface_form_closed_interrupted =>
      'Este formulario se cerró: se detuvo el turno.';

  @override
  String get surface_form_closed_timeout =>
      'Este formulario se cerró: no se respondió a tiempo.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Tu respuesta: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'De $source';
  }

  @override
  String get surface_inspector_setting_title => 'Inspector de tarjetas';

  @override
  String get surface_inspector_setting_subtitle =>
      'Mantén pulsada una tarjeta interactiva para ver su ID, revisión y contenido. Para depuración.';

  @override
  String get surface_inspector_title => 'Detalles de la tarjeta';

  @override
  String get surface_inspector_id => 'ID de superficie';

  @override
  String get surface_inspector_name => 'Nombre';

  @override
  String get surface_inspector_renderer => 'Renderizador';

  @override
  String get surface_inspector_catalog => 'Catálogo';

  @override
  String get surface_inspector_revision => 'Revisión';

  @override
  String get surface_inspector_status => 'Estado';

  @override
  String get surface_inspector_validation => 'Validación';

  @override
  String get surface_inspector_valid => 'Válida: dibujada';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Mostrando texto alternativo ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Contenido (JSON)';

  @override
  String get surface_inspector_no_payload =>
      'No hay contenido guardado para esta tarjeta.';

  @override
  String get surface_inspector_fallback_text => 'Texto alternativo';

  @override
  String get surface_inspector_show_fallback => 'Mostrar texto alternativo';

  @override
  String get surface_inspector_hide_fallback => 'Ocultar texto alternativo';

  @override
  String get surface_inspector_copy => 'Copiar JSON';

  @override
  String get surface_inspector_copied => 'JSON copiado';

  @override
  String surface_list_more(Object count) {
    return 'Mostrar $count más';
  }

  @override
  String get surface_form_closed => 'Este formulario se cerró sin respuesta.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes no pudo leer a qué apunta esta tarjeta, así que no hay nada que abrir.';

  @override
  String get canvas_note_action_sent =>
      'Enviado a Hermes. La respuesta está en el chat.';

  @override
  String get canvas_note_action_failed =>
      'No se pudo enviar. Inténtalo de nuevo.';

  @override
  String get canvas_stopped =>
      'El lienzo se detuvo. No se ha perdido nada: recárgalo para seguir.';

  @override
  String get canvas_reload => 'Recargar lienzo';

  @override
  String get canvas_ask_selection => 'Preguntar sobre la selección';

  @override
  String get canvas_open_ref_title => '¿Abrir esto?';

  @override
  String get canvas_open_ref_untitled => 'Hermes no leyó ningún título.';

  @override
  String get canvas_open_ref_open => 'Abrir';

  @override
  String get canvas_open_ref_cancel => 'Cancelar';

  @override
  String get canvas_new => 'Nuevo lienzo';

  @override
  String get canvas_new_title_label => 'Título del lienzo';

  @override
  String get canvas_new_create => 'Crear';

  @override
  String get canvas_new_failed => 'No se pudo crear el lienzo.';

  @override
  String get project_folder_label => 'Carpeta';

  @override
  String get project_folder_new_default => 'Carpeta nueva (se crea por ti)';

  @override
  String get project_folder_use_existing => 'Usar una carpeta existente';

  @override
  String get project_folder_clear => 'Usar una carpeta nueva';

  @override
  String get folder_picker_title => 'Elegir una carpeta';

  @override
  String get folder_picker_use_this => 'Usar esta carpeta';

  @override
  String get folder_picker_up => 'Subir un nivel';

  @override
  String get folder_picker_empty_title => 'No hay carpetas aquí';

  @override
  String get folder_picker_empty_message =>
      'Esta carpeta no tiene subcarpetas. Puedes usarla igualmente.';

  @override
  String get folder_picker_error_title => 'No se pudieron cargar las carpetas';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Proyecto creado, pero no se pudo vincular la carpeta: $error';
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
  String get project_filter_chats => 'Filtrar chats';

  @override
  String get project_show_all => 'Mostrar todos';

  @override
  String get project_close_search => 'Cerrar búsqueda';

  @override
  String get project_no_filtered_chats => 'No hay chats en este filtro';

  @override
  String get project_no_filtered_chats_message => 'Elige otro filtro.';

  @override
  String get project_no_reported_subfolders => 'No hay subcarpetas informadas';

  @override
  String get project_no_reported_subfolders_message =>
      'Archivos muestra las rutas de carpetas que informa el gateway, no el contenido del sistema de archivos del host.';

  @override
  String get process_complete_kind => 'Proceso en segundo plano';

  @override
  String get process_complete_fallback => 'Proceso en segundo plano finalizado';

  @override
  String get process_complete_report => 'Informe enviado a Hermes';

  @override
  String get process_complete_report_empty =>
      'No se guardó ningún texto del informe';

  @override
  String get user_image_open => 'Abrir imagen';

  @override
  String get reply_branch_new_chat => 'Bifurcar en un chat nuevo';

  @override
  String get reply_branch_unavailable =>
      'Este gateway aún no puede bifurcar desde una respuesta concreta';

  @override
  String get reply_branch_not_saved =>
      'Esta respuesta aún se está guardando. Inténtalo de nuevo en un momento.';

  @override
  String get reply_branch_refused =>
      'No se puede bifurcar desde esta respuesta';

  @override
  String get reply_branch_uncertain =>
      'No se pudo confirmar la bifurcación. Vuelve a tocar «Bifurcar en un chat nuevo» para abrirla.';

  @override
  String get reply_to_message => 'Responder';

  @override
  String get reply_quote_label => 'Respondiendo a Hermes';

  @override
  String get reply_quote_remove => 'Quitar cita';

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
  String get approval_card_title => '¿Permitir este comando?';

  @override
  String get approval_card_title_action => '¿Permitir esta acción?';

  @override
  String get approval_outcome_once => 'Permitido una vez';

  @override
  String get approval_outcome_session => 'Permitido en esta sesión';

  @override
  String get approval_outcome_always => 'Permitido siempre';

  @override
  String get approval_outcome_deny => 'Denegado';

  @override
  String get approval_outcome_expired => 'Caducado: no permitido';

  @override
  String get approval_outcome_withdrawn => 'Retirado: no permitido';

  @override
  String get approval_outcome_resolved =>
      'Respondido en otro lugar: la elección no se conoce aquí';

  @override
  String get approval_outcome_unknown =>
      'Finalizado: resultado desconocido aquí';

  @override
  String get approval_card_inactive =>
      'No está activo aquí: no se envió ninguna respuesta';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas',
      one: '1 línea',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'El código no se guarda en este dispositivo';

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
  String get canvas_chat_waiting => 'Esperando a Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'Esperando a Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respuestas nuevas',
      one: '$count respuesta nueva',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respuestas sin leer',
      one: '$count respuesta sin leer',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'No hay respuestas sin leer';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Chat. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Abrir';

  @override
  String get canvas_chat_collapse => 'Contraer';

  @override
  String get canvas_chat_hide => 'Ocultar chat';

  @override
  String get canvas_chat_show => 'Mostrar chat';

  @override
  String get canvas_chat_expand => 'Ampliar chat';

  @override
  String get canvas_chat_show_less => 'Mostrar menos del chat';

  @override
  String get canvas_chat_new_divider => 'Nuevo';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes respondió. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes respondió.';

  @override
  String canvas_chat_asked(String label) {
    return 'Preguntaste a Hermes por $label. Esperando respuesta.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Herramienta: $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Leer archivo';

  @override
  String get tool_name_write_file => 'Escribir archivo';

  @override
  String get tool_name_edit_file => 'Editar archivo';

  @override
  String get tool_name_search_files => 'Buscar archivos';

  @override
  String get tool_name_session_search => 'Buscar chats anteriores';

  @override
  String get tool_name_web_search => 'Búsqueda web';

  @override
  String get tool_name_web_page => 'Página web';

  @override
  String get tool_name_browser => 'Navegador';

  @override
  String get tool_name_code => 'Código';

  @override
  String get tool_name_read_skill => 'Leer skill';

  @override
  String get tool_name_inspect_image => 'Examinar imagen';

  @override
  String get approval_action_approve_once => 'Aprobar una vez';

  @override
  String get approval_action_session => 'Para esta sesión';

  @override
  String get approval_card_title_decided => 'Aprobación de comando';

  @override
  String get approval_card_title_action_decided => 'Aprobación de acción';

  @override
  String get approval_card_show_command => 'Mostrar comando';

  @override
  String get approval_card_hide_command => 'Ocultar comando';

  @override
  String approval_card_decided_by_you(String time) {
    return 'por ti · $time';
  }

  @override
  String get approval_notice_title => 'Aprobación pendiente';

  @override
  String approval_notice_in_chat(String chat) {
    return 'en $chat';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes pregunta';

  @override
  String get inline_ask_suggested => 'Sugerida';

  @override
  String get inline_ask_skipped => 'Omitida';

  @override
  String get inline_ask_closed => 'Ya no es necesario';

  @override
  String get inline_secret_eyebrow => 'Hermes necesita un secreto';

  @override
  String get inline_secret_saved => 'Guardado, oculto';

  @override
  String get inline_secret_sent => 'Enviado, oculto';

  @override
  String get inline_secret_show => 'Mostrar valor';

  @override
  String get inline_secret_hide => 'Ocultar valor';

  @override
  String get inline_secret_where =>
      'Se envía directamente al gateway de Hermes para su configuración. Esta app nunca lo guarda ni lo muestra en el chat.';

  @override
  String get inline_secret_where_sudo =>
      'Se envía directamente al gateway de Hermes solo para este comando. Esta app nunca la guarda ni la muestra en el chat.';

  @override
  String thread_replied_at(String time) {
    return 'Respondiste · $time';
  }

  @override
  String get thread_reply_send => 'Enviar respuesta';

  @override
  String get agent_sudo_not_now => 'Ahora no';

  @override
  String inline_requests_waiting(int count) {
    return '$count solicitudes en espera';
  }

  @override
  String model_progress_loading(String model) {
    return 'Cargando $model';
  }

  @override
  String get model_progress_loading_model => 'Cargando el modelo';

  @override
  String get model_progress_reading => 'Leyendo tu mensaje';

  @override
  String model_progress_percent(int percent) {
    return '$percent %';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens tokens de historial del chat';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'cargado en $seconds s';
  }

  @override
  String get model_timing_already_loaded => 'ya cargado';

  @override
  String model_timing_read_in(String seconds) {
    return 'leído en $seconds s';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate tokens/s';
  }

  @override
  String get project_board_title => 'Tablero';

  @override
  String project_board_open_count(int count) {
    return '$count abiertos';
  }

  @override
  String get project_board_updated_now => 'actualizado ahora mismo';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'actualizado hace $minutes min';
  }

  @override
  String get project_board_col_in_progress => 'En curso';

  @override
  String get project_board_col_ready => 'Listo';

  @override
  String get project_board_col_blocked => 'Bloqueado';

  @override
  String get project_board_col_done => 'Hecho';

  @override
  String get project_board_col_other => 'Otros abiertos';

  @override
  String project_board_run_title(String epic) {
    return 'Ejecución de epic · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done de $total hechos · $live en curso';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count te necesitan';
  }

  @override
  String get project_board_run_watch => 'Ver';

  @override
  String get project_board_run_show_all => 'Mostrar todo';

  @override
  String get project_board_phase_queued => 'En cola';

  @override
  String get project_board_phase_working => 'Trabajando';

  @override
  String get project_board_phase_handed_off => 'Entregado';

  @override
  String get project_board_phase_verifying => 'Verificando';

  @override
  String get project_board_phase_landing => 'Integrando';

  @override
  String get project_board_phase_landed => 'Integrado';

  @override
  String get project_board_phase_done => 'Hecho';

  @override
  String get project_board_phase_needs_you => 'Te necesita';

  @override
  String project_board_attempt(int n) {
    return 'intento $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Esperando a $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Desbloquea $count';
  }

  @override
  String get project_board_unassigned => 'Sin asignar';

  @override
  String get project_board_unsupported_title =>
      'Aún no disponible en este Hermes';

  @override
  String get project_board_unsupported_body =>
      'Este Hermes no puede leer tableros de proyecto. Actualiza Hermes para ver aquí los issues de este proyecto.';

  @override
  String get project_board_no_beads_title => 'No hay Beads en este proyecto';

  @override
  String get project_board_no_beads_body =>
      'La carpeta de este proyecto no tiene carpeta .beads. Pide a Hermes que cree una o abre otro proyecto.';

  @override
  String get project_board_failed_title => 'No se pudo leer el tablero';

  @override
  String get project_board_retry => 'Reintentar';

  @override
  String project_board_stale(int minutes) {
    return 'Tablero de hace $minutes min · reconectando';
  }

  @override
  String get project_board_truncated =>
      'Se muestran los primeros 500 issues abiertos';

  @override
  String get project_board_empty_column => 'Nada aquí';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Se muestran los $shown más recientes de $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Ahora · $epic';
  }

  @override
  String get project_issue_open_execution => 'Abrir ejecución';

  @override
  String get project_issue_acceptance => 'Criterios de aceptación';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met de $total mostrados cumplidos';
  }

  @override
  String get project_issue_no_evidence => 'Aún sin evidencia';

  @override
  String project_issue_evidence(String evidence) {
    return 'Evidencia de entrega · $evidence';
  }

  @override
  String get project_issue_verified =>
      'Verificado por la comprobación de Hermes';

  @override
  String get project_issue_check_failed => 'Falló la comprobación de Hermes';

  @override
  String get project_issue_description => 'Descripción';

  @override
  String get project_issue_design => 'Diseño';

  @override
  String get project_issue_notes => 'Notas';

  @override
  String get project_issue_show_more => 'Mostrar más';

  @override
  String get project_issue_show_less => 'Mostrar menos';

  @override
  String get project_issue_unlocks => 'Desbloquea';

  @override
  String get project_issue_waiting_on => 'Esperando a';

  @override
  String get project_issue_part_of => 'Parte de';

  @override
  String get project_issue_details => 'Detalles';

  @override
  String get project_issue_assignee => 'Asignado a';

  @override
  String get project_issue_created => 'Creado';

  @override
  String get project_issue_comments => 'Comentarios';

  @override
  String project_issue_closed_because(String reason) {
    return 'Cerrado: $reason';
  }

  @override
  String get project_issue_copy_id => 'Copiar ID del issue';

  @override
  String get project_issue_copied => 'ID del issue copiado';

  @override
  String get project_issue_failed => 'No se pudo leer este issue';

  @override
  String get project_exec_title => 'Ejecución';

  @override
  String get project_exec_so_far => 'hasta ahora';

  @override
  String get project_exec_attempts => 'intentos';

  @override
  String get project_exec_picked_up => 'Tomado';

  @override
  String get project_exec_worked => 'Trabajo realizado';

  @override
  String get project_exec_handed_off => 'Entregado';

  @override
  String get project_exec_verifying => 'Verificando';

  @override
  String get project_exec_verified => 'Verificado';

  @override
  String get project_exec_landed => 'Integrado';

  @override
  String get project_exec_closed => 'Cerrado en Beads';

  @override
  String get project_exec_not_reported => 'No informado';

  @override
  String get project_exec_not_yet => 'Aún no';

  @override
  String get project_exec_now => 'ahora';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Intento $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'en curso';

  @override
  String project_exec_files(int count) {
    return '$count archivos cambiados';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count criterios con evidencia';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Integrado en $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Error: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'checkout limpio de $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'Se fusiona en la rama de la ejecución tras verificarse';

  @override
  String get project_exec_closed_pending =>
      'Hermes cierra el issue en Beads solo después de integrarlo';

  @override
  String get project_exec_failed_read => 'No se pudo leer esta tarjeta';

  @override
  String get project_board_chip_open => 'Abierto';

  @override
  String get project_board_entry => 'Tablero';

  @override
  String get now_line_working => 'Trabajando';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count herramientas',
      one: '$count herramienta',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Paso actual';

  @override
  String now_line_stalled(int minutes) {
    return 'Sin avances desde hace $minutes min';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current de $total';
  }

  @override
  String get live_step_show_calls => 'Mostrar las llamadas de este paso';

  @override
  String get live_step_hide_calls => 'Ocultar las llamadas de este paso';

  @override
  String get activity_sheet_hermes_said => 'Hermes dijo';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Una de $count llamadas de este paso',
      one: 'La única llamada de este paso',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Hilo iniciado: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Te necesita: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Falló: $error';
  }

  @override
  String get thread_marker_stopped => 'Detenido por ti';

  @override
  String get thread_answer => 'Responder';

  @override
  String get thread_reply_more => 'Responder…';

  @override
  String get thread_retry => 'Reintentar';

  @override
  String get thread_show => 'Mostrar';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count te necesitan',
      one: '$count te necesita',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallaron',
      one: '$count falló',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en curso',
      one: '$count en curso',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en espera',
      one: '$count en espera',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminados',
      one: '$count terminado',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hilos',
      one: '$count hilo',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hilos en curso',
      one: '$count hilo en curso',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hilos terminados',
      one: '$count hilo terminado',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Abre la bandeja de hilos';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminados',
      one: '$count terminado',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Cerrar la bandeja de hilos';

  @override
  String thread_announce_needs_you(String title) {
    return '$title te necesita';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title falló';
  }

  @override
  String get thread_filter_all => 'Todos';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count informes de hilos',
      one: '$count informe de hilo',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'todos listos';

  @override
  String thread_reports_stopped(int count) {
    return '$count detenidos';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta ronda · $count hilos',
      one: 'Esta ronda · $count hilo',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Antes en este chat · $count terminados',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count más';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modelos · $count ejecuciones',
      one: 'Modelos · 1 ejecución',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count distintos',
      one: '1 distinto',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Distinto';

  @override
  String get thread_model_same => 'Mismo modelo';

  @override
  String get thread_model_not_reported => 'Sin datos';

  @override
  String thread_model_asked_for(String model) {
    return 'pedido: $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avisos',
      one: '1 aviso',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage =>
      'Según el registro de uso de Claude para esta ejecución.';

  @override
  String get thread_model_source_response =>
      'Según el nombre del modelo en la respuesta del servidor de Codex.';

  @override
  String get thread_model_source_store =>
      'Según el propio registro de agy de este turno.';

  @override
  String get thread_model_source_other =>
      'Según el propio registro de la CLI de esta ejecución.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return 'Respondió $served en lugar de $requested.';
  }

  @override
  String get thread_model_no_record =>
      'La CLI no guardó registro de esta ejecución, así que no se sabe qué modelo respondió. No se da por hecho que fuera el pedido.';

  @override
  String thread_model_ran(String duration) {
    return 'Duró $duration';
  }

  @override
  String get thread_model_unfinished => 'No terminó';

  @override
  String thread_worker_requested(String model) {
    return '$model (solicitado)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Modelo $model, confirmado por el worker';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Modelo $model, predeterminado del worker';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Modelo $model, según la configuración';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Modelo $model solicitado, aún sin confirmar';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Modelo $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Modelo solicitado $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Esfuerzo $effort, reconocido por el servidor';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Esfuerzo $effort, predeterminado del worker';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Esfuerzo $effort, según la configuración';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'El worker no ofrece ajuste de esfuerzo';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Esfuerzo $effort solicitado, aún sin reconocer';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Esfuerzo $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Esfuerzo solicitado $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count llamadas a herramientas',
      one: '$count llamada a herramienta',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Llamadas a herramientas';

  @override
  String get thread_checkpoint_update => 'Actualización';

  @override
  String get thread_checkpoint_question => 'Pregunta';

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
  String get mock_open_studio => 'Abrir Studio';

  @override
  String get mock_state_populated => 'Con datos';

  @override
  String get mock_state_loading => 'Cargando';

  @override
  String get mock_state_empty => 'Vacío';

  @override
  String get mock_state_error => 'Error';

  @override
  String get mock_width_compact => 'Compacto';

  @override
  String get mock_width_medium => 'Mediano';

  @override
  String get mock_width_expanded => 'Expandido';

  @override
  String get mock_platform_group => 'Plataforma';

  @override
  String get mock_width_group => 'Ancho';

  @override
  String get mock_state_group => 'Estado';

  @override
  String get mock_more_platforms => 'Más plataformas';

  @override
  String get mock_keep_platforms => 'Conservar plataformas';

  @override
  String get mock_comment => 'Comentar';

  @override
  String get mock_artboard => 'Mesa de trabajo';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Detalles del mock';

  @override
  String get mock_findings_open => 'Hallazgos de lint';

  @override
  String get mock_findings_title => 'Rechazado por reglas de lint';

  @override
  String get mock_waive => 'Omitir en este mock';

  @override
  String mock_waive_title(String rule) {
    return '¿Omitir $rule?';
  }

  @override
  String get mock_waive_reason => 'Motivo';

  @override
  String get mock_waive_reason_hint => 'Por qué esta regla no aplica aquí';

  @override
  String get mock_waive_confirm => 'Omitir';

  @override
  String get mock_waive_failed => 'No se pudo omitir la regla.';

  @override
  String get mock_waivers_title => 'Reglas omitidas';

  @override
  String get mock_no_waivers => 'No hay reglas omitidas.';

  @override
  String get mock_waiver_remove => 'Quitar omisión';

  @override
  String get mock_comment_hint => 'Tu comentario';

  @override
  String get mock_send_now => 'Enviar ahora';

  @override
  String get mock_comment_add => 'Añadir';

  @override
  String get mock_comment_send => 'Enviar';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentarios',
      one: '1 comentario',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done hechos · $open abiertos';
  }

  @override
  String get mock_review => 'Revisar';

  @override
  String get mock_send_limit => 'Envía hasta 20 a la vez';

  @override
  String get mock_send_unavailable =>
      'Este gateway aún no acepta comentarios sobre mocks.';

  @override
  String get mock_send_failed =>
      'No se pudo enviar. Tus comentarios se conservan.';

  @override
  String get mock_review_title => 'Comentarios';

  @override
  String get mock_review_unsent => 'Sin enviar';

  @override
  String get mock_review_open => 'Abiertos';

  @override
  String get mock_review_done => 'Hechos';

  @override
  String get mock_review_note => 'Nota para todo el lote (opcional)';

  @override
  String get mock_show_done_pins => 'Mostrar pines hechos';

  @override
  String get mock_comment_on_part => 'Comentar una parte…';

  @override
  String get mock_parts_title => 'Partes de este mock';

  @override
  String get mock_parts_empty => 'No hay partes con etiqueta en este estado.';

  @override
  String get mock_edit_comment => 'Editar comentario';

  @override
  String get mock_delete_comment => 'Eliminar comentario';

  @override
  String get mock_part_removed => 'Parte eliminada';

  @override
  String get mock_reopen => 'Reabrir';

  @override
  String mock_reopens(int n) {
    return 'Reabre $n';
  }

  @override
  String get mock_done_your_comment => 'Tu comentario';

  @override
  String get mock_done_reply => 'Respuesta';

  @override
  String get mock_new_comment => 'Nuevo comentario';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity con tu suscripción y la API de Gemini de pago por uso';

  @override
  String get route_label_subscription => 'Suscripción';

  @override
  String get route_label_metered => 'Por uso';

  @override
  String get route_label_experimental => 'Experimental';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini a través de la CLI agy en el Mac, pagado con tu suscripción a Antigravity.';

  @override
  String get gemini_status_ready => 'Listo';

  @override
  String get gemini_status_not_signed_in => 'Sin iniciar sesión';

  @override
  String get gemini_status_not_installed => 'No instalado';

  @override
  String get gemini_status_unknown => 'Aún sin comprobar';

  @override
  String get gemini_status_unknown_detail =>
      'Hermes lo sabrá cuando empiece un chat de Antigravity o se actualice la lista de modelos.';

  @override
  String get gemini_sign_in_instruction =>
      'Ejecuta `agy` una vez en el Mac para iniciar sesión';

  @override
  String get gemini_install_instruction =>
      'Instala la CLI de Antigravity en el Mac';

  @override
  String get gemini_default_model => 'Modelo predeterminado';

  @override
  String get gemini_agy_default => 'El predeterminado de Antigravity';

  @override
  String get gemini_idle_timeout => 'Cerrar una sesión inactiva tras';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gemini_api => 'API de Gemini';

  @override
  String get gemini_api_switch => 'Usar la API de Gemini';

  @override
  String get gemini_paid_per_call =>
      'Se paga por llamada con tu crédito de desarrollador de Google.';

  @override
  String get gemini_estimate_note =>
      'El gasto que ves es una estimación de Hermes, no la factura de Google.';

  @override
  String get gemini_key_ref_label => 'Referencia de 1Password';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes lee la clave de 1Password y solo la guarda en memoria.';

  @override
  String get gemini_key_ref_needed =>
      'Primero introduce la referencia de 1Password de la clave';

  @override
  String get gemini_key_ref_invalid =>
      'Una referencia empieza por op://. La clave en sí nunca se acepta.';

  @override
  String get gemini_key_test => 'Probar';

  @override
  String get gemini_key_works => 'La clave funciona';

  @override
  String get gemini_key_refused =>
      'Se rechazó la clave de la API de Gemini de 1Password';

  @override
  String get gemini_key_unreachable =>
      'No se puede conectar con 1Password Connect';

  @override
  String get gemini_use_for => 'Usar la API de Gemini para';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail =>
      'Un chat que configuras con un modelo de la API de Gemini';

  @override
  String get gemini_use_delegation => 'Tareas delegadas';

  @override
  String get gemini_use_delegation_detail =>
      'Hilos y trabajadores que deben ejecutarse con un modelo de la API de Gemini';

  @override
  String get gemini_use_background => 'Tareas en segundo plano';

  @override
  String get gemini_use_background_detail =>
      'Títulos, resúmenes, compresión y otras llamadas auxiliares';

  @override
  String get gemini_budget => 'Presupuesto mensual (USD)';

  @override
  String get gemini_budget_note =>
      'Según el crédito de desarrollador de Google que indicaste; sin comprobar';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent de $budget este mes (estimación)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Presupuesto de la API de Gemini, $spent de $budget usados este mes (estimación)';
  }

  @override
  String get gemini_budget_reached => 'Presupuesto alcanzado';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent % del presupuesto del mes usado';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens tokens · $calls llamadas este mes';
  }

  @override
  String get gemini_at_limit => 'Al llegar al límite';

  @override
  String get gemini_at_limit_stop => 'Detener';

  @override
  String get gemini_at_limit_fallback => 'Cambiar';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Cambiar pasa el chat a $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Activa la API de Gemini en Ajustes';

  @override
  String get route_reason_link_key =>
      'Vincula en Ajustes la referencia de 1Password de la clave de la API de Gemini';

  @override
  String get route_reason_not_listed =>
      'La API de Gemini no incluye este modelo';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity no tiene la sesión iniciada. Ejecuta `agy` una vez en el Mac para iniciar sesión.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent de $budget este mes';
  }

  @override
  String get route_error_change_model => 'Cambiar modelo';

  @override
  String get vega_lite_open_live_hint =>
      'Abre el gráfico en vivo, donde puedes seleccionar y filtrar';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Vinculado a $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Cambiado a $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Permitido una vez';

  @override
  String get scope_decision_receipt_denied => 'Denegado';

  @override
  String chat_title_binding(String name) {
    return 'Vinculando a $name';
  }

  @override
  String get scope_decision_title_project => 'Solicitud de acceso al proyecto';

  @override
  String get scope_decision_title_cross_project =>
      'Solicitud de acceso entre proyectos';

  @override
  String get scope_decision_label_current_scope => 'Ámbito actual';

  @override
  String get scope_decision_label_destination => 'Destino';

  @override
  String get scope_decision_label_actor => 'Solicitante';

  @override
  String get scope_decision_label_worker_goal => 'Objetivo del worker';

  @override
  String get scope_decision_label_operation => 'Operación';

  @override
  String get scope_decision_label_target => 'Ruta';

  @override
  String get scope_decision_action_allow_once => 'Permitir una vez';

  @override
  String get scope_decision_action_switch => 'Cambiar de proyecto';

  @override
  String get scope_decision_action_bind => 'Vincular proyecto';

  @override
  String get scope_decision_action_deny => 'Denegar';

  @override
  String get scope_decision_scope_current_project => 'Proyecto actual';

  @override
  String get scope_decision_scope_quick_chat => 'Chat rápido (sin asignar)';

  @override
  String get scope_decision_scope_unassigned => 'Sin asignar';

  @override
  String get scope_decision_actor_main => 'Agente del chat principal';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Abrir en el Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Enviado al Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'El Mac ya no está conectado. El resultado se queda aquí.';

  @override
  String get mcp_app_open_on_mac_failed => 'No se pudo abrir en el Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'Las apps MCP están desactivadas para $server en este teléfono.';
  }

  @override
  String get mcp_app_view_failed => 'No se pudo mostrar la interfaz.';

  @override
  String get mcp_app_view_replaced =>
      'Se abrió otra vista de app, así que esta se cerró.';

  @override
  String get mcp_apps_setting_title => 'Apps MCP en este teléfono';

  @override
  String get mcp_apps_setting_off => 'Desactivadas para todos los servidores';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Activadas para $count servidores',
      one: 'Activadas para $count servidor',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'Una app MCP ejecuta el código propio de un servidor en este teléfono. El WebView de este teléfono no puede bloquear WebRTC desde un marco vacío ni preconnect, así que una app podría enviar lo que muestra a cualquier host, declare la política de red que declare.';

  @override
  String mcp_apps_confirm_title(String server) {
    return '¿Activar las apps MCP para $server?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Solo se aplica a $server, desde la próxima conexión. Puedes desactivarlo aquí cuando quieras.';
  }

  @override
  String get mcp_apps_confirm_action => 'Activar';

  @override
  String get mcp_apps_servers => 'Servidores';

  @override
  String get mcp_apps_no_servers => 'Este gateway no tiene servidores MCP.';

  @override
  String get mcp_apps_load_failed =>
      'No se pudieron leer los servidores MCP del gateway. Los servidores que activaste siguen en la lista.';

  @override
  String get keys_title => 'Claves';

  @override
  String get keys_setting_summary =>
      'Claves e inicios de sesión de plugins y proveedores';

  @override
  String get keys_intro =>
      'Claves e inicios de sesión que usan tus plugins. Hermes los guarda en 1Password y nunca los vuelve a mostrar.';

  @override
  String get keys_group_attention => 'Requiere atención';

  @override
  String get keys_group_plugins => 'Plugins y servidores MCP';

  @override
  String get keys_group_providers => 'Proveedores de modelos y voz';

  @override
  String get keys_working => 'Funciona';

  @override
  String keys_ends_in(String last4) {
    return 'termina en $last4';
  }

  @override
  String get keys_signed_in => 'Sesión iniciada · se renueva sola';

  @override
  String get keys_set_untested => 'Configurada · aún sin usar';

  @override
  String get keys_set_in_dotenv => 'Configurada en .env';

  @override
  String get keys_no_key => 'Sin clave';

  @override
  String get keys_needs_sign_in => 'Requiere iniciar sesión';

  @override
  String get keys_rejected => 'Clave rechazada';

  @override
  String keys_rejected_code(String code) {
    return 'Clave rechazada ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Error al iniciar sesión';

  @override
  String get keys_status_unknown => 'Estado desconocido';

  @override
  String get keys_fix => 'Arreglar';

  @override
  String get keys_add => 'Añadir';

  @override
  String get keys_sign_in => 'Iniciar sesión';

  @override
  String get keys_stored_in_1password => 'Guardadas en 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Guardadas en 1Password · bóveda $vault';
  }

  @override
  String get keys_empty =>
      'Ningún plugin, servidor ni proveedor necesita una clave.';

  @override
  String get keys_load_failed => 'No se pudieron leer las claves del gateway';

  @override
  String get keys_unsupported =>
      'Este Hermes aún no muestra claves. Actualiza el gateway para gestionarlas aquí.';

  @override
  String get keys_owner_mcp => 'Servidor MCP';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Proveedor';

  @override
  String get keys_section_key => 'Clave';

  @override
  String get keys_hidden_for_good =>
      'Oculta para siempre. Sustitúyela para cambiarla.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Añadida el $date';
  }

  @override
  String keys_added_from(String device) {
    return 'Desde $device';
  }

  @override
  String keys_item_named(String title) {
    return 'Elemento de 1Password «$title»';
  }

  @override
  String get keys_in_1password => 'En 1Password';

  @override
  String keys_vault(String vault) {
    return 'Bóveda $vault';
  }

  @override
  String get keys_dotenv_detail =>
      'En el archivo .env del gateway, aún no en 1Password.';

  @override
  String get keys_replace => 'Sustituir clave';

  @override
  String get keys_add_key => 'Añadir clave';

  @override
  String get keys_test_now => 'Probar ahora';

  @override
  String get keys_testing => 'Probando…';

  @override
  String get keys_remove => 'Quitar clave';

  @override
  String keys_remove_title(String name) {
    return '¿Quitar la clave de $name?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner deja de usarla de inmediato. El elemento de 1Password se conserva, así que puedes restaurar la clave más tarde.';
  }

  @override
  String get keys_remove_confirm => 'Quitar';

  @override
  String get keys_action_failed =>
      'No se pudo contactar con el gateway. Inténtalo de nuevo.';

  @override
  String keys_last_used(String when) {
    return 'Último uso: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Última comprobación a las $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count herramientas',
      one: '$count herramienta',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Reemplazar la clave de $name';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Añadir la clave de $name';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Pega una clave nueva de $owner. Va directamente a Hermes y no se vuelve a mostrar.';
  }

  @override
  String get keys_sheet_field_label => 'Clave nueva';

  @override
  String get keys_sheet_field_hint => 'Pega la clave';

  @override
  String get keys_sheet_paste => 'Pegar';

  @override
  String get keys_sheet_nothing_pasted => 'Aún no has pegado nada';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Pegada · termina en $last4';
  }

  @override
  String get keys_confirm_title => 'Confirma que eres tú';

  @override
  String get keys_confirm_body =>
      'Guardar una clave cambia a qué puede acceder Hermes.';

  @override
  String get keys_confirm_touch => 'Toca el sensor';

  @override
  String get keys_confirm_reason => 'Confirma para cambiar una clave de Hermes';

  @override
  String get keys_confirm_unavailable =>
      'Configura una huella o el desbloqueo facial en este teléfono para cambiar claves.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Guardando en 1Password y probando con $owner…';
  }

  @override
  String get keys_sheet_saved => 'Clave guardada';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner la aceptó. Ahora termina en $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Guardada. Ahora termina en $last4. Hermes la comprobará la próxima vez que se use $owner.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'La clave antigua ya no está en Hermes; revócala también en $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner rechazó la clave nueva';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Está guardada y termina en $last4, pero no funciona. Restaura la clave anterior o prueba otra.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Está guardada y termina en $last4, pero no funciona. Prueba otra clave.';
  }

  @override
  String get keys_sheet_restore => 'Restaurar la clave anterior';

  @override
  String get keys_sheet_try_another => 'Probar otra clave';

  @override
  String get keys_sheet_restoring => 'Restaurando la clave anterior…';

  @override
  String get keys_sheet_restored => 'Clave anterior restaurada';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Vuelve a terminar en $last4.';
  }

  @override
  String get keys_done => 'Listo';

  @override
  String get keys_error_nonce => 'La confirmación caducó. Vuelve a guardar.';

  @override
  String get keys_error_write_failed =>
      'No se pudo guardar en 1Password. No cambió nada.';

  @override
  String get keys_error_move_failed =>
      'No se pudo guardar la clave en 1Password. No cambió nada; sigue en .env.';

  @override
  String get keys_error_not_hermes =>
      'Hermes no creó este elemento de 1Password, así que no lo cambiará.';

  @override
  String get keys_error_nothing_to_restore =>
      'Ya no hay una clave anterior que restaurar.';

  @override
  String get keys_error_unsupported =>
      'Este Hermes aún no puede cambiar claves. Actualiza el gateway para cambiarlas aquí.';

  @override
  String get keys_sign_in_unavailable =>
      'El inicio de sesión aún no está disponible en este gateway.';

  @override
  String get keys_sign_in_started => 'Inicio de sesión iniciado en el gateway.';

  @override
  String get keys_sign_in_in_browser =>
      'Termina de iniciar sesión en tu navegador.';

  @override
  String get keys_move => 'Mover a 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes la copia, comprueba que $owner sigue funcionando y después la quita de .env.';
  }

  @override
  String get keys_moving => 'Moviendo…';

  @override
  String get keys_moved => 'Movida a 1Password';

  @override
  String get keys_move_undone => 'Traslado deshecho';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner no superó la comprobación, así que la clave sigue en .env.';
  }
}
