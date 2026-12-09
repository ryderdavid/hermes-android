// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get all_servers => 'Все серверы';

  @override
  String server_menu(String label) {
    return 'Сервер $label: переключить или настройки';
  }

  @override
  String get ask_hermes => 'Спросить Hermes';

  @override
  String get search_chats_and_projects => 'Искать чаты и проекты';

  @override
  String get no_chats_or_projects_match => 'Нет подходящих чатов или проектов.';

  @override
  String get new_chat_action => 'Новый чат';

  @override
  String get summarizing_conversation => 'Подводим итоги разговора…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Разовый вопрос. Автоматически архивируется через 72 часа; всё, что стоит сохранить, останется в памяти.';

  @override
  String get ai_full_text => 'ИИ + полный текст';

  @override
  String get ai_search_model => 'Модель ИИ-поиска';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'ИИ искал: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'Сортировка с помощью ИИ';

  @override
  String get api_key => 'Ключ API';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY из ~/.hermes/.env';

  @override
  String get active => 'Активно';

  @override
  String get activity => 'Активность';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'Активность читает долговременный журнал ходов, чтобы знать, что делает Hermes. Проверьте доступность шлюза и повторите попытку.';

  @override
  String get add => 'Добавить';

  @override
  String get add_connection => 'Добавить подключение';

  @override
  String get add_cron_job => 'Добавить задачу Cron';

  @override
  String get add_gateway_connection => 'Добавить подключение к шлюзу';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Добавить и обновить подключения из резервной копии, остальные сохранить.';

  @override
  String get add_attachment => 'Добавить вложение';

  @override
  String get add_new_cron_job => 'Добавить новую задачу Cron';

  @override
  String get add_to_chat => 'Добавить в чат';

  @override
  String get all_chats => 'Все чаты';

  @override
  String get all_stored_message_content =>
      'Всё сохранённое содержимое сообщений';

  @override
  String get allow_for_this_session => 'Разрешить в этой сессии';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Разрешать совпадающие команды до конца этой сессии Hermes.';

  @override
  String get allow_once => 'Разрешить один раз';

  @override
  String get always_allow => 'Всегда разрешать';

  @override
  String get apply_to_this_chat => 'Применить к этому чату';

  @override
  String get approval_needed => 'Требуется подтверждение';

  @override
  String get approval_needed_description =>
      'Команда ждёт вашего одобрения или отклонения.';

  @override
  String get approve => 'Одобрить';

  @override
  String get archive => 'Архивировать';

  @override
  String get archive_project => 'Архивировать проект';

  @override
  String archive_2(Object projectName) {
    return 'Архивировать $projectName?';
  }

  @override
  String archive_3(Object name) {
    return 'Архивировать $name?';
  }

  @override
  String get archived => 'В архиве';

  @override
  String get archived_conversations_appear_here =>
      'Архивированные диалоги появятся здесь.';

  @override
  String get archived_quick_chats => 'Архивированные быстрые чаты';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Артефакты, вложения и созданные медиа';

  @override
  String get ask_ai_to_find_a_conversation => 'Попросить ИИ найти диалог';

  @override
  String get assets => 'Ресурсы';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Ресурсам нужен серверный авторитетный индекс в шлюзе Hermes, прежде чем их можно будет показывать по проектам.';

  @override
  String get assets_unavailable => 'Ресурсы недоступны';

  @override
  String get attach_image_or_file => 'Прикрепить изображение или файл';

  @override
  String get attachment_drafts => 'Черновики вложений';

  @override
  String attachment_of(Object index, Object total) {
    return 'Вложение $index из $total';
  }

  @override
  String get auto_device_default => 'Автоматически (по умолчанию устройства)';

  @override
  String get auto_archives_after_72_hours => 'Автоархивация через 72 часа';

  @override
  String get automation => 'Автоматизация';

  @override
  String get autonomous_agents => 'Автономные агенты';

  @override
  String get legacy_notice_recovery_off =>
      'Фоновое восстановление для этого чата выключено';

  @override
  String get background_task_completed => 'Фоновая задача завершена';

  @override
  String get background_task_completed_description =>
      'Команда терминала в фоне завершена.';

  @override
  String get backup_restore => 'Резервное копирование и восстановление';

  @override
  String backup_exported(Object destination) {
    return 'Резервная копия экспортирована — $destination';
  }

  @override
  String get base_url => 'Базовый URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'Предпросмотр двоичных файлов недоступен. Скачайте файл, чтобы открыть его.';

  @override
  String get branch => 'Ветка';

  @override
  String get branch_chat => 'Создать ветку чата';

  @override
  String get branch_created_in_hermes_history =>
      'Ветка создана в истории Hermes.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Просматривайте сессии Hermes Agent и управляйте ими с телефона. Подключается к панели управления Hermes в вашей локальной сети.';

  @override
  String get browse_server_files => 'Просмотр файлов сервера';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Просмотр папок miniserver за вашими проектами';

  @override
  String get cancel => 'Отмена';

  @override
  String get cancel_voice_input => 'Отменить голосовой ввод';

  @override
  String cannot_reach(Object host, Object port) {
    return 'Не удаётся подключиться к $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'Не удаётся подключиться к $host:$port. Проверьте хост и порт.';
  }

  @override
  String get change_ai_search_model => 'Сменить модель ИИ-поиска';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Меняет значение по умолчанию для $label. Используйте селектор в чате, чтобы переопределить только этот диалог.';
  }

  @override
  String get chat_actions => 'Действия с чатом';

  @override
  String get chats => 'Чаты';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Чаты этого шлюза пока не группируются. Группировка остаётся на этом телефоне, пока шлюз не сможет размещать проекты.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Чаты этого проекта будут показывать здесь своё состояние и последнюю активность.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Чаты, не назначенные проекту';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Чаты, начатые в этом проекте, появятся здесь на всех устройствах, где выполнен вход в этот Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Проверьте, что шлюз запущен и доступен, и повторите попытку.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Проверьте подключение к панели управления и повторите попытку.';

  @override
  String get check_the_connection_and_try_again =>
      'Проверьте подключение и повторите попытку.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Выберите небольшую модель для переписывания запросов';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Выберите модель ИИ-поиска перед использованием ИИ-поиска.';

  @override
  String get choose_an_active_project_next => 'Затем выберите активный проект';

  @override
  String get choose_files => 'Выбрать файлы';

  @override
  String get choose_image => 'Выбрать изображение';

  @override
  String get choose_images => 'Выбрать изображения';

  @override
  String get choose_its_destination_space => 'Выберите пространство назначения';

  @override
  String get clear_search => 'Очистить поиск';

  @override
  String get close => 'Закрыть';

  @override
  String get code_copied => 'Код скопирован';

  @override
  String approval_code_formatted(String language) {
    return '$language: форматирование';
  }

  @override
  String get approval_code_original => 'Оригинал';

  @override
  String get approval_code_copy_original => 'Копировать оригинал';

  @override
  String get approval_code_copied => 'Скопировано';

  @override
  String get approval_code_layout => 'Вид кода';

  @override
  String get coming_next => 'Скоро';

  @override
  String get command => 'Команда';

  @override
  String get command_line_chats => 'Чаты в командной строке';

  @override
  String get compatibility_mode => 'Режим совместимости';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Настройте корректный URL Desktop Gateway, прежде чем прикреплять файлы.';

  @override
  String get confirm_always_allow => 'Подтвердить «Всегда разрешать»';

  @override
  String get confirm_passphrase => 'Подтвердите парольную фразу';

  @override
  String connecting_to(Object baseUrl) {
    return 'Подключение к $baseUrl...';
  }

  @override
  String get connection_issue => 'Проблема с подключением';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Подключение переключено — текущий ответ продолжится на сервере и автоматически переподключится.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Подключение, внешний вид и настройки устройства';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Контекст: $effectiveContextLength токенов';
  }

  @override
  String get continue_label => 'Продолжить';

  @override
  String get continue_working => 'Продолжить работу';

  @override
  String get conversations_in_this_project => 'Диалоги в этом проекте';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Копировать код';

  @override
  String get copy_message => 'Копировать сообщение';

  @override
  String could_not_branch_chat(Object error) {
    return 'Не удалось создать ветку чата: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Не удалось удалить сессию: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Не удалось отклонить команду: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'Не удалось загрузить модели ИИ-поиска: $error';
  }

  @override
  String get could_not_load_conversations => 'Не удалось загрузить диалоги';

  @override
  String get could_not_load_files => 'Не удалось загрузить файлы';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Не удалось загрузить модели для этого профиля: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Не удалось загрузить больше чатов: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Не удалось открыть панель управления Hermes.';

  @override
  String get could_not_open_this_project => 'Не удалось открыть этот проект';

  @override
  String get could_not_preview_file => 'Не удалось показать предпросмотр файла';

  @override
  String get could_not_reach_hermes => 'Не удалось подключиться к Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Не удалось подключиться к панели управления $host:$dashboardPort или пройти аутентификацию. Проверьте порт и учётные данные.';
  }

  @override
  String get could_not_read_activity => 'Не удалось прочитать активность';

  @override
  String could_not_rename_chat(Object error) {
    return 'Не удалось переименовать чат: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Не удалось отправить подтверждение: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Не удалось пропустить вопрос Hermes.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Не удалось $action проект: $error';
  }

  @override
  String get couldn_t_delete_project => 'Не удалось удалить проект';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Не удалось загрузить запуски: $error';
  }

  @override
  String get couldn_t_move_conversation => 'Не удалось переместить диалог';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Не удалось переместить в $label: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Не удалось подготовить общие файлы.';

  @override
  String get couldn_t_promote_conversation => 'Не удалось повысить диалог';

  @override
  String couldn_t_project(Object action) {
    return 'Не удалось $action проект';
  }

  @override
  String get create => 'Создать';

  @override
  String get create_a_project => 'Создать проект';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Сначала создайте проект — потом в нём смогут жить чаты.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Создайте пространство, чтобы разделить связанные диалоги.';

  @override
  String get create_branch => 'Создать ветку';

  @override
  String get credit_notifications => 'Уведомления о кредитах';

  @override
  String get credit_notifications_description =>
      'Использование кредитов остановлено или возобновлено.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Задачи Cron';

  @override
  String get cron_job_added => 'Задача Cron добавлена';

  @override
  String get cron_job_updated => 'Задача Cron обновлена';

  @override
  String get cron_run => 'Запуск Cron';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Упорядочивание между устройствами и обратимая массовая организация';

  @override
  String get current_profile_default => 'Текущее значение профиля по умолчанию';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Пользовательские параметры прокси и панели управления';

  @override
  String get dark => 'Тёмная';

  @override
  String get dashboard_proxy_settings => 'Настройки панели управления / прокси';

  @override
  String get dashboard_password_optional =>
      'Пароль панели управления (необязательно)';

  @override
  String get dashboard_port => 'Порт панели управления';

  @override
  String get dashboard_username_optional =>
      'Имя пользователя панели управления (необязательно)';

  @override
  String get dashboard_behind_proxy => 'Панель управления за прокси';

  @override
  String get dashboard_path_prefix => 'Префикс пути панели управления';

  @override
  String delegated_task(Object goal) {
    return 'Делегированная задача: $goal';
  }

  @override
  String get delete => 'Удалить';

  @override
  String delete_2(Object name) {
    return 'Удалить «$name»?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return 'Удалить «$title» из удалённой истории Hermes? Это действие нельзя отменить.';
  }

  @override
  String get delete_cron_job => 'Удалить задачу Cron';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Удалить подключения, которых нет в резервной копии.';

  @override
  String delete_failed(Object error) {
    return 'Не удалось удалить: $error';
  }

  @override
  String get delete_project => 'Удалить проект';

  @override
  String get delete_session => 'Удалить сессию?';

  @override
  String delete_3(Object projectName) {
    return 'Удалить $projectName?';
  }

  @override
  String deleted(Object name) {
    return 'Удалено: «$name»';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'Доставка не подтверждена; восстановление без повторной отправки…';

  @override
  String get desktop_gateway_url_optional =>
      'URL Desktop Gateway (необязательно)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'Desktop Gateway не настроен для этого подключения.';

  @override
  String get desktop_app => 'Приложение для компьютера';

  @override
  String get developer_tool_calls => 'Вызовы инструментов разработчика';

  @override
  String get discord_chats => 'Чаты Discord';

  @override
  String get dismiss => 'Скрыть';

  @override
  String get do_not_run_this_command => 'Не выполняйте эту команду.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Документы, архивы, аудио, видео или данные';

  @override
  String get download => 'Скачать';

  @override
  String download_failed(Object error) {
    return 'Ошибка скачивания: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Долговременные факты, которые Hermes хранит о вас';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Долговременная работа в одном из ваших проектов, общая с Desktop.';

  @override
  String get edit => 'Редактировать';

  @override
  String get edit_connection => 'Изменить подключение';

  @override
  String get edit_cron_job => 'Редактировать задачу Cron';

  @override
  String get edit_gateway_connection => 'Изменить подключение к шлюзу';

  @override
  String get edit_and_resend => 'Изменить и отправить снова';

  @override
  String get enable_notifications => 'Включить уведомления';

  @override
  String get enable_notifications_description =>
      'Если выключить, все уведомления ниже отключатся.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Включает вложения файлов через удалённый шлюз Desktop.';

  @override
  String get enter_a_name => 'Введите имя';

  @override
  String get enter_a_passphrase => 'Введите парольную фразу.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Введите парольную фразу для этой резервной копии.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Все диалоги уже назначены проекту.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Всё, что ещё не реализовано нативно, — в веб-панели управления с аутентификацией';

  @override
  String get explain_the_attached_content_clearly =>
      'Объясните прикреплённое содержимое понятно.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Объясните это содержимое понятно:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Явный выбор меняет размер текста специальных возможностей Android; «Система» оставляет его без изменений.';

  @override
  String get export_label => 'Экспорт';

  @override
  String get export_share => 'Экспорт / поделиться';

  @override
  String get external_api_clients => 'Внешние клиенты API';

  @override
  String get extra_high => 'Очень высокий';

  @override
  String get extract_tasks => 'Извлечь задачи';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Извлеките из прикреплённого содержимого решения, сроки, ответственных и выполнимые задачи.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Извлеките из этого содержимого решения, сроки, ответственных и выполнимые задачи:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Не удалось добавить задачу: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Не удалось загрузить задачи Cron';

  @override
  String get failed_to_load_memory => 'Не удалось загрузить память';

  @override
  String get failed_to_load_messages => 'Не удалось загрузить сообщения';

  @override
  String get failed_to_load_settings => 'Не удалось загрузить настройки';

  @override
  String get failed_to_load_skills => 'Не удалось загрузить навыки';

  @override
  String failed_to_update_job(Object error) {
    return 'Не удалось обновить задачу: $error';
  }

  @override
  String failed(Object error) {
    return 'Ошибка: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Файл прикреплён; регистрация в каталоге документов ожидается.';

  @override
  String get file_reference_added_to_chat => 'Ссылка на файл добавлена в чат';

  @override
  String get files => 'Файлы';

  @override
  String get fill_from_document => 'Заполнить из документа';

  @override
  String get folder_is_empty => 'Папка пуста';

  @override
  String get folders => 'Папки';

  @override
  String get full_text => 'Полный текст';

  @override
  String get gateway_api_access => 'Доступ к API шлюза';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Шлюз подключён, но панель управления недоступна или не прошла аутентификацию. Проверьте данные панели или очистите их, чтобы пропустить.';

  @override
  String get gateway_path_prefix => 'Префикс пути шлюза';

  @override
  String get go_to_end => 'В конец';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent для Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes не смог принять ответ. Повторите попытку.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes не смог загрузить ваши сохранённые подключения';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes не принял ответ. Повторите попытку.';

  @override
  String get hermes_is_responding => 'Hermes отвечает…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes ждёт вашего ввода…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes сохраняет активным масштабирование текста специальных возможностей Android.';

  @override
  String get hermes_needs_your_input => 'Hermes нужен ваш ввод';

  @override
  String get hermes_profile_optional => 'Профиль Hermes (необязательно)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Профиль Hermes должен быть простым именем профиля, например «sol», а не путём.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Восстановление Hermes недоступно: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes безопасно остановил восстановление. Промпт не отправлялся повторно.';

  @override
  String get hide_passphrase => 'Скрыть парольную фразу';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'Главной странице нужны ваши недавние чаты, чтобы знать, что заслуживает внимания. Проверьте доступность шлюза и повторите попытку.';

  @override
  String get host => 'Хост';

  @override
  String get image_selection_was_interrupted_try_again =>
      'Выбор изображения был прерван. Повторите попытку.';

  @override
  String get import_label => 'Импорт';

  @override
  String get inbox => 'Входящие';

  @override
  String get inbox_is_clear => 'Входящие пусты';

  @override
  String get input_needed => 'Требуется ввод';

  @override
  String get input_needed_description =>
      'Hermes задал вопрос или запрашивает пароль либо секрет.';

  @override
  String get insert_a_remote_file_reference =>
      'Вставить удалённую ссылку @file';

  @override
  String get invalid_port_number => 'Недопустимый номер порта.';

  @override
  String get job_paused => 'Задача приостановлена';

  @override
  String get job_resumed => 'Задача возобновлена';

  @override
  String get job_triggered => 'Задача запущена';

  @override
  String get label => 'Метка';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Последняя активность $day.$month.$year';
  }

  @override
  String last(Object lastRun) {
    return 'Последний: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Оставьте пустым для значения по умолчанию (8642; 443 с https)';

  @override
  String get leave_blank_for_default_9119 =>
      'Оставьте пустым для значения по умолчанию (9119)';

  @override
  String get light => 'Светлая';

  @override
  String listening(Object elapsed) {
    return 'Слушаю • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Слушаю, прошло: $elapsed';
  }

  @override
  String get load_more => 'Загрузить ещё…';

  @override
  String get loading => 'Загрузка';

  @override
  String get location => 'Местоположение';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Убедитесь, что сервер API шлюза запущен\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Совпадение: $name · $assigned';
  }

  @override
  String get memory => 'Память';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'Записи памяти — это факты между сессиями, которые помнит агент.\nОни настраиваются в ~/.hermes/config.yaml';

  @override
  String get merge => 'Объединить';

  @override
  String get message => 'Сообщение';

  @override
  String get message_hermes => 'Написать Hermes…';

  @override
  String get composer_tap_to_type => 'Нажмите, чтобы ввести…';

  @override
  String get message_actions => 'Действия с сообщением';

  @override
  String get message_copied => 'Сообщение скопировано';

  @override
  String get migrating => 'Миграция…';

  @override
  String get migration_complete => 'Миграция завершена';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'Миграция не удалась. Локальные пространства остались без изменений.';

  @override
  String get migration_incomplete => 'Миграция не завершена';

  @override
  String get migration_preview => 'Предпросмотр миграции';

  @override
  String get model => 'Модель';

  @override
  String get model_and_thinking_for_this_chat =>
      'Модель и рассуждения для этого чата';

  @override
  String model_was_not_changed(Object error) {
    return 'Модель не изменена: $error';
  }

  @override
  String get move_attachment_next => 'Переместить вложение вперёд';

  @override
  String get move_attachment_previous => 'Переместить вложение назад';

  @override
  String get move_chat => 'Переместить чат';

  @override
  String get move_conversation => 'Переместить диалог';

  @override
  String get move_to_project => 'Переместить в проект';

  @override
  String get move_to_space => 'Переместить в пространство';

  @override
  String get moved_to_a_project => 'Перемещено в проект';

  @override
  String moved_to(Object label) {
    return 'Перемещено в $label';
  }

  @override
  String get name => 'Имя';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Имя, промпт и расписание обязательны';

  @override
  String get nav_activity => 'Актив';

  @override
  String get nav_projects => 'Проект';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Требуется контракт сортировки с учётом исправлений в шлюзе Hermes.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Требуется доступная панель управления Hermes. Проверьте хост, порт и учётные данные этого подключения.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Требуется серверный авторитетный индекс ресурсов в шлюзе Hermes.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Требуются контракты порядка закрепления, массовых изменений и отмены в шлюзе Hermes.';

  @override
  String get needs_you => 'Требует внимания';

  @override
  String get new_label => 'Новое';

  @override
  String get new_chat => 'Новый чат';

  @override
  String get new_chat_2 => 'Новый чат';

  @override
  String new_chat_3(Object projectName) {
    return 'Новый чат · $projectName';
  }

  @override
  String get new_project => 'Новый проект';

  @override
  String get new_space => 'Новое пространство';

  @override
  String next(Object nextRun) {
    return 'Следующий: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx внедряет аутентификацию — приложение отправляет чистые запросы';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'Голоса TTS не найдены.\nУстановите Google Text-to-Speech и скачайте голосовые данные.';

  @override
  String get no_active_projects_on_this_gateway =>
      'Нет активных проектов на этом шлюзе';

  @override
  String get no_activity_yet => 'Пока нет активности';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Нет чатов, которые заблокированы, выполняются или ждут возобновления. Начните новый, когда будете готовы.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Ни один чат в этом проекте не соответствует «$searchQuery».';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'В этом пространстве пока нет чатов. Нажмите +, чтобы начать.';

  @override
  String get no_chats_yet => 'Пока нет чатов';

  @override
  String get no_connections => 'Нет подключений';

  @override
  String get no_conversation_matches_this_view =>
      'Ни один диалог не соответствует этому представлению.';

  @override
  String get no_cron_jobs => 'Нет задач Cron';

  @override
  String get no_folders_yet => 'Пока нет папок';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'Для этого подключения не найдено локальных пространств, поэтому проекты уже являются единственной используемой организацией.';

  @override
  String get no_matches => 'Нет совпадений';

  @override
  String get no_memory_entries => 'Нет записей памяти';

  @override
  String get no_message_content_matches =>
      'Нет совпадений в содержимом сообщений';

  @override
  String get no_new_messages => 'Нет новых сообщений';

  @override
  String get no_projects_yet => 'Пока нет проектов';

  @override
  String get no_runs_yet => 'Пока нет запусков.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Ни один серверный проект не соответствует этому имени · $assigned';
  }

  @override
  String get no_sessions_yet => 'Пока нет сессий';

  @override
  String get no_skills_found => 'Навыки не найдены';

  @override
  String get no_spaces_on_this_device => 'На этом устройстве нет пространств';

  @override
  String get no_text_shared => 'Текст не передан';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Ни один ход не заблокирован, не выполняется и не завершён недавно. Начатая работа появится здесь.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Ни один ход не требует вашего ввода и не завершился ошибкой.';

  @override
  String get no_unassigned_chats => 'Нет неназначенных чатов.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'За последние семь дней ничего не изменилось.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Пока ничего не перемещено — это лишь то, что сделала бы миграция.';

  @override
  String get nothing_here => 'Здесь ничего нет';

  @override
  String get nothing_is_running => 'Ничего не выполняется';

  @override
  String get nothing_needs_you => 'Ничего не требует вашего внимания';

  @override
  String get nothing_to_migrate => 'Нечего переносить';

  @override
  String get notifications => 'Уведомления';

  @override
  String get notifications_permission_denied =>
      'Уведомления заблокированы на уровне системы. Разрешите их для этого приложения в настройках Android.';

  @override
  String get off_no_thinking => 'Выключено (без рассуждений)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Не в сети — показана последняя известная активность.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Не в сети — показаны последние известные чаты';

  @override
  String get offline_showing_the_last_known_projects =>
      'Не в сети — показаны последние известные проекты.';

  @override
  String get on_this_device => 'На этом устройстве';

  @override
  String get on_device => 'На устройстве';

  @override
  String get open_inbox => 'Открыть входящие';

  @override
  String open_inbox_2(Object count) {
    return 'Открыть входящие ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Открыть панель управления Hermes';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Необязательно. Для вкладок «Память», «Cron», «Навыки» и «Настройки». Оставьте пустым, чтобы использовать стандартный порт панели (9119) без входа.';

  @override
  String get organization => 'Организация';

  @override
  String get other_answer => 'Другой ответ';

  @override
  String get overview => 'Обзор';

  @override
  String get passphrase => 'Парольная фраза';

  @override
  String get password_optional => 'Пароль (необязательно)';

  @override
  String get phone_or_tablet => 'Телефон или планшет';

  @override
  String get pin_batch_and_undo => 'Закрепление, массовые операции и отмена';

  @override
  String get plugin_notifications => 'Уведомления плагинов';

  @override
  String get plugin_notifications_description =>
      'Шлюз отправил уведомление, пока приложение было в фоне.';

  @override
  String get port => 'Порт';

  @override
  String get preparing_attachments => 'Подготовка вложений…';

  @override
  String get preview_truncated => 'Предпросмотр усечён';

  @override
  String get preview_unavailable => 'Предпросмотр недоступен';

  @override
  String get profile => 'Профиль';

  @override
  String get profile_default_model => 'Модель профиля по умолчанию';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Значение профиля по умолчанию: $selectedModel. Чаты с собственной моделью сохраняют это переопределение.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Профиль, от имени которого работает это подключение, когда панель обслуживает несколько профилей. Оставьте пустым для изолированной панели для каждого профиля.';

  @override
  String get project => 'Проект';

  @override
  String get project_actions => 'Действия с проектом';

  @override
  String get project_chat => 'Чат проекта';

  @override
  String get project_chats_unavailable => 'Чаты проекта недоступны';

  @override
  String get projects => 'Проекты';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Проекты объединяют связанные чаты, файлы и активность и синхронизируются с Hermes на вашем компьютере.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Проектам нужно подключение к Desktop Gateway. Добавьте URL Desktop Gateway к этому подключению, чтобы упорядочить чаты на всех устройствах.';

  @override
  String get projects_unavailable => 'Проекты недоступны';

  @override
  String get projects_activity_new_navigation =>
      'Проекты, Активность — новая навигация';

  @override
  String get promote_to_project => 'Повысить до проекта';

  @override
  String get prompt => 'Промпт';

  @override
  String get protect_this_backup => 'Защитить эту резервную копию';

  @override
  String get provider => 'Провайдер';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'Прокси внедряет аутентификацию; приложение отправляет чистые запросы';

  @override
  String get quick_chat => 'Быстрый чат';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Быстрые чаты появляются здесь после окончания срока хранения.';

  @override
  String get read_aloud => 'Читать вслух';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'Чтение вслух недоступно на этом устройстве';

  @override
  String get reading_response_aloud => 'Чтение ответа вслух';

  @override
  String get ready_to_upload => 'Готово к отправке';

  @override
  String get reasoning => 'Рассуждения';

  @override
  String get recently_completed => 'Недавно завершено';

  @override
  String get recently_active => 'Недавно активен';

  @override
  String get recovering_hermes => 'Восстановление Hermes…';

  @override
  String get refresh => 'Обновить';

  @override
  String get regenerate_response => 'Сгенерировать ответ заново';

  @override
  String get remove_attachment => 'Убрать вложение';

  @override
  String get rename => 'Переименовать';

  @override
  String get rename_chat => 'Переименовать чат';

  @override
  String get rename_project => 'Переименовать проект';

  @override
  String get rename_space => 'Переименовать пространство';

  @override
  String rename_2(Object projectName) {
    return 'Переименовать $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Переименовать $name';
  }

  @override
  String get replace => 'Заменить';

  @override
  String get repositories => 'Репозитории';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Изучите прикреплённое содержимое, проверьте важные утверждения и укажите источники.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Изучите это содержимое, проверьте важные утверждения и укажите источники:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Сброс не удался: $retryError. Возможно, потребуется переустановить защищённое хранилище.';
  }

  @override
  String get reset_saved_connections => 'Сбросить сохранённые подключения';

  @override
  String get responding => 'Отвечает…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Ответ закрыт локально; не удалось остановить шлюз: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Ответ закрыт локально; активный ход шлюза не найден.';

  @override
  String get response_complete => 'Ответ готов';

  @override
  String get response_complete_description =>
      'Ход завершился, пока приложение было в фоне.';

  @override
  String get response_ready => 'Ответ готов';

  @override
  String get response_stopped => 'Ответ остановлен.';

  @override
  String get restore => 'Восстановить';

  @override
  String get restore_configuration => 'Восстановить конфигурацию';

  @override
  String get restore_project => 'Восстановить проект';

  @override
  String get retry => 'Повторить';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Не удалось повторить для $name. Черновик и промпт сохранены.';
  }

  @override
  String get retry_upload => 'Повторить отправку';

  @override
  String retrying(Object name) {
    return 'Повторная попытка: $name…';
  }

  @override
  String get review_local_spaces => 'Проверить локальные пространства';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Проверить или повысить быстрые чаты с истёкшим сроком хранения';

  @override
  String get review_the_attached_content =>
      'Проверьте прикреплённое содержимое.';

  @override
  String get run_only_this_command => 'Выполните только эту команду.';

  @override
  String get running_now => 'Выполняется';

  @override
  String get save => 'Сохранить';

  @override
  String get save_changes => 'Сохранить изменения';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Сохраните постоянное правило в конфигурации Hermes.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Сохраните долговременные факты из прикреплённого содержимого в память и подтвердите, что сохранено.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Сохраните долговременные факты из этого содержимого в память и подтвердите, что сохранено:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Сохраните подключения и настройки в зашифрованный файл, а затем восстановите их после переустановки или на другом устройстве.';

  @override
  String save_2(Object filename) {
    return 'Сохранить $filename';
  }

  @override
  String get schedule => 'Расписание';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Запланированные задачи и их последние запуски';

  @override
  String get scheduled_tasks => 'Запланированные задачи';

  @override
  String get script_only_no_agent => 'Только скрипт (без агента)';

  @override
  String get scroll_horizontally => 'Прокрутить по горизонтали';

  @override
  String get search_all_chats => 'Искать во всех чатах';

  @override
  String get search_all_message_content =>
      'Искать во всём содержимом сообщений';

  @override
  String get search_chats => 'Искать чаты';

  @override
  String get search_conversations => 'Искать диалоги';

  @override
  String get search_loaded_chats => 'Искать в загруженных чатах';

  @override
  String get search_mode => 'Режим поиска';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Выберите один вариант или введите другой ответ.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Выберите один или несколько вариантов и продолжите.';

  @override
  String get select_text => 'Выделить текст';

  @override
  String get send => 'Отправить';

  @override
  String send_failed(Object error) {
    return 'Ошибка отправки: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Отправлено — ждём подтверждения от Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Отправлено — Hermes ещё работает. Ответ появится здесь, когда он закончит.';

  @override
  String get send_message => 'Отправить сообщение';

  @override
  String get send_test_notification => 'Отправить тестовое уведомление';

  @override
  String get session_sources => 'Источники сессий';

  @override
  String get session_deleted_from_remote_hermes =>
      'Сессия удалена из удалённого Hermes.';

  @override
  String session_search_failed(Object error) {
    return 'Ошибка поиска сессий: $error';
  }

  @override
  String get set_profile_default => 'Сделать значением профиля по умолчанию';

  @override
  String get settings => 'Настройки';

  @override
  String get share_to_hermes => 'Поделиться с Hermes';

  @override
  String get show_passphrase => 'Показать парольную фразу';

  @override
  String get show_message_metadata_description =>
      'Для отладки: показывает сохранённые поля каждого сообщения';

  @override
  String get signal_messages => 'Сообщения Signal';

  @override
  String get skills => 'Навыки';

  @override
  String skills_2(Object count) {
    return 'Навыки ($count)';
  }

  @override
  String get skills_and_tools => 'Навыки и инструменты';

  @override
  String get skip => 'Пропустить';

  @override
  String get slack_chats => 'Чаты Slack';

  @override
  String source(Object source) {
    return 'Источник: $source';
  }

  @override
  String get space_actions => 'Действия с пространством';

  @override
  String get spaces => 'Пространства';

  @override
  String get speak_to_hermes => 'Поговорить с Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'Распознавание речи недоступно';

  @override
  String get spoken_replies => 'Голосовые ответы';

  @override
  String get spoken_replies_off => 'Голосовые ответы выключены';

  @override
  String get spoken_replies_on => 'Голосовые ответы включены';

  @override
  String get stalled_no_update_from_hermes =>
      'Застряло — нет обновлений от Hermes';

  @override
  String get start_something_new => 'Начать что-то новое';

  @override
  String get start_voice_input => 'Начать голосовой ввод';

  @override
  String get starting_hermes => 'Запуск Hermes…';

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
    return 'Версия $n';
  }

  @override
  String get design_artifact_superseded => 'Заменена';

  @override
  String get design_artifact_latest => 'Последняя';

  @override
  String get design_artifact_current => 'Показана';

  @override
  String get design_artifact_revisions => 'Версии';

  @override
  String get design_artifact_open_full_view => 'Открыть в полном виде';

  @override
  String design_artifact_based_on(int n) {
    return 'На основе версии $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, версия $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, версия $n, заменена';
  }

  @override
  String get full_view_reply => 'Ответ';

  @override
  String get still_loading_your_projects => 'Ваши проекты всё ещё загружаются.';

  @override
  String get stop => 'Стоп';

  @override
  String get stop_response => 'Остановить ответ';

  @override
  String get stop_voice_input => 'Остановить голосовой ввод';

  @override
  String get submitted_waiting_for_hermes => 'Отправлено, ожидание Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Предлагать проекты и учиться на ваших исправлениях';

  @override
  String get summarize_the_attached_content =>
      'Суммируйте прикреплённое содержимое.';

  @override
  String summarize_this_content(Object text) {
    return 'Суммируйте это содержимое:\n\n$text';
  }

  @override
  String get switch_profile => 'Сменить профиль';

  @override
  String get system => 'Системная';

  @override
  String get take_photo => 'Сделать фото';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Нажмите +, чтобы добавить удалённый шлюз Hermes\n(сервер API, порт 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Нажмите кнопку +, чтобы начать новый чат';

  @override
  String get telegram_messages => 'Сообщения Telegram';

  @override
  String get terminal_sessions => 'Сессии терминала';

  @override
  String get test_notification_body =>
      'Если вы это видите, уведомления работают.';

  @override
  String get test_notification_sent => 'Тестовое уведомление отправлено.';

  @override
  String get test_notification_title => 'Тест уведомлений Hermes';

  @override
  String get test_notification_unsupported =>
      'Не удалось отправить уведомление — проверьте, разрешены ли уведомления в системе.';

  @override
  String get text_size => 'Размер текста';

  @override
  String get text_size_preview => 'Предпросмотр размера текста';

  @override
  String text_size_2(Object label) {
    return 'Размер текста: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'Ключ API не удалось сохранить безопасно.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'Проект переместится в «Архив». Его чаты и файлы останутся нетронутыми, и вы сможете восстановить его в любое время.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'Проект переместится в «Архив». Его чаты и файлы останутся нетронутыми, и вы сможете восстановить его позже.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'Активный профиль не вернул ни одной доступной модели.';

  @override
  String get the_backup_could_not_be_exported =>
      'Резервную копию не удалось экспортировать.';

  @override
  String get the_backup_could_not_be_restored =>
      'Резервную копию не удалось восстановить.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'Подключение не удалось безопасно удалить.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'Подключение не удалось безопасно сохранить.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'Учётные данные панели управления не удалось безопасно сохранить.';

  @override
  String get the_detached_reply_failed =>
      'Отсоединённый ответ завершился ошибкой.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'Отсоединённый ответ завершился ошибкой: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'Файл содержит ваши ключи API и пароль панели управления, поэтому он зашифрован. Без этой парольной фразы резервную копию нельзя восстановить.';

  @override
  String get the_last_turn_failed => 'Последний ход завершился ошибкой';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'Локальное хранилище подключений повреждено ($errorType). Вы можете сбросить сохранённые подключения и начать заново. Чаты на вашем шлюзе не затронуты.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'Модель лишь переписывает ваш вопрос в короткий полнотекстовый запрос. Hermes использует учётные данные провайдера, уже настроенные на хосте.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'Сервер ещё не сообщил папки для этого проекта. «Файлы» остаются доступными в разделе «Ещё».';

  @override
  String get the_turn_failed => 'Ход завершился ошибкой';

  @override
  String get the_two_passphrases_do_not_match =>
      'Парольные фразы не совпадают.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'Значение отправляется напрямую активному шлюзу Hermes и не сохраняется этим приложением Android.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'В этой папке сервера нет видимых файлов.';

  @override
  String get thinking_effort => 'Усилие рассуждений';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Этот шлюз Hermes пока не поддерживает открытие проектов. Обновите Hermes на сервере, чтобы просматривать проект с телефона.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Этот шлюз Hermes старее серверных проектов, поэтому чаты группируются только на этом устройстве. Обновите Hermes, чтобы одни и те же проекты были на всех устройствах.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Чтобы начать чат в этом проекте, сначала добавьте в него папку. Затем попробуйте ещё раз.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'В этом чате пока нет сообщений в сессии Desktop.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Это создаст постоянное правило в Hermes. Проверьте полную команду перед подтверждением.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Этот шлюз пока не размещает проекты. Обновите шлюз, чтобы упорядочивать чаты на всех устройствах.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Это навсегда удалит проект. Чаты не будут удалены — они вернутся в «Неназначенные».';

  @override
  String get legacy_notice_live_only => 'Ответы не возобновляются в фоне';

  @override
  String get this_week => 'На этой неделе';

  @override
  String get titles_previews_and_models => 'Заголовки, предпросмотры и модели';

  @override
  String get trigger_now => 'Запустить сейчас';

  @override
  String get turn_completed => 'Ход завершён';

  @override
  String get turn_failed => 'Ход не удался';

  @override
  String get turn_failed_description => 'Фоновый ход завершился с ошибкой.';

  @override
  String get turn_recovery_failed => 'Не удалось восстановить ход';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Не удалось подготовить этот файл. Попробуйте другой.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Не удалось подготовить это изображение. Попробуйте другое.';

  @override
  String unable_to_prepare(Object name) {
    return 'Не удалось подготовить $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Не удалось прочитать выбранное изображение. Выбор сохранён.';

  @override
  String get unassigned => 'Неназначенные';

  @override
  String get unassigned_chats => 'Неназначенные чаты';

  @override
  String get untitled_chat => 'Чат без названия';

  @override
  String get untitled_session => 'Сессия без названия';

  @override
  String get update_api_key => 'Обновить ключ API';

  @override
  String get upload_failed => 'Ошибка отправки';

  @override
  String get upload_failed_tap_retry =>
      'Ошибка отправки • нажмите, чтобы повторить';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Отправка $index/$total: $name';
  }

  @override
  String get use_as_is => 'Использовать как есть';

  @override
  String get use_at_least_8_characters => 'Используйте не менее 8 символов.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Для задач Cron на основе скриптов.';

  @override
  String get use_on_device => 'Использовать на устройстве';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Используйте прикреплённое содержимое, чтобы определить и заполнить нужные поля документа или формы. Спрашивайте перед отправкой.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Используйте это содержимое, чтобы определить и заполнить нужные поля документа или формы. Спрашивайте перед отправкой:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Используется для префиксов размещённых путей и для вкладок «Настройки», «Память», «Навыки» и «Cron». Оставьте имя пользователя и пароль пустыми для открытой панели или включите режим прокси, если обратный прокси внедряет аутентификацию панели.';

  @override
  String get username_optional => 'Имя пользователя (необязательно)';

  @override
  String using(Object displayName) {
    return 'Используется $displayName…';
  }

  @override
  String get show_message_metadata => 'Показывать метаданные сообщений';

  @override
  String get voice => 'Голос';

  @override
  String voice_setup_failed(Object error) {
    return 'Ошибка настройки голоса: $error';
  }

  @override
  String get waiting_for_your_input => 'Ожидание вашего ввода';

  @override
  String get what_hermes_knows_how_to_do => 'Что Hermes умеет делать';

  @override
  String get what_should_the_agent_do => 'Что должен сделать агент?';

  @override
  String get whatsapp_messages => 'Сообщения WhatsApp';

  @override
  String get which_project => 'Какой проект?';

  @override
  String get workspace => 'Рабочая область';

  @override
  String get wrap_lines => 'Переносить строки';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Можно прикрепить до $maxRemoteAttachmentDrafts элементов.';
  }

  @override
  String get your_answer => 'Ваш ответ';

  @override
  String get e_g_dashboard => 'напр. /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'напр. /dashboard (путь прокси перед /api/)';

  @override
  String get e_g_profile_peter => 'напр. /profile/peter';

  @override
  String get e_g_sol => 'напр. sol';

  @override
  String get e_g_0_9_or_every_2h => 'напр. 0 9 * * * или every 2h';

  @override
  String get e_g_daily_backup => 'напр. Ежедневная резервная копия';

  @override
  String downloaded(Object filename) {
    return '$filename скачан';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z или hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      'напр. /profile/peter (путь прокси перед /api/ и /v1/)';

  @override
  String and_more(Object count) {
    return 'и ещё $count';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count чата',
      many: '$count чатов',
      few: '$count чата',
      one: '$count чат',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · только на этом устройстве';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пространства',
      many: '$count пространств',
      few: '$count пространства',
      one: '$count пространство',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'новые проекты не нужны';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count проекта для создания',
      many: '$count проектов для создания',
      few: '$count проекта для создания',
      one: '$count проект для создания',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions чатов перенесено · $createdProjects проектов создано';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions чатов остались в локальных пространствах, можно безопасно повторить.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Рекомендуется: маленькая и недорогая';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count сообщ. • $model • $time';
  }

  @override
  String get this_chat => 'этот чат';

  @override
  String get profile_default => 'профиль по умолчанию';

  @override
  String minutes_ago(Object count) {
    return '$count мин назад';
  }

  @override
  String hours_ago(Object count) {
    return '$count ч назад';
  }

  @override
  String days_ago(Object count) {
    return '$count дн назад';
  }

  @override
  String get now_label => 'сейчас';

  @override
  String get latest_label => 'Последнее';

  @override
  String get new_activity_label => 'Новая активность';

  @override
  String new_count_indicator(Object count) {
    return '$count новых';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нового сообщения',
      many: '$count новых сообщений',
      few: '$count новых сообщения',
      one: '$count новое сообщение',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count делегированных задач выполнено';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count делегированных задач активно';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Вы';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Действие';

  @override
  String get destination_label => 'Назначение';

  @override
  String get preview_label => 'Предпросмотр';

  @override
  String get share_action_summarize => 'Суммировать';

  @override
  String get share_action_explain => 'Объяснить';

  @override
  String get share_action_research => 'Исследовать';

  @override
  String get share_action_remember => 'Запомнить';

  @override
  String get text_size_small => 'Маленький';

  @override
  String get text_size_default => 'По умолчанию';

  @override
  String get text_size_large => 'Большой';

  @override
  String get text_size_extra_large => 'Очень большой';

  @override
  String get text_size_use_system_description =>
      'Использовать точно размер текста специальных возможностей Android.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent% от размера текста Android.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count файл(ов) пропущено: лимит, размер, нечитаемый файл или конфиденциальное имя файла.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort теперь применяются только к этому чату.';
  }

  @override
  String get reasoning_minimal => 'Минимальный';

  @override
  String get reasoning_low => 'Низкий';

  @override
  String get reasoning_medium => 'Средний';

  @override
  String get reasoning_high => 'Высокий';

  @override
  String get reasoning_max => 'Максимальный';

  @override
  String get reasoning_ultra => 'Ультра';

  @override
  String get status_running => 'Выполняется';

  @override
  String get status_failed => 'Ошибка';

  @override
  String get status_done => 'Готово';

  @override
  String get status_idle => 'Ожидание';

  @override
  String get upload_status_uploading => 'Отправка';

  @override
  String get upload_status_uploaded => 'Отправлено';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вложения',
      many: '$count вложений',
      few: '$count вложения',
      one: '$count вложение',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'создать';

  @override
  String get action_rename => 'переименовать';

  @override
  String get action_archive => 'архивировать';

  @override
  String get action_restore => 'восстановить';

  @override
  String get action_delete => 'удалить';

  @override
  String get migrate => 'Перенести';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count назначенного чата',
      many: '$count назначенных чатов',
      few: '$count назначенных чата',
      one: '$count назначенный чат',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Сегодня';

  @override
  String get date_yesterday => 'Вчера';

  @override
  String get date_earlier => 'Ранее';

  @override
  String get nav_home => 'Дом';

  @override
  String get nav_more => 'Ещё';

  @override
  String get status_completed => 'Завершено';

  @override
  String get filter_all => 'Все';

  @override
  String get filter_recent => 'Недавние';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Ключ: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nчерез `$provider`';
  }

  @override
  String get deny => 'Отклонить';

  @override
  String get connect => 'Подключиться';

  @override
  String get appearance => 'Внешний вид';

  @override
  String get connection_section => 'Подключение';

  @override
  String get about => 'О приложении';

  @override
  String version_label(Object version) {
    return 'Версия $version';
  }

  @override
  String get matched => 'Совпадение';

  @override
  String get search => 'Поиск';

  @override
  String get on => 'Вкл.';

  @override
  String get off => 'Выкл.';

  @override
  String get reasoning_off => 'Выкл.';

  @override
  String get hermes_response_ready => 'Ответ Hermes готов';

  @override
  String get admin_password_needed => 'Требуется пароль администратора';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes требует пароль sudo для ожидающей команды терминала.';

  @override
  String get sudo_password => 'Пароль sudo';

  @override
  String get secret_needed => 'Требуется секрет';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes требует секрет для ожидающего навыка.';

  @override
  String get secret_value => 'Значение секрета';

  @override
  String get attached_file => 'Прикреплённый файл';

  @override
  String get pin_on_this_device => 'Закрепить на этом устройстве';

  @override
  String get unpin_on_this_device => 'Открепить на этом устройстве';

  @override
  String get pinned_on_this_device => 'Закреплено на этом устройстве';

  @override
  String get could_not_save_chat_pin =>
      'Не удалось сохранить закрепление чата на этом устройстве';

  @override
  String get update_available => 'Доступно обновление';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'На GitHub доступна более новая сборка Hermes Android.';

  @override
  String get release_notes => 'Примечания к выпуску';

  @override
  String get view_release => 'Открыть выпуск';

  @override
  String get skip_this_version => 'Пропустить эту версию';

  @override
  String get later => 'Позже';

  @override
  String get check_for_updates => 'Проверить обновления';

  @override
  String get check_for_updates_on_launch => 'Проверять обновления при запуске';

  @override
  String get you_re_on_the_latest_version => 'У вас уже последняя версия.';

  @override
  String get couldn_t_check_for_updates => 'Не удалось проверить обновления.';

  @override
  String get chat_density => 'Плотность чата';

  @override
  String chat_density_2(Object label) {
    return 'Плотность чата: $label';
  }

  @override
  String get chat_density_comfortable => 'Просторная';

  @override
  String get chat_density_compact => 'Компактная';

  @override
  String get chat_density_comfortable_description =>
      'Более просторные пузыри с подписью отправителя над каждым сообщением.';

  @override
  String get chat_density_compact_description =>
      'Более плотные пузыри без подписи — на экран помещается больше сообщений.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'Компактный режим убирает подписи You и Hermes и уменьшает внутренние отступы, промежутки и боковые поля пузырей.';

  @override
  String get material_you_fork_build => 'Форк Material You';

  @override
  String get fork_repository_on_github => 'Форк на GitHub';

  @override
  String get upstream_project => 'Исходный проект';

  @override
  String get color_label => 'Цвет';

  @override
  String get color_wallpaper => 'Обои';

  @override
  String get color_hermes_gold => 'Золото Hermes';

  @override
  String get color_blue => 'Синий';

  @override
  String get color_green => 'Зелёный';

  @override
  String get color_purple => 'Фиолетовый';

  @override
  String get color_pink => 'Розовый';

  @override
  String get color_wallpaper_description => 'Подстраивается под обои';

  @override
  String get color_wallpaper_unavailable =>
      'Цвета обоев доступны на Android 12 и новее';

  @override
  String get pure_black => 'Чистый чёрный';

  @override
  String get pure_black_description => 'Чёрный фон в тёмной теме';

  @override
  String search_connection(String label) {
    return 'Поиск в $label';
  }

  @override
  String get more_approval_options => 'Другие варианты разрешения';

  @override
  String get appearance_summary => 'Тема, цвет, размер текста и плотность чата';

  @override
  String get theme_label => 'Тема';

  @override
  String get text_and_chats => 'Текст и чаты';

  @override
  String get appearance_preview_question => 'Как будут выглядеть ответы?';

  @override
  String get appearance_preview_answer =>
      'Вот так — ваши цвета и размер текста.';

  @override
  String get chat_icons => 'Значки чатов';

  @override
  String get chat_icons_letter => 'Буква';

  @override
  String get chat_icons_on_device => 'На устройстве';

  @override
  String get chat_icons_by_hermes => 'От Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'Первая буква названия чата в одинаковой форме для всех чатов.';

  @override
  String get chat_icons_on_device_blurb =>
      'Значок подбирается по названию чата на этом телефоне. Мгновенно и приватно, но знает только распространённые темы.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes читает название каждого чата и выбирает значок из набора Material. Пока Hermes не ответит, новый чат показывает значок с устройства.';

  @override
  String get chat_icons_mixed_shapes => 'Разные формы';

  @override
  String get chat_icons_mixed_shapes_description =>
      'У каждого чата своя случайно выбранная форма';

  @override
  String get chat_icons_relabel => 'Подобрать значки заново';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return 'Hermes подобрал: $labelled · в очереди: $waiting';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Отправляются только названия чатов, пакетами, в скрытый чат на $connection. Используется модель профиля по умолчанию.';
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
  String get activity_thinking => 'Размышление';

  @override
  String activity_failed_label(String summary) {
    return 'Ошибка: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Остановлено: $summary';
  }

  @override
  String get activity_state_running => 'Выполняется';

  @override
  String get activity_state_completed => 'Завершено';

  @override
  String get activity_state_failed => 'Ошибка';

  @override
  String get activity_show_details => 'Показать подробности';

  @override
  String get improvement_label => 'Улучшение:';

  @override
  String get activity_hide_details => 'Скрыть подробности';

  @override
  String activity_completed_in(String duration) {
    return 'Завершено за $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Ошибка через $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'Работа заняла $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполнено $count шага',
      many: 'Выполнено $count шагов',
      few: 'Выполнено $count шага',
      one: 'Выполнен $count шаг',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Показать шаги';

  @override
  String get turn_fold_hide_steps => 'Скрыть шаги';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes мин $seconds с';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds с';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполнено $count команды',
      many: 'Выполнено $count команд',
      few: 'Выполнено $count команды',
      one: 'Выполнена $count команда',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Прочитано $count файла',
      many: 'Прочитано $count файлов',
      few: 'Прочитано $count файла',
      one: 'Прочитан $count файл',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменено $count файла',
      many: 'Изменено $count файлов',
      few: 'Изменено $count файла',
      one: 'Изменён $count файл',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполнено $count поиска',
      many: 'Выполнено $count поисков',
      few: 'Выполнено $count поиска',
      one: 'Выполнен $count поиск',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tool: $count вызова',
      many: '$tool: $count вызовов',
      few: '$tool: $count вызова',
      one: '$tool: $count вызов',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Выполнение команд';

  @override
  String get activity_sheet_arguments => 'Аргументы';

  @override
  String get activity_sheet_output => 'Вывод';

  @override
  String get activity_sheet_output_truncated => 'Вывод сокращён';

  @override
  String get activity_sheet_details => 'Подробности';

  @override
  String get thread_state_running => 'Выполняется';

  @override
  String get thread_state_needs_you => 'Ждёт вас';

  @override
  String get thread_state_done => 'Готово';

  @override
  String get thread_state_failed => 'Ошибка';

  @override
  String get thread_state_stopped => 'Остановлен';

  @override
  String get thread_state_queued => 'В очереди';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count инструмента',
      many: '$count инструментов',
      few: '$count инструмента',
      one: '$count инструмент',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Поток';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'Выполняется';

  @override
  String get kanban_status_queued => 'В очереди';

  @override
  String get kanban_status_blocked => 'Заблокирована';

  @override
  String get kanban_status_review => 'На проверке';

  @override
  String get kanban_status_done => 'Готово';

  @override
  String get kanban_read_only =>
      'Здесь только просмотр · без управления и остановки';

  @override
  String get kanban_latest_update => 'Последнее обновление';

  @override
  String get kanban_why_blocked => 'Почему заблокирована';

  @override
  String get kanban_run_transcript => 'Журнал запуска';

  @override
  String get kanban_run_history => 'История запусков';

  @override
  String kanban_run_label(int number, String status) {
    return 'Запуск $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Прерван';

  @override
  String get kanban_run_failed => 'Сбой';

  @override
  String get kanban_run_timed_out => 'Превышено время';

  @override
  String get kanban_run_released => 'Возвращён в очередь';

  @override
  String get kanban_run_unknown => 'Статус неизвестен';

  @override
  String get kanban_no_run_yet => 'Запусков пока нет';

  @override
  String get kanban_no_run_yet_body =>
      'Задача в очереди. Активность появится здесь, когда запустится исполнитель.';

  @override
  String get kanban_no_transcript => 'Для этого запуска нет журнала.';

  @override
  String get kanban_transcript_failed => 'Не удалось загрузить журнал.';

  @override
  String get threads_all => 'Все';

  @override
  String get threads_paused_chip => 'Пауза';

  @override
  String get threads_title => 'Потоки';

  @override
  String threads_slots_in_use(int used, int limit) {
    return 'Занято слотов: $used из $limit';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активного потока',
      many: '$count активных потоков',
      few: '$count активных потока',
      one: '$count активный поток',
      zero: 'Нет активных потоков',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Предыдущие потоки';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count завершено в этом чате',
      many: '$count завершено в этом чате',
      few: '$count завершено в этом чате',
      one: '$count завершён в этом чате',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Остановить поток';

  @override
  String get threads_stop_all => 'Остановить все';

  @override
  String get threads_stop_all_title => 'Остановить все потоки?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Будут прерваны $count выполняющихся потока в этом чате.',
      many: 'Будут прерваны $count выполняющихся потоков в этом чате.',
      few: 'Будут прерваны $count выполняющихся потока в этом чате.',
      one: 'Будет прерван $count выполняющийся поток в этом чате.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Приостановить новые потоки';

  @override
  String get threads_resume_new => 'Возобновить новые потоки';

  @override
  String get threads_pause_gateway_wide =>
      'Приостанавливает новые потоки во всех чатах этого шлюза. Запущенные потоки продолжают работу.';

  @override
  String get threads_paused_gateway_wide =>
      'Новые потоки приостановлены во всех чатах этого шлюза.';

  @override
  String threads_action_failed(String error) {
    return 'Не удалось связаться со шлюзом: $error';
  }

  @override
  String get threads_already_finished => 'Этот поток уже завершился.';

  @override
  String thread_of_chat(String chat) {
    return 'Поток чата «$chat»';
  }

  @override
  String get thread_live => 'В эфире';

  @override
  String get thread_task_title => 'Задача от координатора';

  @override
  String get thread_history_unavailable =>
      'Не удалось загрузить сохранённую запись.';

  @override
  String get thread_history_partial => 'Более ранние шаги недоступны.';

  @override
  String get thread_live_tail_truncated =>
      'Показана последняя активность. Более ранние шаги появятся, когда поток завершится.';

  @override
  String get thread_no_activity_yet => 'В этом потоке пока ничего нет.';

  @override
  String get thread_live_unavailable =>
      'Ход выполнения этого потока сейчас недоступен. Полная запись появится, когда поток завершится.';

  @override
  String get thread_live_failed =>
      'Не удалось загрузить ход выполнения. Повторная попытка будет автоматической.';

  @override
  String get thread_queued_waiting => 'Ожидает свободный слот';

  @override
  String thread_queue_position(int position) {
    return 'Позиция в очереди: $position';
  }

  @override
  String get thread_steer_hint => 'Направить этот поток…';

  @override
  String get thread_steer_send => 'Направить';

  @override
  String get thread_steer_sent =>
      'Указание поставлено в очередь на следующий шаг потока.';

  @override
  String get thread_steer_acknowledged => 'Поток принял ваше указание.';

  @override
  String get thread_steer_did_not_land =>
      'Поток завершился раньше, чем дошло ваше указание. Текст сохранён — его можно отправить как продолжение.';

  @override
  String get thread_steer_unsupported => 'Этот поток не принимает указания.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Этот шлюз не умеет направлять потоки.';

  @override
  String thread_steer_failed(String error) {
    return 'Не удалось отправить указание: $error';
  }

  @override
  String get thread_follow_up_hint => 'Отправить продолжение…';

  @override
  String get thread_follow_up_send => 'Продолжить поток';

  @override
  String get thread_continue_queued =>
      'Продолжение поставлено в очередь. Оно начнётся, когда освободится слот.';

  @override
  String get thread_continue_started => 'Поток снова выполняется.';

  @override
  String thread_continue_rejected(String reason) {
    return 'Шлюз отклонил продолжение: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Не удалось отправить продолжение: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Запущено $count потока',
      many: 'Запущено $count потоков',
      few: 'Запущено $count потока',
      one: 'Запущен $count поток',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · завершён';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · ошибка';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · остановлен';
  }

  @override
  String get thread_report_no_summary => 'Поток не вернул сводку.';

  @override
  String get thread_report_show_full => 'Показать весь отчёт';

  @override
  String get thread_report_show_less => 'Свернуть';

  @override
  String get thread_open => 'Открыть поток';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Продолжить: $goal';
  }

  @override
  String get thread_continue_dialog_hint => 'Что ему сделать дальше?';

  @override
  String thread_update_title(String goal) {
    return '$goal · обновление';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal спрашивает';
  }

  @override
  String thread_updates_merged(int count) {
    return 'Объединено обновлений: $count';
  }

  @override
  String get thread_reply => 'Ответить';

  @override
  String get thread_let_coordinator_decide => 'Пусть решит координатор';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Ответить: $goal';
  }

  @override
  String get thread_reply_hint => 'Ваш ответ';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Вы ответили: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'Координатор ответил: $answer';
  }

  @override
  String get thread_question_answered => 'Ответ дан.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'Координатор ответил.';

  @override
  String get thread_question_deciding =>
      'Координатора попросили принять решение…';

  @override
  String get thread_question_expired =>
      'Срок ответа истёк. Поток продолжил работу.';

  @override
  String get thread_question_cancelled => 'Поток перестал ждать ответа.';

  @override
  String get thread_question_closed => 'Ответ больше не ожидается.';

  @override
  String thread_reply_failed(String error) {
    return 'Не удалось отправить ответ: $error';
  }

  @override
  String get coordinator_mode => 'Режим координатора';

  @override
  String get coordinator_mode_subtitle => 'Передавать долгую работу потокам';

  @override
  String get coordinator_mode_unavailable => 'Нужно обновить шлюз';

  @override
  String get coordinator_default_new_chats =>
      'Новые чаты в режиме координатора';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'Основной чат передаёт долгую работу фоновым потокам.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Не удалось изменить режим координатора: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'От потока: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Поток завершён';

  @override
  String get thread_notification_failed_title => 'Поток завершился с ошибкой';

  @override
  String get thread_notification_question_title => 'Поток ждёт вас';

  @override
  String get thread_notification_private_finished => 'Поток завершился.';

  @override
  String get thread_notification_private_attention =>
      'Поток требует вашего внимания.';

  @override
  String get notification_hide_content => 'Скрывать содержимое уведомлений';

  @override
  String get notification_hide_content_subtitle =>
      'Уведомления о потоках сообщают только, что поток завершился или требует внимания.';

  @override
  String get surfaces_setting_title =>
      'Разрешить Hermes показывать интерактивные карточки';

  @override
  String get surfaces_setting_subtitle =>
      'Ответы могут приходить в виде карточек с элементами управления. Действует со следующего подключения.';

  @override
  String get surface_untitled => 'Карточка';

  @override
  String get surface_status_streaming => 'Hermes рисует эту карточку…';

  @override
  String get surface_stream_drawing => 'Рисуется…';

  @override
  String get surface_stream_drawing_controls =>
      'Рисуется… кнопки заработают, когда карточка будет готова';

  @override
  String get surface_stream_arriving => 'Карточка загружается';

  @override
  String surface_stream_ready(Object title) {
    return '$title, карточка готова';
  }

  @override
  String get surface_stream_failed => 'Не удалось завершить карточку.';

  @override
  String get surface_status_waiting => 'Hermes ждёт вашего ответа';

  @override
  String get surface_status_answered => 'Отвечено';

  @override
  String get surface_status_loading => 'Загрузка карточки…';

  @override
  String get surface_note_unsupported =>
      'Показан текст: приложение пока не умеет рисовать эту карточку.';

  @override
  String get text_only_turn_mark => 'Ответ локальной модели, только текст';

  @override
  String get surface_note_failed =>
      'Показан текст: карточку не удалось нарисовать.';

  @override
  String get surface_note_removed => 'Эта карточка удалена.';

  @override
  String get surface_note_error => 'Hermes не смог завершить эту карточку.';

  @override
  String get surface_note_unavailable =>
      'Показан текст: карточку не удалось загрузить.';

  @override
  String get surface_action_failed =>
      'Не удалось отправить. Повторите попытку.';

  @override
  String get surface_action_busy => 'Hermes занят. Повторите чуть позже.';

  @override
  String get surface_action_stale =>
      'Карточка изменилась. Показана последняя версия.';

  @override
  String get surface_action_closed =>
      'Эта карточка больше не принимает действия.';

  @override
  String get surface_action_sent => 'Отправлено Hermes';

  @override
  String get surface_local_change_not_kept =>
      'Ваше прежнее изменение не сохранено. С тех пор карточка изменилась.';

  @override
  String get artifact_poster_capture_failed =>
      'Не удалось создать предпросмотр этой страницы.';

  @override
  String get surface_a11y_status_ok => 'ОК';

  @override
  String get surface_a11y_status_warning => 'Предупреждение';

  @override
  String get surface_a11y_status_error => 'Ошибка';

  @override
  String get surface_a11y_status_info => 'Информация';

  @override
  String get surface_a11y_status_pending => 'Ожидание';

  @override
  String get surface_a11y_status_running => 'Выполняется';

  @override
  String get surface_a11y_trend_up => 'рост';

  @override
  String get surface_a11y_trend_down => 'снижение';

  @override
  String get surface_a11y_trend_flat => 'без изменений';

  @override
  String get surface_a11y_progress_unknown => 'Выполняется';

  @override
  String get surface_expand => 'Развернуть';

  @override
  String get canvas_empty =>
      'Этот холст пуст. Откройте его, чтобы начать рисовать.';

  @override
  String canvas_elements_count(Object count) {
    return 'Элементы: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Связи: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Изменено $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'Не показано в этом предпросмотре: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Предпросмотр холста. $summary';
  }

  @override
  String get canvas_card_stale => 'Устарело';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Устарело · последнее чтение $time';
  }

  @override
  String get canvas_card_never_read => 'Устарело · не читалось';

  @override
  String get canvas_status_running => 'Выполняется';

  @override
  String get canvas_status_waiting => 'Ожидает';

  @override
  String get canvas_status_done => 'Готово';

  @override
  String get canvas_status_failed => 'Сбой';

  @override
  String get canvas_status_open => 'Открыто';

  @override
  String get canvas_status_closed => 'Закрыто';

  @override
  String get canvas_status_unknown => 'Неизвестно';

  @override
  String get canvas_mode_edit => 'Редактирование';

  @override
  String get canvas_mode_read => 'Только чтение';

  @override
  String get canvas_read_unsupported =>
      'Этот шлюз не может сохранять изменения холста.';

  @override
  String get canvas_read_closed => 'Этот холст закрыт.';

  @override
  String get canvas_read_offline =>
      'Нет соединения. Подключитесь снова, чтобы продолжить.';

  @override
  String get canvas_offline_queued =>
      'Нет соединения. Изменения сохранятся после подключения.';

  @override
  String get canvas_note_edits_lost =>
      'Некоторые изменения не удалось сохранить. Показан сохранённый холст.';

  @override
  String get canvas_note_refused =>
      'Это изменение отклонено. Показан сохранённый холст.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Это изменение превышает лимит холста: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Этот шлюз пока не принимает это действие с холста.';

  @override
  String get canvas_note_ref_unavailable => 'Не удалось открыть.';

  @override
  String get canvas_note_export_failed => 'Не удалось экспортировать холст.';

  @override
  String get canvas_note_image_failed => 'Не удалось добавить изображение.';

  @override
  String get canvas_note_dismiss => 'Скрыть';

  @override
  String get canvas_share => 'Поделиться как изображением';

  @override
  String get canvas_add_image => 'Добавить изображение';

  @override
  String get canvas_unavailable => 'Холст нельзя показать на этом устройстве.';

  @override
  String get mock_studio_unavailable =>
      'Studio нельзя показать на этом устройстве. Макет описан ниже.';

  @override
  String canvas_selection_chip(Object label) {
    return 'О: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'О: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Снять выделение на холсте';

  @override
  String get canvas_selection_not_sent =>
      'Этот шлюз пока не может получать выделение с холста. Сообщение отправляется без него.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Последнее чтение $time';
  }

  @override
  String get canvas_ref_thread => 'Поток';

  @override
  String get canvas_ref_bead => 'Задача';

  @override
  String get canvas_ref_session => 'Чат';

  @override
  String get canvas_ref_artifact => 'Файл';

  @override
  String get canvas_ref_close => 'Закрыть';

  @override
  String get workspace_close => 'Закрыть рабочую область';

  @override
  String get workspace_divider_label => 'Изменить размер панелей';

  @override
  String surface_action_chose(Object choice) {
    return 'Вы выбрали: $choice';
  }

  @override
  String get surface_image_load => 'Загрузить изображение';

  @override
  String get surface_image_placeholder => 'Изображение';

  @override
  String get surface_table_yes => 'Да';

  @override
  String get surface_table_no => 'Нет';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Таблица, строк: $rows. Столбцы: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return 'последнее значение $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return 'значений: $count, от $low до $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return 'Значения: $values';
  }

  @override
  String get surface_source_not_stated => 'Источник не указан';

  @override
  String get surface_provenance_estimate => 'оценка';

  @override
  String get surface_provenance_illustration => 'иллюстрация';

  @override
  String get surface_a11y_estimated => 'оценочные';

  @override
  String get surface_a11y_illustrative => 'иллюстративные';

  @override
  String surface_a11y_interval_level(String level) {
    return 'интервал $level';
  }

  @override
  String get surface_a11y_interval => 'с интервалом';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'интервал от $lo до $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Показано в виде таблицы: $reason';
  }

  @override
  String get surface_chart_table_x => 'Элемент';

  @override
  String get surface_chart_table_value => 'Значение';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count секторов — слишком много для круговой диаграммы';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'значения x смешивают числа и текст';

  @override
  String get surface_chart_unfit_values =>
      'некоторые значения не являются числами';

  @override
  String get surface_chart_unfit_points =>
      'больше точек, чем может отобразить диаграмма';

  @override
  String get surface_chart_unfit_failed => 'не удалось нарисовать диаграмму';

  @override
  String get kanban_board_summary_as_of_fixture => 'пример';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Узлы: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Связи: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from → $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Группа $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Развернуть диаграмму';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count узла',
      many: '$count узлов',
      few: '$count узла',
      one: '$count узел',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Открыть на холсте';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Это подключение не может открывать холсты.';

  @override
  String get surface_diagram_canvas_failed => 'Не удалось открыть холст.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count связи не помещаются на холст и не показаны.',
      many: '$count связей не помещаются на холст и не показаны.',
      few: '$count связи не помещаются на холст и не показаны.',
      one: '$count связь не помещается на холст и не показана.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count участника',
      many: 'Ещё $count участников',
      few: 'Ещё $count участника',
      one: 'Ещё $count участник',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Показать всех участников';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Участники: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from → $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from → $to, без ожидания: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from отвечает $to: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, самому себе: $label';
  }

  @override
  String get surface_frames_previous => 'Предыдущий шаг';

  @override
  String get surface_frames_next => 'Следующий шаг';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Шаг $current из $total: $note';
  }

  @override
  String get surface_frames_list => 'Все шаги';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Рекомендуется';

  @override
  String get surface_choose => 'Выбрать';

  @override
  String surface_a11y_choose(Object option) {
    return 'Выбрать: $option';
  }

  @override
  String get surface_a11y_file => 'Файл';

  @override
  String get surface_a11y_file_image => 'Файл изображения';

  @override
  String get surface_a11y_file_artifact => 'Артефакт';

  @override
  String get surface_form_closed_interrupted =>
      'Форма закрыта: ход был остановлен.';

  @override
  String get surface_form_closed_timeout =>
      'Форма закрыта: ответ не был дан вовремя.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Ваш ответ: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'Источник: $source';
  }

  @override
  String get surface_inspector_setting_title => 'Инспектор карточек';

  @override
  String get surface_inspector_setting_subtitle =>
      'Нажмите и удерживайте интерактивную карточку, чтобы увидеть её ID, ревизию и данные. Для отладки.';

  @override
  String get surface_inspector_title => 'Сведения о карточке';

  @override
  String get surface_inspector_id => 'ID поверхности';

  @override
  String get surface_inspector_name => 'Имя';

  @override
  String get surface_inspector_renderer => 'Рендерер';

  @override
  String get surface_inspector_catalog => 'Каталог';

  @override
  String get surface_inspector_revision => 'Ревизия';

  @override
  String get surface_inspector_status => 'Статус';

  @override
  String get surface_inspector_validation => 'Проверка';

  @override
  String get surface_inspector_valid => 'Корректно: отрисовано';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Показан запасной текст ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Данные (JSON)';

  @override
  String get surface_inspector_no_payload => 'Для этой карточки нет данных.';

  @override
  String get surface_inspector_fallback_text => 'Запасной текст';

  @override
  String get surface_inspector_show_fallback => 'Показать запасной текст';

  @override
  String get surface_inspector_hide_fallback => 'Скрыть запасной текст';

  @override
  String get surface_inspector_copy => 'Копировать JSON';

  @override
  String get surface_inspector_copied => 'JSON скопирован';

  @override
  String surface_list_more(Object count) {
    return 'Показать ещё $count';
  }

  @override
  String get surface_form_closed => 'Эта форма была закрыта без ответа.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes не смог прочитать то, на что указывает эта карточка, поэтому открыть нечего.';

  @override
  String get canvas_note_action_sent =>
      'Отправлено Hermes. Ответ появится в чате.';

  @override
  String get canvas_note_action_failed =>
      'Не удалось отправить. Попробуйте ещё раз.';

  @override
  String get canvas_stopped =>
      'Холст остановился. Ничего не потеряно: перезагрузите его, чтобы продолжить.';

  @override
  String get canvas_reload => 'Перезагрузить холст';

  @override
  String get canvas_ask_selection => 'Спросить о выделенном';

  @override
  String get canvas_open_ref_title => 'Открыть это?';

  @override
  String get canvas_open_ref_untitled => 'Hermes не прочитал заголовок.';

  @override
  String get canvas_open_ref_open => 'Открыть';

  @override
  String get canvas_open_ref_cancel => 'Отмена';

  @override
  String get canvas_new => 'Новый холст';

  @override
  String get canvas_new_title_label => 'Название холста';

  @override
  String get canvas_new_create => 'Создать';

  @override
  String get canvas_new_failed => 'Не удалось создать холст.';

  @override
  String get project_folder_label => 'Папка';

  @override
  String get project_folder_new_default =>
      'Новая папка (будет создана автоматически)';

  @override
  String get project_folder_use_existing => 'Использовать существующую папку';

  @override
  String get project_folder_clear => 'Использовать новую папку';

  @override
  String get folder_picker_title => 'Выберите папку';

  @override
  String get folder_picker_use_this => 'Использовать эту папку';

  @override
  String get folder_picker_up => 'На уровень выше';

  @override
  String get folder_picker_empty_title => 'Здесь нет папок';

  @override
  String get folder_picker_empty_message =>
      'В этой папке нет вложенных папок. Её всё равно можно использовать.';

  @override
  String get folder_picker_error_title => 'Не удалось загрузить папки';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Проект создан, но папку не удалось привязать: $error';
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
  String get project_filter_chats => 'Фильтр чатов';

  @override
  String get project_show_all => 'Показать все';

  @override
  String get project_close_search => 'Закрыть поиск';

  @override
  String get project_no_filtered_chats => 'В этом фильтре нет чатов';

  @override
  String get project_no_filtered_chats_message => 'Выберите другой фильтр.';

  @override
  String get project_no_reported_subfolders => 'Нет сообщённых вложенных папок';

  @override
  String get project_no_reported_subfolders_message =>
      'В «Файлах» показаны пути папок, сообщённые шлюзом, а не содержимое файловой системы хоста.';

  @override
  String get process_complete_kind => 'Фоновый процесс';

  @override
  String get process_complete_fallback => 'Фоновый процесс завершён';

  @override
  String get process_complete_report => 'Отчёт, отправленный Hermes';

  @override
  String get process_complete_report_empty => 'Текст отчёта не сохранён';

  @override
  String get user_image_open => 'Открыть изображение';

  @override
  String get reply_branch_new_chat => 'Ответвить в новый чат';

  @override
  String get reply_branch_unavailable =>
      'Этот шлюз пока не умеет ответвлять от конкретного ответа';

  @override
  String get reply_branch_not_saved =>
      'Этот ответ ещё сохраняется. Повторите попытку через минуту.';

  @override
  String get reply_branch_refused => 'От этого ответа нельзя ответвиться';

  @override
  String get reply_branch_uncertain =>
      'Не удалось подтвердить ответвление. Нажмите «Ответвить в новый чат» ещё раз, чтобы открыть его.';

  @override
  String get reply_to_message => 'Ответить';

  @override
  String get reply_quote_label => 'Ответ Hermes';

  @override
  String get reply_quote_remove => 'Убрать цитату';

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
  String get approval_card_tool_terminal => 'Терминал';

  @override
  String get approval_card_title => 'Разрешить эту команду?';

  @override
  String get approval_card_title_action => 'Разрешить это действие?';

  @override
  String get approval_outcome_once => 'Разрешено один раз';

  @override
  String get approval_outcome_session => 'Разрешено на этот сеанс';

  @override
  String get approval_outcome_always => 'Разрешено всегда';

  @override
  String get approval_outcome_deny => 'Отклонено';

  @override
  String get approval_outcome_expired => 'Истекло — не разрешено';

  @override
  String get approval_outcome_withdrawn => 'Отозвано — не разрешено';

  @override
  String get approval_outcome_resolved =>
      'Отвечено в другом месте — выбор здесь неизвестен';

  @override
  String get approval_outcome_unknown =>
      'Завершено — результат здесь неизвестен';

  @override
  String get approval_card_inactive => 'Здесь неактивно — ответ не отправлен';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count строки',
      many: '$count строк',
      few: '$count строки',
      one: '$count строка',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'Код не хранится на этом устройстве';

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
  String get canvas_chat_title => 'Чат';

  @override
  String get canvas_chat_waiting => 'Ожидание ответа Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'Ожидание ответа Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count новых ответа',
      many: '$count новых ответов',
      few: '$count новых ответа',
      one: '$count новый ответ',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочитанных ответа',
      many: '$count непрочитанных ответов',
      few: '$count непрочитанных ответа',
      one: '$count непрочитанный ответ',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'Нет непрочитанных ответов';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Чат. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Открыть';

  @override
  String get canvas_chat_collapse => 'Свернуть';

  @override
  String get canvas_chat_hide => 'Скрыть чат';

  @override
  String get canvas_chat_show => 'Показать чат';

  @override
  String get canvas_chat_expand => 'Развернуть чат';

  @override
  String get canvas_chat_show_less => 'Уменьшить чат';

  @override
  String get canvas_chat_new_divider => 'Новое';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes ответил. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes ответил.';

  @override
  String canvas_chat_asked(String label) {
    return 'Вопрос Hermes о «$label» отправлен. Ожидание ответа.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Инструмент: $tool';
  }

  @override
  String get tool_name_terminal => 'Терминал';

  @override
  String get tool_name_read_file => 'Чтение файла';

  @override
  String get tool_name_write_file => 'Запись файла';

  @override
  String get tool_name_edit_file => 'Правка файла';

  @override
  String get tool_name_search_files => 'Поиск по файлам';

  @override
  String get tool_name_session_search => 'Поиск по прошлым чатам';

  @override
  String get tool_name_web_search => 'Веб-поиск';

  @override
  String get tool_name_web_page => 'Веб-страница';

  @override
  String get tool_name_browser => 'Браузер';

  @override
  String get tool_name_code => 'Код';

  @override
  String get tool_name_read_skill => 'Чтение навыка';

  @override
  String get tool_name_inspect_image => 'Анализ изображения';

  @override
  String get approval_action_approve_once => 'Разрешить один раз';

  @override
  String get approval_action_session => 'Для этого сеанса';

  @override
  String get approval_card_title_decided => 'Подтверждение команды';

  @override
  String get approval_card_title_action_decided => 'Подтверждение действия';

  @override
  String get approval_card_show_command => 'Показать команду';

  @override
  String get approval_card_hide_command => 'Скрыть команду';

  @override
  String approval_card_decided_by_you(String time) {
    return 'вами · $time';
  }

  @override
  String get approval_notice_title => 'Ждёт подтверждения';

  @override
  String approval_notice_in_chat(String chat) {
    return 'в чате $chat';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes спрашивает';

  @override
  String get inline_ask_suggested => 'Рекомендуется';

  @override
  String get inline_ask_skipped => 'Пропущено';

  @override
  String get inline_ask_closed => 'Больше не нужно';

  @override
  String get inline_secret_eyebrow => 'Hermes нужен секрет';

  @override
  String get inline_secret_saved => 'Сохранено, скрыто';

  @override
  String get inline_secret_sent => 'Отправлено, скрыто';

  @override
  String get inline_secret_show => 'Показать значение';

  @override
  String get inline_secret_hide => 'Скрыть значение';

  @override
  String get inline_secret_where =>
      'Отправляется прямо в шлюз Hermes для его настроек. Приложение никогда не хранит его и не показывает в чате.';

  @override
  String get inline_secret_where_sudo =>
      'Отправляется прямо в шлюз Hermes только для этой команды. Приложение никогда не хранит его и не показывает в чате.';

  @override
  String thread_replied_at(String time) {
    return 'Вы ответили · $time';
  }

  @override
  String get thread_reply_send => 'Отправить ответ';

  @override
  String get agent_sudo_not_now => 'Не сейчас';

  @override
  String inline_requests_waiting(int count) {
    return 'Ожидают запросов: $count';
  }

  @override
  String model_progress_loading(String model) {
    return 'Загрузка $model';
  }

  @override
  String get model_progress_loading_model => 'Загрузка модели';

  @override
  String get model_progress_reading => 'Читаю ваше сообщение';

  @override
  String model_progress_percent(int percent) {
    return '$percent %';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens токенов истории чата';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'загружена за $seconds с';
  }

  @override
  String get model_timing_already_loaded => 'уже загружена';

  @override
  String model_timing_read_in(String seconds) {
    return 'прочитано за $seconds с';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate токенов/с';
  }

  @override
  String get project_board_title => 'Доска';

  @override
  String project_board_open_count(int count) {
    return 'Открыто: $count';
  }

  @override
  String get project_board_updated_now => 'обновлено только что';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'обновлено $minutes мин назад';
  }

  @override
  String get project_board_col_in_progress => 'В работе';

  @override
  String get project_board_col_ready => 'Готово к работе';

  @override
  String get project_board_col_blocked => 'Заблокировано';

  @override
  String get project_board_col_done => 'Готово';

  @override
  String get project_board_col_other => 'Прочие открытые';

  @override
  String project_board_run_title(String epic) {
    return 'Запуск эпика · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return 'Готово $done из $total · в работе: $live';
  }

  @override
  String project_board_run_needs_you(int count) {
    return 'Нужно ваше участие: $count';
  }

  @override
  String get project_board_run_watch => 'Следить';

  @override
  String get project_board_run_show_all => 'Показать все';

  @override
  String get project_board_phase_queued => 'В очереди';

  @override
  String get project_board_phase_working => 'В работе';

  @override
  String get project_board_phase_handed_off => 'Передано';

  @override
  String get project_board_phase_verifying => 'Проверка';

  @override
  String get project_board_phase_landing => 'Интеграция';

  @override
  String get project_board_phase_landed => 'Интегрировано';

  @override
  String get project_board_phase_done => 'Готово';

  @override
  String get project_board_phase_needs_you => 'Нужны вы';

  @override
  String project_board_attempt(int n) {
    return 'попытка $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Ждёт: $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Разблокирует: $count';
  }

  @override
  String get project_board_unassigned => 'Не назначено';

  @override
  String get project_board_unsupported_title =>
      'На этом Hermes пока недоступно';

  @override
  String get project_board_unsupported_body =>
      'Этот Hermes не умеет читать доски проектов. Обновите Hermes, чтобы видеть здесь задачи этого проекта.';

  @override
  String get project_board_no_beads_title => 'В этом проекте нет Beads';

  @override
  String get project_board_no_beads_body =>
      'В папке этого проекта нет папки .beads. Попросите Hermes настроить её или откройте другой проект.';

  @override
  String get project_board_failed_title => 'Не удалось прочитать доску';

  @override
  String get project_board_retry => 'Повторить';

  @override
  String project_board_stale(int minutes) {
    return 'Доска $minutes мин назад · переподключение';
  }

  @override
  String get project_board_truncated => 'Показаны первые 500 открытых задач';

  @override
  String get project_board_empty_column => 'Здесь пусто';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Показаны последние $shown из $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Сейчас · $epic';
  }

  @override
  String get project_issue_open_execution => 'Открыть выполнение';

  @override
  String get project_issue_acceptance => 'Критерии приёмки';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return 'Выполнено $met из $total показанных';
  }

  @override
  String get project_issue_no_evidence => 'Подтверждений пока нет';

  @override
  String project_issue_evidence(String evidence) {
    return 'Подтверждение передачи · $evidence';
  }

  @override
  String get project_issue_verified => 'Подтверждено проверкой Hermes';

  @override
  String get project_issue_check_failed => 'Проверка Hermes не пройдена';

  @override
  String get project_issue_description => 'Описание';

  @override
  String get project_issue_design => 'Дизайн';

  @override
  String get project_issue_notes => 'Заметки';

  @override
  String get project_issue_show_more => 'Показать больше';

  @override
  String get project_issue_show_less => 'Свернуть';

  @override
  String get project_issue_unlocks => 'Разблокирует';

  @override
  String get project_issue_waiting_on => 'Ждёт';

  @override
  String get project_issue_part_of => 'Входит в';

  @override
  String get project_issue_details => 'Подробности';

  @override
  String get project_issue_assignee => 'Исполнитель';

  @override
  String get project_issue_created => 'Создано';

  @override
  String get project_issue_comments => 'Комментарии';

  @override
  String project_issue_closed_because(String reason) {
    return 'Закрыто: $reason';
  }

  @override
  String get project_issue_copy_id => 'Копировать ID задачи';

  @override
  String get project_issue_copied => 'ID задачи скопирован';

  @override
  String get project_issue_failed => 'Не удалось прочитать задачу';

  @override
  String get project_exec_title => 'Выполнение';

  @override
  String get project_exec_so_far => 'пока что';

  @override
  String get project_exec_attempts => 'попыток';

  @override
  String get project_exec_picked_up => 'Взято в работу';

  @override
  String get project_exec_worked => 'Работа';

  @override
  String get project_exec_handed_off => 'Передано';

  @override
  String get project_exec_verifying => 'Проверка';

  @override
  String get project_exec_verified => 'Проверено';

  @override
  String get project_exec_landed => 'Интегрировано';

  @override
  String get project_exec_closed => 'Закрыто в Beads';

  @override
  String get project_exec_not_reported => 'Нет данных';

  @override
  String get project_exec_not_yet => 'Ещё нет';

  @override
  String get project_exec_now => 'сейчас';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Попытка $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'выполняется';

  @override
  String project_exec_files(int count) {
    return 'Изменено файлов: $count';
  }

  @override
  String project_exec_criteria(int count) {
    return 'Критериев с подтверждением: $count';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Интегрировано в $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Сбой: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'чистый checkout $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'Вливается в ветку запуска после проверки';

  @override
  String get project_exec_closed_pending =>
      'Hermes закрывает задачу в Beads только после интеграции';

  @override
  String get project_exec_failed_read => 'Не удалось прочитать карточку';

  @override
  String get project_board_chip_open => 'Открыта';

  @override
  String get project_board_entry => 'Доска';

  @override
  String get now_line_working => 'Работает';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count инструмента',
      many: '$count инструментов',
      few: '$count инструмента',
      one: '$count инструмент',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Текущий шаг';

  @override
  String now_line_stalled(int minutes) {
    return 'Нет прогресса $minutes мин';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current из $total';
  }

  @override
  String get live_step_show_calls => 'Показать вызовы этого шага';

  @override
  String get live_step_hide_calls => 'Скрыть вызовы этого шага';

  @override
  String get activity_sheet_hermes_said => 'Hermes написал';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Один из $count вызовов в этом шаге',
      many: 'Один из $count вызовов в этом шаге',
      few: 'Один из $count вызовов в этом шаге',
      one: 'Единственный вызов в этом шаге',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Запущен поток: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Нужен ваш ответ: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Ошибка: $error';
  }

  @override
  String get thread_marker_stopped => 'Остановлено вами';

  @override
  String get thread_answer => 'Ответить';

  @override
  String get thread_reply_more => 'Ответить…';

  @override
  String get thread_retry => 'Повторить';

  @override
  String get thread_show => 'Показать';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут вас',
      many: '$count ждут вас',
      few: '$count ждут вас',
      one: '$count ждёт вас',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count с ошибкой',
      one: '$count с ошибкой',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выполняются',
      one: '$count выполняется',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count в очереди',
      one: '$count в очереди',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count готовы',
      one: '$count готов',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count потока',
      many: '$count потоков',
      few: '$count потока',
      one: '$count поток',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count потока выполняются',
      many: '$count потоков выполняются',
      few: '$count потока выполняются',
      one: '$count поток выполняется',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count потока готовы',
      many: '$count потоков готовы',
      few: '$count потока готовы',
      one: '$count поток готов',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Открывает панель потоков';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count готовы',
      one: '$count готов',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Закрыть панель потоков';

  @override
  String thread_announce_needs_you(String title) {
    return '$title: нужен ваш ответ';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title: ошибка';
  }

  @override
  String get thread_filter_all => 'Все';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отчёта потоков',
      many: '$count отчётов потоков',
      few: '$count отчёта потоков',
      one: '$count отчёт потока',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'все готовы';

  @override
  String thread_reports_stopped(int count) {
    return 'остановлено: $count';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Этот раунд · $count потока',
      many: 'Этот раунд · $count потоков',
      few: 'Этот раунд · $count потока',
      one: 'Этот раунд · $count поток',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ранее в этом чате · завершено: $count',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return 'ещё $count';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Модели · $count запуска',
      many: 'Модели · $count запусков',
      few: 'Модели · $count запуска',
      one: 'Модели · $count запуск',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отличаются',
      many: '$count отличаются',
      few: '$count отличаются',
      one: '$count отличается',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Отличается';

  @override
  String get thread_model_same => 'Та же модель';

  @override
  String get thread_model_not_reported => 'Нет данных';

  @override
  String thread_model_asked_for(String model) {
    return 'запрошено: $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count предупреждения',
      many: '$count предупреждений',
      few: '$count предупреждения',
      one: '$count предупреждение',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage =>
      'По записи об использовании Claude для этого запуска.';

  @override
  String get thread_model_source_response =>
      'По имени модели в ответе сервера Codex.';

  @override
  String get thread_model_source_store =>
      'По собственной записи agy об этом ходе.';

  @override
  String get thread_model_source_other =>
      'По собственной записи CLI об этом запуске.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return 'Вместо $requested ответила $served.';
  }

  @override
  String get thread_model_no_record =>
      'CLI не сохранил запись об этом запуске, поэтому неизвестно, какая модель ответила. Не считается, что это была запрошенная.';

  @override
  String thread_model_ran(String duration) {
    return 'Работал $duration';
  }

  @override
  String get thread_model_unfinished => 'Не завершён';

  @override
  String thread_worker_requested(String model) {
    return '$model (запрошено)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Модель $model, подтверждена исполнителем';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Модель $model, по умолчанию у исполнителя';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Модель $model, по настройкам';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Модель $model запрошена, ещё не подтверждена';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Модель $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Запрошенная модель $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Усилие $effort, принято сервером';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Усилие $effort, по умолчанию у исполнителя';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Усилие $effort, по настройкам';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'Исполнитель не предлагает настройку усилия';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Усилие $effort запрошено, ещё не принято';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Усилие $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Запрошенное усилие $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вызова инструментов',
      many: '$count вызовов инструментов',
      few: '$count вызова инструментов',
      one: '$count вызов инструмента',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Вызовы инструментов';

  @override
  String get thread_checkpoint_update => 'Обновление';

  @override
  String get thread_checkpoint_question => 'Вопрос';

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
  String get mock_open_studio => 'Открыть Studio';

  @override
  String get mock_state_populated => 'С данными';

  @override
  String get mock_state_loading => 'Загрузка';

  @override
  String get mock_state_empty => 'Пусто';

  @override
  String get mock_state_error => 'Ошибка';

  @override
  String get mock_width_compact => 'Компактная';

  @override
  String get mock_width_medium => 'Средняя';

  @override
  String get mock_width_expanded => 'Расширенная';

  @override
  String get mock_platform_group => 'Платформа';

  @override
  String get mock_width_group => 'Ширина';

  @override
  String get mock_state_group => 'Состояние';

  @override
  String get mock_more_platforms => 'Другие платформы';

  @override
  String get mock_keep_platforms => 'Сохранить платформы';

  @override
  String get mock_comment => 'Комментировать';

  @override
  String get mock_artboard => 'Монтажная область';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes Б';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Сведения о макете';

  @override
  String get mock_findings_open => 'Замечания линтера';

  @override
  String get mock_findings_title => 'Отклонено правилами линтера';

  @override
  String get mock_waive => 'Отменить для этого макета';

  @override
  String mock_waive_title(String rule) {
    return 'Отменить $rule?';
  }

  @override
  String get mock_waive_reason => 'Причина';

  @override
  String get mock_waive_reason_hint => 'Почему это правило здесь не подходит';

  @override
  String get mock_waive_confirm => 'Отменить правило';

  @override
  String get mock_waive_failed => 'Не удалось отменить правило.';

  @override
  String get mock_waivers_title => 'Отменённые правила';

  @override
  String get mock_no_waivers => 'Отменённых правил нет.';

  @override
  String get mock_waiver_remove => 'Убрать отмену';

  @override
  String get mock_comment_hint => 'Ваш комментарий';

  @override
  String get mock_send_now => 'Отправить сразу';

  @override
  String get mock_comment_add => 'Добавить';

  @override
  String get mock_comment_send => 'Отправить';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count комментария',
      many: '$count комментариев',
      few: '$count комментария',
      one: '$count комментарий',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return 'Готово: $done · открыто: $open';
  }

  @override
  String get mock_review => 'Просмотреть';

  @override
  String get mock_send_limit => 'Можно отправить до 20 за раз';

  @override
  String get mock_send_unavailable =>
      'Этот шлюз пока не принимает комментарии к макетам.';

  @override
  String get mock_send_failed => 'Не удалось отправить. Комментарии сохранены.';

  @override
  String get mock_review_title => 'Комментарии';

  @override
  String get mock_review_unsent => 'Не отправлены';

  @override
  String get mock_review_open => 'Открытые';

  @override
  String get mock_review_done => 'Готово';

  @override
  String get mock_review_note => 'Заметка ко всем (необязательно)';

  @override
  String get mock_show_done_pins => 'Показать выполненные метки';

  @override
  String get mock_comment_on_part => 'Прокомментировать часть…';

  @override
  String get mock_parts_title => 'Части макета';

  @override
  String get mock_parts_empty => 'В этом состоянии нет подписанных частей.';

  @override
  String get mock_edit_comment => 'Изменить комментарий';

  @override
  String get mock_delete_comment => 'Удалить комментарий';

  @override
  String get mock_part_removed => 'Часть удалена';

  @override
  String get mock_reopen => 'Открыть снова';

  @override
  String mock_reopens(int n) {
    return 'Снова открывает $n';
  }

  @override
  String get mock_done_your_comment => 'Ваш комментарий';

  @override
  String get mock_done_reply => 'Ответ';

  @override
  String get mock_new_comment => 'Новый комментарий';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity по подписке и платный Gemini API';

  @override
  String get route_label_subscription => 'Подписка';

  @override
  String get route_label_metered => 'Платно';

  @override
  String get route_label_experimental => 'Экспериментально';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini через CLI agy на Mac, оплачивается подпиской Antigravity.';

  @override
  String get gemini_status_ready => 'Готово';

  @override
  String get gemini_status_not_signed_in => 'Вход не выполнен';

  @override
  String get gemini_status_not_installed => 'Не установлено';

  @override
  String get gemini_status_unknown => 'Ещё не проверено';

  @override
  String get gemini_status_unknown_detail =>
      'Hermes узнает это при запуске чата Antigravity или обновлении списка моделей.';

  @override
  String get gemini_sign_in_instruction =>
      'Запустите `agy` один раз на Mac, чтобы войти';

  @override
  String get gemini_install_instruction => 'Установите Antigravity CLI на Mac';

  @override
  String get gemini_default_model => 'Модель по умолчанию';

  @override
  String get gemini_agy_default => 'По умолчанию в Antigravity';

  @override
  String get gemini_idle_timeout => 'Закрывать неактивную сессию через';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => 'Использовать Gemini API';

  @override
  String get gemini_paid_per_call =>
      'Оплата за каждый вызов из вашего кредита разработчика Google.';

  @override
  String get gemini_estimate_note =>
      'Расходы здесь — оценка Hermes, а не счёт Google.';

  @override
  String get gemini_key_ref_label => 'Ссылка 1Password';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes читает ключ из 1Password и хранит его только в памяти.';

  @override
  String get gemini_key_ref_needed =>
      'Сначала введите ссылку 1Password на ключ';

  @override
  String get gemini_key_ref_invalid =>
      'Ссылка начинается с op://. Сам ключ никогда не принимается.';

  @override
  String get gemini_key_test => 'Проверить';

  @override
  String get gemini_key_works => 'Ключ работает';

  @override
  String get gemini_key_refused => 'Ключ Gemini API из 1Password отклонён';

  @override
  String get gemini_key_unreachable => 'Нет связи с 1Password Connect';

  @override
  String get gemini_use_for => 'Использовать Gemini API для';

  @override
  String get gemini_use_chats => 'Чатов';

  @override
  String get gemini_use_chats_detail =>
      'Чат, для которого вы выбрали модель Gemini API';

  @override
  String get gemini_use_delegation => 'Делегированных задач';

  @override
  String get gemini_use_delegation_detail =>
      'Потоки и исполнители, запущенные на модели Gemini API';

  @override
  String get gemini_use_background => 'Фоновых задач';

  @override
  String get gemini_use_background_detail =>
      'Заголовки, сводки, сжатие и другие побочные вызовы';

  @override
  String get gemini_budget => 'Месячный бюджет (USD)';

  @override
  String get gemini_budget_note =>
      'По указанному вами кредиту разработчика Google; не проверено';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent из $budget в этом месяце (оценка)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Бюджет Gemini API: использовано $spent из $budget в этом месяце (оценка)';
  }

  @override
  String get gemini_budget_reached => 'Бюджет исчерпан';

  @override
  String gemini_budget_warning(int percent) {
    return 'Использовано $percent% бюджета месяца';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens токенов · $calls вызовов в этом месяце';
  }

  @override
  String get gemini_at_limit => 'При достижении лимита';

  @override
  String get gemini_at_limit_stop => 'Остановить';

  @override
  String get gemini_at_limit_fallback => 'Переключить';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Переключение переводит чат на $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini => 'Включите Gemini API в настройках';

  @override
  String get route_reason_link_key =>
      'Укажите в настройках ссылку 1Password на ключ Gemini API';

  @override
  String get route_reason_not_listed => 'Gemini API не предлагает эту модель';

  @override
  String get route_reason_not_signed_in =>
      'Вход в Antigravity не выполнен. Запустите `agy` один раз на Mac, чтобы войти.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent из $budget в этом месяце';
  }

  @override
  String get route_error_change_model => 'Сменить модель';

  @override
  String get vega_lite_open_live_hint =>
      'Открывает интерактивный график, где можно выделять и фильтровать';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Привязано к $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Переключено на $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Разрешено один раз';

  @override
  String get scope_decision_receipt_denied => 'Отклонено';

  @override
  String chat_title_binding(String name) {
    return 'Привязка к $name';
  }

  @override
  String get scope_decision_title_project => 'Запрос доступа к проекту';

  @override
  String get scope_decision_title_cross_project =>
      'Запрос доступа к другому проекту';

  @override
  String get scope_decision_label_current_scope => 'Текущая область';

  @override
  String get scope_decision_label_destination => 'Назначение';

  @override
  String get scope_decision_label_actor => 'Инициатор';

  @override
  String get scope_decision_label_worker_goal => 'Цель исполнителя';

  @override
  String get scope_decision_label_operation => 'Операция';

  @override
  String get scope_decision_label_target => 'Путь';

  @override
  String get scope_decision_action_allow_once => 'Разрешить один раз';

  @override
  String get scope_decision_action_switch => 'Сменить проект';

  @override
  String get scope_decision_action_bind => 'Привязать проект';

  @override
  String get scope_decision_action_deny => 'Отклонить';

  @override
  String get scope_decision_scope_current_project => 'Текущий проект';

  @override
  String get scope_decision_scope_quick_chat => 'Быстрый чат (не назначен)';

  @override
  String get scope_decision_scope_unassigned => 'Не назначено';

  @override
  String get scope_decision_actor_main => 'Агент основного чата';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Исполнитель ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Исполнитель';

  @override
  String get mcp_app_open_on_mac => 'Открыть на Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Отправлено на Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'Mac больше не подключён. Результат остаётся здесь.';

  @override
  String get mcp_app_open_on_mac_failed => 'Не удалось открыть на Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'MCP-приложения для $server на этом телефоне выключены.';
  }

  @override
  String get mcp_app_view_failed => 'Не удалось показать интерфейс.';

  @override
  String get mcp_app_view_replaced =>
      'Открылось другое окно приложения, поэтому это закрыто.';

  @override
  String get mcp_apps_setting_title => 'MCP-приложения на этом телефоне';

  @override
  String get mcp_apps_setting_off => 'Выключены для всех серверов';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Включены для $count серверов',
      many: 'Включены для $count серверов',
      few: 'Включены для $count серверов',
      one: 'Включены для $count сервера',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'MCP-приложение запускает собственный код сервера на этом телефоне. WebView на этом телефоне не может заблокировать WebRTC из пустого фрейма и preconnect, поэтому приложение может отправить то, что показывает, на любой хост, какую бы сетевую политику оно ни заявило.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'Включить MCP-приложения для $server?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Это касается только $server, начиная со следующего подключения. Выключить можно здесь в любой момент.';
  }

  @override
  String get mcp_apps_confirm_action => 'Включить';

  @override
  String get mcp_apps_servers => 'Серверы';

  @override
  String get mcp_apps_no_servers => 'У этого шлюза нет MCP-серверов.';

  @override
  String get mcp_apps_load_failed =>
      'Не удалось прочитать MCP-серверы шлюза. Включённые серверы по-прежнему показаны.';

  @override
  String get keys_title => 'Ключи';

  @override
  String get keys_setting_summary => 'Ключи и входы для плагинов и провайдеров';

  @override
  String get keys_intro =>
      'Ключи и входы, которые используют ваши плагины. Hermes хранит их в 1Password и больше никогда не показывает.';

  @override
  String get keys_group_attention => 'Требует внимания';

  @override
  String get keys_group_plugins => 'Плагины и серверы MCP';

  @override
  String get keys_group_providers => 'Провайдеры моделей и голоса';

  @override
  String get keys_working => 'Работает';

  @override
  String keys_ends_in(String last4) {
    return 'заканчивается на $last4';
  }

  @override
  String get keys_signed_in => 'Вход выполнен · обновляется сам';

  @override
  String get keys_set_untested => 'Задан · ещё не использовался';

  @override
  String get keys_set_in_dotenv => 'Задан в .env';

  @override
  String get keys_no_key => 'Нет ключа';

  @override
  String get keys_needs_sign_in => 'Нужен вход';

  @override
  String get keys_rejected => 'Ключ отклонён';

  @override
  String keys_rejected_code(String code) {
    return 'Ключ отклонён ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Ошибка входа';

  @override
  String get keys_status_unknown => 'Статус неизвестен';

  @override
  String get keys_fix => 'Исправить';

  @override
  String get keys_add => 'Добавить';

  @override
  String get keys_sign_in => 'Войти';

  @override
  String get keys_stored_in_1password => 'Хранятся в 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Хранятся в 1Password · сейф $vault';
  }

  @override
  String get keys_empty =>
      'Ни одному плагину, серверу или провайдеру не нужен ключ.';

  @override
  String get keys_load_failed => 'Не удалось прочитать ключи шлюза';

  @override
  String get keys_unsupported =>
      'Этот Hermes пока не показывает ключи. Обновите шлюз, чтобы управлять ими здесь.';

  @override
  String get keys_owner_mcp => 'Сервер MCP';

  @override
  String get keys_owner_plugin => 'Плагин';

  @override
  String get keys_owner_provider => 'Провайдер';

  @override
  String get keys_section_key => 'Ключ';

  @override
  String get keys_hidden_for_good =>
      'Скрыт навсегда. Чтобы изменить, замените его.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Добавлен $date';
  }

  @override
  String keys_added_from(String device) {
    return 'С устройства $device';
  }

  @override
  String keys_item_named(String title) {
    return 'Запись 1Password «$title»';
  }

  @override
  String get keys_in_1password => 'В 1Password';

  @override
  String keys_vault(String vault) {
    return 'Сейф $vault';
  }

  @override
  String get keys_dotenv_detail => 'В файле .env шлюза, ещё не в 1Password.';

  @override
  String get keys_replace => 'Заменить ключ';

  @override
  String get keys_add_key => 'Добавить ключ';

  @override
  String get keys_test_now => 'Проверить сейчас';

  @override
  String get keys_testing => 'Проверка…';

  @override
  String get keys_remove => 'Удалить ключ';

  @override
  String keys_remove_title(String name) {
    return 'Удалить ключ $name?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner сразу перестанет его использовать. Запись в 1Password сохранится, ключ можно будет восстановить.';
  }

  @override
  String get keys_remove_confirm => 'Удалить';

  @override
  String get keys_action_failed =>
      'Не удалось связаться со шлюзом. Повторите попытку.';

  @override
  String keys_last_used(String when) {
    return 'Последнее использование: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Последняя проверка в $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count инструмента',
      many: '$count инструментов',
      few: '$count инструмента',
      one: '$count инструмент',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Заменить ключ $name';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Добавить ключ $name';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Вставьте новый ключ от $owner. Он сразу уходит в Hermes и больше не показывается.';
  }

  @override
  String get keys_sheet_field_label => 'Новый ключ';

  @override
  String get keys_sheet_field_hint => 'Вставьте ключ';

  @override
  String get keys_sheet_paste => 'Вставить';

  @override
  String get keys_sheet_nothing_pasted => 'Пока ничего не вставлено';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Вставлен · заканчивается на $last4';
  }

  @override
  String get keys_confirm_title => 'Подтвердите, что это вы';

  @override
  String get keys_confirm_body =>
      'Сохранённый ключ меняет, к чему у Hermes есть доступ.';

  @override
  String get keys_confirm_touch => 'Коснитесь сенсора';

  @override
  String get keys_confirm_reason => 'Подтвердите изменение ключа Hermes';

  @override
  String get keys_confirm_unavailable =>
      'Чтобы менять ключи, настройте на телефоне отпечаток пальца или разблокировку по лицу.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Сохраняем в 1Password и проверяем в $owner…';
  }

  @override
  String get keys_sheet_saved => 'Ключ сохранён';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner принял ключ. Теперь он заканчивается на $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Сохранён. Теперь заканчивается на $last4. Hermes проверит его при следующем использовании $owner.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'Старого ключа в Hermes больше нет; отзовите его и в $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner отклонил новый ключ';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Ключ сохранён и заканчивается на $last4, но не работает. Восстановите прежний ключ или попробуйте другой.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Ключ сохранён и заканчивается на $last4, но не работает. Попробуйте другой ключ.';
  }

  @override
  String get keys_sheet_restore => 'Восстановить прежний ключ';

  @override
  String get keys_sheet_try_another => 'Попробовать другой ключ';

  @override
  String get keys_sheet_restoring => 'Восстанавливаем прежний ключ…';

  @override
  String get keys_sheet_restored => 'Прежний ключ восстановлен';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Он снова заканчивается на $last4.';
  }

  @override
  String get keys_done => 'Готово';

  @override
  String get keys_error_nonce => 'Подтверждение истекло. Сохраните ещё раз.';

  @override
  String get keys_error_write_failed =>
      'Не удалось сохранить в 1Password. Ничего не изменилось.';

  @override
  String get keys_error_move_failed =>
      'Не удалось сохранить ключ в 1Password. Ничего не изменилось; ключ по-прежнему в .env.';

  @override
  String get keys_error_not_hermes =>
      'Эту запись 1Password создал не Hermes, поэтому он её не меняет.';

  @override
  String get keys_error_nothing_to_restore =>
      'Прежнего ключа для восстановления больше нет.';

  @override
  String get keys_error_unsupported =>
      'Этот Hermes пока не умеет менять ключи. Обновите шлюз, чтобы менять их здесь.';

  @override
  String get keys_sign_in_unavailable => 'Вход на этом шлюзе пока недоступен.';

  @override
  String get keys_sign_in_started => 'Вход запущен на шлюзе.';

  @override
  String get keys_sign_in_in_browser => 'Завершите вход в браузере.';

  @override
  String get keys_move => 'Перенести в 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes копирует ключ, проверяет, что $owner работает, и только потом удаляет его из .env.';
  }

  @override
  String get keys_moving => 'Переносим…';

  @override
  String get keys_moved => 'Перенесено в 1Password';

  @override
  String get keys_move_undone => 'Перенос отменён';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner не прошёл проверку, поэтому ключ остаётся в .env.';
  }
}
