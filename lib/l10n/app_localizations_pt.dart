// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get all_servers => 'Todos os servidores';

  @override
  String server_menu(String label) {
    return 'Servidor $label: mudar ou definições';
  }

  @override
  String get ask_hermes => 'Perguntar ao Hermes';

  @override
  String get search_chats_and_projects => 'Pesquisar conversas e projetos';

  @override
  String get no_chats_or_projects_match =>
      'Nenhuma conversa ou projeto corresponde.';

  @override
  String get new_chat_action => 'Nova conversa';

  @override
  String get summarizing_conversation => 'Resumindo a conversa…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Uma pergunta pontual. É arquivada automaticamente após 72 horas; o que valer a pena guardar continua na memória.';

  @override
  String get ai_full_text => 'IA + texto completo';

  @override
  String get ai_search_model => 'Modelo de busca com IA';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'A IA buscou: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'Arquivamento assistido por IA';

  @override
  String get api_key => 'Chave de API';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY de ~/.hermes/.env';

  @override
  String get active => 'Ativo';

  @override
  String get activity => 'Atividade';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'A atividade lê o diário de turnos durável para saber o que o Hermes está fazendo. Verifique se o Gateway está acessível e tente novamente.';

  @override
  String get add => 'Adicionar';

  @override
  String get add_connection => 'Adicionar conexão';

  @override
  String get add_cron_job => 'Adicionar tarefa Cron';

  @override
  String get add_gateway_connection => 'Adicionar conexão de Gateway';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Adicionar e atualizar conexões do backup; manter as demais.';

  @override
  String get add_attachment => 'Adicionar anexo';

  @override
  String get add_new_cron_job => 'Adicionar nova tarefa Cron';

  @override
  String get add_to_chat => 'Adicionar ao chat';

  @override
  String get all_chats => 'Todos os chats';

  @override
  String get all_stored_message_content =>
      'Todo o conteúdo de mensagens armazenado';

  @override
  String get allow_for_this_session => 'Permitir nesta sessão';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Permitir comandos correspondentes até esta sessão do Hermes terminar.';

  @override
  String get allow_once => 'Permitir uma vez';

  @override
  String get always_allow => 'Permitir sempre';

  @override
  String get apply_to_this_chat => 'Aplicar a este chat';

  @override
  String get approval_needed => 'Aprovação necessária';

  @override
  String get approval_needed_description =>
      'Um comando aguarda sua aprovação ou recusa.';

  @override
  String get approve => 'Aprovar';

  @override
  String get archive => 'Arquivar';

  @override
  String get archive_project => 'Arquivar projeto';

  @override
  String archive_2(Object projectName) {
    return 'Arquivar $projectName?';
  }

  @override
  String archive_3(Object name) {
    return 'Arquivar $name?';
  }

  @override
  String get archived => 'Arquivado';

  @override
  String get archived_conversations_appear_here =>
      'Conversas arquivadas aparecem aqui.';

  @override
  String get archived_quick_chats => 'Chats rápidos arquivados';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artefatos, anexos e mídia gerada';

  @override
  String get ask_ai_to_find_a_conversation =>
      'Pedir à IA para encontrar uma conversa';

  @override
  String get assets => 'Recursos';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Os recursos precisam de um índice autoritativo do servidor no Gateway do Hermes antes de serem exibidos por projeto.';

  @override
  String get assets_unavailable => 'Recursos indisponíveis';

  @override
  String get attach_image_or_file => 'Anexar imagem ou arquivo';

  @override
  String get attachment_drafts => 'Rascunhos de anexos';

  @override
  String attachment_of(Object index, Object total) {
    return 'Anexo $index de $total';
  }

  @override
  String get auto_device_default => 'Automático (padrão do dispositivo)';

  @override
  String get auto_archives_after_72_hours =>
      'Arquiva automaticamente após 72 horas';

  @override
  String get automation => 'Automação';

  @override
  String get autonomous_agents => 'Agentes autônomos';

  @override
  String get legacy_notice_recovery_off =>
      'A recuperação em segundo plano está desativada neste chat';

  @override
  String get background_task_completed => 'Tarefa em segundo plano concluída';

  @override
  String get background_task_completed_description =>
      'Um comando de terminal em segundo plano foi concluído.';

  @override
  String get backup_restore => 'Backup e restauração';

  @override
  String backup_exported(Object destination) {
    return 'Backup exportado — $destination';
  }

  @override
  String get base_url => 'URL base';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'A pré-visualização de binários não está disponível. Baixe o arquivo para abri-lo.';

  @override
  String get branch => 'Ramificação';

  @override
  String get branch_chat => 'Criar ramificação do chat';

  @override
  String get branch_created_in_hermes_history =>
      'Ramificação criada no histórico do Hermes.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Navegue e gerencie suas sessões do Hermes Agent pelo celular. Conecta-se a um painel do Hermes em execução na sua rede local.';

  @override
  String get browse_server_files => 'Navegar pelos arquivos do servidor';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Navegue pelas pastas do miniserver por trás dos seus projetos';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cancel_voice_input => 'Cancelar entrada de voz';

  @override
  String cannot_reach(Object host, Object port) {
    return 'Não é possível alcançar $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'Não é possível alcançar $host:$port. Verifique o host e a porta.';
  }

  @override
  String get change_ai_search_model => 'Alterar modelo de busca com IA';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Altera o padrão de $label. Use o seletor em um chat para substituir apenas aquela conversa.';
  }

  @override
  String get chat_actions => 'Ações do chat';

  @override
  String get chats => 'Chats';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Os chats deste Gateway ainda não são agrupados. O agrupamento fica neste celular até que o Gateway possa hospedar projetos.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Os chats deste projeto mostrarão aqui seu estado e última atividade.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Chats que não estão atribuídos a um projeto';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Os chats que você iniciar neste projeto aparecerão aqui, em todos os dispositivos conectados a este Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Verifique se o Gateway está em execução e acessível e tente novamente.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Verifique a conexão do painel e tente novamente.';

  @override
  String get check_the_connection_and_try_again =>
      'Verifique a conexão e tente novamente.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Escolha um modelo pequeno para reescrever consultas';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Escolha um modelo de busca com IA antes de usar a busca com IA.';

  @override
  String get choose_an_active_project_next =>
      'Escolha um projeto ativo em seguida';

  @override
  String get choose_files => 'Escolher arquivos';

  @override
  String get choose_image => 'Escolher imagem';

  @override
  String get choose_images => 'Escolher imagens';

  @override
  String get choose_its_destination_space => 'Escolha o espaço de destino';

  @override
  String get clear_search => 'Limpar busca';

  @override
  String get close => 'Fechar';

  @override
  String get code_copied => 'Código copiado';

  @override
  String approval_code_formatted(String language) {
    return '$language formatado';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Copiar original';

  @override
  String get approval_code_copied => 'Copiado';

  @override
  String get approval_code_layout => 'Disposição do código';

  @override
  String get coming_next => 'Em breve';

  @override
  String get command => 'Comando';

  @override
  String get command_line_chats => 'Chats de linha de comando';

  @override
  String get compatibility_mode => 'Modo de compatibilidade';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Configure uma URL válida do Desktop Gateway antes de anexar arquivos.';

  @override
  String get confirm_always_allow => 'Confirmar permitir sempre';

  @override
  String get confirm_passphrase => 'Confirmar frase secreta';

  @override
  String connecting_to(Object baseUrl) {
    return 'Conectando a $baseUrl...';
  }

  @override
  String get connection_issue => 'Problema de conexão';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Conexão alterada — a resposta em andamento continua no servidor e será reconectada automaticamente.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Conexão, aparência e preferências do dispositivo';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Contexto: $effectiveContextLength tokens';
  }

  @override
  String get continue_label => 'Continuar';

  @override
  String get continue_working => 'Continuar trabalhando';

  @override
  String get conversations_in_this_project => 'Conversas neste projeto';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'Copiar código';

  @override
  String get copy_message => 'Copiar mensagem';

  @override
  String could_not_branch_chat(Object error) {
    return 'Não foi possível criar ramificação do chat: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Não foi possível excluir a sessão: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Não foi possível negar o comando: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'Não foi possível carregar os modelos de busca com IA: $error';
  }

  @override
  String get could_not_load_conversations =>
      'Não foi possível carregar as conversas';

  @override
  String get could_not_load_files => 'Não foi possível carregar os arquivos';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Não foi possível carregar os modelos deste perfil: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Não foi possível carregar mais chats: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Não foi possível abrir o painel do Hermes.';

  @override
  String get could_not_open_this_project =>
      'Não foi possível abrir este projeto';

  @override
  String get could_not_preview_file =>
      'Não foi possível pré-visualizar o arquivo';

  @override
  String get could_not_reach_hermes => 'Não foi possível alcançar o Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Não foi possível alcançar/autenticar o painel em $host:$dashboardPort. Verifique a porta e as credenciais.';
  }

  @override
  String get could_not_read_activity => 'Não foi possível ler a atividade';

  @override
  String could_not_rename_chat(Object error) {
    return 'Não foi possível renomear o chat: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Não foi possível enviar a aprovação: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Não foi possível pular a pergunta do Hermes.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Não foi possível $action o projeto: $error';
  }

  @override
  String get couldn_t_delete_project => 'Não foi possível excluir o projeto';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Não foi possível carregar as execuções: $error';
  }

  @override
  String get couldn_t_move_conversation => 'Não foi possível mover a conversa';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Não foi possível mover para $label: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Não foi possível preparar os arquivos compartilhados.';

  @override
  String get couldn_t_promote_conversation =>
      'Não foi possível promover a conversa';

  @override
  String couldn_t_project(Object action) {
    return 'Não foi possível $action o projeto';
  }

  @override
  String get create => 'Criar';

  @override
  String get create_a_project => 'Criar um projeto';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Crie um projeto primeiro; depois os chats poderão viver dentro dele.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Crie um espaço para separar conversas relacionadas.';

  @override
  String get create_branch => 'Criar ramificação';

  @override
  String get credit_notifications => 'Notificações de crédito';

  @override
  String get credit_notifications_description =>
      'O uso de crédito foi interrompido ou restaurado.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Tarefas Cron';

  @override
  String get cron_job_added => 'Tarefa Cron adicionada';

  @override
  String get cron_job_updated => 'Tarefa Cron atualizada';

  @override
  String get cron_run => 'Execução do Cron';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Ordenação entre dispositivos e organização em massa reversível';

  @override
  String get current_profile_default => 'Padrão do perfil atual';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Detalhes personalizados de proxy e painel';

  @override
  String get dark => 'Escuro';

  @override
  String get dashboard_proxy_settings => 'Configurações do painel / proxy';

  @override
  String get dashboard_password_optional => 'Senha do painel (opcional)';

  @override
  String get dashboard_port => 'Porta do painel';

  @override
  String get dashboard_username_optional =>
      'Nome de usuário do painel (opcional)';

  @override
  String get dashboard_behind_proxy => 'Painel atrás de proxy';

  @override
  String get dashboard_path_prefix => 'Prefixo de caminho do painel';

  @override
  String delegated_task(Object goal) {
    return 'Tarefa delegada: $goal';
  }

  @override
  String get delete => 'Excluir';

  @override
  String delete_2(Object name) {
    return 'Excluir “$name”?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return 'Excluir “$title” do histórico remoto do Hermes? Esta ação não pode ser desfeita.';
  }

  @override
  String get delete_cron_job => 'Excluir tarefa Cron';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Excluir conexões que não estão no backup.';

  @override
  String delete_failed(Object error) {
    return 'Falha ao excluir: $error';
  }

  @override
  String get delete_project => 'Excluir projeto';

  @override
  String get delete_session => 'Excluir sessão?';

  @override
  String delete_3(Object projectName) {
    return 'Excluir $projectName?';
  }

  @override
  String deleted(Object name) {
    return '“$name” excluído';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'A entrega é incerta; recuperando sem reenviar…';

  @override
  String get desktop_gateway_url_optional =>
      'URL do Desktop Gateway (opcional)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'O Desktop Gateway não está configurado para esta conexão.';

  @override
  String get desktop_app => 'Aplicativo para desktop';

  @override
  String get developer_tool_calls => 'Chamadas de ferramentas do desenvolvedor';

  @override
  String get discord_chats => 'Chats do Discord';

  @override
  String get dismiss => 'Descartar';

  @override
  String get do_not_run_this_command => 'Não execute este comando.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Documentos, arquivos compactados, áudio, vídeo ou dados';

  @override
  String get download => 'Baixar';

  @override
  String download_failed(Object error) {
    return 'Falha no download: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Fatos duráveis que o Hermes guarda sobre você';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Trabalho durável dentro de um dos seus projetos, compartilhado com o Desktop.';

  @override
  String get edit => 'Editar';

  @override
  String get edit_connection => 'Editar conexão';

  @override
  String get edit_cron_job => 'Editar tarefa Cron';

  @override
  String get edit_gateway_connection => 'Editar conexão de Gateway';

  @override
  String get edit_and_resend => 'Editar e reenviar';

  @override
  String get enable_notifications => 'Ativar notificações';

  @override
  String get enable_notifications_description =>
      'Desativar isto desativa todas as notificações abaixo.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Permite anexos de arquivos pelo Gateway remoto do Desktop.';

  @override
  String get enter_a_name => 'Digite um nome';

  @override
  String get enter_a_passphrase => 'Digite uma frase secreta.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Digite a frase secreta deste backup.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Todas as conversas já estão atribuídas a um projeto.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Tudo que ainda não é nativo, no painel web autenticado';

  @override
  String get explain_the_attached_content_clearly =>
      'Explique claramente o conteúdo anexado.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Explique claramente este conteúdo:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Escolhas explícitas ajustam o tamanho do texto de acessibilidade do Android; “Sistema” o mantém inalterado.';

  @override
  String get export_label => 'Exportar';

  @override
  String get export_share => 'Exportar / compartilhar';

  @override
  String get external_api_clients => 'Clientes de API externos';

  @override
  String get extra_high => 'Muito alto';

  @override
  String get extract_tasks => 'Extrair tarefas';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extraia do conteúdo anexado as decisões, prazos, responsáveis e itens de ação executáveis.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extraia deste conteúdo as decisões, prazos, responsáveis e itens de ação executáveis:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Falha ao adicionar tarefa: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Falha ao carregar as tarefas Cron';

  @override
  String get failed_to_load_memory => 'Falha ao carregar a memória';

  @override
  String get failed_to_load_messages => 'Falha ao carregar as mensagens';

  @override
  String get failed_to_load_settings => 'Falha ao carregar as configurações';

  @override
  String get failed_to_load_skills => 'Falha ao carregar as habilidades';

  @override
  String failed_to_update_job(Object error) {
    return 'Falha ao atualizar tarefa: $error';
  }

  @override
  String failed(Object error) {
    return 'Falha: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Arquivo anexado; o registro no catálogo de documentos está pendente.';

  @override
  String get file_reference_added_to_chat =>
      'Referência de arquivo adicionada ao chat';

  @override
  String get files => 'Arquivos';

  @override
  String get fill_from_document => 'Preencher a partir do documento';

  @override
  String get folder_is_empty => 'A pasta está vazia';

  @override
  String get folders => 'Pastas';

  @override
  String get full_text => 'Texto completo';

  @override
  String get gateway_api_access => 'Acesso à API do Gateway';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Gateway conectado, mas o painel não pôde ser alcançado ou autenticado. Verifique os detalhes do painel ou limpe-os para pular.';

  @override
  String get gateway_path_prefix => 'Prefixo de caminho do Gateway';

  @override
  String get go_to_end => 'Ir para o fim';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent para Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'O Hermes não pôde aceitar a resposta. Tente novamente.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'O Hermes não pôde carregar suas conexões salvas';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'O Hermes não aceitou a resposta. Tente novamente.';

  @override
  String get hermes_is_responding => 'O Hermes está respondendo…';

  @override
  String get hermes_is_waiting_for_input =>
      'O Hermes está aguardando sua entrada…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'O Hermes mantém a escala de texto de acessibilidade do Android ativa.';

  @override
  String get hermes_needs_your_input => 'O Hermes precisa da sua entrada';

  @override
  String get hermes_profile_optional => 'Perfil do Hermes (opcional)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'O perfil do Hermes deve ser um nome simples de perfil, como “sol”, e não um caminho.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'A recuperação do Hermes está indisponível: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'O Hermes interrompeu a recuperação com segurança. Nenhum prompt foi reenviado.';

  @override
  String get hide_passphrase => 'Ocultar frase secreta';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'O início precisa dos seus chats recentes para saber o que merece sua atenção. Verifique se o Gateway está acessível e tente novamente.';

  @override
  String get host => 'Host';

  @override
  String get image_selection_was_interrupted_try_again =>
      'A seleção de imagem foi interrompida. Tente novamente.';

  @override
  String get import_label => 'Importar';

  @override
  String get inbox => 'Caixa de entrada';

  @override
  String get inbox_is_clear => 'Caixa de entrada vazia';

  @override
  String get input_needed => 'Entrada necessária';

  @override
  String get input_needed_description =>
      'O Hermes fez uma pergunta ou precisa de uma senha ou segredo.';

  @override
  String get insert_a_remote_file_reference =>
      'Inserir uma referência remota a @file';

  @override
  String get invalid_port_number => 'Número de porta inválido.';

  @override
  String get job_paused => 'Tarefa pausada';

  @override
  String get job_resumed => 'Tarefa retomada';

  @override
  String get job_triggered => 'Tarefa acionada';

  @override
  String get label => 'Rótulo';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Última atividade $day/$month/$year';
  }

  @override
  String last(Object lastRun) {
    return 'Última: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Deixe em branco para o padrão (8642; 443 com https)';

  @override
  String get leave_blank_for_default_9119 =>
      'Deixe em branco para o padrão (9119)';

  @override
  String get light => 'Claro';

  @override
  String listening(Object elapsed) {
    return 'Ouvindo • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Ouvindo, decorrido: $elapsed';
  }

  @override
  String get load_more => 'Carregar mais…';

  @override
  String get loading => 'Carregando';

  @override
  String get location => 'Localização';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Certifique-se de que o servidor de API do Gateway esteja em execução\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Corresponde a $name · $assigned';
  }

  @override
  String get memory => 'Memória';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'As entradas de memória são fatos entre sessões que o agente lembra.\nElas são configuradas em ~/.hermes/config.yaml';

  @override
  String get merge => 'Mesclar';

  @override
  String get message => 'Mensagem';

  @override
  String get message_hermes => 'Enviar mensagem ao Hermes…';

  @override
  String get composer_tap_to_type => 'Toque para escrever…';

  @override
  String get message_actions => 'Ações da mensagem';

  @override
  String get message_copied => 'Mensagem copiada';

  @override
  String get migrating => 'Migrando…';

  @override
  String get migration_complete => 'Migração concluída';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'A migração falhou. Os espaços locais foram mantidos inalterados.';

  @override
  String get migration_incomplete => 'Migração incompleta';

  @override
  String get migration_preview => 'Pré-visualização da migração';

  @override
  String get model => 'Modelo';

  @override
  String get model_and_thinking_for_this_chat =>
      'Modelo e raciocínio para este chat';

  @override
  String model_was_not_changed(Object error) {
    return 'O modelo não foi alterado: $error';
  }

  @override
  String get move_attachment_next => 'Mover anexo para frente';

  @override
  String get move_attachment_previous => 'Mover anexo para trás';

  @override
  String get move_chat => 'Mover chat';

  @override
  String get move_conversation => 'Mover conversa';

  @override
  String get move_to_project => 'Mover para projeto';

  @override
  String get move_to_space => 'Mover para espaço';

  @override
  String get moved_to_a_project => 'Movido para um projeto';

  @override
  String moved_to(Object label) {
    return 'Movido para $label';
  }

  @override
  String get name => 'Nome';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Nome, prompt e agendamento são obrigatórios';

  @override
  String get nav_activity => 'Atividade';

  @override
  String get nav_projects => 'Projetos';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Requer um contrato de arquivamento com correção no Gateway do Hermes.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Requer um painel do Hermes acessível. Verifique o host, a porta e as credenciais desta conexão.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Requer um índice de recursos autoritativo do servidor no Gateway do Hermes.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Requer contratos de ordenação de fixados, mutação em lote e desfazer no Gateway do Hermes.';

  @override
  String get needs_you => 'Precisa de você';

  @override
  String get new_label => 'Novo';

  @override
  String get new_chat => 'Novo chat';

  @override
  String get new_chat_2 => 'Novo chat';

  @override
  String new_chat_3(Object projectName) {
    return 'Novo chat · $projectName';
  }

  @override
  String get new_project => 'Novo projeto';

  @override
  String get new_space => 'Novo espaço';

  @override
  String next(Object nextRun) {
    return 'Próxima: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'O Nginx injeta a autenticação — o app envia requisições limpas';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'Nenhuma voz de TTS encontrada.\nInstale o Google Text-to-Speech e baixe os dados de voz.';

  @override
  String get no_active_projects_on_this_gateway =>
      'Nenhum projeto ativo neste Gateway';

  @override
  String get no_activity_yet => 'Nenhuma atividade ainda';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Nenhum chat está bloqueado, em execução ou aguardando retomada. Inicie um novo quando quiser.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Nenhum chat deste projeto corresponde a “$searchQuery”.';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'Ainda não há chats neste espaço. Toque em + para iniciar um.';

  @override
  String get no_chats_yet => 'Ainda não há chats';

  @override
  String get no_connections => 'Sem conexões';

  @override
  String get no_conversation_matches_this_view =>
      'Nenhuma conversa corresponde a esta visualização.';

  @override
  String get no_cron_jobs => 'Sem tarefas Cron';

  @override
  String get no_folders_yet => 'Ainda não há pastas';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'Nenhum espaço local foi encontrado para esta conexão, então os projetos já são a única forma de organização em uso aqui.';

  @override
  String get no_matches => 'Sem correspondências';

  @override
  String get no_memory_entries => 'Sem entradas de memória';

  @override
  String get no_message_content_matches =>
      'Nenhuma correspondência no conteúdo das mensagens';

  @override
  String get no_new_messages => 'Sem mensagens novas';

  @override
  String get no_projects_yet => 'Ainda não há projetos';

  @override
  String get no_runs_yet => 'Ainda não há execuções.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Nenhum projeto do servidor corresponde a este nome · $assigned';
  }

  @override
  String get no_sessions_yet => 'Ainda não há sessões';

  @override
  String get no_skills_found => 'Nenhuma habilidade encontrada';

  @override
  String get no_spaces_on_this_device => 'Nenhum espaço neste dispositivo';

  @override
  String get no_text_shared => 'Nenhum texto compartilhado';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Nenhum turno está bloqueado, em andamento ou recém-concluído. O trabalho que você iniciar aparecerá aqui.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Nenhum turno precisa da sua entrada ou falhou.';

  @override
  String get no_unassigned_chats => 'Nenhum chat não atribuído.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'Nada mudou nos últimos sete dias.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Nada foi movido ainda — isto é apenas o que uma migração faria.';

  @override
  String get nothing_here => 'Nada aqui';

  @override
  String get nothing_is_running => 'Nada em execução';

  @override
  String get nothing_needs_you => 'Nada precisa de você';

  @override
  String get nothing_to_migrate => 'Nada para migrar';

  @override
  String get notifications => 'Notificações';

  @override
  String get notifications_permission_denied =>
      'As notificações estão bloqueadas pelo sistema. Ative-as para este app nas configurações do Android.';

  @override
  String get off_no_thinking => 'Desativado (sem raciocínio)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Offline — mostrando a última atividade conhecida.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Offline — mostrando os últimos chats conhecidos';

  @override
  String get offline_showing_the_last_known_projects =>
      'Offline — mostrando os últimos projetos conhecidos.';

  @override
  String get on_this_device => 'Neste dispositivo';

  @override
  String get on_device => 'No dispositivo';

  @override
  String get open_inbox => 'Abrir caixa de entrada';

  @override
  String open_inbox_2(Object count) {
    return 'Abrir caixa de entrada ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Abrir o painel do Hermes';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Opcional. Para as abas Memória/Cron/Habilidades/Configurações. Deixe em branco para usar a porta padrão do painel (9119) sem login.';

  @override
  String get organization => 'Organização';

  @override
  String get other_answer => 'Outra resposta';

  @override
  String get overview => 'Visão geral';

  @override
  String get passphrase => 'Frase secreta';

  @override
  String get password_optional => 'Senha (opcional)';

  @override
  String get phone_or_tablet => 'Telefone ou tablet';

  @override
  String get pin_batch_and_undo => 'Fixar, em lote e desfazer';

  @override
  String get plugin_notifications => 'Notificações de plugins';

  @override
  String get plugin_notifications_description =>
      'O gateway enviou um aviso enquanto o app estava em segundo plano.';

  @override
  String get port => 'Porta';

  @override
  String get preparing_attachments => 'Preparando anexos…';

  @override
  String get preview_truncated => 'Pré-visualização truncada';

  @override
  String get preview_unavailable => 'Pré-visualização indisponível';

  @override
  String get profile => 'Perfil';

  @override
  String get profile_default_model => 'Modelo padrão do perfil';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Padrão do perfil definido como $selectedModel. Chats com modelo próprio mantêm essa substituição.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Perfil com que esta conexão conversa quando o painel serve vários perfis. Deixe em branco para um painel isolado por perfil.';

  @override
  String get project => 'Projeto';

  @override
  String get project_actions => 'Ações do projeto';

  @override
  String get project_chat => 'Chat do projeto';

  @override
  String get project_chats_unavailable => 'Chats do projeto indisponíveis';

  @override
  String get projects => 'Projetos';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Os projetos agrupam chats, arquivos e atividades relacionados e ficam sincronizados com o Hermes no seu computador.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Os projetos precisam de uma conexão com o Desktop Gateway. Adicione a URL do Desktop Gateway a esta conexão para organizar chats entre dispositivos.';

  @override
  String get projects_unavailable => 'Projetos indisponíveis';

  @override
  String get projects_activity_new_navigation =>
      'Projetos, Atividade — nova navegação';

  @override
  String get promote_to_project => 'Promover a projeto';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Proteger este backup';

  @override
  String get provider => 'Provedor';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'O proxy injeta a autenticação; o app envia requisições limpas';

  @override
  String get quick_chat => 'Chat rápido';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Chats rápidos aparecem aqui após o período de retenção.';

  @override
  String get read_aloud => 'Ler em voz alta';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'A leitura em voz alta não está disponível neste dispositivo';

  @override
  String get reading_response_aloud => 'Lendo a resposta em voz alta';

  @override
  String get ready_to_upload => 'Pronto para enviar';

  @override
  String get reasoning => 'Raciocínio';

  @override
  String get recently_completed => 'Concluído recentemente';

  @override
  String get recently_active => 'Ativo recentemente';

  @override
  String get recovering_hermes => 'Recuperando o Hermes…';

  @override
  String get refresh => 'Atualizar';

  @override
  String get regenerate_response => 'Regenerar resposta';

  @override
  String get remove_attachment => 'Remover anexo';

  @override
  String get rename => 'Renomear';

  @override
  String get rename_chat => 'Renomear chat';

  @override
  String get rename_project => 'Renomear projeto';

  @override
  String get rename_space => 'Renomear espaço';

  @override
  String rename_2(Object projectName) {
    return 'Renomear $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Renomear $name';
  }

  @override
  String get replace => 'Substituir';

  @override
  String get repositories => 'Repositórios';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Pesquise o conteúdo anexado, verifique as afirmações importantes e cite as fontes.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Pesquise este conteúdo, verifique as afirmações importantes e cite as fontes:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Falha na redefinição: $retryError. O armazenamento seguro pode precisar ser reinstalado.';
  }

  @override
  String get reset_saved_connections => 'Redefinir conexões salvas';

  @override
  String get responding => 'Respondendo…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Resposta fechada localmente; falha ao parar o Gateway: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Resposta fechada localmente; nenhum turno ativo do Gateway foi encontrado.';

  @override
  String get response_complete => 'Resposta concluída';

  @override
  String get response_complete_description =>
      'Um turno foi concluído enquanto o app estava em segundo plano.';

  @override
  String get response_ready => 'Resposta pronta';

  @override
  String get response_stopped => 'Resposta interrompida.';

  @override
  String get restore => 'Restaurar';

  @override
  String get restore_configuration => 'Restaurar configuração';

  @override
  String get restore_project => 'Restaurar projeto';

  @override
  String get retry => 'Tentar novamente';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Falha ao tentar novamente para $name. O rascunho e o prompt foram mantidos.';
  }

  @override
  String get retry_upload => 'Tentar enviar novamente';

  @override
  String retrying(Object name) {
    return 'Tentando novamente $name…';
  }

  @override
  String get review_local_spaces => 'Revisar espaços locais';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Revisar ou promover chats rápidos além do período de retenção';

  @override
  String get review_the_attached_content => 'Revise o conteúdo anexado.';

  @override
  String get run_only_this_command => 'Execute apenas este comando.';

  @override
  String get running_now => 'Em execução';

  @override
  String get save => 'Salvar';

  @override
  String get save_changes => 'Salvar alterações';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Salve uma regra permanente na configuração do Hermes.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Salve os fatos duráveis do conteúdo anexado na memória e confirme o que foi retido.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Salve os fatos duráveis deste conteúdo na memória e confirme o que foi retido:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Salve suas conexões e configurações em um arquivo criptografado e restaure-as após reinstalar ou em outro dispositivo.';

  @override
  String save_2(Object filename) {
    return 'Salvar $filename';
  }

  @override
  String get schedule => 'Agendamento';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Tarefas agendadas e suas últimas execuções';

  @override
  String get scheduled_tasks => 'Tarefas agendadas';

  @override
  String get script_only_no_agent => 'Somente script (sem agente)';

  @override
  String get scroll_horizontally => 'Rolar horizontalmente';

  @override
  String get search_all_chats => 'Pesquisar todos os chats';

  @override
  String get search_all_message_content =>
      'Pesquisar todo o conteúdo das mensagens';

  @override
  String get search_chats => 'Pesquisar chats';

  @override
  String get search_conversations => 'Pesquisar conversas';

  @override
  String get search_loaded_chats => 'Pesquisar chats carregados';

  @override
  String get search_mode => 'Modo de busca';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Selecione uma opção ou digite outra resposta.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Selecione uma ou mais opções e continue.';

  @override
  String get select_text => 'Selecionar texto';

  @override
  String get send => 'Enviar';

  @override
  String send_failed(Object error) {
    return 'Falha no envio: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Enviado — a aguardar confirmação do Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Enviado — o Hermes ainda está a trabalhar. A resposta aparecerá aqui quando terminar.';

  @override
  String get send_message => 'Enviar mensagem';

  @override
  String get send_test_notification => 'Enviar notificação de teste';

  @override
  String get session_sources => 'Fontes de sessões';

  @override
  String get session_deleted_from_remote_hermes =>
      'Sessão excluída do Hermes remoto.';

  @override
  String session_search_failed(Object error) {
    return 'Falha na busca de sessões: $error';
  }

  @override
  String get set_profile_default => 'Definir como padrão do perfil';

  @override
  String get settings => 'Configurações';

  @override
  String get share_to_hermes => 'Compartilhar com o Hermes';

  @override
  String get show_passphrase => 'Mostrar frase secreta';

  @override
  String get show_message_metadata_description =>
      'Para depuração: mostra os campos armazenados de cada mensagem';

  @override
  String get signal_messages => 'Mensagens do Signal';

  @override
  String get skills => 'Habilidades';

  @override
  String skills_2(Object count) {
    return 'Habilidades ($count)';
  }

  @override
  String get skills_and_tools => 'Habilidades e ferramentas';

  @override
  String get skip => 'Pular';

  @override
  String get slack_chats => 'Chats do Slack';

  @override
  String source(Object source) {
    return 'Origem: $source';
  }

  @override
  String get space_actions => 'Ações do espaço';

  @override
  String get spaces => 'Espaços';

  @override
  String get speak_to_hermes => 'Fale com o Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'O reconhecimento de fala não está disponível';

  @override
  String get spoken_replies => 'Respostas faladas';

  @override
  String get spoken_replies_off => 'Respostas faladas desativadas';

  @override
  String get spoken_replies_on => 'Respostas faladas ativadas';

  @override
  String get stalled_no_update_from_hermes =>
      'Travado — sem atualizações do Hermes';

  @override
  String get start_something_new => 'Começar algo novo';

  @override
  String get start_voice_input => 'Iniciar entrada de voz';

  @override
  String get starting_hermes => 'Iniciando o Hermes…';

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
    return 'Revisão $n';
  }

  @override
  String get design_artifact_superseded => 'Substituída';

  @override
  String get design_artifact_latest => 'Mais recente';

  @override
  String get design_artifact_current => 'Mostrada';

  @override
  String get design_artifact_revisions => 'Revisões';

  @override
  String get design_artifact_open_full_view => 'Abrir em vista completa';

  @override
  String design_artifact_based_on(int n) {
    return 'Baseada na revisão $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, revisão $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, revisão $n, substituída';
  }

  @override
  String get full_view_reply => 'Resposta';

  @override
  String get still_loading_your_projects => 'Ainda carregando seus projetos.';

  @override
  String get stop => 'Parar';

  @override
  String get stop_response => 'Parar resposta';

  @override
  String get stop_voice_input => 'Parar entrada de voz';

  @override
  String get submitted_waiting_for_hermes => 'Enviado, aguardando o Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Sugerir projetos e aprender com suas correções';

  @override
  String get summarize_the_attached_content => 'Resuma o conteúdo anexado.';

  @override
  String summarize_this_content(Object text) {
    return 'Resuma este conteúdo:\n\n$text';
  }

  @override
  String get switch_profile => 'Trocar de perfil';

  @override
  String get system => 'Sistema';

  @override
  String get take_photo => 'Tirar foto';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Toque em + para adicionar um Gateway do Hermes remoto\n(servidor de API, porta 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Toque no botão + para iniciar um novo chat';

  @override
  String get telegram_messages => 'Mensagens do Telegram';

  @override
  String get terminal_sessions => 'Sessões de terminal';

  @override
  String get test_notification_body =>
      'Se você está vendo isto, as notificações estão funcionando.';

  @override
  String get test_notification_sent => 'Notificação de teste enviada.';

  @override
  String get test_notification_title => 'Teste de notificação do Hermes';

  @override
  String get test_notification_unsupported =>
      'Não foi possível enviar a notificação — verifique se o sistema permite notificações.';

  @override
  String get text_size => 'Tamanho do texto';

  @override
  String get text_size_preview => 'Pré-visualização do tamanho do texto';

  @override
  String text_size_2(Object label) {
    return 'Tamanho do texto: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'A chave de API não pôde ser armazenada com segurança.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'O projeto será movido para “Arquivado”. Seus chats e arquivos permanecem intactos, e você pode restaurá-lo a qualquer momento.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'O projeto será movido para “Arquivado”. Seus chats e arquivos permanecem intactos, e você pode restaurá-lo depois.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'O perfil ativo não retornou nenhum modelo selecionável.';

  @override
  String get the_backup_could_not_be_exported =>
      'O backup não pôde ser exportado.';

  @override
  String get the_backup_could_not_be_restored =>
      'O backup não pôde ser restaurado.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'A conexão não pôde ser excluída com segurança.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'A conexão não pôde ser armazenada com segurança.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'As credenciais do painel não puderam ser armazenadas com segurança.';

  @override
  String get the_detached_reply_failed => 'A resposta desacoplada falhou.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'A resposta desacoplada falhou: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'O arquivo contém suas chaves de API e a senha do painel, por isso é criptografado. Sem esta frase secreta, o backup não pode ser restaurado.';

  @override
  String get the_last_turn_failed => 'O último turno falhou';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'O armazenamento local de conexões parece danificado ($errorType). Você pode redefinir as conexões salvas e começar do zero. Os chats no seu Gateway não são afetados.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'O modelo apenas reescreve sua pergunta como uma consulta curta de texto completo. O Hermes usa as credenciais do provedor já configuradas no host.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'O servidor ainda não informou pastas para este projeto. Arquivos globais continua disponível em Mais.';

  @override
  String get the_turn_failed => 'O turno falhou';

  @override
  String get the_two_passphrases_do_not_match =>
      'As duas frases secretas não coincidem.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'O valor é enviado diretamente ao Gateway do Hermes ativo e não é salvo por este app Android.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'Não há arquivos visíveis nesta pasta do servidor.';

  @override
  String get thinking_effort => 'Esforço de raciocínio';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Este Gateway do Hermes ainda não oferece suporte a abrir um projeto. Atualize o Hermes no servidor para navegar por um projeto pelo celular.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Este Gateway do Hermes é mais antigo que os projetos do servidor, então os chats ficam agrupados apenas neste dispositivo. Atualize o Hermes para compartilhar os mesmos projetos entre seus dispositivos.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Este projeto precisa de uma pasta antes de iniciar um chat nele. Adicione uma pasta e tente novamente.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'Este chat ainda não tem mensagens disponíveis na sessão do Desktop.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Isto cria uma regra permanente no Hermes. Revise o comando completo antes de confirmar.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Este Gateway ainda não hospeda projetos. Atualize o Gateway para organizar chats entre dispositivos.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Isto exclui o projeto permanentemente. Os chats não serão excluídos; voltarão para “Não atribuído”.';

  @override
  String get legacy_notice_live_only =>
      'As respostas não são retomadas em segundo plano';

  @override
  String get this_week => 'Esta semana';

  @override
  String get titles_previews_and_models =>
      'Títulos, pré-visualizações e modelos';

  @override
  String get trigger_now => 'Acionar agora';

  @override
  String get turn_completed => 'Turno concluído';

  @override
  String get turn_failed => 'Turno falhou';

  @override
  String get turn_failed_description =>
      'Um turno em segundo plano terminou com erro.';

  @override
  String get turn_recovery_failed => 'Falha na recuperação do turno';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Não foi possível preparar este arquivo. Tente outro.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Não foi possível preparar esta imagem. Tente outra.';

  @override
  String unable_to_prepare(Object name) {
    return 'Não foi possível preparar $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Não foi possível ler a imagem selecionada. A seleção foi mantida.';

  @override
  String get unassigned => 'Não atribuído';

  @override
  String get unassigned_chats => 'Chats não atribuídos';

  @override
  String get untitled_chat => 'Chat sem título';

  @override
  String get untitled_session => 'Sessão sem título';

  @override
  String get update_api_key => 'Atualizar chave de API';

  @override
  String get upload_failed => 'Falha no envio';

  @override
  String get upload_failed_tap_retry =>
      'Falha no envio • toque para tentar novamente';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Enviando $index/$total: $name';
  }

  @override
  String get use_as_is => 'Usar como está';

  @override
  String get use_at_least_8_characters => 'Use pelo menos 8 caracteres.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Use para tarefas Cron baseadas em scripts.';

  @override
  String get use_on_device => 'Usar no dispositivo';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Use o conteúdo anexado para identificar e preencher os campos relevantes do documento ou formulário. Pergunte antes de enviar qualquer coisa.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Use este conteúdo para identificar e preencher os campos relevantes do documento ou formulário. Pergunte antes de enviar qualquer coisa:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Usado para prefixos de caminho hospedados e para as abas Configurações, Memória, Habilidades e Cron. Deixe usuário/senha em branco para um painel aberto, ou ative o modo proxy quando seu proxy reverso injetar a autenticação do painel.';

  @override
  String get username_optional => 'Nome de usuário (opcional)';

  @override
  String using(Object displayName) {
    return 'Usando $displayName…';
  }

  @override
  String get show_message_metadata => 'Mostrar metadados das mensagens';

  @override
  String get voice => 'Voz';

  @override
  String voice_setup_failed(Object error) {
    return 'Falha na configuração de voz: $error';
  }

  @override
  String get waiting_for_your_input => 'Aguardando sua entrada';

  @override
  String get what_hermes_knows_how_to_do => 'O que o Hermes sabe fazer';

  @override
  String get what_should_the_agent_do => 'O que o agente deve fazer?';

  @override
  String get whatsapp_messages => 'Mensagens do WhatsApp';

  @override
  String get which_project => 'Qual projeto?';

  @override
  String get workspace => 'Área de trabalho';

  @override
  String get wrap_lines => 'Quebrar linhas';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Você pode anexar até $maxRemoteAttachmentDrafts itens.';
  }

  @override
  String get your_answer => 'Sua resposta';

  @override
  String get e_g_dashboard => 'ex.: /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'ex.: /dashboard (caminho do proxy antes de /api/)';

  @override
  String get e_g_profile_peter => 'ex.: /profile/peter';

  @override
  String get e_g_sol => 'ex.: sol';

  @override
  String get e_g_0_9_or_every_2h => 'ex.: 0 9 * * * ou every 2h';

  @override
  String get e_g_daily_backup => 'ex.: Backup diário';

  @override
  String downloaded(Object filename) {
    return '$filename baixado';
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
      'ex.: /profile/peter (caminho do proxy antes de /api/ e /v1/)';

  @override
  String and_more(Object count) {
    return 'e mais $count';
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
    return '$chats · somente neste dispositivo';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espaços',
      one: '$count espaço',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'nenhum projeto novo necessário';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projetos a criar',
      one: '$count projeto a criar',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions chats migrados · $createdProjects projetos criados';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions chats permaneceram em espaços locais e podem ser tentados novamente com segurança.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Recomendado: pequeno e econômico';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count msgs • $model • $time';
  }

  @override
  String get this_chat => 'este chat';

  @override
  String get profile_default => 'padrão do perfil';

  @override
  String minutes_ago(Object count) {
    return 'há $count min';
  }

  @override
  String hours_ago(Object count) {
    return 'há $count h';
  }

  @override
  String days_ago(Object count) {
    return 'há $count d';
  }

  @override
  String get now_label => 'agora';

  @override
  String get latest_label => 'Mais recente';

  @override
  String get new_activity_label => 'Nova atividade';

  @override
  String new_count_indicator(Object count) {
    return '$count novos';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novas mensagens',
      one: '$count nova mensagem',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count tarefa(s) delegada(s) concluída(s)';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count tarefa(s) delegada(s) ativa(s)';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Você';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Ação';

  @override
  String get destination_label => 'Destino';

  @override
  String get preview_label => 'Pré-visualização';

  @override
  String get share_action_summarize => 'Resumir';

  @override
  String get share_action_explain => 'Explicar';

  @override
  String get share_action_research => 'Pesquisar';

  @override
  String get share_action_remember => 'Lembrar';

  @override
  String get text_size_small => 'Pequeno';

  @override
  String get text_size_default => 'Padrão';

  @override
  String get text_size_large => 'Grande';

  @override
  String get text_size_extra_large => 'Muito grande';

  @override
  String get text_size_use_system_description =>
      'Usar exatamente o tamanho de texto de acessibilidade do Android.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent% do tamanho de texto do Android.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count arquivo(s) ignorado(s): limite, tamanho, ilegível ou nome de arquivo sensível.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort agora se aplicam somente a este chat.';
  }

  @override
  String get reasoning_minimal => 'Mínimo';

  @override
  String get reasoning_low => 'Baixo';

  @override
  String get reasoning_medium => 'Médio';

  @override
  String get reasoning_high => 'Alto';

  @override
  String get reasoning_max => 'Máximo';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'Em execução';

  @override
  String get status_failed => 'Falhou';

  @override
  String get status_done => 'Concluído';

  @override
  String get status_idle => 'Inativo';

  @override
  String get upload_status_uploading => 'Enviando';

  @override
  String get upload_status_uploaded => 'Enviado';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anexos',
      one: '$count anexo',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'criar';

  @override
  String get action_rename => 'renomear';

  @override
  String get action_archive => 'arquivar';

  @override
  String get action_restore => 'restaurar';

  @override
  String get action_delete => 'excluir';

  @override
  String get migrate => 'Migrar';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chats atribuídos',
      one: '$count chat atribuído',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Hoje';

  @override
  String get date_yesterday => 'Ontem';

  @override
  String get date_earlier => 'Anterior';

  @override
  String get nav_home => 'Início';

  @override
  String get nav_more => 'Mais';

  @override
  String get status_completed => 'Concluído';

  @override
  String get filter_all => 'Todos';

  @override
  String get filter_recent => 'Recentes';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Chave: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nvia `$provider`';
  }

  @override
  String get deny => 'Negar';

  @override
  String get connect => 'Conectar';

  @override
  String get appearance => 'Aparência';

  @override
  String get connection_section => 'Conexão';

  @override
  String get about => 'Sobre';

  @override
  String version_label(Object version) {
    return 'Versão $version';
  }

  @override
  String get matched => 'Correspondência';

  @override
  String get search => 'Pesquisar';

  @override
  String get on => 'Ativado';

  @override
  String get off => 'Desativado';

  @override
  String get reasoning_off => 'Desativado';

  @override
  String get hermes_response_ready => 'Resposta do Hermes pronta';

  @override
  String get admin_password_needed => 'Senha de administrador necessária';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'O Hermes precisa de uma senha sudo para o comando de terminal pendente.';

  @override
  String get sudo_password => 'Senha do sudo';

  @override
  String get secret_needed => 'Segredo necessário';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'O Hermes precisa de um segredo para a habilidade pendente.';

  @override
  String get secret_value => 'Valor do segredo';

  @override
  String get attached_file => 'Arquivo anexado';

  @override
  String get pin_on_this_device => 'Fixar neste dispositivo';

  @override
  String get unpin_on_this_device => 'Desafixar neste dispositivo';

  @override
  String get pinned_on_this_device => 'Fixados neste dispositivo';

  @override
  String get could_not_save_chat_pin =>
      'Não foi possível salvar a fixação neste dispositivo';

  @override
  String get update_available => 'Atualização disponível';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'Está disponível no GitHub uma compilação mais recente do Hermes Android.';

  @override
  String get release_notes => 'Notas de lançamento';

  @override
  String get view_release => 'Ver a versão';

  @override
  String get skip_this_version => 'Ignorar esta versão';

  @override
  String get later => 'Mais tarde';

  @override
  String get check_for_updates => 'Procurar atualizações';

  @override
  String get check_for_updates_on_launch => 'Procurar atualizações ao iniciar';

  @override
  String get you_re_on_the_latest_version => 'Já tem a versão mais recente.';

  @override
  String get couldn_t_check_for_updates =>
      'Não foi possível procurar atualizações.';

  @override
  String get chat_density => 'Densidade do chat';

  @override
  String chat_density_2(Object label) {
    return 'Densidade do chat: $label';
  }

  @override
  String get chat_density_comfortable => 'Confortável';

  @override
  String get chat_density_compact => 'Compacta';

  @override
  String get chat_density_comfortable_description =>
      'Balões mais amplos com um rótulo de remetente acima de cada mensagem.';

  @override
  String get chat_density_compact_description =>
      'Balões mais justos e sem rótulo para caberem mais mensagens no ecrã.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'O modo compacto remove os rótulos You e Hermes e reduz as margens internas, o espaçamento e as margens laterais dos balões.';

  @override
  String get material_you_fork_build => 'Fork Material You';

  @override
  String get fork_repository_on_github => 'Fork no GitHub';

  @override
  String get upstream_project => 'Projeto original';

  @override
  String get color_label => 'Cor';

  @override
  String get color_wallpaper => 'Plano de fundo';

  @override
  String get color_hermes_gold => 'Dourado Hermes';

  @override
  String get color_blue => 'Azul';

  @override
  String get color_green => 'Verde';

  @override
  String get color_purple => 'Roxo';

  @override
  String get color_pink => 'Rosa';

  @override
  String get color_wallpaper_description => 'Combina com o plano de fundo';

  @override
  String get color_wallpaper_unavailable =>
      'As cores do plano de fundo exigem Android 12 ou mais recente';

  @override
  String get pure_black => 'Preto puro';

  @override
  String get pure_black_description => 'Usar fundo preto no tema escuro';

  @override
  String search_connection(String label) {
    return 'Pesquisar em $label';
  }

  @override
  String get more_approval_options => 'Mais formas de permitir';

  @override
  String get appearance_summary =>
      'Tema, cor, tamanho do texto e densidade do chat';

  @override
  String get theme_label => 'Tema';

  @override
  String get text_and_chats => 'Texto e chats';

  @override
  String get appearance_preview_question => 'Como as respostas vão ficar?';

  @override
  String get appearance_preview_answer =>
      'Assim: suas cores, seu tamanho de texto.';

  @override
  String get chat_icons => 'Ícones dos chats';

  @override
  String get chat_icons_letter => 'Letra';

  @override
  String get chat_icons_on_device => 'No aparelho';

  @override
  String get chat_icons_by_hermes => 'Pelo Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'A primeira letra do título do chat, com a mesma forma em todos.';

  @override
  String get chat_icons_on_device_blurb =>
      'Um ícone escolhido pelo título do chat neste telefone. Instantâneo e privado, mas só conhece temas comuns.';

  @override
  String get chat_icons_hermes_blurb =>
      'O Hermes lê cada título e escolhe um ícone do conjunto Material. Um chat novo mostra o ícone do aparelho até o Hermes responder.';

  @override
  String get chat_icons_mixed_shapes => 'Formas variadas';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Cada chat mantém uma forma escolhida ao acaso';

  @override
  String get chat_icons_relabel => 'Reetiquetar todos os chats';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled etiquetados pelo Hermes · $waiting aguardando';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Apenas os títulos são enviados, em lotes, para um chat oculto em $connection. Usa o modelo padrão deste perfil.';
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
    return 'Falhou: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Interrompido: $summary';
  }

  @override
  String get activity_state_running => 'Em execução';

  @override
  String get activity_state_completed => 'Concluído';

  @override
  String get activity_state_failed => 'Falhou';

  @override
  String get activity_show_details => 'Mostrar detalhes';

  @override
  String get improvement_label => 'Melhoria:';

  @override
  String get activity_hide_details => 'Ocultar detalhes';

  @override
  String activity_completed_in(String duration) {
    return 'Concluído em $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Falhou após $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'Trabalhou por $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etapas executadas',
      one: '$count etapa executada',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falhas',
      one: '$count falha',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Mostrar etapas';

  @override
  String get turn_fold_hide_steps => 'Ocultar etapas';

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
      other: 'Executou $count comandos',
      one: 'Executou $count comando',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leu $count arquivos',
      one: 'Leu $count arquivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editou $count arquivos',
      one: 'Editou $count arquivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fez $count pesquisas',
      one: 'Fez $count pesquisa',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usou $tool $count vezes',
      one: 'Usou $tool $count vez',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Execuções de comandos';

  @override
  String get activity_sheet_arguments => 'Argumentos';

  @override
  String get activity_sheet_output => 'Saída';

  @override
  String get activity_sheet_output_truncated => 'Saída truncada';

  @override
  String get activity_sheet_details => 'Detalhes';

  @override
  String get thread_state_running => 'Em execução';

  @override
  String get thread_state_needs_you => 'Precisa de você';

  @override
  String get thread_state_done => 'Concluído';

  @override
  String get thread_state_failed => 'Falhou';

  @override
  String get thread_state_stopped => 'Interrompido';

  @override
  String get thread_state_queued => 'Na fila';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Thread';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'Em execução';

  @override
  String get kanban_status_queued => 'Na fila';

  @override
  String get kanban_status_blocked => 'Bloqueada';

  @override
  String get kanban_status_review => 'Em revisão';

  @override
  String get kanban_status_done => 'Concluída';

  @override
  String get kanban_read_only => 'Só leitura aqui · sem orientar nem parar';

  @override
  String get kanban_latest_update => 'Última atualização';

  @override
  String get kanban_why_blocked => 'Porque está bloqueada';

  @override
  String get kanban_run_transcript => 'Transcrição da execução';

  @override
  String get kanban_run_history => 'Histórico de execuções';

  @override
  String kanban_run_label(int number, String status) {
    return 'Execução $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Interrompida';

  @override
  String get kanban_run_failed => 'Falhou';

  @override
  String get kanban_run_timed_out => 'Tempo esgotado';

  @override
  String get kanban_run_released => 'Devolvida à fila';

  @override
  String get kanban_run_unknown => 'Estado desconhecido';

  @override
  String get kanban_no_run_yet => 'Ainda sem execução';

  @override
  String get kanban_no_run_yet_body =>
      'A tarefa está na fila. A atividade aparecerá aqui quando um worker começar.';

  @override
  String get kanban_no_transcript =>
      'Não há transcrição disponível para esta execução.';

  @override
  String get kanban_transcript_failed =>
      'Não foi possível carregar a transcrição.';

  @override
  String get threads_all => 'Todas';

  @override
  String get threads_paused_chip => 'Pausadas';

  @override
  String get threads_title => 'Threads';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used de $limit vagas em uso';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads ativas',
      one: '$count thread ativa',
      zero: 'Nenhuma thread em execução',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Threads anteriores';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídas nesta conversa',
      one: '$count concluída nesta conversa',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Interromper thread';

  @override
  String get threads_stop_all => 'Interromper todas';

  @override
  String get threads_stop_all_title => 'Interromper todas as threads?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Isso interrompe as $count threads em execução nesta conversa.',
      one: 'Isso interrompe a $count thread em execução nesta conversa.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Pausar novas threads';

  @override
  String get threads_resume_new => 'Retomar novas threads';

  @override
  String get threads_pause_gateway_wide =>
      'Pausa novas threads em todas as conversas deste gateway. As threads em execução continuam.';

  @override
  String get threads_paused_gateway_wide =>
      'Novas threads estão pausadas em todas as conversas deste gateway.';

  @override
  String threads_action_failed(String error) {
    return 'Não foi possível acessar o gateway: $error';
  }

  @override
  String get threads_already_finished => 'Essa thread já tinha terminado.';

  @override
  String thread_of_chat(String chat) {
    return 'Thread de $chat';
  }

  @override
  String get thread_live => 'Ao vivo';

  @override
  String get thread_task_title => 'Tarefa do coordenador';

  @override
  String get thread_history_unavailable =>
      'Não foi possível carregar a transcrição salva.';

  @override
  String get thread_history_partial =>
      'As etapas anteriores não estão disponíveis.';

  @override
  String get thread_live_tail_truncated =>
      'Mostrando a atividade mais recente. As etapas anteriores aparecem quando a thread termina.';

  @override
  String get thread_no_activity_yet => 'Ainda não há nada desta thread.';

  @override
  String get thread_live_unavailable =>
      'O progresso ao vivo desta thread não está disponível agora. A transcrição completa aparece quando a thread termina.';

  @override
  String get thread_live_failed =>
      'Não foi possível carregar o progresso ao vivo. Tentando novamente automaticamente.';

  @override
  String get thread_queued_waiting => 'Aguardando uma vaga livre';

  @override
  String thread_queue_position(int position) {
    return 'Posição $position na fila';
  }

  @override
  String get thread_steer_hint => 'Orientar esta thread…';

  @override
  String get thread_steer_send => 'Orientar';

  @override
  String get thread_steer_sent =>
      'Orientação na fila para a próxima etapa da thread.';

  @override
  String get thread_steer_acknowledged => 'A thread recebeu sua orientação.';

  @override
  String get thread_steer_did_not_land =>
      'A thread terminou antes de a orientação chegar. O texto foi mantido para você enviar como continuação.';

  @override
  String get thread_steer_unsupported => 'Esta thread não aceita orientação.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Este gateway não consegue orientar threads.';

  @override
  String thread_steer_failed(String error) {
    return 'Não foi possível enviar a orientação: $error';
  }

  @override
  String get thread_follow_up_hint => 'Enviar uma continuação…';

  @override
  String get thread_follow_up_send => 'Continuar thread';

  @override
  String get thread_continue_queued =>
      'Continuação na fila. Ela começa quando uma vaga for liberada.';

  @override
  String get thread_continue_started => 'A thread está em execução novamente.';

  @override
  String thread_continue_rejected(String reason) {
    return 'O gateway recusou a continuação: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Não foi possível enviar a continuação: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads iniciadas',
      one: '$count thread iniciada',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · concluída';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · falhou';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · interrompida';
  }

  @override
  String get thread_report_no_summary => 'A thread não retornou nenhum resumo.';

  @override
  String get thread_report_show_full => 'Mostrar relatório completo';

  @override
  String get thread_report_show_less => 'Mostrar menos';

  @override
  String get thread_open => 'Abrir thread';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Continuar $goal';
  }

  @override
  String get thread_continue_dialog_hint => 'O que ela deve fazer em seguida?';

  @override
  String thread_update_title(String goal) {
    return '$goal · atualização';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal pergunta';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count atualizações combinadas';
  }

  @override
  String get thread_reply => 'Responder';

  @override
  String get thread_let_coordinator_decide => 'Deixar o coordenador decidir';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Responder a $goal';
  }

  @override
  String get thread_reply_hint => 'Sua resposta';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Você respondeu: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'O coordenador respondeu: $answer';
  }

  @override
  String get thread_question_answered => 'Respondida.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'O coordenador respondeu.';

  @override
  String get thread_question_deciding =>
      'O coordenador foi chamado para decidir…';

  @override
  String get thread_question_expired =>
      'Expirou sem resposta. A thread seguiu em frente.';

  @override
  String get thread_question_cancelled => 'A thread parou de esperar.';

  @override
  String get thread_question_closed => 'Não está mais aguardando resposta.';

  @override
  String thread_reply_failed(String error) {
    return 'Não foi possível enviar a resposta: $error';
  }

  @override
  String get coordinator_mode => 'Modo coordenador';

  @override
  String get coordinator_mode_subtitle => 'Passar trabalho longo para threads';

  @override
  String get coordinator_mode_unavailable => 'O gateway precisa ser atualizado';

  @override
  String get coordinator_default_new_chats =>
      'Novas conversas usam o modo coordenador';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'A conversa principal passa o trabalho mais longo para threads em segundo plano.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Não foi possível alterar o modo coordenador: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'Da thread: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Thread concluída';

  @override
  String get thread_notification_failed_title => 'A thread falhou';

  @override
  String get thread_notification_question_title => 'Uma thread precisa de você';

  @override
  String get thread_notification_private_finished => 'Uma thread terminou.';

  @override
  String get thread_notification_private_attention =>
      'Uma thread precisa da sua atenção.';

  @override
  String get notification_hide_content => 'Ocultar conteúdo nas notificações';

  @override
  String get notification_hide_content_subtitle =>
      'As notificações de threads informam apenas que uma thread terminou ou precisa de atenção.';

  @override
  String get surfaces_setting_title =>
      'Permitir que o Hermes mostre cartões interativos';

  @override
  String get surfaces_setting_subtitle =>
      'As respostas podem chegar como cartões com controles. Vale a partir da próxima conexão.';

  @override
  String get surface_untitled => 'Cartão';

  @override
  String get surface_status_streaming =>
      'O Hermes está desenhando este cartão…';

  @override
  String get surface_stream_drawing => 'A desenhar…';

  @override
  String get surface_stream_drawing_controls =>
      'A desenhar… os botões funcionam quando o cartão estiver pronto';

  @override
  String get surface_stream_arriving => 'Cartão a chegar';

  @override
  String surface_stream_ready(Object title) {
    return '$title, cartão pronto';
  }

  @override
  String get surface_stream_failed => 'Não foi possível concluir o cartão.';

  @override
  String get surface_status_waiting => 'O Hermes está aguardando sua resposta';

  @override
  String get surface_status_answered => 'Respondido';

  @override
  String get surface_status_loading => 'Carregando cartão…';

  @override
  String get surface_note_unsupported =>
      'Mostrando o texto: este app ainda não consegue desenhar este cartão.';

  @override
  String get text_only_turn_mark => 'Respondido por um modelo local, só texto';

  @override
  String get surface_note_failed =>
      'Mostrando o texto: não foi possível desenhar este cartão.';

  @override
  String get surface_note_removed => 'Este cartão foi removido.';

  @override
  String get surface_note_error =>
      'O Hermes não conseguiu concluir este cartão.';

  @override
  String get surface_note_unavailable =>
      'Mostrando o texto: não foi possível carregar o cartão.';

  @override
  String get surface_action_failed => 'Não foi possível enviar. Tente de novo.';

  @override
  String get surface_action_busy =>
      'O Hermes está ocupado. Tente de novo em instantes.';

  @override
  String get surface_action_stale =>
      'Este cartão mudou. Mostrando a versão mais recente.';

  @override
  String get surface_action_closed => 'Este cartão não aceita mais ações.';

  @override
  String get surface_action_sent => 'Enviado ao Hermes';

  @override
  String get surface_local_change_not_kept =>
      'A sua alteração anterior não foi mantida. O cartão mudou entretanto.';

  @override
  String get artifact_poster_capture_failed =>
      'Não foi possível criar uma pré-visualização desta página.';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => 'Aviso';

  @override
  String get surface_a11y_status_error => 'Erro';

  @override
  String get surface_a11y_status_info => 'Informação';

  @override
  String get surface_a11y_status_pending => 'Pendente';

  @override
  String get surface_a11y_status_running => 'Em execução';

  @override
  String get surface_a11y_trend_up => 'em alta';

  @override
  String get surface_a11y_trend_down => 'em baixa';

  @override
  String get surface_a11y_trend_flat => 'sem alteração';

  @override
  String get surface_a11y_progress_unknown => 'Em andamento';

  @override
  String get surface_expand => 'Expandir';

  @override
  String get canvas_empty =>
      'Esta tela está vazia. Abra-a para começar a desenhar.';

  @override
  String canvas_elements_count(Object count) {
    return 'Elementos: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Ligações: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Editado $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'Não mostrados nesta pré-visualização: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Pré-visualização da tela. $summary';
  }

  @override
  String get canvas_card_stale => 'Desatualizado';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Desatualizado · última leitura $time';
  }

  @override
  String get canvas_card_never_read => 'Desatualizado · nunca lido';

  @override
  String get canvas_status_running => 'Em execução';

  @override
  String get canvas_status_waiting => 'Aguardando';

  @override
  String get canvas_status_done => 'Concluído';

  @override
  String get canvas_status_failed => 'Falhou';

  @override
  String get canvas_status_open => 'Aberto';

  @override
  String get canvas_status_closed => 'Fechado';

  @override
  String get canvas_status_unknown => 'Desconhecido';

  @override
  String get canvas_mode_edit => 'Editando';

  @override
  String get canvas_mode_read => 'Somente leitura';

  @override
  String get canvas_read_unsupported =>
      'Este gateway não consegue salvar edições da tela.';

  @override
  String get canvas_read_closed => 'Esta tela está fechada.';

  @override
  String get canvas_read_offline =>
      'Offline. Reconecte para continuar editando.';

  @override
  String get canvas_offline_queued =>
      'Offline. Suas edições serão salvas ao reconectar.';

  @override
  String get canvas_note_edits_lost =>
      'Algumas edições não puderam ser salvas. Mostrando a tela salva.';

  @override
  String get canvas_note_refused =>
      'Essa edição foi recusada. Mostrando a tela salva.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Essa edição ultrapassa um limite da tela: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Este gateway ainda não aceita isso a partir de uma tela.';

  @override
  String get canvas_note_ref_unavailable => 'Não foi possível abrir.';

  @override
  String get canvas_note_export_failed => 'Não foi possível exportar a tela.';

  @override
  String get canvas_note_image_failed => 'Não foi possível adicionar a imagem.';

  @override
  String get canvas_note_dismiss => 'Dispensar';

  @override
  String get canvas_share => 'Compartilhar como imagem';

  @override
  String get canvas_add_image => 'Adicionar imagem';

  @override
  String get canvas_unavailable =>
      'A tela não pode ser mostrada neste dispositivo.';

  @override
  String get mock_studio_unavailable =>
      'O Studio não pode ser mostrado neste dispositivo. A maqueta está descrita abaixo.';

  @override
  String canvas_selection_chip(Object label) {
    return 'Sobre: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'Sobre: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Limpar seleção da tela';

  @override
  String get canvas_selection_not_sent =>
      'Este gateway ainda não recebe uma seleção da tela. Sua mensagem é enviada sem ela.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Última leitura $time';
  }

  @override
  String get canvas_ref_thread => 'Thread';

  @override
  String get canvas_ref_bead => 'Tarefa';

  @override
  String get canvas_ref_session => 'Conversa';

  @override
  String get canvas_ref_artifact => 'Arquivo';

  @override
  String get canvas_ref_close => 'Fechar';

  @override
  String get workspace_close => 'Fechar a área de trabalho';

  @override
  String get workspace_divider_label => 'Redimensionar os painéis';

  @override
  String surface_action_chose(Object choice) {
    return 'Você escolheu: $choice';
  }

  @override
  String get surface_image_load => 'Carregar imagem';

  @override
  String get surface_image_placeholder => 'Imagem';

  @override
  String get surface_table_yes => 'Sim';

  @override
  String get surface_table_no => 'Não';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Tabela, $rows linhas. Colunas: $columns';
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
  String get surface_source_not_stated => 'Fonte não informada';

  @override
  String get surface_provenance_estimate => 'estimativa';

  @override
  String get surface_provenance_illustration => 'ilustração';

  @override
  String get surface_a11y_estimated => 'estimado';

  @override
  String get surface_a11y_illustrative => 'ilustrativo';

  @override
  String surface_a11y_interval_level(String level) {
    return 'intervalo de $level';
  }

  @override
  String get surface_a11y_interval => 'com intervalo';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'intervalo de $lo a $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Mostrado como tabela: $reason';
  }

  @override
  String get surface_chart_table_x => 'Item';

  @override
  String get surface_chart_table_value => 'Valor';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count fatias são demais para um gráfico circular';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'os valores x misturam números e texto';

  @override
  String get surface_chart_unfit_values => 'alguns valores não são números';

  @override
  String get surface_chart_unfit_points =>
      'tem mais pontos do que um gráfico consegue desenhar';

  @override
  String get surface_chart_unfit_failed =>
      'não foi possível desenhar o gráfico';

  @override
  String get kanban_board_summary_as_of_fixture => 'amostra';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Nós: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Ligações: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from para $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Grupo $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Expandir diagrama';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nós',
      one: '$count nó',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Abrir na tela';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Esta ligação não consegue abrir telas.';

  @override
  String get surface_diagram_canvas_failed => 'Não foi possível abrir a tela.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ligações não cabem na tela e ficam de fora.',
      one: '$count ligação não cabe na tela e fica de fora.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mais $count atores',
      one: 'mais $count ator',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Mostrar todos os atores';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Atores: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from para $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from para $to, sem esperar: $label';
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
    return '$index. $from, para si mesmo: $label';
  }

  @override
  String get surface_frames_previous => 'Passo anterior';

  @override
  String get surface_frames_next => 'Passo seguinte';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Passo $current de $total: $note';
  }

  @override
  String get surface_frames_list => 'Todos os passos';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Recomendado';

  @override
  String get surface_choose => 'Escolher';

  @override
  String surface_a11y_choose(Object option) {
    return 'Escolher $option';
  }

  @override
  String get surface_a11y_file => 'Ficheiro';

  @override
  String get surface_a11y_file_image => 'Ficheiro de imagem';

  @override
  String get surface_a11y_file_artifact => 'Artefacto';

  @override
  String get surface_form_closed_interrupted =>
      'Este formulário foi fechado: o turno foi interrompido.';

  @override
  String get surface_form_closed_timeout =>
      'Este formulário foi fechado: não foi respondido a tempo.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'A sua resposta: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'De $source';
  }

  @override
  String get surface_inspector_setting_title => 'Inspetor de cartões';

  @override
  String get surface_inspector_setting_subtitle =>
      'Prima sem soltar um cartão interativo para ver o ID, a revisão e os dados. Para depuração.';

  @override
  String get surface_inspector_title => 'Detalhes do cartão';

  @override
  String get surface_inspector_id => 'ID da superfície';

  @override
  String get surface_inspector_name => 'Nome';

  @override
  String get surface_inspector_renderer => 'Renderizador';

  @override
  String get surface_inspector_catalog => 'Catálogo';

  @override
  String get surface_inspector_revision => 'Revisão';

  @override
  String get surface_inspector_status => 'Estado';

  @override
  String get surface_inspector_validation => 'Validação';

  @override
  String get surface_inspector_valid => 'Válido: desenhado';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'A mostrar texto alternativo ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Dados (JSON)';

  @override
  String get surface_inspector_no_payload => 'Não há dados para este cartão.';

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
    return 'Mostrar mais $count';
  }

  @override
  String get surface_form_closed => 'Este formulário foi fechado sem resposta.';

  @override
  String get canvas_note_ref_stale =>
      'O Hermes não conseguiu ler aquilo para que este cartão aponta, por isso não há nada para abrir.';

  @override
  String get canvas_note_action_sent =>
      'Enviado para o Hermes. A resposta está na conversa.';

  @override
  String get canvas_note_action_failed =>
      'Não foi possível enviar. Tente novamente.';

  @override
  String get canvas_stopped =>
      'A tela parou. Nada se perdeu: recarregue-a para continuar.';

  @override
  String get canvas_reload => 'Recarregar tela';

  @override
  String get canvas_ask_selection => 'Perguntar sobre a seleção';

  @override
  String get canvas_open_ref_title => 'Abrir isto?';

  @override
  String get canvas_open_ref_untitled => 'O Hermes não leu nenhum título.';

  @override
  String get canvas_open_ref_open => 'Abrir';

  @override
  String get canvas_open_ref_cancel => 'Cancelar';

  @override
  String get canvas_new => 'Nova tela';

  @override
  String get canvas_new_title_label => 'Título da tela';

  @override
  String get canvas_new_create => 'Criar';

  @override
  String get canvas_new_failed => 'Não foi possível criar a tela.';

  @override
  String get project_folder_label => 'Pasta';

  @override
  String get project_folder_new_default => 'Nova pasta (criada para si)';

  @override
  String get project_folder_use_existing => 'Usar uma pasta existente';

  @override
  String get project_folder_clear => 'Usar antes uma pasta nova';

  @override
  String get folder_picker_title => 'Escolher uma pasta';

  @override
  String get folder_picker_use_this => 'Usar esta pasta';

  @override
  String get folder_picker_up => 'Subir um nível';

  @override
  String get folder_picker_empty_title => 'Não há pastas aqui';

  @override
  String get folder_picker_empty_message =>
      'Esta pasta não tem subpastas. Pode usá-la na mesma.';

  @override
  String get folder_picker_error_title => 'Não foi possível carregar as pastas';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Projeto criado, mas não foi possível associar a pasta: $error';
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
  String get project_show_all => 'Mostrar tudo';

  @override
  String get project_close_search => 'Fechar busca';

  @override
  String get project_no_filtered_chats => 'Nenhum chat neste filtro';

  @override
  String get project_no_filtered_chats_message => 'Escolha outro filtro.';

  @override
  String get project_no_reported_subfolders => 'Nenhuma subpasta informada';

  @override
  String get project_no_reported_subfolders_message =>
      'Arquivos mostra os caminhos de pasta informados pelo gateway, não o conteúdo do sistema de arquivos do host.';

  @override
  String get process_complete_kind => 'Processo em segundo plano';

  @override
  String get process_complete_fallback => 'Processo em segundo plano concluído';

  @override
  String get process_complete_report => 'Relatório enviado ao Hermes';

  @override
  String get process_complete_report_empty =>
      'Nenhum texto de relatório foi armazenado';

  @override
  String get user_image_open => 'Abrir imagem';

  @override
  String get reply_branch_new_chat => 'Ramificar num novo chat';

  @override
  String get reply_branch_unavailable =>
      'Este gateway ainda não consegue ramificar a partir de uma resposta específica';

  @override
  String get reply_branch_not_saved =>
      'Esta resposta ainda está sendo salva. Tente novamente em instantes.';

  @override
  String get reply_branch_refused =>
      'Não é possível ramificar a partir desta resposta';

  @override
  String get reply_branch_uncertain =>
      'Não foi possível confirmar a ramificação. Toque novamente em “Ramificar num novo chat” para a abrir.';

  @override
  String get reply_to_message => 'Responder';

  @override
  String get reply_quote_label => 'A responder ao Hermes';

  @override
  String get reply_quote_remove => 'Remover citação';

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
  String get approval_card_title => 'Permitir este comando?';

  @override
  String get approval_card_title_action => 'Permitir esta ação?';

  @override
  String get approval_outcome_once => 'Permitido uma vez';

  @override
  String get approval_outcome_session => 'Permitido nesta sessão';

  @override
  String get approval_outcome_always => 'Sempre permitido';

  @override
  String get approval_outcome_deny => 'Negado';

  @override
  String get approval_outcome_expired => 'Expirado — não permitido';

  @override
  String get approval_outcome_withdrawn => 'Retirado — não permitido';

  @override
  String get approval_outcome_resolved =>
      'Respondido noutro local — escolha desconhecida aqui';

  @override
  String get approval_outcome_unknown =>
      'Terminado — resultado desconhecido aqui';

  @override
  String get approval_card_inactive =>
      'Não está ativo aqui — nenhuma resposta enviada';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas',
      one: '1 linha',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'O código não é guardado neste dispositivo';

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
  String get canvas_chat_title => 'Conversa';

  @override
  String get canvas_chat_waiting => 'À espera do Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'À espera do Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novas respostas',
      one: '$count nova resposta',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respostas não lidas',
      one: '$count resposta não lida',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'Sem respostas por ler';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Conversa. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Abrir';

  @override
  String get canvas_chat_collapse => 'Recolher';

  @override
  String get canvas_chat_hide => 'Ocultar conversa';

  @override
  String get canvas_chat_show => 'Mostrar conversa';

  @override
  String get canvas_chat_expand => 'Expandir conversa';

  @override
  String get canvas_chat_show_less => 'Mostrar menos da conversa';

  @override
  String get canvas_chat_new_divider => 'Novo';

  @override
  String canvas_chat_replied(String status) {
    return 'O Hermes respondeu. $status';
  }

  @override
  String get canvas_chat_replied_read => 'O Hermes respondeu.';

  @override
  String canvas_chat_asked(String label) {
    return 'Perguntou ao Hermes sobre $label. A aguardar resposta.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Ferramenta: $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Ler ficheiro';

  @override
  String get tool_name_write_file => 'Escrever ficheiro';

  @override
  String get tool_name_edit_file => 'Editar ficheiro';

  @override
  String get tool_name_search_files => 'Pesquisar ficheiros';

  @override
  String get tool_name_session_search => 'Pesquisar conversas anteriores';

  @override
  String get tool_name_web_search => 'Pesquisa web';

  @override
  String get tool_name_web_page => 'Página web';

  @override
  String get tool_name_browser => 'Navegador';

  @override
  String get tool_name_code => 'Código';

  @override
  String get tool_name_read_skill => 'Ler skill';

  @override
  String get tool_name_inspect_image => 'Examinar imagem';

  @override
  String get approval_action_approve_once => 'Aprovar uma vez';

  @override
  String get approval_action_session => 'Para esta sessão';

  @override
  String get approval_card_title_decided => 'Aprovação de comando';

  @override
  String get approval_card_title_action_decided => 'Aprovação de ação';

  @override
  String get approval_card_show_command => 'Mostrar comando';

  @override
  String get approval_card_hide_command => 'Ocultar comando';

  @override
  String approval_card_decided_by_you(String time) {
    return 'por si · $time';
  }

  @override
  String get approval_notice_title => 'Aprovação pendente';

  @override
  String approval_notice_in_chat(String chat) {
    return 'em $chat';
  }

  @override
  String get inline_ask_eyebrow => 'O Hermes está a perguntar';

  @override
  String get inline_ask_suggested => 'Sugerida';

  @override
  String get inline_ask_skipped => 'Ignorada';

  @override
  String get inline_ask_closed => 'Já não é necessário';

  @override
  String get inline_secret_eyebrow => 'O Hermes precisa de um segredo';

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
      'Enviado diretamente para o gateway Hermes, para as suas definições. Esta app nunca o guarda nem o mostra no chat.';

  @override
  String get inline_secret_where_sudo =>
      'Enviada diretamente para o gateway Hermes, só para este comando. Esta app nunca a guarda nem a mostra no chat.';

  @override
  String thread_replied_at(String time) {
    return 'Respondeu · $time';
  }

  @override
  String get thread_reply_send => 'Enviar resposta';

  @override
  String get agent_sudo_not_now => 'Agora não';

  @override
  String inline_requests_waiting(int count) {
    return '$count pedidos em espera';
  }

  @override
  String model_progress_loading(String model) {
    return 'A carregar $model';
  }

  @override
  String get model_progress_loading_model => 'A carregar o modelo';

  @override
  String get model_progress_reading => 'A ler a sua mensagem';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens tokens de histórico da conversa';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'carregado em $seconds s';
  }

  @override
  String get model_timing_already_loaded => 'já carregado';

  @override
  String model_timing_read_in(String seconds) {
    return 'lido em $seconds s';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate tokens/s';
  }

  @override
  String get project_board_title => 'Quadro';

  @override
  String project_board_open_count(int count) {
    return '$count abertos';
  }

  @override
  String get project_board_updated_now => 'atualizado agora';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'atualizado há $minutes min';
  }

  @override
  String get project_board_col_in_progress => 'Em andamento';

  @override
  String get project_board_col_ready => 'Pronto';

  @override
  String get project_board_col_blocked => 'Bloqueado';

  @override
  String get project_board_col_done => 'Concluído';

  @override
  String get project_board_col_other => 'Outros abertos';

  @override
  String project_board_run_title(String epic) {
    return 'Execução do epic · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done de $total concluídos · $live em andamento';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count precisam de si';
  }

  @override
  String get project_board_run_watch => 'Acompanhar';

  @override
  String get project_board_run_show_all => 'Mostrar tudo';

  @override
  String get project_board_phase_queued => 'Na fila';

  @override
  String get project_board_phase_working => 'Trabalhando';

  @override
  String get project_board_phase_handed_off => 'Entregue';

  @override
  String get project_board_phase_verifying => 'Verificando';

  @override
  String get project_board_phase_landing => 'Integrando';

  @override
  String get project_board_phase_landed => 'Integrado';

  @override
  String get project_board_phase_done => 'Concluído';

  @override
  String get project_board_phase_needs_you => 'Precisa de si';

  @override
  String project_board_attempt(int n) {
    return 'tentativa $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Aguardando $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Desbloqueia $count';
  }

  @override
  String get project_board_unassigned => 'Sem responsável';

  @override
  String get project_board_unsupported_title =>
      'Ainda não disponível neste Hermes';

  @override
  String get project_board_unsupported_body =>
      'Este Hermes não consegue ler quadros de projeto. Atualize o Hermes para ver os issues deste projeto aqui.';

  @override
  String get project_board_no_beads_title => 'Sem Beads neste projeto';

  @override
  String get project_board_no_beads_body =>
      'A pasta deste projeto não tem uma pasta .beads. Peça ao Hermes para criar uma ou abra outro projeto.';

  @override
  String get project_board_failed_title => 'Não foi possível ler o quadro';

  @override
  String get project_board_retry => 'Tentar novamente';

  @override
  String project_board_stale(int minutes) {
    return 'Quadro de $minutes min atrás · reconectando';
  }

  @override
  String get project_board_truncated =>
      'Mostrando os primeiros 500 issues abertos';

  @override
  String get project_board_empty_column => 'Nada aqui';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Mostrando os $shown mais recentes de $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Agora · $epic';
  }

  @override
  String get project_issue_open_execution => 'Abrir execução';

  @override
  String get project_issue_acceptance => 'Critérios de aceitação';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met de $total mostrados atendidos';
  }

  @override
  String get project_issue_no_evidence => 'Ainda sem evidências';

  @override
  String project_issue_evidence(String evidence) {
    return 'Evidência da entrega · $evidence';
  }

  @override
  String get project_issue_verified => 'Verificado pela verificação do Hermes';

  @override
  String get project_issue_check_failed => 'A verificação do Hermes falhou';

  @override
  String get project_issue_description => 'Descrição';

  @override
  String get project_issue_design => 'Design';

  @override
  String get project_issue_notes => 'Notas';

  @override
  String get project_issue_show_more => 'Mostrar mais';

  @override
  String get project_issue_show_less => 'Mostrar menos';

  @override
  String get project_issue_unlocks => 'Desbloqueia';

  @override
  String get project_issue_waiting_on => 'Aguardando';

  @override
  String get project_issue_part_of => 'Parte de';

  @override
  String get project_issue_details => 'Detalhes';

  @override
  String get project_issue_assignee => 'Responsável';

  @override
  String get project_issue_created => 'Criado';

  @override
  String get project_issue_comments => 'Comentários';

  @override
  String project_issue_closed_because(String reason) {
    return 'Fechado: $reason';
  }

  @override
  String get project_issue_copy_id => 'Copiar ID do issue';

  @override
  String get project_issue_copied => 'ID do issue copiado';

  @override
  String get project_issue_failed => 'Não foi possível ler este issue';

  @override
  String get project_exec_title => 'Execução';

  @override
  String get project_exec_so_far => 'até agora';

  @override
  String get project_exec_attempts => 'tentativas';

  @override
  String get project_exec_picked_up => 'Assumido';

  @override
  String get project_exec_worked => 'Trabalho feito';

  @override
  String get project_exec_handed_off => 'Entregue';

  @override
  String get project_exec_verifying => 'Verificando';

  @override
  String get project_exec_verified => 'Verificado';

  @override
  String get project_exec_landed => 'Integrado';

  @override
  String get project_exec_closed => 'Fechado no Beads';

  @override
  String get project_exec_not_reported => 'Não informado';

  @override
  String get project_exec_not_yet => 'Ainda não';

  @override
  String get project_exec_now => 'agora';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Tentativa $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'em execução';

  @override
  String project_exec_files(int count) {
    return '$count arquivos alterados';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count critérios com evidência';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Integrado em $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Falhou: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'checkout limpo de $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'É mesclado no branch da execução após a verificação';

  @override
  String get project_exec_closed_pending =>
      'O Hermes só fecha o issue no Beads depois de ser integrado';

  @override
  String get project_exec_failed_read => 'Não foi possível ler este cartão';

  @override
  String get project_board_chip_open => 'Aberto';

  @override
  String get project_board_entry => 'Quadro';

  @override
  String get now_line_working => 'A trabalhar';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Passo atual';

  @override
  String now_line_stalled(int minutes) {
    return 'Sem progresso há $minutes min';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current de $total';
  }

  @override
  String get live_step_show_calls => 'Mostrar as chamadas deste passo';

  @override
  String get live_step_hide_calls => 'Ocultar as chamadas deste passo';

  @override
  String get activity_sheet_hermes_said => 'O Hermes disse';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uma de $count chamadas deste passo',
      one: 'A única chamada deste passo',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Thread iniciado: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Precisa de ti: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Falhou: $error';
  }

  @override
  String get thread_marker_stopped => 'Parado por ti';

  @override
  String get thread_answer => 'Responder';

  @override
  String get thread_reply_more => 'Responder…';

  @override
  String get thread_retry => 'Tentar novamente';

  @override
  String get thread_show => 'Mostrar';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count precisam de ti',
      one: '$count precisa de ti',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falharam',
      one: '$count falhou',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count em execução',
      one: '$count em execução',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count em espera',
      one: '$count em espera',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídos',
      one: '$count concluído',
    );
    return '$_temp0';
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
      other: '$count threads em execução',
      one: '$count thread em execução',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads concluídos',
      one: '$count thread concluído',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Abre o tabuleiro de threads';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídos',
      one: '$count concluído',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Fechar o tabuleiro de threads';

  @override
  String thread_announce_needs_you(String title) {
    return '$title precisa de ti';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title falhou';
  }

  @override
  String get thread_filter_all => 'Todos';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count relatórios de threads',
      one: '$count relatório de thread',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'todos concluídos';

  @override
  String thread_reports_stopped(int count) {
    return '$count parados';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta rodada · $count threads',
      one: 'Esta rodada · $count thread',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Antes neste chat · $count concluídas',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count mais';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modelos · $count execuções',
      one: 'Modelos · 1 execução',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diferentes',
      one: '1 diferente',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Diferente';

  @override
  String get thread_model_same => 'Mesmo modelo';

  @override
  String get thread_model_not_reported => 'Não informado';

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
      'Segundo o registo de utilização do Claude para esta execução.';

  @override
  String get thread_model_source_response =>
      'Segundo o nome do modelo na resposta do servidor do Codex.';

  @override
  String get thread_model_source_store =>
      'Segundo o registo do próprio agy deste turno.';

  @override
  String get thread_model_source_other =>
      'Segundo o registo da própria CLI desta execução.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$served respondeu em vez de $requested.';
  }

  @override
  String get thread_model_no_record =>
      'A CLI não guardou registo desta execução, por isso não se sabe que modelo respondeu. Não se assume que tenha sido o pedido.';

  @override
  String thread_model_ran(String duration) {
    return 'Durou $duration';
  }

  @override
  String get thread_model_unfinished => 'Não terminou';

  @override
  String thread_worker_requested(String model) {
    return '$model (pedido)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Modelo $model, confirmado pelo worker';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Modelo $model, predefinição do worker';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Modelo $model, conforme configurado';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Modelo $model pedido, ainda não confirmado';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'Modelo $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'Modelo pedido $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return 'Esforço $effort, reconhecido pelo servidor';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Esforço $effort, predefinição do worker';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Esforço $effort, conforme configurado';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'O worker não oferece definição de esforço';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Esforço $effort pedido, ainda não reconhecido';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Esforço $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Esforço pedido $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chamadas de ferramentas',
      one: '$count chamada de ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Chamadas de ferramentas';

  @override
  String get thread_checkpoint_update => 'Atualização';

  @override
  String get thread_checkpoint_question => 'Pergunta';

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
  String get mock_state_populated => 'Preenchido';

  @override
  String get mock_state_loading => 'A carregar';

  @override
  String get mock_state_empty => 'Vazio';

  @override
  String get mock_state_error => 'Erro';

  @override
  String get mock_width_compact => 'Compacto';

  @override
  String get mock_width_medium => 'Médio';

  @override
  String get mock_width_expanded => 'Expandido';

  @override
  String get mock_platform_group => 'Plataforma';

  @override
  String get mock_width_group => 'Largura';

  @override
  String get mock_state_group => 'Estado';

  @override
  String get mock_more_platforms => 'Mais plataformas';

  @override
  String get mock_keep_platforms => 'Manter plataformas';

  @override
  String get mock_comment => 'Comentar';

  @override
  String get mock_artboard => 'Prancheta';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Detalhes da maqueta';

  @override
  String get mock_findings_open => 'Resultados do lint';

  @override
  String get mock_findings_title => 'Recusado pelas regras de lint';

  @override
  String get mock_waive => 'Dispensar nesta maqueta';

  @override
  String mock_waive_title(String rule) {
    return 'Dispensar $rule?';
  }

  @override
  String get mock_waive_reason => 'Motivo';

  @override
  String get mock_waive_reason_hint => 'Porque esta regra não se aplica aqui';

  @override
  String get mock_waive_confirm => 'Dispensar';

  @override
  String get mock_waive_failed => 'Não foi possível dispensar a regra.';

  @override
  String get mock_waivers_title => 'Regras dispensadas';

  @override
  String get mock_no_waivers => 'Nenhuma regra dispensada.';

  @override
  String get mock_waiver_remove => 'Remover dispensa';

  @override
  String get mock_comment_hint => 'O seu comentário';

  @override
  String get mock_send_now => 'Enviar agora';

  @override
  String get mock_comment_add => 'Adicionar';

  @override
  String get mock_comment_send => 'Enviar';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentários',
      one: '1 comentário',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done feitos · $open abertos';
  }

  @override
  String get mock_review => 'Rever';

  @override
  String get mock_send_limit => 'Envie até 20 de cada vez';

  @override
  String get mock_send_unavailable =>
      'Este gateway ainda não aceita comentários numa maqueta.';

  @override
  String get mock_send_failed =>
      'Não foi possível enviar. Os seus comentários foram guardados.';

  @override
  String get mock_review_title => 'Comentários';

  @override
  String get mock_review_unsent => 'Por enviar';

  @override
  String get mock_review_open => 'Abertos';

  @override
  String get mock_review_done => 'Feitos';

  @override
  String get mock_review_note => 'Nota para o lote todo (opcional)';

  @override
  String get mock_show_done_pins => 'Mostrar pinos feitos';

  @override
  String get mock_comment_on_part => 'Comentar uma parte…';

  @override
  String get mock_parts_title => 'Partes desta maqueta';

  @override
  String get mock_parts_empty => 'Não há partes com rótulo neste estado.';

  @override
  String get mock_edit_comment => 'Editar comentário';

  @override
  String get mock_delete_comment => 'Eliminar comentário';

  @override
  String get mock_part_removed => 'Parte removida';

  @override
  String get mock_reopen => 'Reabrir';

  @override
  String mock_reopens(int n) {
    return 'Reabre $n';
  }

  @override
  String get mock_done_your_comment => 'O seu comentário';

  @override
  String get mock_done_reply => 'Resposta';

  @override
  String get mock_new_comment => 'Novo comentário';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity na sua assinatura e a API Gemini cobrada por uso';

  @override
  String get route_label_subscription => 'Assinatura';

  @override
  String get route_label_metered => 'Por uso';

  @override
  String get route_label_experimental => 'Experimental';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini pela CLI agy no Mac, pago pela sua assinatura do Antigravity.';

  @override
  String get gemini_status_ready => 'Pronto';

  @override
  String get gemini_status_not_signed_in => 'Não conectado';

  @override
  String get gemini_status_not_installed => 'Não instalado';

  @override
  String get gemini_status_unknown => 'Ainda não verificado';

  @override
  String get gemini_status_unknown_detail =>
      'O Hermes saberá quando um chat do Antigravity começar ou a lista de modelos for atualizada.';

  @override
  String get gemini_sign_in_instruction =>
      'Execute `agy` uma vez no Mac para entrar';

  @override
  String get gemini_install_instruction =>
      'Instale a CLI do Antigravity no Mac';

  @override
  String get gemini_default_model => 'Modelo padrão';

  @override
  String get gemini_agy_default => 'O padrão do Antigravity';

  @override
  String get gemini_idle_timeout => 'Fechar uma sessão ociosa após';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gemini_api => 'API Gemini';

  @override
  String get gemini_api_switch => 'Usar a API Gemini';

  @override
  String get gemini_paid_per_call =>
      'Pago por chamada com seu crédito de desenvolvedor do Google.';

  @override
  String get gemini_estimate_note =>
      'O gasto mostrado é uma estimativa do Hermes, não a fatura do Google.';

  @override
  String get gemini_key_ref_label => 'Referência do 1Password';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'O Hermes lê a chave do 1Password e a mantém só na memória.';

  @override
  String get gemini_key_ref_needed =>
      'Primeiro insira a referência do 1Password da chave';

  @override
  String get gemini_key_ref_invalid =>
      'Uma referência começa com op://. A chave em si nunca é aceita.';

  @override
  String get gemini_key_test => 'Testar';

  @override
  String get gemini_key_works => 'A chave funciona';

  @override
  String get gemini_key_refused =>
      'A chave da API Gemini do 1Password foi recusada';

  @override
  String get gemini_key_unreachable =>
      'Não foi possível acessar o 1Password Connect';

  @override
  String get gemini_use_for => 'Usar a API Gemini para';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail =>
      'Um chat que você define com um modelo da API Gemini';

  @override
  String get gemini_use_delegation => 'Tarefas delegadas';

  @override
  String get gemini_use_delegation_detail =>
      'Threads e workers pedidos para rodar num modelo da API Gemini';

  @override
  String get gemini_use_background => 'Tarefas em segundo plano';

  @override
  String get gemini_use_background_detail =>
      'Títulos, resumos, compressão e outras chamadas auxiliares';

  @override
  String get gemini_budget => 'Orçamento mensal (USD)';

  @override
  String get gemini_budget_note =>
      'Pelo crédito de desenvolvedor do Google informado; não verificado';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent de $budget este mês (estimativa)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Orçamento da API Gemini, $spent de $budget usados este mês (estimativa)';
  }

  @override
  String get gemini_budget_reached => 'Orçamento atingido';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent% do orçamento do mês usado';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens tokens · $calls chamadas este mês';
  }

  @override
  String get gemini_at_limit => 'No limite';

  @override
  String get gemini_at_limit_stop => 'Parar';

  @override
  String get gemini_at_limit_fallback => 'Alternar';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Alternar leva o chat para $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Ative a API Gemini nas Configurações';

  @override
  String get route_reason_link_key =>
      'Vincule nas Configurações a referência do 1Password da chave da API Gemini';

  @override
  String get route_reason_not_listed => 'A API Gemini não lista este modelo';

  @override
  String get route_reason_not_signed_in =>
      'O Antigravity não está conectado. Execute `agy` uma vez no Mac para entrar.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent de $budget este mês';
  }

  @override
  String get route_error_change_model => 'Mudar modelo';

  @override
  String get vega_lite_open_live_hint =>
      'Abre o gráfico interativo, onde pode selecionar e filtrar';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Vinculado a $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Mudou para $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Permitido uma vez';

  @override
  String get scope_decision_receipt_denied => 'Recusado';

  @override
  String chat_title_binding(String name) {
    return 'A vincular a $name';
  }

  @override
  String get scope_decision_title_project => 'Pedido de acesso ao projeto';

  @override
  String get scope_decision_title_cross_project =>
      'Pedido de acesso entre projetos';

  @override
  String get scope_decision_label_current_scope => 'Âmbito atual';

  @override
  String get scope_decision_label_destination => 'Destino';

  @override
  String get scope_decision_label_actor => 'Requerente';

  @override
  String get scope_decision_label_worker_goal => 'Objetivo do worker';

  @override
  String get scope_decision_label_operation => 'Operação';

  @override
  String get scope_decision_label_target => 'Caminho';

  @override
  String get scope_decision_action_allow_once => 'Permitir uma vez';

  @override
  String get scope_decision_action_switch => 'Mudar de projeto';

  @override
  String get scope_decision_action_bind => 'Vincular projeto';

  @override
  String get scope_decision_action_deny => 'Recusar';

  @override
  String get scope_decision_scope_current_project => 'Projeto atual';

  @override
  String get scope_decision_scope_quick_chat => 'Chat rápido (não atribuído)';

  @override
  String get scope_decision_scope_unassigned => 'Não atribuído';

  @override
  String get scope_decision_actor_main => 'Agente do chat principal';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Abrir no Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Enviado para o Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'O Mac já não está ligado. O resultado fica aqui.';

  @override
  String get mcp_app_open_on_mac_failed => 'Não foi possível abrir no Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'As apps MCP estão desativadas para $server neste telemóvel.';
  }

  @override
  String get mcp_app_view_failed => 'Não foi possível mostrar a interface.';

  @override
  String get mcp_app_view_replaced =>
      'Abriu-se outra vista de app, por isso esta foi fechada.';

  @override
  String get mcp_apps_setting_title => 'Apps MCP neste telemóvel';

  @override
  String get mcp_apps_setting_off => 'Desativadas para todos os servidores';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ativadas para $count servidores',
      one: 'Ativadas para $count servidor',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'Uma app MCP executa o código do próprio servidor neste telemóvel. A WebView deste telemóvel não consegue bloquear WebRTC a partir de um frame vazio nem o preconnect, por isso uma app pode enviar o que mostra para qualquer anfitrião, seja qual for a política de rede que declare.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'Ativar as apps MCP para $server?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Aplica-se apenas a $server, a partir da próxima ligação. Pode desativar aqui a qualquer momento.';
  }

  @override
  String get mcp_apps_confirm_action => 'Ativar';

  @override
  String get mcp_apps_servers => 'Servidores';

  @override
  String get mcp_apps_no_servers => 'Este gateway não tem servidores MCP.';

  @override
  String get mcp_apps_load_failed =>
      'Não foi possível ler os servidores MCP do gateway. Os servidores que ativou continuam na lista.';

  @override
  String get keys_title => 'Chaves';

  @override
  String get keys_setting_summary =>
      'Chaves e inícios de sessão de plugins e fornecedores';

  @override
  String get keys_intro =>
      'Chaves e inícios de sessão que os seus plugins usam. O Hermes guarda-os no 1Password e nunca os volta a mostrar.';

  @override
  String get keys_group_attention => 'Requer atenção';

  @override
  String get keys_group_plugins => 'Plugins e servidores MCP';

  @override
  String get keys_group_providers => 'Fornecedores de modelos e voz';

  @override
  String get keys_working => 'A funcionar';

  @override
  String keys_ends_in(String last4) {
    return 'termina em $last4';
  }

  @override
  String get keys_signed_in => 'Sessão iniciada · renova-se sozinha';

  @override
  String get keys_set_untested => 'Definida · ainda não usada';

  @override
  String get keys_set_in_dotenv => 'Definida em .env';

  @override
  String get keys_no_key => 'Sem chave';

  @override
  String get keys_needs_sign_in => 'Requer início de sessão';

  @override
  String get keys_rejected => 'Chave rejeitada';

  @override
  String keys_rejected_code(String code) {
    return 'Chave rejeitada ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Falha no início de sessão';

  @override
  String get keys_status_unknown => 'Estado desconhecido';

  @override
  String get keys_fix => 'Corrigir';

  @override
  String get keys_add => 'Adicionar';

  @override
  String get keys_sign_in => 'Iniciar sessão';

  @override
  String get keys_stored_in_1password => 'Guardadas no 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Guardadas no 1Password · cofre $vault';
  }

  @override
  String get keys_empty =>
      'Nenhum plugin, servidor ou fornecedor precisa de chave.';

  @override
  String get keys_load_failed => 'Não foi possível ler as chaves do gateway';

  @override
  String get keys_unsupported =>
      'Este Hermes ainda não lista chaves. Atualize o gateway para as gerir aqui.';

  @override
  String get keys_owner_mcp => 'Servidor MCP';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Fornecedor';

  @override
  String get keys_section_key => 'Chave';

  @override
  String get keys_hidden_for_good =>
      'Oculta para sempre. Substitua-a para a alterar.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Adicionada em $date';
  }

  @override
  String keys_added_from(String device) {
    return 'A partir de $device';
  }

  @override
  String keys_item_named(String title) {
    return 'Item do 1Password “$title”';
  }

  @override
  String get keys_in_1password => 'No 1Password';

  @override
  String keys_vault(String vault) {
    return 'Cofre $vault';
  }

  @override
  String get keys_dotenv_detail =>
      'No ficheiro .env do gateway, ainda não no 1Password.';

  @override
  String get keys_replace => 'Substituir chave';

  @override
  String get keys_add_key => 'Adicionar chave';

  @override
  String get keys_test_now => 'Testar agora';

  @override
  String get keys_testing => 'A testar…';

  @override
  String get keys_remove => 'Remover chave';

  @override
  String keys_remove_title(String name) {
    return 'Remover a chave de $name?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner deixa de a usar de imediato. O item do 1Password é mantido, por isso pode restaurar a chave mais tarde.';
  }

  @override
  String get keys_remove_confirm => 'Remover';

  @override
  String get keys_action_failed =>
      'Não foi possível contactar o gateway. Tente novamente.';

  @override
  String keys_last_used(String when) {
    return 'Última utilização: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Última verificação às $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Substituir a chave de $name';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Adicionar a chave de $name';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Cole uma chave nova de $owner. Vai diretamente para o Hermes e nunca mais é mostrada.';
  }

  @override
  String get keys_sheet_field_label => 'Chave nova';

  @override
  String get keys_sheet_field_hint => 'Cole a chave';

  @override
  String get keys_sheet_paste => 'Colar';

  @override
  String get keys_sheet_nothing_pasted => 'Ainda nada colado';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Colada · termina em $last4';
  }

  @override
  String get keys_confirm_title => 'Confirme que é você';

  @override
  String get keys_confirm_body =>
      'Guardar uma chave muda aquilo a que o Hermes pode aceder.';

  @override
  String get keys_confirm_touch => 'Toque no sensor';

  @override
  String get keys_confirm_reason => 'Confirme para alterar uma chave do Hermes';

  @override
  String get keys_confirm_unavailable =>
      'Configure uma impressão digital ou o desbloqueio facial neste telemóvel para alterar chaves.';

  @override
  String keys_sheet_saving(String owner) {
    return 'A guardar no 1Password e a testar com $owner…';
  }

  @override
  String get keys_sheet_saved => 'Chave guardada';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner aceitou-a. Agora termina em $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Guardada. Agora termina em $last4. O Hermes verifica-a na próxima vez que $owner for usado.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'A chave antiga saiu do Hermes; revogue-a também em $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner rejeitou a chave nova';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Está guardada e termina em $last4, mas não funciona. Restaure a chave anterior ou experimente outra.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Está guardada e termina em $last4, mas não funciona. Experimente outra chave.';
  }

  @override
  String get keys_sheet_restore => 'Restaurar a chave anterior';

  @override
  String get keys_sheet_try_another => 'Experimentar outra chave';

  @override
  String get keys_sheet_restoring => 'A restaurar a chave anterior…';

  @override
  String get keys_sheet_restored => 'Chave anterior restaurada';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Volta a terminar em $last4.';
  }

  @override
  String get keys_done => 'Concluído';

  @override
  String get keys_error_nonce => 'A confirmação expirou. Guarde novamente.';

  @override
  String get keys_error_write_failed =>
      'Não foi possível guardar no 1Password. Nada mudou.';

  @override
  String get keys_error_move_failed =>
      'Não foi possível guardar a chave no 1Password. Nada mudou; continua no .env.';

  @override
  String get keys_error_not_hermes =>
      'O Hermes não criou este item do 1Password, por isso não o altera.';

  @override
  String get keys_error_nothing_to_restore =>
      'Já não há uma chave anterior para restaurar.';

  @override
  String get keys_error_unsupported =>
      'Este Hermes ainda não altera chaves. Atualize o gateway para as alterar aqui.';

  @override
  String get keys_sign_in_unavailable =>
      'O início de sessão ainda não está disponível neste gateway.';

  @override
  String get keys_sign_in_started => 'Início de sessão iniciado no gateway.';

  @override
  String get keys_sign_in_in_browser =>
      'Termine o início de sessão no navegador.';

  @override
  String get keys_move => 'Mover para o 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'O Hermes copia-a, verifica que $owner continua a funcionar e depois remove-a do .env.';
  }

  @override
  String get keys_moving => 'A mover…';

  @override
  String get keys_moved => 'Movida para o 1Password';

  @override
  String get keys_move_undone => 'Mudança anulada';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner falhou a verificação, por isso a chave fica no .env.';
  }
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get all_servers => 'Todos os servidores';

  @override
  String server_menu(String label) {
    return 'Servidor $label: trocar ou configurações';
  }

  @override
  String get ask_hermes => 'Pergunte ao Hermes';

  @override
  String get search_chats_and_projects => 'Pesquisar conversas e projetos';

  @override
  String get no_chats_or_projects_match =>
      'Nenhuma conversa ou projeto corresponde.';

  @override
  String get new_chat_action => 'Nova conversa';

  @override
  String get summarizing_conversation => 'Resumindo a conversa…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      'Uma pergunta pontual. É arquivada automaticamente após 72 horas; o que valer a pena guardar continua na memória.';

  @override
  String get ai_full_text => 'IA + texto completo';

  @override
  String get ai_search_model => 'Modelo de busca com IA';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'A IA buscou: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'Arquivamento assistido por IA';

  @override
  String get api_key => 'Chave de API';

  @override
  String get api_server_key_from_hermes_env =>
      'API_SERVER_KEY de ~/.hermes/.env';

  @override
  String get active => 'Ativo';

  @override
  String get activity => 'Atividade';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'A atividade lê o diário de turnos durável para saber o que o Hermes está fazendo. Verifique se o Gateway está acessível e tente novamente.';

  @override
  String get add => 'Adicionar';

  @override
  String get add_connection => 'Adicionar conexão';

  @override
  String get add_cron_job => 'Adicionar tarefa Cron';

  @override
  String get add_gateway_connection => 'Adicionar conexão de Gateway';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'Adicionar e atualizar conexões do backup; manter as demais.';

  @override
  String get add_attachment => 'Adicionar anexo';

  @override
  String get add_new_cron_job => 'Adicionar nova tarefa Cron';

  @override
  String get add_to_chat => 'Adicionar ao chat';

  @override
  String get all_chats => 'Todos os chats';

  @override
  String get all_stored_message_content =>
      'Todo o conteúdo de mensagens armazenado';

  @override
  String get allow_for_this_session => 'Permitir nesta sessão';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'Permitir comandos correspondentes até esta sessão do Hermes terminar.';

  @override
  String get allow_once => 'Permitir uma vez';

  @override
  String get always_allow => 'Permitir sempre';

  @override
  String get apply_to_this_chat => 'Aplicar a este chat';

  @override
  String get approval_needed => 'Aprovação necessária';

  @override
  String get approval_needed_description =>
      'Um comando aguarda sua aprovação ou recusa.';

  @override
  String get approve => 'Aprovar';

  @override
  String get archive => 'Arquivar';

  @override
  String get archive_project => 'Arquivar projeto';

  @override
  String archive_2(Object projectName) {
    return 'Arquivar $projectName?';
  }

  @override
  String archive_3(Object name) {
    return 'Arquivar $name?';
  }

  @override
  String get archived => 'Arquivado';

  @override
  String get archived_conversations_appear_here =>
      'Conversas arquivadas aparecem aqui.';

  @override
  String get archived_quick_chats => 'Chats rápidos arquivados';

  @override
  String get artifacts_attachments_and_generated_media =>
      'Artefatos, anexos e mídia gerada';

  @override
  String get ask_ai_to_find_a_conversation =>
      'Pedir à IA para encontrar uma conversa';

  @override
  String get assets => 'Recursos';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'Os recursos precisam de um índice autoritativo do servidor no Gateway do Hermes antes de serem exibidos por projeto.';

  @override
  String get assets_unavailable => 'Recursos indisponíveis';

  @override
  String get attach_image_or_file => 'Anexar imagem ou arquivo';

  @override
  String get attachment_drafts => 'Rascunhos de anexos';

  @override
  String attachment_of(Object index, Object total) {
    return 'Anexo $index de $total';
  }

  @override
  String get auto_device_default => 'Automático (padrão do dispositivo)';

  @override
  String get auto_archives_after_72_hours =>
      'Arquiva automaticamente após 72 horas';

  @override
  String get automation => 'Automação';

  @override
  String get autonomous_agents => 'Agentes autônomos';

  @override
  String get legacy_notice_recovery_off =>
      'A recuperação em segundo plano está desativada neste chat';

  @override
  String get background_task_completed => 'Tarefa em segundo plano concluída';

  @override
  String get background_task_completed_description =>
      'Um comando de terminal em segundo plano foi concluído.';

  @override
  String get backup_restore => 'Backup e restauração';

  @override
  String backup_exported(Object destination) {
    return 'Backup exportado — $destination';
  }

  @override
  String get base_url => 'URL base';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'A pré-visualização de binários não está disponível. Baixe o arquivo para abri-lo.';

  @override
  String get branch => 'Ramificação';

  @override
  String get branch_chat => 'Criar ramificação do chat';

  @override
  String get branch_created_in_hermes_history =>
      'Ramificação criada no histórico do Hermes.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'Navegue e gerencie suas sessões do Hermes Agent pelo celular. Conecta-se a um painel do Hermes em execução na sua rede local.';

  @override
  String get browse_server_files => 'Navegar pelos arquivos do servidor';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'Navegue pelas pastas do miniserver por trás dos seus projetos';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cancel_voice_input => 'Cancelar entrada de voz';

  @override
  String cannot_reach(Object host, Object port) {
    return 'Não é possível alcançar $host:$port.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return 'Não é possível alcançar $host:$port. Verifique o host e a porta.';
  }

  @override
  String get change_ai_search_model => 'Alterar modelo de busca com IA';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return 'Altera o padrão de $label. Use o seletor em um chat para substituir apenas aquela conversa.';
  }

  @override
  String get chat_actions => 'Ações do chat';

  @override
  String get chats => 'Chats';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'Os chats deste Gateway ainda não são agrupados. O agrupamento fica neste celular até que o Gateway possa hospedar projetos.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'Os chats deste projeto mostrarão aqui seu estado e última atividade.';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'Chats que não estão atribuídos a um projeto';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'Os chats que você iniciar neste projeto aparecerão aqui, em todos os dispositivos conectados a este Hermes.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'Verifique se o Gateway está em execução e acessível e tente novamente.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'Verifique a conexão do painel e tente novamente.';

  @override
  String get check_the_connection_and_try_again =>
      'Verifique a conexão e tente novamente.';

  @override
  String get choose_a_small_model_to_rewrite_queries =>
      'Escolha um modelo pequeno para reescrever consultas';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'Escolha um modelo de busca com IA antes de usar a busca com IA.';

  @override
  String get choose_an_active_project_next =>
      'Escolha um projeto ativo em seguida';

  @override
  String get choose_files => 'Escolher arquivos';

  @override
  String get choose_image => 'Escolher imagem';

  @override
  String get choose_images => 'Escolher imagens';

  @override
  String get choose_its_destination_space => 'Escolha o espaço de destino';

  @override
  String get clear_search => 'Limpar busca';

  @override
  String get close => 'Fechar';

  @override
  String get code_copied => 'Código copiado';

  @override
  String approval_code_formatted(String language) {
    return '$language formatado';
  }

  @override
  String get approval_code_original => 'Original';

  @override
  String get approval_code_copy_original => 'Copiar original';

  @override
  String get approval_code_copied => 'Copiado';

  @override
  String get approval_code_layout => 'Layout do código';

  @override
  String get coming_next => 'Em breve';

  @override
  String get command => 'Comando';

  @override
  String get command_line_chats => 'Chats de linha de comando';

  @override
  String get compatibility_mode => 'Modo de compatibilidade';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'Configure uma URL válida do Desktop Gateway antes de anexar arquivos.';

  @override
  String get confirm_always_allow => 'Confirmar permitir sempre';

  @override
  String get confirm_passphrase => 'Confirmar frase secreta';

  @override
  String connecting_to(Object baseUrl) {
    return 'Conectando a $baseUrl...';
  }

  @override
  String get connection_issue => 'Problema de conexão';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      'Conexão alterada — a resposta em andamento continua no servidor e será reconectada automaticamente.';

  @override
  String get connection_appearance_and_device_preferences =>
      'Conexão, aparência e preferências do dispositivo';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'Contexto: $effectiveContextLength tokens';
  }

  @override
  String get continue_label => 'Continuar';

  @override
  String get continue_working => 'Continuar trabalhando';

  @override
  String get conversations_in_this_project => 'Conversas neste projeto';

  @override
  String get copy_code => 'Copiar código';

  @override
  String get copy_message => 'Copiar mensagem';

  @override
  String could_not_branch_chat(Object error) {
    return 'Não foi possível criar ramificação do chat: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'Não foi possível excluir a sessão: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'Não foi possível negar o comando: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'Não foi possível carregar os modelos de busca com IA: $error';
  }

  @override
  String get could_not_load_conversations =>
      'Não foi possível carregar as conversas';

  @override
  String get could_not_load_files => 'Não foi possível carregar os arquivos';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'Não foi possível carregar os modelos deste perfil: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'Não foi possível carregar mais chats: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard =>
      'Não foi possível abrir o painel do Hermes.';

  @override
  String get could_not_open_this_project =>
      'Não foi possível abrir este projeto';

  @override
  String get could_not_preview_file =>
      'Não foi possível pré-visualizar o arquivo';

  @override
  String get could_not_reach_hermes => 'Não foi possível alcançar o Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return 'Não foi possível alcançar/autenticar o painel em $host:$dashboardPort. Verifique a porta e as credenciais.';
  }

  @override
  String get could_not_read_activity => 'Não foi possível ler a atividade';

  @override
  String could_not_rename_chat(Object error) {
    return 'Não foi possível renomear o chat: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return 'Não foi possível enviar a aprovação: $error';
  }

  @override
  String get could_not_skip_the_hermes_question =>
      'Não foi possível pular a pergunta do Hermes.';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'Não foi possível $action o projeto: $error';
  }

  @override
  String get couldn_t_delete_project => 'Não foi possível excluir o projeto';

  @override
  String couldn_t_load_runs(Object error) {
    return 'Não foi possível carregar as execuções: $error';
  }

  @override
  String get couldn_t_move_conversation => 'Não foi possível mover a conversa';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return 'Não foi possível mover para $label: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files =>
      'Não foi possível preparar os arquivos compartilhados.';

  @override
  String get couldn_t_promote_conversation =>
      'Não foi possível promover a conversa';

  @override
  String couldn_t_project(Object action) {
    return 'Não foi possível $action o projeto';
  }

  @override
  String get create => 'Criar';

  @override
  String get create_a_project => 'Criar um projeto';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'Crie um projeto primeiro; depois os chats poderão viver dentro dele.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      'Crie um espaço para separar conversas relacionadas.';

  @override
  String get create_branch => 'Criar ramificação';

  @override
  String get credit_notifications => 'Notificações de crédito';

  @override
  String get credit_notifications_description =>
      'O uso de crédito foi interrompido ou restaurado.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Tarefas Cron';

  @override
  String get cron_job_added => 'Tarefa Cron adicionada';

  @override
  String get cron_job_updated => 'Tarefa Cron atualizada';

  @override
  String get cron_run => 'Execução do Cron';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      'Ordenação entre dispositivos e organização em massa reversível';

  @override
  String get current_profile_default => 'Padrão do perfil atual';

  @override
  String get custom_proxy_and_dashboard_details =>
      'Detalhes personalizados de proxy e painel';

  @override
  String get dark => 'Escuro';

  @override
  String get dashboard_proxy_settings => 'Configurações do painel / proxy';

  @override
  String get dashboard_password_optional => 'Senha do painel (opcional)';

  @override
  String get dashboard_port => 'Porta do painel';

  @override
  String get dashboard_username_optional =>
      'Nome de usuário do painel (opcional)';

  @override
  String get dashboard_behind_proxy => 'Painel atrás de proxy';

  @override
  String get dashboard_path_prefix => 'Prefixo de caminho do painel';

  @override
  String delegated_task(Object goal) {
    return 'Tarefa delegada: $goal';
  }

  @override
  String get delete => 'Excluir';

  @override
  String delete_2(Object name) {
    return 'Excluir “$name”?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return 'Excluir “$title” do histórico remoto do Hermes? Esta ação não pode ser desfeita.';
  }

  @override
  String get delete_cron_job => 'Excluir tarefa Cron';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'Excluir conexões que não estão no backup.';

  @override
  String delete_failed(Object error) {
    return 'Falha ao excluir: $error';
  }

  @override
  String get delete_project => 'Excluir projeto';

  @override
  String get delete_session => 'Excluir sessão?';

  @override
  String delete_3(Object projectName) {
    return 'Excluir $projectName?';
  }

  @override
  String deleted(Object name) {
    return '“$name” excluído';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      'A entrega é incerta; recuperando sem reenviar…';

  @override
  String get desktop_gateway_url_optional =>
      'URL do Desktop Gateway (opcional)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'O Desktop Gateway não está configurado para esta conexão.';

  @override
  String get desktop_app => 'Aplicativo para desktop';

  @override
  String get developer_tool_calls => 'Chamadas de ferramentas do desenvolvedor';

  @override
  String get discord_chats => 'Chats do Discord';

  @override
  String get dismiss => 'Descartar';

  @override
  String get do_not_run_this_command => 'Não execute este comando.';

  @override
  String get documents_archives_audio_video_or_data =>
      'Documentos, arquivos compactados, áudio, vídeo ou dados';

  @override
  String get download => 'Baixar';

  @override
  String download_failed(Object error) {
    return 'Falha no download: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you =>
      'Fatos duráveis que o Hermes guarda sobre você';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Trabalho durável dentro de um dos seus projetos, compartilhado com o Desktop.';

  @override
  String get edit => 'Editar';

  @override
  String get edit_connection => 'Editar conexão';

  @override
  String get edit_cron_job => 'Editar tarefa Cron';

  @override
  String get edit_gateway_connection => 'Editar conexão de Gateway';

  @override
  String get edit_and_resend => 'Editar e reenviar';

  @override
  String get enable_notifications => 'Ativar notificações';

  @override
  String get enable_notifications_description =>
      'Desativar isto desativa todas as notificações abaixo.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Permite anexos de arquivos pelo Gateway remoto do Desktop.';

  @override
  String get enter_a_name => 'Digite um nome';

  @override
  String get enter_a_passphrase => 'Digite uma frase secreta.';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'Digite a frase secreta deste backup.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'Todas as conversas já estão atribuídas a um projeto.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'Tudo que ainda não é nativo, no painel web autenticado';

  @override
  String get explain_the_attached_content_clearly =>
      'Explique claramente o conteúdo anexado.';

  @override
  String explain_this_content_clearly(Object text) {
    return 'Explique claramente este conteúdo:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      'Escolhas explícitas ajustam o tamanho do texto de acessibilidade do Android; “Sistema” o mantém inalterado.';

  @override
  String get export_label => 'Exportar';

  @override
  String get export_share => 'Exportar / compartilhar';

  @override
  String get external_api_clients => 'Clientes de API externos';

  @override
  String get extra_high => 'Muito alto';

  @override
  String get extract_tasks => 'Extrair tarefas';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      'Extraia do conteúdo anexado as decisões, prazos, responsáveis e itens de ação executáveis.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'Extraia deste conteúdo as decisões, prazos, responsáveis e itens de ação executáveis:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'Falha ao adicionar tarefa: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Falha ao carregar as tarefas Cron';

  @override
  String get failed_to_load_memory => 'Falha ao carregar a memória';

  @override
  String get failed_to_load_messages => 'Falha ao carregar as mensagens';

  @override
  String get failed_to_load_settings => 'Falha ao carregar as configurações';

  @override
  String get failed_to_load_skills => 'Falha ao carregar as habilidades';

  @override
  String failed_to_update_job(Object error) {
    return 'Falha ao atualizar tarefa: $error';
  }

  @override
  String failed(Object error) {
    return 'Falha: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'Arquivo anexado; o registro no catálogo de documentos está pendente.';

  @override
  String get file_reference_added_to_chat =>
      'Referência de arquivo adicionada ao chat';

  @override
  String get files => 'Arquivos';

  @override
  String get fill_from_document => 'Preencher a partir do documento';

  @override
  String get folder_is_empty => 'A pasta está vazia';

  @override
  String get folders => 'Pastas';

  @override
  String get full_text => 'Texto completo';

  @override
  String get gateway_api_access => 'Acesso à API do Gateway';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'Gateway conectado, mas o painel não pôde ser alcançado ou autenticado. Verifique os detalhes do painel ou limpe-os para pular.';

  @override
  String get gateway_path_prefix => 'Prefixo de caminho do Gateway';

  @override
  String get go_to_end => 'Ir para o fim';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent para Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'O Hermes não pôde aceitar a resposta. Tente novamente.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'O Hermes não pôde carregar suas conexões salvas';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'O Hermes não aceitou a resposta. Tente novamente.';

  @override
  String get hermes_is_responding => 'O Hermes está respondendo…';

  @override
  String get hermes_is_waiting_for_input =>
      'O Hermes está aguardando sua entrada…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'O Hermes mantém a escala de texto de acessibilidade do Android ativa.';

  @override
  String get hermes_needs_your_input => 'O Hermes precisa da sua entrada';

  @override
  String get hermes_profile_optional => 'Perfil do Hermes (opcional)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'O perfil do Hermes deve ser um nome simples de perfil, como “sol”, e não um caminho.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'A recuperação do Hermes está indisponível: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'O Hermes interrompeu a recuperação com segurança. Nenhum prompt foi reenviado.';

  @override
  String get hide_passphrase => 'Ocultar frase secreta';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'O início precisa dos seus chats recentes para saber o que merece sua atenção. Verifique se o Gateway está acessível e tente novamente.';

  @override
  String get host => 'Host';

  @override
  String get image_selection_was_interrupted_try_again =>
      'A seleção de imagem foi interrompida. Tente novamente.';

  @override
  String get import_label => 'Importar';

  @override
  String get inbox => 'Caixa de entrada';

  @override
  String get inbox_is_clear => 'Caixa de entrada vazia';

  @override
  String get input_needed => 'Entrada necessária';

  @override
  String get input_needed_description =>
      'O Hermes fez uma pergunta ou precisa de uma senha ou segredo.';

  @override
  String get insert_a_remote_file_reference =>
      'Inserir uma referência remota a @file';

  @override
  String get invalid_port_number => 'Número de porta inválido.';

  @override
  String get job_paused => 'Tarefa pausada';

  @override
  String get job_resumed => 'Tarefa retomada';

  @override
  String get job_triggered => 'Tarefa acionada';

  @override
  String get label => 'Rótulo';

  @override
  String last_activity(Object day, Object month, Object year) {
    return 'Última atividade $day/$month/$year';
  }

  @override
  String last(Object lastRun) {
    return 'Última: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      'Deixe em branco para o padrão (8642; 443 com https)';

  @override
  String get leave_blank_for_default_9119 =>
      'Deixe em branco para o padrão (9119)';

  @override
  String get light => 'Claro';

  @override
  String listening(Object elapsed) {
    return 'Ouvindo • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return 'Ouvindo, decorrido: $elapsed';
  }

  @override
  String get load_more => 'Carregar mais…';

  @override
  String get loading => 'Carregando';

  @override
  String get location => 'Localização';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'Certifique-se de que o servidor de API do Gateway esteja em execução\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return 'Corresponde a $name · $assigned';
  }

  @override
  String get memory => 'Memória';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'As entradas de memória são fatos entre sessões que o agente lembra.\nElas são configuradas em ~/.hermes/config.yaml';

  @override
  String get merge => 'Mesclar';

  @override
  String get message => 'Mensagem';

  @override
  String get message_hermes => 'Enviar mensagem ao Hermes…';

  @override
  String get composer_tap_to_type => 'Toque para digitar…';

  @override
  String get message_actions => 'Ações da mensagem';

  @override
  String get message_copied => 'Mensagem copiada';

  @override
  String get migrating => 'Migrando…';

  @override
  String get migration_complete => 'Migração concluída';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      'A migração falhou. Os espaços locais foram mantidos inalterados.';

  @override
  String get migration_incomplete => 'Migração incompleta';

  @override
  String get migration_preview => 'Pré-visualização da migração';

  @override
  String get model => 'Modelo';

  @override
  String get model_and_thinking_for_this_chat =>
      'Modelo e raciocínio para este chat';

  @override
  String model_was_not_changed(Object error) {
    return 'O modelo não foi alterado: $error';
  }

  @override
  String get move_attachment_next => 'Mover anexo para frente';

  @override
  String get move_attachment_previous => 'Mover anexo para trás';

  @override
  String get move_chat => 'Mover chat';

  @override
  String get move_conversation => 'Mover conversa';

  @override
  String get move_to_project => 'Mover para projeto';

  @override
  String get move_to_space => 'Mover para espaço';

  @override
  String get moved_to_a_project => 'Movido para um projeto';

  @override
  String moved_to(Object label) {
    return 'Movido para $label';
  }

  @override
  String get name => 'Nome';

  @override
  String get name_prompt_and_schedule_are_required =>
      'Nome, prompt e agendamento são obrigatórios';

  @override
  String get nav_activity => 'Atividade';

  @override
  String get nav_projects => 'Projetos';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Requer um contrato de arquivamento com correção no Gateway do Hermes.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      'Requer um painel do Hermes acessível. Verifique o host, a porta e as credenciais desta conexão.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Requer um índice de recursos autoritativo do servidor no Gateway do Hermes.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Requer contratos de ordenação de fixados, mutação em lote e desfazer no Gateway do Hermes.';

  @override
  String get needs_you => 'Precisa de você';

  @override
  String get new_label => 'Novo';

  @override
  String get new_chat => 'Novo chat';

  @override
  String get new_chat_2 => 'Novo chat';

  @override
  String new_chat_3(Object projectName) {
    return 'Novo chat · $projectName';
  }

  @override
  String get new_project => 'Novo projeto';

  @override
  String get new_space => 'Novo espaço';

  @override
  String next(Object nextRun) {
    return 'Próxima: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'O Nginx injeta a autenticação — o app envia requisições limpas';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'Nenhuma voz de TTS encontrada.\nInstale o Google Text-to-Speech e baixe os dados de voz.';

  @override
  String get no_active_projects_on_this_gateway =>
      'Nenhum projeto ativo neste Gateway';

  @override
  String get no_activity_yet => 'Nenhuma atividade ainda';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      'Nenhum chat está bloqueado, em execução ou aguardando retomada. Inicie um novo quando quiser.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'Nenhum chat deste projeto corresponde a “$searchQuery”.';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'Ainda não há chats neste espaço. Toque em + para iniciar um.';

  @override
  String get no_chats_yet => 'Ainda não há chats';

  @override
  String get no_connections => 'Sem conexões';

  @override
  String get no_conversation_matches_this_view =>
      'Nenhuma conversa corresponde a esta visualização.';

  @override
  String get no_cron_jobs => 'Sem tarefas Cron';

  @override
  String get no_folders_yet => 'Ainda não há pastas';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'Nenhum espaço local foi encontrado para esta conexão, então os projetos já são a única forma de organização em uso aqui.';

  @override
  String get no_matches => 'Sem correspondências';

  @override
  String get no_memory_entries => 'Sem entradas de memória';

  @override
  String get no_message_content_matches =>
      'Nenhuma correspondência no conteúdo das mensagens';

  @override
  String get no_new_messages => 'Sem mensagens novas';

  @override
  String get no_projects_yet => 'Ainda não há projetos';

  @override
  String get no_runs_yet => 'Ainda não há execuções.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'Nenhum projeto do servidor corresponde a este nome · $assigned';
  }

  @override
  String get no_sessions_yet => 'Ainda não há sessões';

  @override
  String get no_skills_found => 'Nenhuma habilidade encontrada';

  @override
  String get no_spaces_on_this_device => 'Nenhum espaço neste dispositivo';

  @override
  String get no_text_shared => 'Nenhum texto compartilhado';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      'Nenhum turno está bloqueado, em andamento ou recém-concluído. O trabalho que você iniciar aparecerá aqui.';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      'Nenhum turno precisa da sua entrada ou falhou.';

  @override
  String get no_unassigned_chats => 'Nenhum chat não atribuído.';

  @override
  String get nothing_changed_in_the_last_seven_days =>
      'Nada mudou nos últimos sete dias.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'Nada foi movido ainda — isto é apenas o que uma migração faria.';

  @override
  String get nothing_here => 'Nada aqui';

  @override
  String get nothing_is_running => 'Nada em execução';

  @override
  String get nothing_needs_you => 'Nada precisa de você';

  @override
  String get nothing_to_migrate => 'Nada para migrar';

  @override
  String get notifications => 'Notificações';

  @override
  String get notifications_permission_denied =>
      'As notificações estão bloqueadas pelo sistema. Ative-as para este app nas configurações do Android.';

  @override
  String get off_no_thinking => 'Desativado (sem raciocínio)';

  @override
  String get offline_showing_the_last_known_activity =>
      'Offline — mostrando a última atividade conhecida.';

  @override
  String get offline_showing_the_last_known_chats =>
      'Offline — mostrando os últimos chats conhecidos';

  @override
  String get offline_showing_the_last_known_projects =>
      'Offline — mostrando os últimos projetos conhecidos.';

  @override
  String get on_this_device => 'Neste dispositivo';

  @override
  String get on_device => 'No dispositivo';

  @override
  String get open_inbox => 'Abrir caixa de entrada';

  @override
  String open_inbox_2(Object count) {
    return 'Abrir caixa de entrada ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Abrir o painel do Hermes';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      'Opcional. Para as abas Memória/Cron/Habilidades/Configurações. Deixe em branco para usar a porta padrão do painel (9119) sem login.';

  @override
  String get organization => 'Organização';

  @override
  String get other_answer => 'Outra resposta';

  @override
  String get overview => 'Visão geral';

  @override
  String get passphrase => 'Frase secreta';

  @override
  String get password_optional => 'Senha (opcional)';

  @override
  String get phone_or_tablet => 'Telefone ou tablet';

  @override
  String get pin_batch_and_undo => 'Fixar, em lote e desfazer';

  @override
  String get plugin_notifications => 'Notificações de plugins';

  @override
  String get plugin_notifications_description =>
      'O gateway enviou um aviso enquanto o app estava em segundo plano.';

  @override
  String get port => 'Porta';

  @override
  String get preparing_attachments => 'Preparando anexos…';

  @override
  String get preview_truncated => 'Pré-visualização truncada';

  @override
  String get preview_unavailable => 'Pré-visualização indisponível';

  @override
  String get profile => 'Perfil';

  @override
  String get profile_default_model => 'Modelo padrão do perfil';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'Padrão do perfil definido como $selectedModel. Chats com modelo próprio mantêm essa substituição.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'Perfil com que esta conexão conversa quando o painel serve vários perfis. Deixe em branco para um painel isolado por perfil.';

  @override
  String get project => 'Projeto';

  @override
  String get project_actions => 'Ações do projeto';

  @override
  String get project_chat => 'Chat do projeto';

  @override
  String get project_chats_unavailable => 'Chats do projeto indisponíveis';

  @override
  String get projects => 'Projetos';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'Os projetos agrupam chats, arquivos e atividades relacionados e ficam sincronizados com o Hermes no seu computador.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'Os projetos precisam de uma conexão com o Desktop Gateway. Adicione a URL do Desktop Gateway a esta conexão para organizar chats entre dispositivos.';

  @override
  String get projects_unavailable => 'Projetos indisponíveis';

  @override
  String get projects_activity_new_navigation =>
      'Projetos, Atividade — nova navegação';

  @override
  String get promote_to_project => 'Promover a projeto';

  @override
  String get prompt => 'Prompt';

  @override
  String get protect_this_backup => 'Proteger este backup';

  @override
  String get provider => 'Provedor';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'O proxy injeta a autenticação; o app envia requisições limpas';

  @override
  String get quick_chat => 'Chat rápido';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'Chats rápidos aparecem aqui após o período de retenção.';

  @override
  String get read_aloud => 'Ler em voz alta';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      'A leitura em voz alta não está disponível neste dispositivo';

  @override
  String get reading_response_aloud => 'Lendo a resposta em voz alta';

  @override
  String get ready_to_upload => 'Pronto para enviar';

  @override
  String get reasoning => 'Raciocínio';

  @override
  String get recently_completed => 'Concluído recentemente';

  @override
  String get recently_active => 'Ativo recentemente';

  @override
  String get recovering_hermes => 'Recuperando o Hermes…';

  @override
  String get refresh => 'Atualizar';

  @override
  String get regenerate_response => 'Regenerar resposta';

  @override
  String get remove_attachment => 'Remover anexo';

  @override
  String get rename => 'Renomear';

  @override
  String get rename_chat => 'Renomear chat';

  @override
  String get rename_project => 'Renomear projeto';

  @override
  String get rename_space => 'Renomear espaço';

  @override
  String rename_2(Object projectName) {
    return 'Renomear $projectName';
  }

  @override
  String rename_3(Object name) {
    return 'Renomear $name';
  }

  @override
  String get replace => 'Substituir';

  @override
  String get repositories => 'Repositórios';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      'Pesquise o conteúdo anexado, verifique as afirmações importantes e cite as fontes.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'Pesquise este conteúdo, verifique as afirmações importantes e cite as fontes:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'Falha na redefinição: $retryError. O armazenamento seguro pode precisar ser reinstalado.';
  }

  @override
  String get reset_saved_connections => 'Redefinir conexões salvas';

  @override
  String get responding => 'Respondendo…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return 'Resposta fechada localmente; falha ao parar o Gateway: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      'Resposta fechada localmente; nenhum turno ativo do Gateway foi encontrado.';

  @override
  String get response_complete => 'Resposta concluída';

  @override
  String get response_complete_description =>
      'Um turno foi concluído enquanto o app estava em segundo plano.';

  @override
  String get response_ready => 'Resposta pronta';

  @override
  String get response_stopped => 'Resposta interrompida.';

  @override
  String get restore => 'Restaurar';

  @override
  String get restore_configuration => 'Restaurar configuração';

  @override
  String get restore_project => 'Restaurar projeto';

  @override
  String get retry => 'Tentar novamente';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return 'Falha ao tentar novamente para $name. O rascunho e o prompt foram mantidos.';
  }

  @override
  String get retry_upload => 'Tentar enviar novamente';

  @override
  String retrying(Object name) {
    return 'Tentando novamente $name…';
  }

  @override
  String get review_local_spaces => 'Revisar espaços locais';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      'Revisar ou promover chats rápidos além do período de retenção';

  @override
  String get review_the_attached_content => 'Revise o conteúdo anexado.';

  @override
  String get run_only_this_command => 'Execute apenas este comando.';

  @override
  String get running_now => 'Em execução';

  @override
  String get save => 'Salvar';

  @override
  String get save_changes => 'Salvar alterações';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Salve uma regra permanente na configuração do Hermes.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      'Salve os fatos duráveis do conteúdo anexado na memória e confirme o que foi retido.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'Salve os fatos duráveis deste conteúdo na memória e confirme o que foi retido:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      'Salve suas conexões e configurações em um arquivo criptografado e restaure-as após reinstalar ou em outro dispositivo.';

  @override
  String save_2(Object filename) {
    return 'Salvar $filename';
  }

  @override
  String get schedule => 'Agendamento';

  @override
  String get scheduled_jobs_and_their_last_runs =>
      'Tarefas agendadas e suas últimas execuções';

  @override
  String get scheduled_tasks => 'Tarefas agendadas';

  @override
  String get script_only_no_agent => 'Somente script (sem agente)';

  @override
  String get scroll_horizontally => 'Rolar horizontalmente';

  @override
  String get search_all_chats => 'Pesquisar todos os chats';

  @override
  String get search_all_message_content =>
      'Pesquisar todo o conteúdo das mensagens';

  @override
  String get search_chats => 'Pesquisar chats';

  @override
  String get search_conversations => 'Pesquisar conversas';

  @override
  String get search_loaded_chats => 'Pesquisar chats carregados';

  @override
  String get search_mode => 'Modo de busca';

  @override
  String get select_one_option_or_enter_another_answer =>
      'Selecione uma opção ou digite outra resposta.';

  @override
  String get select_one_or_more_options_then_continue =>
      'Selecione uma ou mais opções e continue.';

  @override
  String get select_text => 'Selecionar texto';

  @override
  String get send => 'Enviar';

  @override
  String send_failed(Object error) {
    return 'Falha no envio: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      'Enviado — aguardando a confirmação do Hermes.';

  @override
  String get sent_hermes_is_still_working =>
      'Enviado — o Hermes ainda está trabalhando. A resposta aparecerá aqui quando terminar.';

  @override
  String get send_message => 'Enviar mensagem';

  @override
  String get send_test_notification => 'Enviar notificação de teste';

  @override
  String get session_sources => 'Fontes de sessões';

  @override
  String get session_deleted_from_remote_hermes =>
      'Sessão excluída do Hermes remoto.';

  @override
  String session_search_failed(Object error) {
    return 'Falha na busca de sessões: $error';
  }

  @override
  String get set_profile_default => 'Definir como padrão do perfil';

  @override
  String get settings => 'Configurações';

  @override
  String get share_to_hermes => 'Compartilhar com o Hermes';

  @override
  String get show_passphrase => 'Mostrar frase secreta';

  @override
  String get show_message_metadata_description =>
      'Para depuração: mostra os campos armazenados de cada mensagem';

  @override
  String get signal_messages => 'Mensagens do Signal';

  @override
  String get skills => 'Habilidades';

  @override
  String skills_2(Object count) {
    return 'Habilidades ($count)';
  }

  @override
  String get skills_and_tools => 'Habilidades e ferramentas';

  @override
  String get skip => 'Pular';

  @override
  String get slack_chats => 'Chats do Slack';

  @override
  String source(Object source) {
    return 'Origem: $source';
  }

  @override
  String get space_actions => 'Ações do espaço';

  @override
  String get spaces => 'Espaços';

  @override
  String get speak_to_hermes => 'Fale com o Hermes';

  @override
  String get speech_recognition_is_unavailable =>
      'O reconhecimento de fala não está disponível';

  @override
  String get spoken_replies => 'Respostas faladas';

  @override
  String get spoken_replies_off => 'Respostas faladas desativadas';

  @override
  String get spoken_replies_on => 'Respostas faladas ativadas';

  @override
  String get stalled_no_update_from_hermes =>
      'Travado — sem atualizações do Hermes';

  @override
  String get start_something_new => 'Começar algo novo';

  @override
  String get start_voice_input => 'Iniciar entrada de voz';

  @override
  String get starting_hermes => 'Iniciando o Hermes…';

  @override
  String design_artifact_revision(int n) {
    return 'Revisão $n';
  }

  @override
  String get design_artifact_superseded => 'Substituída';

  @override
  String get design_artifact_latest => 'Mais recente';

  @override
  String get design_artifact_current => 'Exibida';

  @override
  String get design_artifact_revisions => 'Revisões';

  @override
  String get design_artifact_open_full_view => 'Abrir em visualização completa';

  @override
  String design_artifact_based_on(int n) {
    return 'Baseada na revisão $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, revisão $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, revisão $n, substituída';
  }

  @override
  String get full_view_reply => 'Resposta';

  @override
  String get still_loading_your_projects => 'Ainda carregando seus projetos.';

  @override
  String get stop => 'Parar';

  @override
  String get stop_response => 'Parar resposta';

  @override
  String get stop_voice_input => 'Parar entrada de voz';

  @override
  String get submitted_waiting_for_hermes => 'Enviado, aguardando o Hermes';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'Sugerir projetos e aprender com suas correções';

  @override
  String get summarize_the_attached_content => 'Resuma o conteúdo anexado.';

  @override
  String summarize_this_content(Object text) {
    return 'Resuma este conteúdo:\n\n$text';
  }

  @override
  String get switch_profile => 'Trocar de perfil';

  @override
  String get system => 'Sistema';

  @override
  String get take_photo => 'Tirar foto';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      'Toque em + para adicionar um Gateway do Hermes remoto\n(servidor de API, porta 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat =>
      'Toque no botão + para iniciar um novo chat';

  @override
  String get telegram_messages => 'Mensagens do Telegram';

  @override
  String get terminal_sessions => 'Sessões de terminal';

  @override
  String get test_notification_body =>
      'Se você está vendo isto, as notificações estão funcionando.';

  @override
  String get test_notification_sent => 'Notificação de teste enviada.';

  @override
  String get test_notification_title => 'Teste de notificação do Hermes';

  @override
  String get test_notification_unsupported =>
      'Não foi possível enviar a notificação — verifique se o sistema permite notificações.';

  @override
  String get text_size => 'Tamanho do texto';

  @override
  String get text_size_preview => 'Pré-visualização do tamanho do texto';

  @override
  String text_size_2(Object label) {
    return 'Tamanho do texto: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'A chave de API não pôde ser armazenada com segurança.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'O projeto será movido para “Arquivado”. Seus chats e arquivos permanecem intactos, e você pode restaurá-lo a qualquer momento.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'O projeto será movido para “Arquivado”. Seus chats e arquivos permanecem intactos, e você pode restaurá-lo depois.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'O perfil ativo não retornou nenhum modelo selecionável.';

  @override
  String get the_backup_could_not_be_exported =>
      'O backup não pôde ser exportado.';

  @override
  String get the_backup_could_not_be_restored =>
      'O backup não pôde ser restaurado.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      'A conexão não pôde ser excluída com segurança.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      'A conexão não pôde ser armazenada com segurança.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'As credenciais do painel não puderam ser armazenadas com segurança.';

  @override
  String get the_detached_reply_failed => 'A resposta desacoplada falhou.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return 'A resposta desacoplada falhou: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'O arquivo contém suas chaves de API e a senha do painel, por isso é criptografado. Sem esta frase secreta, o backup não pode ser restaurado.';

  @override
  String get the_last_turn_failed => 'O último turno falhou';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'O armazenamento local de conexões parece danificado ($errorType). Você pode redefinir as conexões salvas e começar do zero. Os chats no seu Gateway não são afetados.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'O modelo apenas reescreve sua pergunta como uma consulta curta de texto completo. O Hermes usa as credenciais do provedor já configuradas no host.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'O servidor ainda não informou pastas para este projeto. Arquivos globais continua disponível em Mais.';

  @override
  String get the_turn_failed => 'O turno falhou';

  @override
  String get the_two_passphrases_do_not_match =>
      'As duas frases secretas não coincidem.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      'O valor é enviado diretamente ao Gateway do Hermes ativo e não é salvo por este app Android.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'Não há arquivos visíveis nesta pasta do servidor.';

  @override
  String get thinking_effort => 'Esforço de raciocínio';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'Este Gateway do Hermes ainda não oferece suporte a abrir um projeto. Atualize o Hermes no servidor para navegar por um projeto pelo celular.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'Este Gateway do Hermes é mais antigo que os projetos do servidor, então os chats ficam agrupados apenas neste dispositivo. Atualize o Hermes para compartilhar os mesmos projetos entre seus dispositivos.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'Este projeto precisa de uma pasta antes de iniciar um chat nele. Adicione uma pasta e tente novamente.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'Este chat ainda não tem mensagens disponíveis na sessão do Desktop.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Isto cria uma regra permanente no Hermes. Revise o comando completo antes de confirmar.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'Este Gateway ainda não hospeda projetos. Atualize o Gateway para organizar chats entre dispositivos.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'Isto exclui o projeto permanentemente. Os chats não serão excluídos; voltarão para “Não atribuído”.';

  @override
  String get legacy_notice_live_only =>
      'As respostas não são retomadas em segundo plano';

  @override
  String get this_week => 'Esta semana';

  @override
  String get titles_previews_and_models =>
      'Títulos, pré-visualizações e modelos';

  @override
  String get trigger_now => 'Acionar agora';

  @override
  String get turn_completed => 'Turno concluído';

  @override
  String get turn_failed => 'Turno falhou';

  @override
  String get turn_failed_description =>
      'Um turno em segundo plano terminou com erro.';

  @override
  String get turn_recovery_failed => 'Falha na recuperação do turno';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'Não foi possível preparar este arquivo. Tente outro.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'Não foi possível preparar esta imagem. Tente outra.';

  @override
  String unable_to_prepare(Object name) {
    return 'Não foi possível preparar $name.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      'Não foi possível ler a imagem selecionada. A seleção foi mantida.';

  @override
  String get unassigned => 'Não atribuído';

  @override
  String get unassigned_chats => 'Chats não atribuídos';

  @override
  String get untitled_chat => 'Chat sem título';

  @override
  String get untitled_session => 'Sessão sem título';

  @override
  String get update_api_key => 'Atualizar chave de API';

  @override
  String get upload_failed => 'Falha no envio';

  @override
  String get upload_failed_tap_retry =>
      'Falha no envio • toque para tentar novamente';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'Enviando $index/$total: $name';
  }

  @override
  String get use_as_is => 'Usar como está';

  @override
  String get use_at_least_8_characters => 'Use pelo menos 8 caracteres.';

  @override
  String get use_for_cron_jobs_backed_by_scripts =>
      'Use para tarefas Cron baseadas em scripts.';

  @override
  String get use_on_device => 'Usar no dispositivo';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      'Use o conteúdo anexado para identificar e preencher os campos relevantes do documento ou formulário. Pergunte antes de enviar qualquer coisa.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'Use este conteúdo para identificar e preencher os campos relevantes do documento ou formulário. Pergunte antes de enviar qualquer coisa:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Usado para prefixos de caminho hospedados e para as abas Configurações, Memória, Habilidades e Cron. Deixe usuário/senha em branco para um painel aberto, ou ative o modo proxy quando seu proxy reverso injetar a autenticação do painel.';

  @override
  String get username_optional => 'Nome de usuário (opcional)';

  @override
  String using(Object displayName) {
    return 'Usando $displayName…';
  }

  @override
  String get show_message_metadata => 'Mostrar metadados das mensagens';

  @override
  String get voice => 'Voz';

  @override
  String voice_setup_failed(Object error) {
    return 'Falha na configuração de voz: $error';
  }

  @override
  String get waiting_for_your_input => 'Aguardando sua entrada';

  @override
  String get what_hermes_knows_how_to_do => 'O que o Hermes sabe fazer';

  @override
  String get what_should_the_agent_do => 'O que o agente deve fazer?';

  @override
  String get whatsapp_messages => 'Mensagens do WhatsApp';

  @override
  String get which_project => 'Qual projeto?';

  @override
  String get workspace => 'Área de trabalho';

  @override
  String get wrap_lines => 'Quebrar linhas';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return 'Você pode anexar até $maxRemoteAttachmentDrafts itens.';
  }

  @override
  String get your_answer => 'Sua resposta';

  @override
  String get e_g_dashboard => 'ex.: /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      'ex.: /dashboard (caminho do proxy antes de /api/)';

  @override
  String get e_g_profile_peter => 'ex.: /profile/peter';

  @override
  String get e_g_sol => 'ex.: sol';

  @override
  String get e_g_0_9_or_every_2h => 'ex.: 0 9 * * * ou every 2h';

  @override
  String get e_g_daily_backup => 'ex.: Backup diário';

  @override
  String downloaded(Object filename) {
    return '$filename baixado';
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
      'ex.: /profile/peter (caminho do proxy antes de /api/ e /v1/)';

  @override
  String and_more(Object count) {
    return 'e mais $count';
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
    return '$chats · somente neste dispositivo';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espaços',
      one: '$count espaço',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => 'nenhum projeto novo necessário';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projetos a criar',
      one: '$count projeto a criar',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions chats migrados · $createdProjects projetos criados';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions chats permaneceram em espaços locais e podem ser tentados novamente com segurança.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • Recomendado: pequeno e econômico';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count msgs • $model • $time';
  }

  @override
  String get this_chat => 'este chat';

  @override
  String get profile_default => 'padrão do perfil';

  @override
  String minutes_ago(Object count) {
    return 'há $count min';
  }

  @override
  String hours_ago(Object count) {
    return 'há $count h';
  }

  @override
  String days_ago(Object count) {
    return 'há $count d';
  }

  @override
  String get now_label => 'agora';

  @override
  String get latest_label => 'Mais recente';

  @override
  String get new_activity_label => 'Nova atividade';

  @override
  String new_count_indicator(Object count) {
    return '$count novos';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novas mensagens',
      one: '$count nova mensagem',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '$count tarefa(s) delegada(s) concluída(s)';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count tarefa(s) delegada(s) ativa(s)';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## Você';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'Ação';

  @override
  String get destination_label => 'Destino';

  @override
  String get preview_label => 'Pré-visualização';

  @override
  String get share_action_summarize => 'Resumir';

  @override
  String get share_action_explain => 'Explicar';

  @override
  String get share_action_research => 'Pesquisar';

  @override
  String get share_action_remember => 'Lembrar';

  @override
  String get text_size_small => 'Pequeno';

  @override
  String get text_size_default => 'Padrão';

  @override
  String get text_size_large => 'Grande';

  @override
  String get text_size_extra_large => 'Muito grande';

  @override
  String get text_size_use_system_description =>
      'Usar exatamente o tamanho de texto de acessibilidade do Android.';

  @override
  String text_size_percent_description(Object percent) {
    return '$percent% do tamanho de texto do Android.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count arquivo(s) ignorado(s): limite, tamanho, ilegível ou nome de arquivo sensível.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort agora se aplicam somente a este chat.';
  }

  @override
  String get reasoning_minimal => 'Mínimo';

  @override
  String get reasoning_low => 'Baixo';

  @override
  String get reasoning_medium => 'Médio';

  @override
  String get reasoning_high => 'Alto';

  @override
  String get reasoning_max => 'Máximo';

  @override
  String get reasoning_ultra => 'Ultra';

  @override
  String get status_running => 'Em execução';

  @override
  String get status_failed => 'Falhou';

  @override
  String get status_done => 'Concluído';

  @override
  String get status_idle => 'Inativo';

  @override
  String get upload_status_uploading => 'Enviando';

  @override
  String get upload_status_uploaded => 'Enviado';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anexos',
      one: '$count anexo',
    );
    return '$_temp0';
  }

  @override
  String get action_create => 'criar';

  @override
  String get action_rename => 'renomear';

  @override
  String get action_archive => 'arquivar';

  @override
  String get action_restore => 'restaurar';

  @override
  String get action_delete => 'excluir';

  @override
  String get migrate => 'Migrar';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chats atribuídos',
      one: '$count chat atribuído',
    );
    return '$_temp0';
  }

  @override
  String get date_today => 'Hoje';

  @override
  String get date_yesterday => 'Ontem';

  @override
  String get date_earlier => 'Anterior';

  @override
  String get nav_home => 'Início';

  @override
  String get nav_more => 'Mais';

  @override
  String get status_completed => 'Concluído';

  @override
  String get filter_all => 'Todos';

  @override
  String get filter_recent => 'Recentes';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  Chave: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \nvia `$provider`';
  }

  @override
  String get deny => 'Negar';

  @override
  String get connect => 'Conectar';

  @override
  String get appearance => 'Aparência';

  @override
  String get connection_section => 'Conexão';

  @override
  String get about => 'Sobre';

  @override
  String version_label(Object version) {
    return 'Versão $version';
  }

  @override
  String get matched => 'Correspondência';

  @override
  String get search => 'Pesquisar';

  @override
  String get on => 'Ativado';

  @override
  String get off => 'Desativado';

  @override
  String get reasoning_off => 'Desativado';

  @override
  String get hermes_response_ready => 'Resposta do Hermes pronta';

  @override
  String get admin_password_needed => 'Senha de administrador necessária';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'O Hermes precisa de uma senha sudo para o comando de terminal pendente.';

  @override
  String get sudo_password => 'Senha do sudo';

  @override
  String get secret_needed => 'Segredo necessário';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'O Hermes precisa de um segredo para a habilidade pendente.';

  @override
  String get secret_value => 'Valor do segredo';

  @override
  String get attached_file => 'Arquivo anexado';

  @override
  String get pin_on_this_device => 'Fixar neste dispositivo';

  @override
  String get unpin_on_this_device => 'Desafixar neste dispositivo';

  @override
  String get pinned_on_this_device => 'Fixados neste dispositivo';

  @override
  String get could_not_save_chat_pin =>
      'Não foi possível salvar a fixação neste dispositivo';

  @override
  String get update_available => 'Atualização disponível';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'Há uma versão mais recente do Hermes Android no GitHub.';

  @override
  String get release_notes => 'Notas da versão';

  @override
  String get view_release => 'Ver a versão';

  @override
  String get skip_this_version => 'Ignorar esta versão';

  @override
  String get later => 'Mais tarde';

  @override
  String get check_for_updates => 'Verificar atualizações';

  @override
  String get check_for_updates_on_launch => 'Verificar atualizações ao iniciar';

  @override
  String get you_re_on_the_latest_version =>
      'Você já está na versão mais recente.';

  @override
  String get couldn_t_check_for_updates =>
      'Não foi possível verificar atualizações.';

  @override
  String get chat_density => 'Densidade do chat';

  @override
  String chat_density_2(Object label) {
    return 'Densidade do chat: $label';
  }

  @override
  String get chat_density_comfortable => 'Confortável';

  @override
  String get chat_density_compact => 'Compacta';

  @override
  String get chat_density_comfortable_description =>
      'Balões mais amplos com um rótulo de remetente acima de cada mensagem.';

  @override
  String get chat_density_compact_description =>
      'Balões mais justos e sem rótulo para caberem mais mensagens na tela.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'O modo compacto remove os rótulos You e Hermes e reduz as margens internas, o espaçamento e as margens laterais dos balões.';

  @override
  String get material_you_fork_build => 'Fork Material You';

  @override
  String get fork_repository_on_github => 'Fork no GitHub';

  @override
  String get upstream_project => 'Projeto original';

  @override
  String get color_label => 'Cor';

  @override
  String get color_wallpaper => 'Plano de fundo';

  @override
  String get color_hermes_gold => 'Dourado Hermes';

  @override
  String get color_blue => 'Azul';

  @override
  String get color_green => 'Verde';

  @override
  String get color_purple => 'Roxo';

  @override
  String get color_pink => 'Rosa';

  @override
  String get color_wallpaper_description => 'Combina com o plano de fundo';

  @override
  String get color_wallpaper_unavailable =>
      'As cores do plano de fundo exigem Android 12 ou mais recente';

  @override
  String get pure_black => 'Preto puro';

  @override
  String get pure_black_description => 'Usar fundo preto no tema escuro';

  @override
  String search_connection(String label) {
    return 'Pesquisar em $label';
  }

  @override
  String get more_approval_options => 'Mais formas de permitir';

  @override
  String get appearance_summary =>
      'Tema, cor, tamanho do texto e densidade do chat';

  @override
  String get theme_label => 'Tema';

  @override
  String get text_and_chats => 'Texto e chats';

  @override
  String get appearance_preview_question => 'Como as respostas vão ficar?';

  @override
  String get appearance_preview_answer =>
      'Assim: suas cores, seu tamanho de texto.';

  @override
  String get chat_icons => 'Ícones dos chats';

  @override
  String get chat_icons_letter => 'Letra';

  @override
  String get chat_icons_on_device => 'No aparelho';

  @override
  String get chat_icons_by_hermes => 'Pelo Hermes';

  @override
  String get chat_icons_letter_blurb =>
      'A primeira letra do título do chat, com a mesma forma em todos.';

  @override
  String get chat_icons_on_device_blurb =>
      'Um ícone escolhido pelo título do chat neste telefone. Instantâneo e privado, mas só conhece temas comuns.';

  @override
  String get chat_icons_hermes_blurb =>
      'O Hermes lê cada título e escolhe um ícone do conjunto Material. Um chat novo mostra o ícone do aparelho até o Hermes responder.';

  @override
  String get chat_icons_mixed_shapes => 'Formas variadas';

  @override
  String get chat_icons_mixed_shapes_description =>
      'Cada chat mantém uma forma escolhida ao acaso';

  @override
  String get chat_icons_relabel => 'Reetiquetar todos os chats';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return '$labelled etiquetados pelo Hermes · $waiting aguardando';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'Apenas os títulos são enviados, em lotes, para um chat oculto em $connection. Usa o modelo padrão deste perfil.';
  }

  @override
  String get activity_thinking => 'Pensando';

  @override
  String activity_failed_label(String summary) {
    return 'Falhou: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return 'Interrompido: $summary';
  }

  @override
  String get activity_state_running => 'Em execução';

  @override
  String get activity_state_completed => 'Concluído';

  @override
  String get activity_state_failed => 'Falhou';

  @override
  String get activity_show_details => 'Mostrar detalhes';

  @override
  String get improvement_label => 'Melhoria:';

  @override
  String get activity_hide_details => 'Ocultar detalhes';

  @override
  String activity_completed_in(String duration) {
    return 'Concluído em $duration';
  }

  @override
  String activity_failed_after(String duration) {
    return 'Falhou após $duration';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return 'Trabalhou por $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etapas executadas',
      one: '$count etapa executada',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falhas',
      one: '$count falha',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'Mostrar etapas';

  @override
  String get turn_fold_hide_steps => 'Ocultar etapas';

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
      other: 'Executou $count comandos',
      one: 'Executou $count comando',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leu $count arquivos',
      one: 'Leu $count arquivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editou $count arquivos',
      one: 'Editou $count arquivo',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fez $count pesquisas',
      one: 'Fez $count pesquisa',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usou $tool $count vezes',
      one: 'Usou $tool $count vez',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'Execuções de comandos';

  @override
  String get activity_sheet_arguments => 'Argumentos';

  @override
  String get activity_sheet_output => 'Saída';

  @override
  String get activity_sheet_output_truncated => 'Saída truncada';

  @override
  String get activity_sheet_details => 'Detalhes';

  @override
  String get thread_state_running => 'Em execução';

  @override
  String get thread_state_needs_you => 'Precisa de você';

  @override
  String get thread_state_done => 'Concluído';

  @override
  String get thread_state_failed => 'Falhou';

  @override
  String get thread_state_stopped => 'Interrompido';

  @override
  String get thread_state_queued => 'Na fila';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'Thread';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => 'Em execução';

  @override
  String get kanban_status_queued => 'Na fila';

  @override
  String get kanban_status_blocked => 'Bloqueada';

  @override
  String get kanban_status_review => 'Em revisão';

  @override
  String get kanban_status_done => 'Concluída';

  @override
  String get kanban_read_only =>
      'Somente leitura aqui · sem orientar nem parar';

  @override
  String get kanban_latest_update => 'Última atualização';

  @override
  String get kanban_why_blocked => 'Por que está bloqueada';

  @override
  String get kanban_run_transcript => 'Transcrição da execução';

  @override
  String get kanban_run_history => 'Histórico de execuções';

  @override
  String kanban_run_label(int number, String status) {
    return 'Execução $number · $status';
  }

  @override
  String get kanban_run_interrupted => 'Interrompida';

  @override
  String get kanban_run_failed => 'Falhou';

  @override
  String get kanban_run_timed_out => 'Tempo esgotado';

  @override
  String get kanban_run_released => 'Devolvida à fila';

  @override
  String get kanban_run_unknown => 'Status desconhecido';

  @override
  String get kanban_no_run_yet => 'Ainda sem execução';

  @override
  String get kanban_no_run_yet_body =>
      'A tarefa está na fila. A atividade vai aparecer aqui quando um worker começar.';

  @override
  String get kanban_no_transcript =>
      'Não há transcrição disponível para esta execução.';

  @override
  String get kanban_transcript_failed =>
      'Não foi possível carregar a transcrição.';

  @override
  String get threads_all => 'Todas';

  @override
  String get threads_paused_chip => 'Pausadas';

  @override
  String get threads_title => 'Threads';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$used de $limit vagas em uso';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads ativas',
      one: '$count thread ativa',
      zero: 'Nenhuma thread em execução',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => 'Threads anteriores';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídas nesta conversa',
      one: '$count concluída nesta conversa',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'Interromper thread';

  @override
  String get threads_stop_all => 'Interromper todas';

  @override
  String get threads_stop_all_title => 'Interromper todas as threads?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Isso interrompe as $count threads em execução nesta conversa.',
      one: 'Isso interrompe a $count thread em execução nesta conversa.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => 'Pausar novas threads';

  @override
  String get threads_resume_new => 'Retomar novas threads';

  @override
  String get threads_pause_gateway_wide =>
      'Pausa novas threads em todas as conversas deste gateway. As threads em execução continuam.';

  @override
  String get threads_paused_gateway_wide =>
      'Novas threads estão pausadas em todas as conversas deste gateway.';

  @override
  String threads_action_failed(String error) {
    return 'Não foi possível acessar o gateway: $error';
  }

  @override
  String get threads_already_finished => 'Essa thread já tinha terminado.';

  @override
  String thread_of_chat(String chat) {
    return 'Thread de $chat';
  }

  @override
  String get thread_live => 'Ao vivo';

  @override
  String get thread_task_title => 'Tarefa do coordenador';

  @override
  String get thread_history_unavailable =>
      'Não foi possível carregar a transcrição salva.';

  @override
  String get thread_history_partial =>
      'As etapas anteriores não estão disponíveis.';

  @override
  String get thread_live_tail_truncated =>
      'Mostrando a atividade mais recente. As etapas anteriores aparecem quando a thread termina.';

  @override
  String get thread_no_activity_yet => 'Ainda não há nada desta thread.';

  @override
  String get thread_live_unavailable =>
      'O progresso ao vivo desta thread não está disponível agora. A transcrição completa aparece quando a thread termina.';

  @override
  String get thread_live_failed =>
      'Não foi possível carregar o progresso ao vivo. Tentando novamente automaticamente.';

  @override
  String get thread_queued_waiting => 'Aguardando uma vaga livre';

  @override
  String thread_queue_position(int position) {
    return 'Posição $position na fila';
  }

  @override
  String get thread_steer_hint => 'Orientar esta thread…';

  @override
  String get thread_steer_send => 'Orientar';

  @override
  String get thread_steer_sent =>
      'Orientação na fila para a próxima etapa da thread.';

  @override
  String get thread_steer_acknowledged => 'A thread recebeu sua orientação.';

  @override
  String get thread_steer_did_not_land =>
      'A thread terminou antes de a orientação chegar. O texto foi mantido para você enviar como continuação.';

  @override
  String get thread_steer_unsupported => 'Esta thread não aceita orientação.';

  @override
  String get thread_steer_unavailable_gateway =>
      'Este gateway não consegue orientar threads.';

  @override
  String thread_steer_failed(String error) {
    return 'Não foi possível enviar a orientação: $error';
  }

  @override
  String get thread_follow_up_hint => 'Enviar uma continuação…';

  @override
  String get thread_follow_up_send => 'Continuar thread';

  @override
  String get thread_continue_queued =>
      'Continuação na fila. Ela começa quando uma vaga for liberada.';

  @override
  String get thread_continue_started => 'A thread está em execução novamente.';

  @override
  String thread_continue_rejected(String reason) {
    return 'O gateway recusou a continuação: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'Não foi possível enviar a continuação: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads iniciadas',
      one: '$count thread iniciada',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · concluída';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · falhou';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · interrompida';
  }

  @override
  String get thread_report_no_summary => 'A thread não retornou nenhum resumo.';

  @override
  String get thread_report_show_full => 'Mostrar relatório completo';

  @override
  String get thread_report_show_less => 'Mostrar menos';

  @override
  String get thread_open => 'Abrir thread';

  @override
  String thread_continue_dialog_title(String goal) {
    return 'Continuar $goal';
  }

  @override
  String get thread_continue_dialog_hint => 'O que ela deve fazer em seguida?';

  @override
  String thread_update_title(String goal) {
    return '$goal · atualização';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal pergunta';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count atualizações combinadas';
  }

  @override
  String get thread_reply => 'Responder';

  @override
  String get thread_let_coordinator_decide => 'Deixar o coordenador decidir';

  @override
  String thread_reply_dialog_title(String goal) {
    return 'Responder a $goal';
  }

  @override
  String get thread_reply_hint => 'Sua resposta';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'Você respondeu: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'O coordenador respondeu: $answer';
  }

  @override
  String get thread_question_answered => 'Respondida.';

  @override
  String get thread_question_answered_coordinator_plain =>
      'O coordenador respondeu.';

  @override
  String get thread_question_deciding =>
      'O coordenador foi chamado para decidir…';

  @override
  String get thread_question_expired =>
      'Expirou sem resposta. A thread seguiu em frente.';

  @override
  String get thread_question_cancelled => 'A thread parou de esperar.';

  @override
  String get thread_question_closed => 'Não está mais aguardando resposta.';

  @override
  String thread_reply_failed(String error) {
    return 'Não foi possível enviar a resposta: $error';
  }

  @override
  String get coordinator_mode => 'Modo coordenador';

  @override
  String get coordinator_mode_subtitle => 'Passar trabalho longo para threads';

  @override
  String get coordinator_mode_unavailable => 'O gateway precisa ser atualizado';

  @override
  String get coordinator_default_new_chats =>
      'Novas conversas usam o modo coordenador';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'A conversa principal passa o trabalho mais longo para threads em segundo plano.';

  @override
  String coordinator_mode_failed(String error) {
    return 'Não foi possível alterar o modo coordenador: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'Da thread: $goal';
  }

  @override
  String get thread_notification_finished_title => 'Thread concluída';

  @override
  String get thread_notification_failed_title => 'A thread falhou';

  @override
  String get thread_notification_question_title => 'Uma thread precisa de você';

  @override
  String get thread_notification_private_finished => 'Uma thread terminou.';

  @override
  String get thread_notification_private_attention =>
      'Uma thread precisa da sua atenção.';

  @override
  String get notification_hide_content => 'Ocultar conteúdo nas notificações';

  @override
  String get notification_hide_content_subtitle =>
      'As notificações de threads informam apenas que uma thread terminou ou precisa de atenção.';

  @override
  String get surfaces_setting_title =>
      'Permitir que o Hermes mostre cartões interativos';

  @override
  String get surfaces_setting_subtitle =>
      'As respostas podem chegar como cartões com controles. Vale a partir da próxima conexão.';

  @override
  String get surface_untitled => 'Cartão';

  @override
  String get surface_status_streaming =>
      'O Hermes está desenhando este cartão…';

  @override
  String get surface_stream_drawing => 'Desenhando…';

  @override
  String get surface_stream_drawing_controls =>
      'Desenhando… os botões funcionam quando o cartão estiver pronto';

  @override
  String get surface_stream_arriving => 'Cartão chegando';

  @override
  String surface_stream_ready(Object title) {
    return '$title, cartão pronto';
  }

  @override
  String get surface_stream_failed => 'Não foi possível concluir o cartão.';

  @override
  String get surface_status_waiting => 'O Hermes está aguardando sua resposta';

  @override
  String get surface_status_answered => 'Respondido';

  @override
  String get surface_status_loading => 'Carregando cartão…';

  @override
  String get surface_note_unsupported =>
      'Mostrando o texto: este app ainda não consegue desenhar este cartão.';

  @override
  String get text_only_turn_mark => 'Respondido por um modelo local, só texto';

  @override
  String get surface_note_failed =>
      'Mostrando o texto: não foi possível desenhar este cartão.';

  @override
  String get surface_note_removed => 'Este cartão foi removido.';

  @override
  String get surface_note_error =>
      'O Hermes não conseguiu concluir este cartão.';

  @override
  String get surface_note_unavailable =>
      'Mostrando o texto: não foi possível carregar o cartão.';

  @override
  String get surface_action_failed => 'Não foi possível enviar. Tente de novo.';

  @override
  String get surface_action_busy =>
      'O Hermes está ocupado. Tente de novo em instantes.';

  @override
  String get surface_action_stale =>
      'Este cartão mudou. Mostrando a versão mais recente.';

  @override
  String get surface_action_closed => 'Este cartão não aceita mais ações.';

  @override
  String get surface_action_sent => 'Enviado ao Hermes';

  @override
  String get surface_local_change_not_kept =>
      'Sua alteração anterior não foi mantida. O cartão mudou desde então.';

  @override
  String get artifact_poster_capture_failed =>
      'Não foi possível criar uma prévia desta página.';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => 'Aviso';

  @override
  String get surface_a11y_status_error => 'Erro';

  @override
  String get surface_a11y_status_info => 'Informação';

  @override
  String get surface_a11y_status_pending => 'Pendente';

  @override
  String get surface_a11y_status_running => 'Em execução';

  @override
  String get surface_a11y_trend_up => 'em alta';

  @override
  String get surface_a11y_trend_down => 'em baixa';

  @override
  String get surface_a11y_trend_flat => 'sem alteração';

  @override
  String get surface_a11y_progress_unknown => 'Em andamento';

  @override
  String get surface_expand => 'Expandir';

  @override
  String get canvas_empty =>
      'Esta tela está vazia. Abra-a para começar a desenhar.';

  @override
  String canvas_elements_count(Object count) {
    return 'Elementos: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'Ligações: $count';
  }

  @override
  String canvas_edited(Object time) {
    return 'Editado $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'Não mostrados nesta pré-visualização: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'Pré-visualização da tela. $summary';
  }

  @override
  String get canvas_card_stale => 'Desatualizado';

  @override
  String canvas_card_stale_since(Object time) {
    return 'Desatualizado · última leitura $time';
  }

  @override
  String get canvas_card_never_read => 'Desatualizado · nunca lido';

  @override
  String get canvas_status_running => 'Em execução';

  @override
  String get canvas_status_waiting => 'Aguardando';

  @override
  String get canvas_status_done => 'Concluído';

  @override
  String get canvas_status_failed => 'Falhou';

  @override
  String get canvas_status_open => 'Aberto';

  @override
  String get canvas_status_closed => 'Fechado';

  @override
  String get canvas_status_unknown => 'Desconhecido';

  @override
  String get canvas_mode_edit => 'Editando';

  @override
  String get canvas_mode_read => 'Somente leitura';

  @override
  String get canvas_read_unsupported =>
      'Este gateway não consegue salvar edições da tela.';

  @override
  String get canvas_read_closed => 'Esta tela está fechada.';

  @override
  String get canvas_read_offline =>
      'Offline. Reconecte para continuar editando.';

  @override
  String get canvas_offline_queued =>
      'Offline. Suas edições serão salvas ao reconectar.';

  @override
  String get canvas_note_edits_lost =>
      'Algumas edições não puderam ser salvas. Mostrando a tela salva.';

  @override
  String get canvas_note_refused =>
      'Essa edição foi recusada. Mostrando a tela salva.';

  @override
  String canvas_note_limit(Object limit) {
    return 'Essa edição ultrapassa um limite da tela: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      'Este gateway ainda não aceita isso a partir de uma tela.';

  @override
  String get canvas_note_ref_unavailable => 'Não foi possível abrir.';

  @override
  String get canvas_note_export_failed => 'Não foi possível exportar a tela.';

  @override
  String get canvas_note_image_failed => 'Não foi possível adicionar a imagem.';

  @override
  String get canvas_note_dismiss => 'Dispensar';

  @override
  String get canvas_share => 'Compartilhar como imagem';

  @override
  String get canvas_add_image => 'Adicionar imagem';

  @override
  String get canvas_unavailable =>
      'A tela não pode ser mostrada neste dispositivo.';

  @override
  String get mock_studio_unavailable =>
      'O Studio não pode ser exibido neste dispositivo. O mockup está descrito abaixo.';

  @override
  String canvas_selection_chip(Object label) {
    return 'Sobre: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return 'Sobre: $label, +$count';
  }

  @override
  String get canvas_selection_clear => 'Limpar seleção da tela';

  @override
  String get canvas_selection_not_sent =>
      'Este gateway ainda não recebe uma seleção da tela. Sua mensagem é enviada sem ela.';

  @override
  String canvas_ref_last_read(Object time) {
    return 'Última leitura $time';
  }

  @override
  String get canvas_ref_thread => 'Thread';

  @override
  String get canvas_ref_bead => 'Tarefa';

  @override
  String get canvas_ref_session => 'Conversa';

  @override
  String get canvas_ref_artifact => 'Arquivo';

  @override
  String get canvas_ref_close => 'Fechar';

  @override
  String get workspace_close => 'Fechar área de trabalho';

  @override
  String get workspace_divider_label => 'Redimensionar painéis';

  @override
  String surface_action_chose(Object choice) {
    return 'Você escolheu: $choice';
  }

  @override
  String get surface_image_load => 'Carregar imagem';

  @override
  String get surface_image_placeholder => 'Imagem';

  @override
  String get surface_table_yes => 'Sim';

  @override
  String get surface_table_no => 'Não';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return 'Tabela, $rows linhas. Colunas: $columns';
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
  String get surface_source_not_stated => 'Fonte não informada';

  @override
  String get surface_provenance_estimate => 'estimativa';

  @override
  String get surface_provenance_illustration => 'ilustração';

  @override
  String get surface_a11y_estimated => 'estimado';

  @override
  String get surface_a11y_illustrative => 'ilustrativo';

  @override
  String surface_a11y_interval_level(String level) {
    return 'intervalo de $level';
  }

  @override
  String get surface_a11y_interval => 'com intervalo';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return 'intervalo de $lo a $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return 'Mostrado como tabela: $reason';
  }

  @override
  String get surface_chart_table_x => 'Item';

  @override
  String get surface_chart_table_value => 'Valor';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count fatias são demais para um gráfico de pizza';
  }

  @override
  String get surface_chart_unfit_mixed_x =>
      'os valores x misturam números e texto';

  @override
  String get surface_chart_unfit_values => 'alguns valores não são números';

  @override
  String get surface_chart_unfit_points =>
      'tem mais pontos do que um gráfico consegue desenhar';

  @override
  String get surface_chart_unfit_failed =>
      'não foi possível desenhar o gráfico';

  @override
  String get kanban_board_summary_as_of_fixture => 'amostra';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'Nós: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return 'Conexões: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from para $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'Grupo $name: $members';
  }

  @override
  String get surface_diagram_expand => 'Expandir diagrama';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nós',
      one: '$count nó',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'Abrir na tela';

  @override
  String get surface_diagram_canvas_unavailable =>
      'Esta conexão não consegue abrir telas.';

  @override
  String get surface_diagram_canvas_failed => 'Não foi possível abrir a tela.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conexões não cabem na tela e ficam de fora.',
      one: '$count conexão não cabe na tela e fica de fora.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mais $count atores',
      one: 'mais $count ator',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'Mostrar todos os atores';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'Atores: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from para $to: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from para $to, sem esperar: $label';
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
    return '$index. $from, para si mesmo: $label';
  }

  @override
  String get surface_frames_previous => 'Etapa anterior';

  @override
  String get surface_frames_next => 'Próxima etapa';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'Etapa $current de $total: $note';
  }

  @override
  String get surface_frames_list => 'Todas as etapas';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'Recomendado';

  @override
  String get surface_choose => 'Escolher';

  @override
  String surface_a11y_choose(Object option) {
    return 'Escolher $option';
  }

  @override
  String get surface_a11y_file => 'Arquivo';

  @override
  String get surface_a11y_file_image => 'Arquivo de imagem';

  @override
  String get surface_a11y_file_artifact => 'Artefato';

  @override
  String get surface_form_closed_interrupted =>
      'Este formulário foi fechado: o turno foi interrompido.';

  @override
  String get surface_form_closed_timeout =>
      'Este formulário foi fechado: não foi respondido a tempo.';

  @override
  String surface_answer_receipt(Object answer) {
    return 'Sua resposta: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return 'De $source';
  }

  @override
  String get surface_inspector_setting_title => 'Inspetor de cartões';

  @override
  String get surface_inspector_setting_subtitle =>
      'Toque e segure um cartão interativo para ver o ID, a revisão e os dados. Para depuração.';

  @override
  String get surface_inspector_title => 'Detalhes do cartão';

  @override
  String get surface_inspector_id => 'ID da superfície';

  @override
  String get surface_inspector_name => 'Nome';

  @override
  String get surface_inspector_renderer => 'Renderizador';

  @override
  String get surface_inspector_catalog => 'Catálogo';

  @override
  String get surface_inspector_revision => 'Revisão';

  @override
  String get surface_inspector_status => 'Status';

  @override
  String get surface_inspector_validation => 'Validação';

  @override
  String get surface_inspector_valid => 'Válido: desenhado';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'Mostrando texto alternativo ($reason)';
  }

  @override
  String get surface_inspector_payload => 'Dados (JSON)';

  @override
  String get surface_inspector_no_payload => 'Não há dados para este cartão.';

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
    return 'Mostrar mais $count';
  }

  @override
  String get surface_form_closed => 'Este formulário foi fechado sem resposta.';

  @override
  String get canvas_note_ref_stale =>
      'O Hermes não conseguiu ler aquilo para que este cartão aponta, por isso não há nada para abrir.';

  @override
  String get canvas_note_action_sent =>
      'Enviado para o Hermes. A resposta está na conversa.';

  @override
  String get canvas_note_action_failed =>
      'Não foi possível enviar. Tente novamente.';

  @override
  String get canvas_stopped =>
      'A tela parou. Nada se perdeu: recarregue-a para continuar.';

  @override
  String get canvas_reload => 'Recarregar tela';

  @override
  String get canvas_ask_selection => 'Perguntar sobre a seleção';

  @override
  String get canvas_open_ref_title => 'Abrir isto?';

  @override
  String get canvas_open_ref_untitled => 'O Hermes não leu nenhum título.';

  @override
  String get canvas_open_ref_open => 'Abrir';

  @override
  String get canvas_open_ref_cancel => 'Cancelar';

  @override
  String get canvas_new => 'Nova tela';

  @override
  String get canvas_new_title_label => 'Título da tela';

  @override
  String get canvas_new_create => 'Criar';

  @override
  String get canvas_new_failed => 'Não foi possível criar a tela.';

  @override
  String get project_folder_label => 'Pasta';

  @override
  String get project_folder_new_default => 'Nova pasta (criada para você)';

  @override
  String get project_folder_use_existing => 'Usar uma pasta existente';

  @override
  String get project_folder_clear => 'Usar uma pasta nova';

  @override
  String get folder_picker_title => 'Escolher uma pasta';

  @override
  String get folder_picker_use_this => 'Usar esta pasta';

  @override
  String get folder_picker_up => 'Subir um nível';

  @override
  String get folder_picker_empty_title => 'Nenhuma pasta aqui';

  @override
  String get folder_picker_empty_message =>
      'Esta pasta não tem subpastas. Você ainda pode usá-la.';

  @override
  String get folder_picker_error_title => 'Não foi possível carregar as pastas';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'Projeto criado, mas não foi possível vincular a pasta: $error';
  }

  @override
  String get project_filter_chats => 'Filtrar chats';

  @override
  String get project_show_all => 'Mostrar tudo';

  @override
  String get project_close_search => 'Fechar busca';

  @override
  String get project_no_filtered_chats => 'Nenhum chat neste filtro';

  @override
  String get project_no_filtered_chats_message => 'Escolha outro filtro.';

  @override
  String get project_no_reported_subfolders => 'Nenhuma subpasta informada';

  @override
  String get project_no_reported_subfolders_message =>
      'Arquivos mostra os caminhos de pasta informados pelo gateway, não o conteúdo do sistema de arquivos do host.';

  @override
  String get process_complete_kind => 'Processo em segundo plano';

  @override
  String get process_complete_fallback => 'Processo em segundo plano concluído';

  @override
  String get process_complete_report => 'Relatório enviado ao Hermes';

  @override
  String get process_complete_report_empty =>
      'Nenhum texto de relatório foi armazenado';

  @override
  String get user_image_open => 'Abrir imagem';

  @override
  String get reply_branch_new_chat => 'Ramificar em novo chat';

  @override
  String get reply_branch_unavailable =>
      'Este gateway ainda não consegue ramificar a partir de uma resposta específica';

  @override
  String get reply_branch_not_saved =>
      'Esta resposta ainda está sendo salva. Tente novamente em instantes.';

  @override
  String get reply_branch_refused =>
      'Não é possível ramificar a partir desta resposta';

  @override
  String get reply_branch_uncertain =>
      'Não foi possível confirmar a ramificação. Toque em “Ramificar em novo chat” de novo para abri-la.';

  @override
  String get reply_to_message => 'Responder';

  @override
  String get reply_quote_label => 'Respondendo ao Hermes';

  @override
  String get reply_quote_remove => 'Remover citação';

  @override
  String get approval_card_tool_terminal => 'Terminal';

  @override
  String get approval_card_title => 'Permitir este comando?';

  @override
  String get approval_card_title_action => 'Permitir esta ação?';

  @override
  String get approval_outcome_once => 'Permitido uma vez';

  @override
  String get approval_outcome_session => 'Permitido nesta sessão';

  @override
  String get approval_outcome_always => 'Sempre permitido';

  @override
  String get approval_outcome_deny => 'Negado';

  @override
  String get approval_outcome_expired => 'Expirado — não permitido';

  @override
  String get approval_outcome_withdrawn => 'Retirado — não permitido';

  @override
  String get approval_outcome_resolved =>
      'Respondido em outro lugar — escolha desconhecida aqui';

  @override
  String get approval_outcome_unknown =>
      'Encerrado — resultado desconhecido aqui';

  @override
  String get approval_card_inactive =>
      'Não está ativo aqui — nenhuma resposta enviada';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas',
      one: '1 linha',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept =>
      'O código não é salvo neste dispositivo';

  @override
  String get canvas_chat_title => 'Conversa';

  @override
  String get canvas_chat_waiting => 'Aguardando o Hermes…';

  @override
  String get canvas_chat_waiting_semantics => 'Aguardando o Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novas respostas',
      one: '$count nova resposta',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respostas não lidas',
      one: '$count resposta não lida',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => 'Nenhuma resposta não lida';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'Conversa. $status. $action';
  }

  @override
  String get canvas_chat_open => 'Abrir';

  @override
  String get canvas_chat_collapse => 'Recolher';

  @override
  String get canvas_chat_hide => 'Ocultar conversa';

  @override
  String get canvas_chat_show => 'Mostrar conversa';

  @override
  String get canvas_chat_expand => 'Expandir conversa';

  @override
  String get canvas_chat_show_less => 'Mostrar menos da conversa';

  @override
  String get canvas_chat_new_divider => 'Novo';

  @override
  String canvas_chat_replied(String status) {
    return 'O Hermes respondeu. $status';
  }

  @override
  String get canvas_chat_replied_read => 'O Hermes respondeu.';

  @override
  String canvas_chat_asked(String label) {
    return 'Você perguntou ao Hermes sobre $label. Aguardando resposta.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'Ferramenta: $tool';
  }

  @override
  String get tool_name_terminal => 'Terminal';

  @override
  String get tool_name_read_file => 'Ler arquivo';

  @override
  String get tool_name_write_file => 'Gravar arquivo';

  @override
  String get tool_name_edit_file => 'Editar arquivo';

  @override
  String get tool_name_search_files => 'Pesquisar arquivos';

  @override
  String get tool_name_session_search => 'Pesquisar conversas anteriores';

  @override
  String get tool_name_web_search => 'Pesquisa na web';

  @override
  String get tool_name_web_page => 'Página da web';

  @override
  String get tool_name_browser => 'Navegador';

  @override
  String get tool_name_code => 'Código';

  @override
  String get tool_name_read_skill => 'Ler skill';

  @override
  String get tool_name_inspect_image => 'Examinar imagem';

  @override
  String get approval_action_approve_once => 'Aprovar uma vez';

  @override
  String get approval_action_session => 'Para esta sessão';

  @override
  String get approval_card_title_decided => 'Aprovação de comando';

  @override
  String get approval_card_title_action_decided => 'Aprovação de ação';

  @override
  String get approval_card_show_command => 'Mostrar comando';

  @override
  String get approval_card_hide_command => 'Ocultar comando';

  @override
  String approval_card_decided_by_you(String time) {
    return 'por você · $time';
  }

  @override
  String get approval_notice_title => 'Aprovação pendente';

  @override
  String approval_notice_in_chat(String chat) {
    return 'em $chat';
  }

  @override
  String get inline_ask_eyebrow => 'O Hermes está perguntando';

  @override
  String get inline_ask_suggested => 'Sugerida';

  @override
  String get inline_ask_skipped => 'Pulada';

  @override
  String get inline_ask_closed => 'Não é mais necessário';

  @override
  String get inline_secret_eyebrow => 'O Hermes precisa de um segredo';

  @override
  String get inline_secret_saved => 'Salvo, oculto';

  @override
  String get inline_secret_sent => 'Enviado, oculto';

  @override
  String get inline_secret_show => 'Mostrar valor';

  @override
  String get inline_secret_hide => 'Ocultar valor';

  @override
  String get inline_secret_where =>
      'Enviado direto para o gateway Hermes, para as configurações dele. Este app nunca o guarda nem o mostra no chat.';

  @override
  String get inline_secret_where_sudo =>
      'Enviada direto para o gateway Hermes, só para este comando. Este app nunca a guarda nem a mostra no chat.';

  @override
  String thread_replied_at(String time) {
    return 'Você respondeu · $time';
  }

  @override
  String get thread_reply_send => 'Enviar resposta';

  @override
  String get agent_sudo_not_now => 'Agora não';

  @override
  String inline_requests_waiting(int count) {
    return '$count solicitações aguardando';
  }

  @override
  String model_progress_loading(String model) {
    return 'Carregando $model';
  }

  @override
  String get model_progress_loading_model => 'Carregando o modelo';

  @override
  String get model_progress_reading => 'Lendo sua mensagem';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens tokens de histórico da conversa';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return 'carregado em $seconds s';
  }

  @override
  String get model_timing_already_loaded => 'já carregado';

  @override
  String model_timing_read_in(String seconds) {
    return 'lido em $seconds s';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate tokens/s';
  }

  @override
  String get project_board_title => 'Quadro';

  @override
  String project_board_open_count(int count) {
    return '$count abertos';
  }

  @override
  String get project_board_updated_now => 'atualizado agora';

  @override
  String project_board_updated_minutes(int minutes) {
    return 'atualizado há $minutes min';
  }

  @override
  String get project_board_col_in_progress => 'Em andamento';

  @override
  String get project_board_col_ready => 'Pronto';

  @override
  String get project_board_col_blocked => 'Bloqueado';

  @override
  String get project_board_col_done => 'Concluído';

  @override
  String get project_board_col_other => 'Outros abertos';

  @override
  String project_board_run_title(String epic) {
    return 'Execução do epic · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$done de $total concluídos · $live em andamento';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count precisam de você';
  }

  @override
  String get project_board_run_watch => 'Acompanhar';

  @override
  String get project_board_run_show_all => 'Mostrar tudo';

  @override
  String get project_board_phase_queued => 'Na fila';

  @override
  String get project_board_phase_working => 'Trabalhando';

  @override
  String get project_board_phase_handed_off => 'Entregue';

  @override
  String get project_board_phase_verifying => 'Verificando';

  @override
  String get project_board_phase_landing => 'Integrando';

  @override
  String get project_board_phase_landed => 'Integrado';

  @override
  String get project_board_phase_done => 'Concluído';

  @override
  String get project_board_phase_needs_you => 'Precisa de você';

  @override
  String project_board_attempt(int n) {
    return 'tentativa $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String project_board_waiting_on(int count) {
    return 'Aguardando $count';
  }

  @override
  String project_board_unlocks(int count) {
    return 'Desbloqueia $count';
  }

  @override
  String get project_board_unassigned => 'Sem responsável';

  @override
  String get project_board_unsupported_title =>
      'Ainda não disponível neste Hermes';

  @override
  String get project_board_unsupported_body =>
      'Este Hermes não consegue ler quadros de projeto. Atualize o Hermes para ver os issues deste projeto aqui.';

  @override
  String get project_board_no_beads_title => 'Sem Beads neste projeto';

  @override
  String get project_board_no_beads_body =>
      'A pasta deste projeto não tem uma pasta .beads. Peça ao Hermes para criar uma ou abra outro projeto.';

  @override
  String get project_board_failed_title => 'Não foi possível ler o quadro';

  @override
  String get project_board_retry => 'Tentar novamente';

  @override
  String project_board_stale(int minutes) {
    return 'Quadro de $minutes min atrás · reconectando';
  }

  @override
  String get project_board_truncated =>
      'Mostrando os primeiros 500 issues abertos';

  @override
  String get project_board_empty_column => 'Nada aqui';

  @override
  String project_board_done_newest(int shown, int total) {
    return 'Mostrando os $shown mais recentes de $total';
  }

  @override
  String project_issue_now(String epic) {
    return 'Agora · $epic';
  }

  @override
  String get project_issue_open_execution => 'Abrir execução';

  @override
  String get project_issue_acceptance => 'Critérios de aceitação';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '$met de $total mostrados atendidos';
  }

  @override
  String get project_issue_no_evidence => 'Ainda sem evidências';

  @override
  String project_issue_evidence(String evidence) {
    return 'Evidência da entrega · $evidence';
  }

  @override
  String get project_issue_verified => 'Verificado pela checagem do Hermes';

  @override
  String get project_issue_check_failed => 'A checagem do Hermes falhou';

  @override
  String get project_issue_description => 'Descrição';

  @override
  String get project_issue_design => 'Design';

  @override
  String get project_issue_notes => 'Notas';

  @override
  String get project_issue_show_more => 'Mostrar mais';

  @override
  String get project_issue_show_less => 'Mostrar menos';

  @override
  String get project_issue_unlocks => 'Desbloqueia';

  @override
  String get project_issue_waiting_on => 'Aguardando';

  @override
  String get project_issue_part_of => 'Parte de';

  @override
  String get project_issue_details => 'Detalhes';

  @override
  String get project_issue_assignee => 'Responsável';

  @override
  String get project_issue_created => 'Criado';

  @override
  String get project_issue_comments => 'Comentários';

  @override
  String project_issue_closed_because(String reason) {
    return 'Fechado: $reason';
  }

  @override
  String get project_issue_copy_id => 'Copiar ID do issue';

  @override
  String get project_issue_copied => 'ID do issue copiado';

  @override
  String get project_issue_failed => 'Não foi possível ler este issue';

  @override
  String get project_exec_title => 'Execução';

  @override
  String get project_exec_so_far => 'até agora';

  @override
  String get project_exec_attempts => 'tentativas';

  @override
  String get project_exec_picked_up => 'Assumido';

  @override
  String get project_exec_worked => 'Trabalho feito';

  @override
  String get project_exec_handed_off => 'Entregue';

  @override
  String get project_exec_verifying => 'Verificando';

  @override
  String get project_exec_verified => 'Verificado';

  @override
  String get project_exec_landed => 'Integrado';

  @override
  String get project_exec_closed => 'Fechado no Beads';

  @override
  String get project_exec_not_reported => 'Não informado';

  @override
  String get project_exec_not_yet => 'Ainda não';

  @override
  String get project_exec_now => 'agora';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return 'Tentativa $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => 'em execução';

  @override
  String project_exec_files(int count) {
    return '$count arquivos alterados';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count critérios com evidência';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return 'Integrado em $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return 'Falhou: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return 'checkout limpo de $sha';
  }

  @override
  String get project_exec_landing_pending =>
      'É mesclado no branch da execução após a verificação';

  @override
  String get project_exec_closed_pending =>
      'O Hermes só fecha o issue no Beads depois que ele for integrado';

  @override
  String get project_exec_failed_read => 'Não foi possível ler este cartão';

  @override
  String get project_board_chip_open => 'Aberto';

  @override
  String get project_board_entry => 'Quadro';

  @override
  String get now_line_working => 'Trabalhando';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => 'Etapa atual';

  @override
  String now_line_stalled(int minutes) {
    return 'Sem progresso há $minutes min';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current de $total';
  }

  @override
  String get live_step_show_calls => 'Mostrar as chamadas desta etapa';

  @override
  String get live_step_hide_calls => 'Ocultar as chamadas desta etapa';

  @override
  String get activity_sheet_hermes_said => 'O Hermes disse';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uma de $count chamadas desta etapa',
      one: 'A única chamada desta etapa',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'Thread iniciada: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return 'Precisa de você: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return 'Falhou: $error';
  }

  @override
  String get thread_marker_stopped => 'Parada por você';

  @override
  String get thread_answer => 'Responder';

  @override
  String get thread_reply_more => 'Responder…';

  @override
  String get thread_retry => 'Tentar de novo';

  @override
  String get thread_show => 'Mostrar';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count precisam de você',
      one: '$count precisa de você',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falharam',
      one: '$count falhou',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count em execução',
      one: '$count em execução',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na fila',
      one: '$count na fila',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídas',
      one: '$count concluída',
    );
    return '$_temp0';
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
      other: '$count threads em execução',
      one: '$count thread em execução',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads concluídas',
      one: '$count thread concluída',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'Abre a bandeja de threads';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídas',
      one: '$count concluída',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'Fechar a bandeja de threads';

  @override
  String thread_announce_needs_you(String title) {
    return '$title precisa de você';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title falhou';
  }

  @override
  String get thread_filter_all => 'Todas';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count relatórios de threads',
      one: '$count relatório de thread',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'todos concluídos';

  @override
  String thread_reports_stopped(int count) {
    return '$count parados';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta rodada · $count threads',
      one: 'Esta rodada · $count thread',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Antes neste chat · $count concluídas',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count mais';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modelos · $count execuções',
      one: 'Modelos · 1 execução',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diferentes',
      one: '1 diferente',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => 'Diferente';

  @override
  String get thread_model_same => 'Mesmo modelo';

  @override
  String get thread_model_not_reported => 'Não informado';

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
      'Segundo o registro de uso do Claude para esta execução.';

  @override
  String get thread_model_source_response =>
      'Segundo o nome do modelo na resposta do servidor do Codex.';

  @override
  String get thread_model_source_store =>
      'Segundo o registro do próprio agy deste turno.';

  @override
  String get thread_model_source_other =>
      'Segundo o registro da própria CLI desta execução.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$served respondeu no lugar de $requested.';
  }

  @override
  String get thread_model_no_record =>
      'A CLI não guardou registro desta execução, então não se sabe qual modelo respondeu. Não se presume que tenha sido o pedido.';

  @override
  String thread_model_ran(String duration) {
    return 'Durou $duration';
  }

  @override
  String get thread_model_unfinished => 'Não terminou';

  @override
  String thread_worker_requested(String model) {
    return '$model (solicitado)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'Modelo $model, confirmado pelo worker';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'Modelo $model, padrão do worker';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'Modelo $model, conforme configurado';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'Modelo $model solicitado, ainda não confirmado';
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
    return 'Esforço $effort, reconhecido pelo servidor';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return 'Esforço $effort, padrão do worker';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return 'Esforço $effort, conforme configurado';
  }

  @override
  String get thread_worker_effort_unavailable =>
      'O worker não oferece ajuste de esforço';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return 'Esforço $effort solicitado, ainda não reconhecido';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return 'Esforço $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'Esforço solicitado $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chamadas de ferramentas',
      one: '$count chamada de ferramenta',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'Chamadas de ferramentas';

  @override
  String get thread_checkpoint_update => 'Atualização';

  @override
  String get thread_checkpoint_question => 'Pergunta';

  @override
  String get mock_open_studio => 'Abrir Studio';

  @override
  String get mock_state_populated => 'Preenchido';

  @override
  String get mock_state_loading => 'Carregando';

  @override
  String get mock_state_empty => 'Vazio';

  @override
  String get mock_state_error => 'Erro';

  @override
  String get mock_width_compact => 'Compacto';

  @override
  String get mock_width_medium => 'Médio';

  @override
  String get mock_width_expanded => 'Expandido';

  @override
  String get mock_platform_group => 'Plataforma';

  @override
  String get mock_width_group => 'Largura';

  @override
  String get mock_state_group => 'Estado';

  @override
  String get mock_more_platforms => 'Mais plataformas';

  @override
  String get mock_keep_platforms => 'Manter plataformas';

  @override
  String get mock_comment => 'Comentar';

  @override
  String get mock_artboard => 'Prancheta';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'Detalhes do mockup';

  @override
  String get mock_findings_open => 'Resultados do lint';

  @override
  String get mock_findings_title => 'Recusado pelas regras de lint';

  @override
  String get mock_waive => 'Dispensar neste mockup';

  @override
  String mock_waive_title(String rule) {
    return 'Dispensar $rule?';
  }

  @override
  String get mock_waive_reason => 'Motivo';

  @override
  String get mock_waive_reason_hint => 'Por que esta regra não se aplica aqui';

  @override
  String get mock_waive_confirm => 'Dispensar';

  @override
  String get mock_waive_failed => 'Não foi possível dispensar a regra.';

  @override
  String get mock_waivers_title => 'Regras dispensadas';

  @override
  String get mock_no_waivers => 'Nenhuma regra dispensada.';

  @override
  String get mock_waiver_remove => 'Remover dispensa';

  @override
  String get mock_comment_hint => 'Seu comentário';

  @override
  String get mock_send_now => 'Enviar agora';

  @override
  String get mock_comment_add => 'Adicionar';

  @override
  String get mock_comment_send => 'Enviar';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentários',
      one: '1 comentário',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '$done feitos · $open abertos';
  }

  @override
  String get mock_review => 'Revisar';

  @override
  String get mock_send_limit => 'Envie até 20 por vez';

  @override
  String get mock_send_unavailable =>
      'Este gateway ainda não aceita comentários em mockups.';

  @override
  String get mock_send_failed =>
      'Não foi possível enviar. Seus comentários foram mantidos.';

  @override
  String get mock_review_title => 'Comentários';

  @override
  String get mock_review_unsent => 'Não enviados';

  @override
  String get mock_review_open => 'Abertos';

  @override
  String get mock_review_done => 'Feitos';

  @override
  String get mock_review_note => 'Nota para o lote todo (opcional)';

  @override
  String get mock_show_done_pins => 'Mostrar pinos feitos';

  @override
  String get mock_comment_on_part => 'Comentar uma parte…';

  @override
  String get mock_parts_title => 'Partes deste mockup';

  @override
  String get mock_parts_empty => 'Não há partes com rótulo neste estado.';

  @override
  String get mock_edit_comment => 'Editar comentário';

  @override
  String get mock_delete_comment => 'Excluir comentário';

  @override
  String get mock_part_removed => 'Parte removida';

  @override
  String get mock_reopen => 'Reabrir';

  @override
  String mock_reopens(int n) {
    return 'Reabre $n';
  }

  @override
  String get mock_done_your_comment => 'Seu comentário';

  @override
  String get mock_done_reply => 'Resposta';

  @override
  String get mock_new_comment => 'Novo comentário';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'Antigravity na sua assinatura e a API Gemini cobrada por uso';

  @override
  String get route_label_subscription => 'Assinatura';

  @override
  String get route_label_metered => 'Por uso';

  @override
  String get route_label_experimental => 'Experimental';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Gemini pela CLI agy no Mac, pago pela sua assinatura do Antigravity.';

  @override
  String get gemini_status_ready => 'Pronto';

  @override
  String get gemini_status_not_signed_in => 'Não conectado';

  @override
  String get gemini_status_not_installed => 'Não instalado';

  @override
  String get gemini_status_unknown => 'Ainda não verificado';

  @override
  String get gemini_status_unknown_detail =>
      'O Hermes saberá quando um chat do Antigravity começar ou a lista de modelos for atualizada.';

  @override
  String get gemini_sign_in_instruction =>
      'Execute `agy` uma vez no Mac para entrar';

  @override
  String get gemini_install_instruction =>
      'Instale a CLI do Antigravity no Mac';

  @override
  String get gemini_default_model => 'Modelo padrão';

  @override
  String get gemini_agy_default => 'O padrão do Antigravity';

  @override
  String get gemini_idle_timeout => 'Fechar uma sessão ociosa após';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gemini_api => 'API Gemini';

  @override
  String get gemini_api_switch => 'Usar a API Gemini';

  @override
  String get gemini_paid_per_call =>
      'Pago por chamada com seu crédito de desenvolvedor do Google.';

  @override
  String get gemini_estimate_note =>
      'O gasto mostrado é uma estimativa do Hermes, não a fatura do Google.';

  @override
  String get gemini_key_ref_label => 'Referência do 1Password';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'O Hermes lê a chave do 1Password e a mantém só na memória.';

  @override
  String get gemini_key_ref_needed =>
      'Primeiro insira a referência do 1Password da chave';

  @override
  String get gemini_key_ref_invalid =>
      'Uma referência começa com op://. A chave em si nunca é aceita.';

  @override
  String get gemini_key_test => 'Testar';

  @override
  String get gemini_key_works => 'A chave funciona';

  @override
  String get gemini_key_refused =>
      'A chave da API Gemini do 1Password foi recusada';

  @override
  String get gemini_key_unreachable =>
      'Não foi possível acessar o 1Password Connect';

  @override
  String get gemini_use_for => 'Usar a API Gemini para';

  @override
  String get gemini_use_chats => 'Chats';

  @override
  String get gemini_use_chats_detail =>
      'Um chat que você define com um modelo da API Gemini';

  @override
  String get gemini_use_delegation => 'Tarefas delegadas';

  @override
  String get gemini_use_delegation_detail =>
      'Threads e workers pedidos para rodar num modelo da API Gemini';

  @override
  String get gemini_use_background => 'Tarefas em segundo plano';

  @override
  String get gemini_use_background_detail =>
      'Títulos, resumos, compressão e outras chamadas auxiliares';

  @override
  String get gemini_budget => 'Orçamento mensal (USD)';

  @override
  String get gemini_budget_note =>
      'Pelo crédito de desenvolvedor do Google informado; não verificado';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '$spent de $budget este mês (estimativa)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Orçamento da API Gemini, $spent de $budget usados este mês (estimativa)';
  }

  @override
  String get gemini_budget_reached => 'Orçamento atingido';

  @override
  String gemini_budget_warning(int percent) {
    return '$percent% do orçamento do mês usado';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '$tokens tokens · $calls chamadas este mês';
  }

  @override
  String get gemini_at_limit => 'No limite';

  @override
  String get gemini_at_limit_stop => 'Parar';

  @override
  String get gemini_at_limit_fallback => 'Alternar';

  @override
  String gemini_fallback_model(String model, String provider) {
    return 'Alternar leva o chat para $model ($provider)';
  }

  @override
  String get route_reason_turn_on_gemini =>
      'Ative a API Gemini nas Configurações';

  @override
  String get route_reason_link_key =>
      'Vincule nas Configurações a referência do 1Password da chave da API Gemini';

  @override
  String get route_reason_not_listed => 'A API Gemini não lista este modelo';

  @override
  String get route_reason_not_signed_in =>
      'O Antigravity não está conectado. Execute `agy` uma vez no Mac para entrar.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '$spent de $budget este mês';
  }

  @override
  String get route_error_change_model => 'Mudar modelo';

  @override
  String get vega_lite_open_live_hint =>
      'Abre o gráfico interativo, onde você pode selecionar e filtrar';

  @override
  String scope_decision_receipt_bound(String project) {
    return 'Vinculado a $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return 'Mudou para $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => 'Permitido uma vez';

  @override
  String get scope_decision_receipt_denied => 'Negado';

  @override
  String chat_title_binding(String name) {
    return 'Vinculando a $name';
  }

  @override
  String get scope_decision_title_project => 'Solicitação de acesso ao projeto';

  @override
  String get scope_decision_title_cross_project =>
      'Solicitação de acesso entre projetos';

  @override
  String get scope_decision_label_current_scope => 'Escopo atual';

  @override
  String get scope_decision_label_destination => 'Destino';

  @override
  String get scope_decision_label_actor => 'Solicitante';

  @override
  String get scope_decision_label_worker_goal => 'Objetivo do worker';

  @override
  String get scope_decision_label_operation => 'Operação';

  @override
  String get scope_decision_label_target => 'Caminho';

  @override
  String get scope_decision_action_allow_once => 'Permitir uma vez';

  @override
  String get scope_decision_action_switch => 'Trocar de projeto';

  @override
  String get scope_decision_action_bind => 'Vincular projeto';

  @override
  String get scope_decision_action_deny => 'Negar';

  @override
  String get scope_decision_scope_current_project => 'Projeto atual';

  @override
  String get scope_decision_scope_quick_chat => 'Chat rápido (não atribuído)';

  @override
  String get scope_decision_scope_unassigned => 'Não atribuído';

  @override
  String get scope_decision_actor_main => 'Agente do chat principal';

  @override
  String scope_decision_actor_worker(String id) {
    return 'Worker ($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'Worker';

  @override
  String get mcp_app_open_on_mac => 'Abrir no Mac';

  @override
  String get mcp_app_open_on_mac_sent => 'Enviado para o Mac.';

  @override
  String get mcp_app_open_on_mac_detached =>
      'O Mac não está mais conectado. O resultado continua aqui.';

  @override
  String get mcp_app_open_on_mac_failed => 'Não foi possível abrir no Mac.';

  @override
  String mcp_app_view_off(String server) {
    return 'Os apps MCP estão desativados para $server neste celular.';
  }

  @override
  String get mcp_app_view_failed => 'Não foi possível exibir a interface.';

  @override
  String get mcp_app_view_replaced =>
      'Outra visualização de app foi aberta, então esta foi fechada.';

  @override
  String get mcp_apps_setting_title => 'Apps MCP neste celular';

  @override
  String get mcp_apps_setting_off => 'Desativados para todos os servidores';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ativados para $count servidores',
      one: 'Ativados para $count servidor',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'Um app MCP executa o código do próprio servidor neste celular. O WebView deste celular não consegue bloquear WebRTC de um frame vazio nem preconnect, então um app pode enviar o que mostra para qualquer host, seja qual for a política de rede que declare.';

  @override
  String mcp_apps_confirm_title(String server) {
    return 'Ativar os apps MCP para $server?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return 'Vale só para $server, a partir da próxima conexão. Você pode desativar aqui a qualquer momento.';
  }

  @override
  String get mcp_apps_confirm_action => 'Ativar';

  @override
  String get mcp_apps_servers => 'Servidores';

  @override
  String get mcp_apps_no_servers => 'Este gateway não tem servidores MCP.';

  @override
  String get mcp_apps_load_failed =>
      'Não foi possível ler os servidores MCP do gateway. Os servidores que você ativou continuam na lista.';

  @override
  String get keys_title => 'Chaves';

  @override
  String get keys_setting_summary => 'Chaves e logins de plugins e provedores';

  @override
  String get keys_intro =>
      'Chaves e logins que seus plugins usam. O Hermes os guarda no 1Password e nunca os mostra de novo.';

  @override
  String get keys_group_attention => 'Precisa de atenção';

  @override
  String get keys_group_plugins => 'Plugins e servidores MCP';

  @override
  String get keys_group_providers => 'Provedores de modelos e voz';

  @override
  String get keys_working => 'Funcionando';

  @override
  String keys_ends_in(String last4) {
    return 'termina em $last4';
  }

  @override
  String get keys_signed_in => 'Conectado · renova sozinho';

  @override
  String get keys_set_untested => 'Definida · ainda não usada';

  @override
  String get keys_set_in_dotenv => 'Definida em .env';

  @override
  String get keys_no_key => 'Sem chave';

  @override
  String get keys_needs_sign_in => 'Precisa de login';

  @override
  String get keys_rejected => 'Chave rejeitada';

  @override
  String keys_rejected_code(String code) {
    return 'Chave rejeitada ($code)';
  }

  @override
  String get keys_sign_in_failed => 'Falha no login';

  @override
  String get keys_status_unknown => 'Status desconhecido';

  @override
  String get keys_fix => 'Corrigir';

  @override
  String get keys_add => 'Adicionar';

  @override
  String get keys_sign_in => 'Entrar';

  @override
  String get keys_stored_in_1password => 'Armazenadas no 1Password';

  @override
  String keys_stored_in_vault(String vault) {
    return 'Armazenadas no 1Password · cofre $vault';
  }

  @override
  String get keys_empty =>
      'Nenhum plugin, servidor ou provedor precisa de chave.';

  @override
  String get keys_load_failed => 'Não foi possível ler as chaves do gateway';

  @override
  String get keys_unsupported =>
      'Este Hermes ainda não lista chaves. Atualize o gateway para gerenciá-las aqui.';

  @override
  String get keys_owner_mcp => 'Servidor MCP';

  @override
  String get keys_owner_plugin => 'Plugin';

  @override
  String get keys_owner_provider => 'Provedor';

  @override
  String get keys_section_key => 'Chave';

  @override
  String get keys_hidden_for_good =>
      'Oculta para sempre. Substitua para alterar.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return 'Adicionada em $date';
  }

  @override
  String keys_added_from(String device) {
    return 'De $device';
  }

  @override
  String keys_item_named(String title) {
    return 'Item do 1Password “$title”';
  }

  @override
  String get keys_in_1password => 'No 1Password';

  @override
  String keys_vault(String vault) {
    return 'Cofre $vault';
  }

  @override
  String get keys_dotenv_detail =>
      'No arquivo .env do gateway, ainda não no 1Password.';

  @override
  String get keys_replace => 'Substituir chave';

  @override
  String get keys_add_key => 'Adicionar chave';

  @override
  String get keys_test_now => 'Testar agora';

  @override
  String get keys_testing => 'Testando…';

  @override
  String get keys_remove => 'Remover chave';

  @override
  String keys_remove_title(String name) {
    return 'Remover a chave de $name?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner para de usá-la na hora. O item do 1Password é mantido, então você pode restaurar a chave depois.';
  }

  @override
  String get keys_remove_confirm => 'Remover';

  @override
  String get keys_action_failed =>
      'Não foi possível acessar o gateway. Tente de novo.';

  @override
  String keys_last_used(String when) {
    return 'Último uso: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return 'Última verificação às $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ferramentas',
      one: '$count ferramenta',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return 'Substituir a chave de $name';
  }

  @override
  String keys_sheet_add_title(String name) {
    return 'Adicionar a chave de $name';
  }

  @override
  String keys_sheet_body(String owner) {
    return 'Cole uma chave nova de $owner. Ela vai direto para o Hermes e nunca mais é exibida.';
  }

  @override
  String get keys_sheet_field_label => 'Chave nova';

  @override
  String get keys_sheet_field_hint => 'Cole a chave';

  @override
  String get keys_sheet_paste => 'Colar';

  @override
  String get keys_sheet_nothing_pasted => 'Nada colado ainda';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return 'Colada · termina em $last4';
  }

  @override
  String get keys_confirm_title => 'Confirme que é você';

  @override
  String get keys_confirm_body =>
      'Salvar uma chave muda o que o Hermes pode acessar.';

  @override
  String get keys_confirm_touch => 'Toque no sensor';

  @override
  String get keys_confirm_reason => 'Confirme para alterar uma chave do Hermes';

  @override
  String get keys_confirm_unavailable =>
      'Configure uma digital ou o desbloqueio facial neste celular para alterar chaves.';

  @override
  String keys_sheet_saving(String owner) {
    return 'Salvando no 1Password e testando com $owner…';
  }

  @override
  String get keys_sheet_saved => 'Chave salva';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner aceitou. Agora termina em $last4.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return 'Salva. Agora termina em $last4. O Hermes vai verificá-la na próxima vez que $owner for usado.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return 'A chave antiga saiu do Hermes; revogue-a também em $owner.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner rejeitou a chave nova';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return 'Ela foi salva e termina em $last4, mas não funciona. Restaure a chave anterior ou tente outra.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return 'Ela foi salva e termina em $last4, mas não funciona. Tente outra chave.';
  }

  @override
  String get keys_sheet_restore => 'Restaurar a chave anterior';

  @override
  String get keys_sheet_try_another => 'Tentar outra chave';

  @override
  String get keys_sheet_restoring => 'Restaurando a chave anterior…';

  @override
  String get keys_sheet_restored => 'Chave anterior restaurada';

  @override
  String keys_sheet_restored_body(String last4) {
    return 'Ela volta a terminar em $last4.';
  }

  @override
  String get keys_done => 'Concluído';

  @override
  String get keys_error_nonce => 'A confirmação expirou. Salve de novo.';

  @override
  String get keys_error_write_failed =>
      'Não foi possível salvar no 1Password. Nada mudou.';

  @override
  String get keys_error_move_failed =>
      'Não foi possível salvar a chave no 1Password. Nada mudou; ela continua no .env.';

  @override
  String get keys_error_not_hermes =>
      'O Hermes não criou este item do 1Password, então não vai alterá-lo.';

  @override
  String get keys_error_nothing_to_restore =>
      'Não há mais uma chave anterior para restaurar.';

  @override
  String get keys_error_unsupported =>
      'Este Hermes ainda não altera chaves. Atualize o gateway para alterá-las aqui.';

  @override
  String get keys_sign_in_unavailable =>
      'O login ainda não está disponível neste gateway.';

  @override
  String get keys_sign_in_started => 'Login iniciado no gateway.';

  @override
  String get keys_sign_in_in_browser => 'Termine o login no navegador.';

  @override
  String get keys_move => 'Mover para o 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'O Hermes copia a chave, verifica se $owner continua funcionando e depois a remove do .env.';
  }

  @override
  String get keys_moving => 'Movendo…';

  @override
  String get keys_moved => 'Movida para o 1Password';

  @override
  String get keys_move_undone => 'Mudança desfeita';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner falhou na verificação, então a chave continua no .env.';
  }
}
