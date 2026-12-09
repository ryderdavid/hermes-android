// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get all_servers => '所有伺服器';

  @override
  String server_menu(String label) {
    return '伺服器 $label：切換或設定';
  }

  @override
  String get ask_hermes => '詢問 Hermes';

  @override
  String get search_chats_and_projects => '搜尋聊天和專案';

  @override
  String get no_chats_or_projects_match => '沒有符合的聊天或專案。';

  @override
  String get new_chat_action => '新聊天';

  @override
  String get summarizing_conversation => '正在总结对话…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      '一次性问题。将在 72 小时后自动归档；任何值得保留的内容都会被记住。';

  @override
  String get ai_full_text => 'AI + 全文';

  @override
  String get ai_search_model => 'AI 搜索模型';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'AI 已搜索：$aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'AI 辅助归档';

  @override
  String get api_key => 'API 密钥';

  @override
  String get api_server_key_from_hermes_env =>
      '来自 ~/.hermes/.env 的 API_SERVER_KEY';

  @override
  String get active => '活跃';

  @override
  String get activity => '活动';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      '活动功能会读取持久化轮次日志以了解 Hermes 正在执行的操作。请检查网关是否可访问，然后重试。';

  @override
  String get add => '添加';

  @override
  String get add_connection => '添加连接';

  @override
  String get add_cron_job => '添加 Cron 任务';

  @override
  String get add_gateway_connection => '添加网关连接';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      '从备份中添加和更新连接，其余保持不变。';

  @override
  String get add_attachment => '添加附件';

  @override
  String get add_new_cron_job => '添加新 Cron 任务';

  @override
  String get add_to_chat => '添加到聊天';

  @override
  String get all_chats => '所有聊天';

  @override
  String get all_stored_message_content => '所有已存储的消息内容';

  @override
  String get allow_for_this_session => '本次会话允许';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      '在此 Hermes 会话结束前允许匹配的命令。';

  @override
  String get allow_once => '允许一次';

  @override
  String get always_allow => '总是允许';

  @override
  String get apply_to_this_chat => '应用到此聊天';

  @override
  String get approval_needed => '需要审批';

  @override
  String get approval_needed_description => '有命令正在等待你的批准或拒绝。';

  @override
  String get approve => '批准';

  @override
  String get archive => '归档';

  @override
  String get archive_project => '归档项目';

  @override
  String archive_2(Object projectName) {
    return '归档 $projectName？';
  }

  @override
  String archive_3(Object name) {
    return '归档 $name？';
  }

  @override
  String get archived => '已归档';

  @override
  String get archived_conversations_appear_here => '已归档的对话将显示在这里。';

  @override
  String get archived_quick_chats => '已归档的快速聊天';

  @override
  String get artifacts_attachments_and_generated_media => '构件、附件和生成的内容';

  @override
  String get ask_ai_to_find_a_conversation => '让 AI 查找对话';

  @override
  String get assets => '资产';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      '资产需要在 Hermes 网关中建立服务器权威资产索引，然后才能按项目显示。';

  @override
  String get assets_unavailable => '资产不可用';

  @override
  String get attach_image_or_file => '附加图片或文件';

  @override
  String get attachment_drafts => '附件草稿';

  @override
  String attachment_of(Object index, Object total) {
    return '附件 $index / $total';
  }

  @override
  String get auto_device_default => '自动（设备默认）';

  @override
  String get auto_archives_after_72_hours => '72 小时后自动归档';

  @override
  String get automation => '自动化';

  @override
  String get autonomous_agents => '自主智能体';

  @override
  String get legacy_notice_recovery_off => '此聊天已关闭后台恢复';

  @override
  String get background_task_completed => '后台任务完成';

  @override
  String get background_task_completed_description => '后台终端命令已完成。';

  @override
  String get backup_restore => '备份与恢复';

  @override
  String backup_exported(Object destination) {
    return '备份已导出 — $destination';
  }

  @override
  String get base_url => '基础 URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      '二进制预览不可用。请下载文件后打开。';

  @override
  String get branch => '分支';

  @override
  String get branch_chat => '分支聊天';

  @override
  String get branch_created_in_hermes_history => '已在 Hermes 历史记录中创建分支。';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      '通过手机浏览和管理你的 Hermes Agent 会话。连接至运行在本地网络上的 Hermes 仪表盘。';

  @override
  String get browse_server_files => '浏览服务器文件';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      '浏览项目背后的 miniserver 文件夹';

  @override
  String get cancel => '取消';

  @override
  String get cancel_voice_input => '取消语音输入';

  @override
  String cannot_reach(Object host, Object port) {
    return '无法连接至 $host:$port。';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return '无法连接至 $host:$port。请检查主机和端口。';
  }

  @override
  String get change_ai_search_model => '更改 AI 搜索模型';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return '更改 $label 的默认值。在聊天中使用选择器可仅覆盖当前对话。';
  }

  @override
  String get chat_actions => '聊天操作';

  @override
  String get chats => '聊天';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      '此网关中的聊天尚未分组。分组状态将保留在此手机上，直到网关能够托管项目。';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      '此项目中的聊天将在此处显示其状态和最后活动。';

  @override
  String get chats_that_are_not_assigned_to_a_project => '未分配至项目的聊天';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      '你在此项目中发起的聊天将显示在此处，并同步到登录此 Hermes 的所有设备上。';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      '请检查网关是否正在运行且可达，然后重试。';

  @override
  String get check_the_dashboard_connection_and_try_again => '请检查仪表盘连接并重试。';

  @override
  String get check_the_connection_and_try_again => '请检查连接并重试。';

  @override
  String get choose_a_small_model_to_rewrite_queries => '选择一个小模型来重写查询';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      '请在使用 AI 搜索前选择一个 AI 搜索模型。';

  @override
  String get choose_an_active_project_next => '接下来选择一个活动项目';

  @override
  String get choose_files => '选择文件';

  @override
  String get choose_image => '选择图片';

  @override
  String get choose_images => '选择图片';

  @override
  String get choose_its_destination_space => '选择其目标空间';

  @override
  String get clear_search => '清除搜索';

  @override
  String get close => '关闭';

  @override
  String get code_copied => '代码已复制';

  @override
  String approval_code_formatted(String language) {
    return '$language 格式化';
  }

  @override
  String get approval_code_original => '原文';

  @override
  String get approval_code_copy_original => '复制原文';

  @override
  String get approval_code_copied => '已复制';

  @override
  String get approval_code_layout => '代码布局';

  @override
  String get coming_next => '敬请期待';

  @override
  String get command => '命令';

  @override
  String get command_line_chats => '命令行聊天';

  @override
  String get compatibility_mode => '兼容模式';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      '在附加文件前，请先配置有效的 Desktop Gateway URL。';

  @override
  String get confirm_always_allow => '确认始终允许';

  @override
  String get confirm_passphrase => '确认密码短语';

  @override
  String connecting_to(Object baseUrl) {
    return '正在连接至 $baseUrl...';
  }

  @override
  String get connection_issue => '连接问题';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      '连接已切换 — 正在进行的回复将在服务器上继续，并会自动重新附加。';

  @override
  String get connection_appearance_and_device_preferences => '连接、外观和设备偏好设置';

  @override
  String context_tokens(Object effectiveContextLength) {
    return '上下文：$effectiveContextLength Token';
  }

  @override
  String get continue_label => '继续';

  @override
  String get continue_working => '继续工作';

  @override
  String get conversations_in_this_project => '此项目中的对话';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => '复制代码';

  @override
  String get copy_message => '复制消息';

  @override
  String could_not_branch_chat(Object error) {
    return '无法创建聊天分支：$error';
  }

  @override
  String could_not_delete_session(Object error) {
    return '无法删除会话：$error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return '无法拒绝该命令：$error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return '无法加载 AI 搜索模型：$error';
  }

  @override
  String get could_not_load_conversations => '无法加载对话';

  @override
  String get could_not_load_files => '无法加载文件';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return '无法为该配置档案加载模型：$error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return '无法加载更多聊天：$error';
  }

  @override
  String get could_not_open_the_hermes_dashboard => '无法打开 Hermes 仪表盘。';

  @override
  String get could_not_open_this_project => '无法打开此项目';

  @override
  String get could_not_preview_file => '无法预览文件';

  @override
  String get could_not_reach_hermes => '无法连接至 Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return '无法连接/验证位于 $host:$dashboardPort 的仪表盘。请检查端口和凭据。';
  }

  @override
  String get could_not_read_activity => '无法读取活动';

  @override
  String could_not_rename_chat(Object error) {
    return '无法重命名聊天：$error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return '无法发送审批：$error';
  }

  @override
  String get could_not_skip_the_hermes_question => '无法跳过 Hermes 的问题。';

  @override
  String could_not_the_project(Object action, Object error) {
    return '无法 $action 该项目：$error';
  }

  @override
  String get couldn_t_delete_project => '无法删除项目';

  @override
  String couldn_t_load_runs(Object error) {
    return '无法加载运行记录：$error';
  }

  @override
  String get couldn_t_move_conversation => '无法移动对话';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return '无法移动至 $label：$reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files => '无法准备共享文件。';

  @override
  String get couldn_t_promote_conversation => '无法提升会话';

  @override
  String couldn_t_project(Object action) {
    return '无法 $action 项目';
  }

  @override
  String get create => '创建';

  @override
  String get create_a_project => '创建项目';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      '请先创建一个项目，聊天内容即可存放在其中。';

  @override
  String get create_a_space_to_separate_related_conversations =>
      '创建一个空间以区分相关的聊天。';

  @override
  String get create_branch => '创建分支';

  @override
  String get credit_notifications => '额度通知';

  @override
  String get credit_notifications_description => '额度使用已停止或恢复。';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cron 任务';

  @override
  String get cron_job_added => 'Cron 任务已添加';

  @override
  String get cron_job_updated => 'Cron 任务已更新';

  @override
  String get cron_run => 'Cron 运行';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      '跨设备排序与可撤销的批量整理';

  @override
  String get current_profile_default => '当前配置档案默认值';

  @override
  String get custom_proxy_and_dashboard_details => '自定义代理与仪表盘详情';

  @override
  String get dark => '深色';

  @override
  String get dashboard_proxy_settings => '仪表盘 / 代理设置';

  @override
  String get dashboard_password_optional => '仪表盘密码（可选）';

  @override
  String get dashboard_port => '仪表盘端口';

  @override
  String get dashboard_username_optional => '仪表盘用户名（可选）';

  @override
  String get dashboard_behind_proxy => '位于代理后的仪表盘';

  @override
  String get dashboard_path_prefix => '仪表盘路径前缀';

  @override
  String delegated_task(Object goal) {
    return '委派任务：$goal';
  }

  @override
  String get delete => '删除';

  @override
  String delete_2(Object name) {
    return '删除“$name”？';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '从远程 Hermes 历史记录中删除“$title”？此操作不可撤销。';
  }

  @override
  String get delete_cron_job => '删除 Cron 任务';

  @override
  String get delete_connections_that_are_not_in_the_backup => '删除不在备份中的连接。';

  @override
  String delete_failed(Object error) {
    return '删除失败：$error';
  }

  @override
  String get delete_project => '删除项目';

  @override
  String get delete_session => '删除会话？';

  @override
  String delete_3(Object projectName) {
    return '删除 $projectName？';
  }

  @override
  String deleted(Object name) {
    return '已删除“$name”';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      '发送状态不确定；正在恢复且不重新发送……';

  @override
  String get desktop_gateway_url_optional => 'Desktop Gateway URL（可选）';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      '此连接未配置 Desktop Gateway。';

  @override
  String get desktop_app => '桌面应用';

  @override
  String get developer_tool_calls => '开发者工具调用';

  @override
  String get discord_chats => 'Discord 聊天';

  @override
  String get dismiss => '忽略';

  @override
  String get do_not_run_this_command => '请勿运行此命令。';

  @override
  String get documents_archives_audio_video_or_data => '文档、压缩包、音频、视频或数据';

  @override
  String get download => '下载';

  @override
  String download_failed(Object error) {
    return '下载失败：$error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you => 'Hermes 记录的关于你的持久事实';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      '项目内的持久工作内容，已与 Desktop 共享。';

  @override
  String get edit => '编辑';

  @override
  String get edit_connection => '编辑连接';

  @override
  String get edit_cron_job => '编辑 Cron 任务';

  @override
  String get edit_gateway_connection => '编辑网关连接';

  @override
  String get edit_and_resend => '编辑并重发';

  @override
  String get enable_notifications => '启用通知';

  @override
  String get enable_notifications_description => '关闭后将禁用以下所有通知。';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      '允许通过 Desktop 远程网关发送文件附件。';

  @override
  String get enter_a_name => '输入名称';

  @override
  String get enter_a_passphrase => '请输入密码短语。';

  @override
  String get enter_the_passphrase_for_this_backup => '请输入此备份的密码短语。';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      '所有对话均已分配至某个项目。';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      '所有尚未原生支持的功能，均可在已认证的 Web 仪表盘中查看';

  @override
  String get explain_the_attached_content_clearly => '清晰解释附件内容。';

  @override
  String explain_this_content_clearly(Object text) {
    return '清晰解释此内容：\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      '显式选择将调整 Android 无障碍文字大小；选择“系统”则保持不变。';

  @override
  String get export_label => '导出';

  @override
  String get export_share => '导出 / 分享';

  @override
  String get external_api_clients => '外部 API 客户端';

  @override
  String get extra_high => '极高';

  @override
  String get extract_tasks => '提取任务';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      '从附件内容中提取决策、截止日期、负责人以及可执行的操作项。';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return '从以下内容中提取决策、截止日期、负责人以及可执行的操作项：\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return '添加任务失败：$error';
  }

  @override
  String get failed_to_load_cron_jobs => '加载 Cron 任务失败';

  @override
  String get failed_to_load_memory => '加载记忆失败';

  @override
  String get failed_to_load_messages => '加载消息失败';

  @override
  String get failed_to_load_settings => '加载设置失败';

  @override
  String get failed_to_load_skills => '加载技能失败';

  @override
  String failed_to_update_job(Object error) {
    return '更新任务失败：$error';
  }

  @override
  String failed(Object error) {
    return '失败：$error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      '已添加文件附件；文档目录注册正在等待处理。';

  @override
  String get file_reference_added_to_chat => '文件引用已添加至聊天';

  @override
  String get files => '文件';

  @override
  String get fill_from_document => '从文档填充';

  @override
  String get folder_is_empty => '文件夹为空';

  @override
  String get folders => '文件夹';

  @override
  String get full_text => '全文';

  @override
  String get gateway_api_access => '网关 API 访问';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      '网关已连接，但无法访问仪表盘或未能通过身份验证。请检查仪表盘详细信息，或清除它们以跳过。';

  @override
  String get gateway_path_prefix => '网关路径前缀';

  @override
  String get go_to_end => '转到末尾';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Android 版 Hermes Agent';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes 无法接受此回答，请重试。';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes 无法加载你保存的连接';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes 未能接受此响应，请重试。';

  @override
  String get hermes_is_responding => 'Hermes 正在响应…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes 正在等待输入…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes 保持 Android 辅助功能文字缩放处于活动状态。';

  @override
  String get hermes_needs_your_input => 'Hermes 需要你的输入';

  @override
  String get hermes_profile_optional => 'Hermes 配置档案（可选）';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Hermes 配置档案必须是纯粹的档案名称（例如 “sol”），而不能是路径。';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermes 恢复不可用：$error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes 已安全停止恢复。未重新发送任何提示词。';

  @override
  String get hide_passphrase => '隐藏密码短语';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      '首页需要你最近的聊天记录来了解哪些内容值得你关注。请检查网关是否可达，然后重试。';

  @override
  String get host => '主机';

  @override
  String get image_selection_was_interrupted_try_again => '图片选择被中断，请重试。';

  @override
  String get import_label => '导入';

  @override
  String get inbox => '收件箱';

  @override
  String get inbox_is_clear => '收件箱为空';

  @override
  String get input_needed => '需要输入';

  @override
  String get input_needed_description => 'Hermes 提出了问题，或需要密码或密钥。';

  @override
  String get insert_a_remote_file_reference => '插入远程 @file 引用';

  @override
  String get invalid_port_number => '无效的端口号。';

  @override
  String get job_paused => '任务已暂停';

  @override
  String get job_resumed => '任务已恢复';

  @override
  String get job_triggered => '任务已触发';

  @override
  String get label => '标签';

  @override
  String last_activity(Object day, Object month, Object year) {
    return '最后活动于 $year年$month月$day日';
  }

  @override
  String last(Object lastRun) {
    return '最后运行：$lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      '留空则使用默认值（8642；使用 https 时为 443）';

  @override
  String get leave_blank_for_default_9119 => '留空则使用默认值 (9119)';

  @override
  String get light => '浅色';

  @override
  String listening(Object elapsed) {
    return '正在聆听 • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return '正在聆听，已耗时 $elapsed';
  }

  @override
  String get load_more => '加载更多…';

  @override
  String get loading => '正在加载';

  @override
  String get location => '位置';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      '请确保网关 API Server 正在运行\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return '匹配项 $name · $assigned';
  }

  @override
  String get memory => '记忆';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      '记忆条目是 Agent 跨会话记住的事实。\n它们在 ~/.hermes/config.yaml 中进行配置';

  @override
  String get merge => '合并';

  @override
  String get message => '消息';

  @override
  String get message_hermes => '给 Hermes 发消息…';

  @override
  String get composer_tap_to_type => '点按即可输入…';

  @override
  String get message_actions => '消息操作';

  @override
  String get message_copied => '已复制消息';

  @override
  String get migrating => '正在迁移…';

  @override
  String get migration_complete => '迁移完成';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      '迁移失败。本地空间保持不变。';

  @override
  String get migration_incomplete => '迁移未完成';

  @override
  String get migration_preview => '迁移预览';

  @override
  String get model => '模型';

  @override
  String get model_and_thinking_for_this_chat => '此聊天的模型和思考状态';

  @override
  String model_was_not_changed(Object error) {
    return '模型未更改：$error';
  }

  @override
  String get move_attachment_next => '将附件移至下一个';

  @override
  String get move_attachment_previous => '将附件移至上一个';

  @override
  String get move_chat => '移动聊天';

  @override
  String get move_conversation => '移动会话';

  @override
  String get move_to_project => '移动到项目';

  @override
  String get move_to_space => '移动到空间';

  @override
  String get moved_to_a_project => '已移动到项目';

  @override
  String moved_to(Object label) {
    return '已移动到 $label';
  }

  @override
  String get name => '名称';

  @override
  String get name_prompt_and_schedule_are_required => '名称、提示词和计划均为必填项';

  @override
  String get nav_activity => '活动';

  @override
  String get nav_projects => '项目';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Hermes 网关中需要具备支持纠错感知的文件归档契约。';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      '需要可访问的 Hermes 仪表盘。请检查此连接的主机、端口和凭据。';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Hermes 网关中需要具备服务端权威的资产索引。';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Hermes 网关中需要具备持久化的置顶排序、批量变更和撤销契约。';

  @override
  String get needs_you => '需要你';

  @override
  String get new_label => '新';

  @override
  String get new_chat => '新聊天';

  @override
  String get new_chat_2 => '新聊天';

  @override
  String new_chat_3(Object projectName) {
    return '新聊天 · $projectName';
  }

  @override
  String get new_project => '新建项目';

  @override
  String get new_space => '新建空间';

  @override
  String next(Object nextRun) {
    return '下次运行：$nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx 注入认证 — 应用发送干净请求';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      '未找到 TTS 语音。\n请安装 Google Text-to-Speech 并下载语音数据。';

  @override
  String get no_active_projects_on_this_gateway => '此网关上暂无活动项目';

  @override
  String get no_activity_yet => '暂无活动';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      '没有被阻塞、运行中或等待恢复的聊天。准备好后随时可以开始新聊天。';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return '此项目中没有与“$searchQuery”匹配的聊天。';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      '此空间暂无聊天。轻点 + 开始聊天。';

  @override
  String get no_chats_yet => '暂无聊天';

  @override
  String get no_connections => '无连接';

  @override
  String get no_conversation_matches_this_view => '没有与此视图匹配的对话。';

  @override
  String get no_cron_jobs => '暂无 Cron 任务';

  @override
  String get no_folders_yet => '暂无文件夹';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      '在此连接中未找到本地空间，因此项目已是此处的唯一组织方式。';

  @override
  String get no_matches => '无匹配项';

  @override
  String get no_memory_entries => '暂无记忆条目';

  @override
  String get no_message_content_matches => '无匹配的消息内容';

  @override
  String get no_new_messages => '暂无新消息';

  @override
  String get no_projects_yet => '暂无项目';

  @override
  String get no_runs_yet => '暂无运行记录。';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return '没有与此名称匹配的服务端项目 · $assigned';
  }

  @override
  String get no_sessions_yet => '暂无会话';

  @override
  String get no_skills_found => '未找到技能';

  @override
  String get no_spaces_on_this_device => '此设备上无空间';

  @override
  String get no_text_shared => '未共享文本';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      '没有被阻塞、进行中或最近完成的轮次。你开始的工作会显示在这里。';

  @override
  String get no_turn_needs_your_input_or_has_failed => '没有需要你输入或失败的轮次。';

  @override
  String get no_unassigned_chats => '暂无未分配的聊天。';

  @override
  String get nothing_changed_in_the_last_seven_days => '最近七天无更改。';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      '尚未移动任何内容 — 这只是迁移将执行的操作。';

  @override
  String get nothing_here => '这里什么也没有';

  @override
  String get nothing_is_running => '没有正在运行的内容';

  @override
  String get nothing_needs_you => '一切正常，无需处理';

  @override
  String get nothing_to_migrate => '无需迁移';

  @override
  String get notifications => '通知';

  @override
  String get notifications_permission_denied =>
      '系统已阻止通知。请在 Android 设置中允许此应用发送通知。';

  @override
  String get off_no_thinking => '关闭（无思考）';

  @override
  String get offline_showing_the_last_known_activity => '离线 — 显示最后已知的活动。';

  @override
  String get offline_showing_the_last_known_chats => '离线 — 显示最后已知的聊天';

  @override
  String get offline_showing_the_last_known_projects => '离线 — 正在显示最后已知的项目。';

  @override
  String get on_this_device => '此设备上';

  @override
  String get on_device => '端侧';

  @override
  String get open_inbox => '打开收件箱';

  @override
  String open_inbox_2(Object count) {
    return '打开收件箱（$count）';
  }

  @override
  String get open_the_hermes_dashboard => '打开 Hermes 仪表盘';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      '可选。用于“记忆”、“Cron”、“技能”、“设置”标签页。留空则使用默认仪表盘端口（9119）且无需登录。';

  @override
  String get organization => '组织';

  @override
  String get other_answer => '其他回答';

  @override
  String get overview => '概览';

  @override
  String get passphrase => '密码短语';

  @override
  String get password_optional => '密码（可选）';

  @override
  String get phone_or_tablet => '手机或平板电脑';

  @override
  String get pin_batch_and_undo => '置顶、批量操作与撤销';

  @override
  String get plugin_notifications => '插件通知';

  @override
  String get plugin_notifications_description => '应用在后台时，网关发来了通知。';

  @override
  String get port => '端口';

  @override
  String get preparing_attachments => '正在准备附件…';

  @override
  String get preview_truncated => '预览已截断';

  @override
  String get preview_unavailable => '预览不可用';

  @override
  String get profile => '配置档案';

  @override
  String get profile_default_model => '配置档案默认模型';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return '配置档案默认值已设为 $selectedModel。拥有独立模型的聊天将保留该覆盖设置。';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      '当仪表盘服务于多个配置档案时，为此连接的聊天指定配置档案。留空则使用独立的单配置档案仪表盘。';

  @override
  String get project => '项目';

  @override
  String get project_actions => '项目操作';

  @override
  String get project_chat => '项目聊天';

  @override
  String get project_chats_unavailable => '项目聊天不可用';

  @override
  String get projects => '项目';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      '项目将相关的聊天、文件和活动进行分组，并与你电脑上的 Hermes 保持同步。';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      '项目需要 Desktop Gateway 连接。请将 Desktop Gateway URL 添加到此连接，以便跨设备管理聊天。';

  @override
  String get projects_unavailable => '项目不可用';

  @override
  String get projects_activity_new_navigation => '项目、活动 — 新导航';

  @override
  String get promote_to_project => '提升为项目';

  @override
  String get prompt => '提示词';

  @override
  String get protect_this_backup => '保护此备份';

  @override
  String get provider => '提供方';

  @override
  String get proxy_injects_auth_app_sends_clean_requests => '代理注入认证信息；应用发送纯净请求';

  @override
  String get quick_chat => '快速聊天';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      '快速聊天将在保留期过后显示在此处。';

  @override
  String get read_aloud => '朗读';

  @override
  String get read_aloud_is_unavailable_on_this_device => '此设备不支持朗读功能';

  @override
  String get reading_response_aloud => '正在朗读回复';

  @override
  String get ready_to_upload => '准备上传';

  @override
  String get reasoning => '推理';

  @override
  String get recently_completed => '最近完成';

  @override
  String get recently_active => '最近活跃';

  @override
  String get recovering_hermes => '正在恢复 Hermes…';

  @override
  String get refresh => '刷新';

  @override
  String get regenerate_response => '重新生成回复';

  @override
  String get remove_attachment => '移除附件';

  @override
  String get rename => '重命名';

  @override
  String get rename_chat => '重命名聊天';

  @override
  String get rename_project => '重命名项目';

  @override
  String get rename_space => '重命名空间';

  @override
  String rename_2(Object projectName) {
    return '重命名 $projectName';
  }

  @override
  String rename_3(Object name) {
    return '重命名 $name';
  }

  @override
  String get replace => '替换';

  @override
  String get repositories => '代码库';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      '研究附件内容，核实重要主张并引用来源。';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return '研究此内容，核实重要主张并引用来源：\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return '重置失败：$retryError。安全存储可能需要重新安装。';
  }

  @override
  String get reset_saved_connections => '重置已保存的连接';

  @override
  String get responding => '正在响应…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return '响应已在本地关闭；网关停止失败：$error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      '响应已在本地关闭；未找到活动的网关轮次。';

  @override
  String get response_complete => '响应完成';

  @override
  String get response_complete_description => '应用在后台时，一轮对话已完成。';

  @override
  String get response_ready => '回复就绪';

  @override
  String get response_stopped => '回复已停止。';

  @override
  String get restore => '恢复';

  @override
  String get restore_configuration => '恢复配置';

  @override
  String get restore_project => '恢复项目';

  @override
  String get retry => '重试';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return '$name 重试失败。草稿和提示词已保留。';
  }

  @override
  String get retry_upload => '重试上传';

  @override
  String retrying(Object name) {
    return '正在重试 $name…';
  }

  @override
  String get review_local_spaces => '检查本地空间';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      '查看或提升超出保留期限的快速聊天';

  @override
  String get review_the_attached_content => '查看附件内容。';

  @override
  String get run_only_this_command => '仅运行此命令。';

  @override
  String get running_now => '正在运行';

  @override
  String get save => '保存';

  @override
  String get save_changes => '保存更改';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      '在 Hermes 配置中保存永久规则。';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      '将附件内容中的持久事实保存到记忆中，然后确认保留的内容。';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return '将此内容中的持久事实保存到记忆中，然后确认保留的内容：\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      '将连接与设置保存到加密文件中，以便在重新安装或在其他设备上时恢复它们。';

  @override
  String save_2(Object filename) {
    return '保存 $filename';
  }

  @override
  String get schedule => '计划';

  @override
  String get scheduled_jobs_and_their_last_runs => '计划任务及其最近运行情况';

  @override
  String get scheduled_tasks => '计划任务';

  @override
  String get script_only_no_agent => '仅脚本（无 Agent）';

  @override
  String get scroll_horizontally => '水平滚动';

  @override
  String get search_all_chats => '搜索所有聊天';

  @override
  String get search_all_message_content => '搜索所有消息内容';

  @override
  String get search_chats => '搜索聊天';

  @override
  String get search_conversations => '搜索对话';

  @override
  String get search_loaded_chats => '搜索已加载的聊天';

  @override
  String get search_mode => '搜索模式';

  @override
  String get select_one_option_or_enter_another_answer => '选择一个选项，或输入其他答案。';

  @override
  String get select_one_or_more_options_then_continue => '选择一个或多个选项，然后继续。';

  @override
  String get select_text => '选择文本';

  @override
  String get send => '发送';

  @override
  String send_failed(Object error) {
    return '发送失败：$error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm => '已发送 — 正在等待 Hermes 确认。';

  @override
  String get sent_hermes_is_still_working => '已发送 — Hermes 仍在处理。完成后回复会显示在这里。';

  @override
  String get send_message => '发送消息';

  @override
  String get send_test_notification => '发送测试通知';

  @override
  String get session_sources => '会话来源';

  @override
  String get session_deleted_from_remote_hermes => '已从远程 Hermes 中删除会话。';

  @override
  String session_search_failed(Object error) {
    return '会话搜索失败：$error';
  }

  @override
  String get set_profile_default => '设为默认配置档案';

  @override
  String get settings => '设置';

  @override
  String get share_to_hermes => '分享到 Hermes';

  @override
  String get show_passphrase => '显示密码短语';

  @override
  String get show_message_metadata_description => '用于调试：显示每条消息存储的字段';

  @override
  String get signal_messages => 'Signal 消息';

  @override
  String get skills => '技能';

  @override
  String skills_2(Object count) {
    return '技能（$count）';
  }

  @override
  String get skills_and_tools => '技能与工具';

  @override
  String get skip => '跳过';

  @override
  String get slack_chats => 'Slack 聊天';

  @override
  String source(Object source) {
    return '来源：$source';
  }

  @override
  String get space_actions => '空间操作';

  @override
  String get spaces => '空间';

  @override
  String get speak_to_hermes => '对 Hermes 说话';

  @override
  String get speech_recognition_is_unavailable => '语音识别不可用';

  @override
  String get spoken_replies => '语音回复';

  @override
  String get spoken_replies_off => '语音回复已关闭';

  @override
  String get spoken_replies_on => '语音回复已开启';

  @override
  String get stalled_no_update_from_hermes => '已停滞 — 未收到来自 Hermes 的更新';

  @override
  String get start_something_new => '开启新任务';

  @override
  String get start_voice_input => '开始语音输入';

  @override
  String get starting_hermes => '正在启动 Hermes…';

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
    return '修订版 $n';
  }

  @override
  String get design_artifact_superseded => '已被取代';

  @override
  String get design_artifact_latest => '最新';

  @override
  String get design_artifact_current => '当前显示';

  @override
  String get design_artifact_revisions => '修订版';

  @override
  String get design_artifact_open_full_view => '在完整视图中打开';

  @override
  String design_artifact_based_on(int n) {
    return '基于修订版 $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title，修订版 $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title，修订版 $n，已被取代';
  }

  @override
  String get full_view_reply => '回复';

  @override
  String get still_loading_your_projects => '正在加载你的项目。';

  @override
  String get stop => '停止';

  @override
  String get stop_response => '停止响应';

  @override
  String get stop_voice_input => '停止语音输入';

  @override
  String get submitted_waiting_for_hermes => '已提交，等待 Hermes 响应';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      '建议项目并从你的更正中学习';

  @override
  String get summarize_the_attached_content => '总结附件内容。';

  @override
  String summarize_this_content(Object text) {
    return '总结此内容：\n\n$text';
  }

  @override
  String get switch_profile => '切换配置档案';

  @override
  String get system => '系统';

  @override
  String get take_photo => '拍照';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      '点击 + 添加远程 Hermes 网关\n(API Server，端口 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat => '点击 + 按钮开始新的聊天';

  @override
  String get telegram_messages => 'Telegram 消息';

  @override
  String get terminal_sessions => '终端会话';

  @override
  String get test_notification_body => '如果你能看到这条通知，说明通知功能正常。';

  @override
  String get test_notification_sent => '已发送测试通知。';

  @override
  String get test_notification_title => 'Hermes 通知测试';

  @override
  String get test_notification_unsupported => '无法发送通知——请检查系统是否允许通知。';

  @override
  String get text_size => '文字大小';

  @override
  String get text_size_preview => '文字大小预览';

  @override
  String text_size_2(Object label) {
    return '文字大小：$label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely => '无法安全存储 API 密钥。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      '该项目将移至“已归档”。其聊天和文件将保持完整，你可以随时恢复它。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      '该项目将移至“已归档”。其聊天和文件将保持完整，你可以稍后恢复它。';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      '当前配置档案未返回任何可选模型。';

  @override
  String get the_backup_could_not_be_exported => '无法导出备份。';

  @override
  String get the_backup_could_not_be_restored => '无法恢复备份。';

  @override
  String get the_connection_could_not_be_deleted_safely => '无法安全删除连接。';

  @override
  String get the_connection_could_not_be_stored_securely => '无法安全存储连接。';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      '无法安全存储仪表盘凭据。';

  @override
  String get the_detached_reply_failed => '已分离的回复失败。';

  @override
  String the_detached_reply_failed_2(Object error) {
    return '已分离的回复失败：$error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      '该文件包含你的 API 密钥和仪表盘密码，因此已加密。没有此密码短语，备份将无法恢复。';

  @override
  String get the_last_turn_failed => '上一轮对话失败';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return '本地连接存储似乎已损坏 ($errorType)。你可以重置已保存的连接并重新开始。网关上的聊天记录不受影响。';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      '该模型仅将你的问题重写为简短的全文查询。Hermes 使用已在主机上配置的提供方凭据。';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      '服务器尚未报告此项目的文件夹。全局文件仍可在“更多”中查看。';

  @override
  String get the_turn_failed => '本轮对话失败';

  @override
  String get the_two_passphrases_do_not_match => '两次输入的密码短语不匹配。';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      '该值将直接发送至当前活动的 Hermes 网关，不会被此 Android 应用保存。';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      '此服务器文件夹中没有可见文件。';

  @override
  String get thinking_effort => '思考强度';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      '此 Hermes 网关尚不支持打开项目。请更新服务器上的 Hermes 以在手机上浏览项目。';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      '此 Hermes 网关版本旧于服务端项目功能，因此聊天仅在此设备上分组。请更新 Hermes 以在多台设备间共享相同项目。';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      '此项目需要先添加文件夹才能在其中开始聊天。添加文件夹后请重试。';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      '此聊天在 Desktop 会话中暂无可用消息。';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      '这将在 Hermes 中创建永久规则。确认前请仔细检查完整命令。';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      '此网关尚不支持托管项目。请更新网关以在各设备间整理聊天。';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      '这将永久删除该项目。聊天记录不会被删除；它们将返回至未分配状态。';

  @override
  String get legacy_notice_live_only => '回复不会在后台继续';

  @override
  String get this_week => '本周';

  @override
  String get titles_previews_and_models => '标题、预览与模型';

  @override
  String get trigger_now => '立即触发';

  @override
  String get turn_completed => '本轮对话已完成';

  @override
  String get turn_failed => '对话失败';

  @override
  String get turn_failed_description => '后台对话以错误结束。';

  @override
  String get turn_recovery_failed => '对话恢复失败';

  @override
  String get unable_to_prepare_this_file_try_another_one => '无法准备此文件，请尝试其他文件。';

  @override
  String get unable_to_prepare_this_image_try_another_one => '无法准备此图片，请尝试其他图片。';

  @override
  String unable_to_prepare(Object name) {
    return '无法准备 $name。';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      '无法读取所选图片，已保留当前选择。';

  @override
  String get unassigned => '未分配';

  @override
  String get unassigned_chats => '未分配的聊天';

  @override
  String get untitled_chat => '未命名聊天';

  @override
  String get untitled_session => '未命名会话';

  @override
  String get update_api_key => '更新 API 密钥';

  @override
  String get upload_failed => '上传失败';

  @override
  String get upload_failed_tap_retry => '上传失败 • 点击重试';

  @override
  String uploading(Object index, Object name, Object total) {
    return '正在上传 $index/$total：$name';
  }

  @override
  String get use_as_is => '直接使用';

  @override
  String get use_at_least_8_characters => '请使用至少 8 个字符。';

  @override
  String get use_for_cron_jobs_backed_by_scripts => '用于由脚本支持的 Cron 任务。';

  @override
  String get use_on_device => '使用设备端';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      '使用附件内容识别并填写相关文档或表单字段。提交任何内容前请先询问。';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return '使用此内容识别并填写相关文档或表单字段。提交任何内容前请先询问：\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      '用于托管路径前缀以及“设置”、“记忆”、“技能”和“Cron”标签页。若需开放仪表盘，可将用户名/密码留空；若反向代理已注入仪表盘认证，请启用代理模式。';

  @override
  String get username_optional => '用户名（可选）';

  @override
  String using(Object displayName) {
    return '正在使用 $displayName…';
  }

  @override
  String get show_message_metadata => '显示消息元数据';

  @override
  String get voice => '语音';

  @override
  String voice_setup_failed(Object error) {
    return '语音设置失败：$error';
  }

  @override
  String get waiting_for_your_input => '等待你的输入';

  @override
  String get what_hermes_knows_how_to_do => 'Hermes 能够做的事情';

  @override
  String get what_should_the_agent_do => '要让 Agent 做什么？';

  @override
  String get whatsapp_messages => 'WhatsApp 消息';

  @override
  String get which_project => '哪个项目？';

  @override
  String get workspace => '工作区';

  @override
  String get wrap_lines => '自动换行';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return '最多可附加 $maxRemoteAttachmentDrafts 个项目。';
  }

  @override
  String get your_answer => '你的回答';

  @override
  String get e_g_dashboard => '例如 /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      '例如 /dashboard（/api/ 之前的代理路径）';

  @override
  String get e_g_profile_peter => '例如 /profile/peter';

  @override
  String get e_g_sol => '例如 sol';

  @override
  String get e_g_0_9_or_every_2h => '例如 0 9 * * * 或 every 2h';

  @override
  String get e_g_daily_backup => '例如每日备份';

  @override
  String downloaded(Object filename) {
    return '已下载 $filename';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50、100.x.y.z 或 hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      '例如 /profile/peter（/api/ 和 /v1/ 之前的代理路径）';

  @override
  String and_more(Object count) {
    return '以及另外 $count 个';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个聊天',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · 仅在此设备上';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个空间',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => '无需创建新项目';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个项目待创建',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '已迁移 $linkedSessions 个聊天 · 已创建 $createdProjects 个项目';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions 个聊天保留在本地空间中，可安全重试。';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • 推荐：小巧且经济';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count 条消息 • $model • $time';
  }

  @override
  String get this_chat => '此聊天';

  @override
  String get profile_default => '配置档案默认值';

  @override
  String minutes_ago(Object count) {
    return '$count 分钟前';
  }

  @override
  String hours_ago(Object count) {
    return '$count 小时前';
  }

  @override
  String days_ago(Object count) {
    return '$count 天前';
  }

  @override
  String get now_label => '刚刚';

  @override
  String get latest_label => '最新';

  @override
  String get new_activity_label => '新动态';

  @override
  String new_count_indicator(Object count) {
    return '$count 条新消息';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条新消息',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '已完成 $count 个委派任务';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count 个委派任务进行中';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## 你';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => '操作';

  @override
  String get destination_label => '目标';

  @override
  String get preview_label => '预览';

  @override
  String get share_action_summarize => '总结';

  @override
  String get share_action_explain => '解释';

  @override
  String get share_action_research => '研究';

  @override
  String get share_action_remember => '记住';

  @override
  String get text_size_small => '小';

  @override
  String get text_size_default => '默认';

  @override
  String get text_size_large => '大';

  @override
  String get text_size_extra_large => '特大';

  @override
  String get text_size_use_system_description => '完全使用 Android 辅助功能文字大小。';

  @override
  String text_size_percent_description(Object percent) {
    return 'Android 文字大小的 $percent%。';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '已跳过 $count 个文件：超出限制、大小超限、无法读取或文件名包含敏感信息。';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort 现仅应用于此聊天。';
  }

  @override
  String get reasoning_minimal => '极简';

  @override
  String get reasoning_low => '低';

  @override
  String get reasoning_medium => '中';

  @override
  String get reasoning_high => '高';

  @override
  String get reasoning_max => '最大';

  @override
  String get reasoning_ultra => '极致';

  @override
  String get status_running => '运行中';

  @override
  String get status_failed => '已失败';

  @override
  String get status_done => '完成';

  @override
  String get status_idle => '空闲';

  @override
  String get upload_status_uploading => '正在上传';

  @override
  String get upload_status_uploaded => '已上传';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个附件',
    );
    return '$_temp0';
  }

  @override
  String get action_create => '创建';

  @override
  String get action_rename => '重命名';

  @override
  String get action_archive => '归档';

  @override
  String get action_restore => '恢复';

  @override
  String get action_delete => '删除';

  @override
  String get migrate => '迁移';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已分配聊天',
    );
    return '$_temp0';
  }

  @override
  String get date_today => '今天';

  @override
  String get date_yesterday => '昨天';

  @override
  String get date_earlier => '更早';

  @override
  String get nav_home => '主页';

  @override
  String get nav_more => '更多';

  @override
  String get status_completed => '已完成';

  @override
  String get filter_all => '全部';

  @override
  String get filter_recent => '最近';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  密钥：$status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \n通过 `$provider`';
  }

  @override
  String get deny => '拒绝';

  @override
  String get connect => '连接';

  @override
  String get appearance => '外观';

  @override
  String get connection_section => '连接';

  @override
  String get about => '关于';

  @override
  String version_label(Object version) {
    return '版本 $version';
  }

  @override
  String get matched => '已匹配';

  @override
  String get search => '搜索';

  @override
  String get on => '开';

  @override
  String get off => '关';

  @override
  String get reasoning_off => '关';

  @override
  String get hermes_response_ready => 'Hermes 回复已就绪';

  @override
  String get admin_password_needed => '需要管理员密码';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes 需要 sudo 密码来执行挂起的终端命令。';

  @override
  String get sudo_password => 'sudo 密码';

  @override
  String get secret_needed => '需要密钥';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes 需要为待处理的技能提供一个密钥。';

  @override
  String get secret_value => '密钥值';

  @override
  String get attached_file => '已附加文件';

  @override
  String get pin_on_this_device => '在此设备上置顶';

  @override
  String get unpin_on_this_device => '在此设备上取消置顶';

  @override
  String get pinned_on_this_device => '在此设备上置顶的聊天';

  @override
  String get could_not_save_chat_pin => '无法在此设备上保存聊天置顶';

  @override
  String get update_available => '有可用更新';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'GitHub 上已有更新的 Hermes Android 版本。';

  @override
  String get release_notes => '发行说明';

  @override
  String get view_release => '查看发行版';

  @override
  String get skip_this_version => '跳过此版本';

  @override
  String get later => '稍后';

  @override
  String get check_for_updates => '检查更新';

  @override
  String get check_for_updates_on_launch => '启动时检查更新';

  @override
  String get you_re_on_the_latest_version => '已是最新版本。';

  @override
  String get couldn_t_check_for_updates => '无法检查更新。';

  @override
  String get chat_density => '聊天密度';

  @override
  String chat_density_2(Object label) {
    return '聊天密度：$label';
  }

  @override
  String get chat_density_comfortable => '舒适';

  @override
  String get chat_density_compact => '紧凑';

  @override
  String get chat_density_comfortable_description => '每条消息上方带有发送者标签的更宽松气泡。';

  @override
  String get chat_density_compact_description => '更紧凑的无标签气泡，屏幕上可以显示更多消息。';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      '紧凑模式会去掉 You 和 Hermes 标签，并缩小气泡内边距、间距和两侧边距。';

  @override
  String get material_you_fork_build => 'Material You 分支版';

  @override
  String get fork_repository_on_github => 'GitHub 上的分支';

  @override
  String get upstream_project => '上游项目';

  @override
  String get color_label => '颜色';

  @override
  String get color_wallpaper => '壁纸';

  @override
  String get color_hermes_gold => 'Hermes 金';

  @override
  String get color_blue => '蓝色';

  @override
  String get color_green => '绿色';

  @override
  String get color_purple => '紫色';

  @override
  String get color_pink => '粉色';

  @override
  String get color_wallpaper_description => '与壁纸一致';

  @override
  String get color_wallpaper_unavailable => '壁纸取色需要 Android 12 或更高版本';

  @override
  String get pure_black => '纯黑';

  @override
  String get pure_black_description => '深色主题使用黑色背景';

  @override
  String search_connection(String label) {
    return '搜索 $label';
  }

  @override
  String get more_approval_options => '更多允许方式';

  @override
  String get appearance_summary => '主题、颜色、文字大小和聊天密度';

  @override
  String get theme_label => '主题';

  @override
  String get text_and_chats => '文字和聊天';

  @override
  String get appearance_preview_question => '回复会是什么样子？';

  @override
  String get appearance_preview_answer => '就像这样——你的颜色，你的文字大小。';

  @override
  String get chat_icons => '聊天图标';

  @override
  String get chat_icons_letter => '字母';

  @override
  String get chat_icons_on_device => '设备上';

  @override
  String get chat_icons_by_hermes => '由 Hermes 选择';

  @override
  String get chat_icons_letter_blurb => '使用聊天标题的首字母，所有聊天使用同一形状。';

  @override
  String get chat_icons_on_device_blurb => '在本机根据聊天标题匹配图标。即时且私密，但只认识常见话题。';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes 读取每个聊天标题，从 Material 图标中选择一个。在 Hermes 回复前，新聊天显示设备上匹配的图标。';

  @override
  String get chat_icons_mixed_shapes => '多种形状';

  @override
  String get chat_icons_mixed_shapes_description => '每个聊天保留一个随机选择的形状';

  @override
  String get chat_icons_relabel => '重新标记所有聊天';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return 'Hermes 已标记 $labelled 个 · $waiting 个等待中';
  }

  @override
  String chat_icons_privacy(String connection) {
    return '只会把聊天标题分批发送到 $connection 上的一个隐藏聊天，并使用此配置文件的默认模型。';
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
  String get activity_thinking => '思考中';

  @override
  String activity_failed_label(String summary) {
    return '失败：$summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return '已停止：$summary';
  }

  @override
  String get activity_state_running => '运行中';

  @override
  String get activity_state_completed => '已完成';

  @override
  String get activity_state_failed => '失败';

  @override
  String get activity_show_details => '显示详情';

  @override
  String get improvement_label => '改进：';

  @override
  String get activity_hide_details => '隐藏详情';

  @override
  String activity_completed_in(String duration) {
    return '用时 $duration 完成';
  }

  @override
  String activity_failed_after(String duration) {
    return '$duration 后失败';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return '已工作 $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已执行 $count 个步骤',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个失败',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => '显示步骤';

  @override
  String get turn_fold_hide_steps => '隐藏步骤';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours小时$minutes分';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes分$seconds秒';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds秒';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已运行 $count 条命令',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已读取 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已编辑 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已执行 $count 次搜索',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已使用 $tool $count 次',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => '命令执行';

  @override
  String get activity_sheet_arguments => '参数';

  @override
  String get activity_sheet_output => '输出';

  @override
  String get activity_sheet_output_truncated => '输出已截断';

  @override
  String get activity_sheet_details => '详情';

  @override
  String get thread_state_running => '运行中';

  @override
  String get thread_state_needs_you => '需要你处理';

  @override
  String get thread_state_done => '已完成';

  @override
  String get thread_state_failed => '失败';

  @override
  String get thread_state_stopped => '已停止';

  @override
  String get thread_state_queued => '排队中';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => '线程';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => '运行中';

  @override
  String get kanban_status_queued => '排队中';

  @override
  String get kanban_status_blocked => '已阻塞';

  @override
  String get kanban_status_review => '审核中';

  @override
  String get kanban_status_done => '已完成';

  @override
  String get kanban_read_only => '此处只读 · 无法引导或停止';

  @override
  String get kanban_latest_update => '最新进展';

  @override
  String get kanban_why_blocked => '阻塞原因';

  @override
  String get kanban_run_transcript => '运行记录';

  @override
  String get kanban_run_history => '运行历史';

  @override
  String kanban_run_label(int number, String status) {
    return '第 $number 次运行 · $status';
  }

  @override
  String get kanban_run_interrupted => '已中断';

  @override
  String get kanban_run_failed => '失败';

  @override
  String get kanban_run_timed_out => '超时';

  @override
  String get kanban_run_released => '已退回队列';

  @override
  String get kanban_run_unknown => '状态未知';

  @override
  String get kanban_no_run_yet => '尚未运行';

  @override
  String get kanban_no_run_yet_body => '任务正在排队。工作进程启动后，活动会显示在这里。';

  @override
  String get kanban_no_transcript => '此次运行没有可用记录。';

  @override
  String get kanban_transcript_failed => '无法加载记录。';

  @override
  String get threads_all => '全部';

  @override
  String get threads_paused_chip => '已暂停';

  @override
  String get threads_title => '线程';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '已使用 $used/$limit 个槽位';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个活动线程',
      zero: '没有运行中的线程',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => '较早的线程';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此对话中已完成 $count 个',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => '停止线程';

  @override
  String get threads_stop_all => '全部停止';

  @override
  String get threads_stop_all_title => '停止所有线程？';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这会中断此对话中正在运行的 $count 个线程。',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => '暂停新线程';

  @override
  String get threads_resume_new => '恢复新线程';

  @override
  String get threads_pause_gateway_wide => '暂停此网关上所有对话的新线程。正在运行的线程会继续。';

  @override
  String get threads_paused_gateway_wide => '此网关上所有对话的新线程均已暂停。';

  @override
  String threads_action_failed(String error) {
    return '无法连接网关：$error';
  }

  @override
  String get threads_already_finished => '该线程已经结束。';

  @override
  String thread_of_chat(String chat) {
    return '$chat 的线程';
  }

  @override
  String get thread_live => '实时';

  @override
  String get thread_task_title => '协调者交给的任务';

  @override
  String get thread_history_unavailable => '无法加载已保存的记录。';

  @override
  String get thread_history_partial => '更早的步骤不可用。';

  @override
  String get thread_live_tail_truncated => '正在显示最近的活动。更早的步骤会在线程结束后显示。';

  @override
  String get thread_no_activity_yet => '此线程暂无内容。';

  @override
  String get thread_live_unavailable => '此线程的实时进度目前不可用。完整记录会在线程结束后显示。';

  @override
  String get thread_live_failed => '无法加载实时进度。将自动重试。';

  @override
  String get thread_queued_waiting => '正在等待空闲槽位';

  @override
  String thread_queue_position(int position) {
    return '排在第 $position 位';
  }

  @override
  String get thread_steer_hint => '引导此线程…';

  @override
  String get thread_steer_send => '引导';

  @override
  String get thread_steer_sent => '引导已排队，将在线程的下一步生效。';

  @override
  String get thread_steer_acknowledged => '线程已收到你的引导。';

  @override
  String get thread_steer_did_not_land => '线程在引导送达前已结束。文字已保留，你可以把它作为后续请求发送。';

  @override
  String get thread_steer_unsupported => '此线程不接受引导。';

  @override
  String get thread_steer_unavailable_gateway => '此网关无法引导线程。';

  @override
  String thread_steer_failed(String error) {
    return '无法发送引导：$error';
  }

  @override
  String get thread_follow_up_hint => '发送后续请求…';

  @override
  String get thread_follow_up_send => '继续线程';

  @override
  String get thread_continue_queued => '后续请求已排队，有空闲槽位时开始。';

  @override
  String get thread_continue_started => '线程已重新运行。';

  @override
  String thread_continue_rejected(String reason) {
    return '网关拒绝了后续请求：$reason';
  }

  @override
  String thread_continue_failed(String error) {
    return '无法发送后续请求：$error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已启动 $count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · 已完成';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · 失败';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · 已停止';
  }

  @override
  String get thread_report_no_summary => '线程没有返回摘要。';

  @override
  String get thread_report_show_full => '显示完整报告';

  @override
  String get thread_report_show_less => '收起';

  @override
  String get thread_open => '打开线程';

  @override
  String thread_continue_dialog_title(String goal) {
    return '继续 $goal';
  }

  @override
  String get thread_continue_dialog_hint => '接下来要它做什么？';

  @override
  String thread_update_title(String goal) {
    return '$goal · 进展';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal 提问';
  }

  @override
  String thread_updates_merged(int count) {
    return '已合并 $count 条进展';
  }

  @override
  String get thread_reply => '回复';

  @override
  String get thread_let_coordinator_decide => '交给协调者决定';

  @override
  String thread_reply_dialog_title(String goal) {
    return '回复 $goal';
  }

  @override
  String get thread_reply_hint => '你的回答';

  @override
  String thread_question_answered_by_you(String answer) {
    return '你的回答：$answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return '协调者的回答：$answer';
  }

  @override
  String get thread_question_answered => '已回答。';

  @override
  String get thread_question_answered_coordinator_plain => '协调者已回答。';

  @override
  String get thread_question_deciding => '已请协调者决定…';

  @override
  String get thread_question_expired => '未获回答已过期。线程已继续执行。';

  @override
  String get thread_question_cancelled => '线程已不再等待。';

  @override
  String get thread_question_closed => '已不再等待回答。';

  @override
  String thread_reply_failed(String error) {
    return '无法发送回复：$error';
  }

  @override
  String get coordinator_mode => '协调者模式';

  @override
  String get coordinator_mode_subtitle => '把耗时的工作交给线程';

  @override
  String get coordinator_mode_unavailable => '需要更新网关';

  @override
  String get coordinator_default_new_chats => '新对话使用协调者模式';

  @override
  String get coordinator_default_new_chats_subtitle => '主对话会把较长的工作交给后台线程。';

  @override
  String coordinator_mode_failed(String error) {
    return '无法更改协调者模式：$error';
  }

  @override
  String approval_from_thread(String goal) {
    return '来自线程：$goal';
  }

  @override
  String get thread_notification_finished_title => '线程已完成';

  @override
  String get thread_notification_failed_title => '线程失败';

  @override
  String get thread_notification_question_title => '有线程需要你处理';

  @override
  String get thread_notification_private_finished => '有线程已结束。';

  @override
  String get thread_notification_private_attention => '有线程需要你关注。';

  @override
  String get notification_hide_content => '隐藏通知内容';

  @override
  String get notification_hide_content_subtitle => '线程通知只提示线程已结束或需要关注。';

  @override
  String get surfaces_setting_title => '允许 Hermes 显示交互式卡片';

  @override
  String get surfaces_setting_subtitle => '回答可以以带控件的卡片形式出现。从下次连接起生效。';

  @override
  String get surface_untitled => '卡片';

  @override
  String get surface_status_streaming => 'Hermes 正在绘制此卡片…';

  @override
  String get surface_stream_drawing => '正在绘制…';

  @override
  String get surface_stream_drawing_controls => '正在绘制… 卡片完成后按钮即可使用';

  @override
  String get surface_stream_arriving => '卡片即将到达';

  @override
  String surface_stream_ready(Object title) {
    return '$title，卡片已就绪';
  }

  @override
  String get surface_stream_failed => '无法完成此卡片。';

  @override
  String get surface_status_waiting => 'Hermes 正在等待你的回答';

  @override
  String get surface_status_answered => '已回答';

  @override
  String get surface_status_loading => '正在加载卡片…';

  @override
  String get surface_note_unsupported => '显示文本：此应用还无法绘制这张卡片。';

  @override
  String get text_only_turn_mark => '由本地模型回答，仅文本';

  @override
  String get surface_note_failed => '显示文本：无法绘制这张卡片。';

  @override
  String get surface_note_removed => '此卡片已移除。';

  @override
  String get surface_note_error => 'Hermes 未能完成这张卡片。';

  @override
  String get surface_note_unavailable => '显示文本：无法加载卡片。';

  @override
  String get surface_action_failed => '未能发送，请重试。';

  @override
  String get surface_action_busy => 'Hermes 正忙，请稍后重试。';

  @override
  String get surface_action_stale => '此卡片已更改，正在显示最新版本。';

  @override
  String get surface_action_closed => '此卡片不再接受操作。';

  @override
  String get surface_action_sent => '已发送给 Hermes';

  @override
  String get surface_local_change_not_kept => '您之前的更改未保留，此卡片在此期间已更新。';

  @override
  String get artifact_poster_capture_failed => '无法为此页面生成预览。';

  @override
  String get surface_a11y_status_ok => '正常';

  @override
  String get surface_a11y_status_warning => '警告';

  @override
  String get surface_a11y_status_error => '错误';

  @override
  String get surface_a11y_status_info => '信息';

  @override
  String get surface_a11y_status_pending => '待处理';

  @override
  String get surface_a11y_status_running => '进行中';

  @override
  String get surface_a11y_trend_up => '上升';

  @override
  String get surface_a11y_trend_down => '下降';

  @override
  String get surface_a11y_trend_flat => '无变化';

  @override
  String get surface_a11y_progress_unknown => '进行中';

  @override
  String get surface_expand => '展开';

  @override
  String get canvas_empty => '此画布为空。打开它开始绘制。';

  @override
  String canvas_elements_count(Object count) {
    return '元素：$count';
  }

  @override
  String canvas_edges_count(Object count) {
    return '连线：$count';
  }

  @override
  String canvas_edited(Object time) {
    return '编辑于 $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return '此预览中未显示：$count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return '画布预览。$summary';
  }

  @override
  String get canvas_card_stale => '已过期';

  @override
  String canvas_card_stale_since(Object time) {
    return '已过期 · 上次读取 $time';
  }

  @override
  String get canvas_card_never_read => '已过期 · 从未读取';

  @override
  String get canvas_status_running => '运行中';

  @override
  String get canvas_status_waiting => '等待中';

  @override
  String get canvas_status_done => '已完成';

  @override
  String get canvas_status_failed => '失败';

  @override
  String get canvas_status_open => '打开';

  @override
  String get canvas_status_closed => '已关闭';

  @override
  String get canvas_status_unknown => '未知';

  @override
  String get canvas_mode_edit => '编辑中';

  @override
  String get canvas_mode_read => '只读';

  @override
  String get canvas_read_unsupported => '此网关无法保存画布编辑。';

  @override
  String get canvas_read_closed => '此画布已关闭。';

  @override
  String get canvas_read_offline => '已离线。重新连接后可继续编辑。';

  @override
  String get canvas_offline_queued => '已离线。重新连接后将保存你的编辑。';

  @override
  String get canvas_note_edits_lost => '部分编辑未能保存。正在显示已保存的画布。';

  @override
  String get canvas_note_refused => '该编辑被拒绝。正在显示已保存的画布。';

  @override
  String canvas_note_limit(Object limit) {
    return '该编辑超出画布限制：$limit。';
  }

  @override
  String get canvas_note_action_unavailable => '此网关尚不支持从画布执行该操作。';

  @override
  String get canvas_note_ref_unavailable => '无法打开。';

  @override
  String get canvas_note_export_failed => '无法导出画布。';

  @override
  String get canvas_note_image_failed => '无法添加该图片。';

  @override
  String get canvas_note_dismiss => '关闭';

  @override
  String get canvas_share => '以图片分享';

  @override
  String get canvas_add_image => '添加图片';

  @override
  String get canvas_unavailable => '此设备无法显示画布。';

  @override
  String get mock_studio_unavailable => '此设备无法显示 Studio。下方是模型稿的说明。';

  @override
  String canvas_selection_chip(Object label) {
    return '关于：$label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return '关于：$label，+$count';
  }

  @override
  String get canvas_selection_clear => '清除画布选择';

  @override
  String get canvas_selection_not_sent => '此网关尚不能接收画布选择。你的消息将不带选择发送。';

  @override
  String canvas_ref_last_read(Object time) {
    return '上次读取 $time';
  }

  @override
  String get canvas_ref_thread => '线程';

  @override
  String get canvas_ref_bead => '任务';

  @override
  String get canvas_ref_session => '聊天';

  @override
  String get canvas_ref_artifact => '文件';

  @override
  String get canvas_ref_close => '关闭';

  @override
  String get workspace_close => '关闭工作区';

  @override
  String get workspace_divider_label => '调整窗格大小';

  @override
  String surface_action_chose(Object choice) {
    return '你选择了：$choice';
  }

  @override
  String get surface_image_load => '加载图片';

  @override
  String get surface_image_placeholder => '图片';

  @override
  String get surface_table_yes => '是';

  @override
  String get surface_table_no => '否';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return '表格，$rows 行。列：$columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return '最新值 $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count 个值，从 $low 到 $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return '数值：$values';
  }

  @override
  String get surface_source_not_stated => '未注明来源';

  @override
  String get surface_provenance_estimate => '估计';

  @override
  String get surface_provenance_illustration => '示意';

  @override
  String get surface_a11y_estimated => '估计值';

  @override
  String get surface_a11y_illustrative => '示意性';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level 区间';
  }

  @override
  String get surface_a11y_interval => '含区间';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return '区间 $lo 至 $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return '以表格显示：$reason';
  }

  @override
  String get surface_chart_table_x => '项目';

  @override
  String get surface_chart_table_value => '数值';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count 个扇区超出饼图可显示的数量';
  }

  @override
  String get surface_chart_unfit_mixed_x => 'x 值混合了数字和文本';

  @override
  String get surface_chart_unfit_values => '部分值不是数字';

  @override
  String get surface_chart_unfit_points => '点数超出图表可绘制的上限';

  @override
  String get surface_chart_unfit_failed => '无法绘制图表';

  @override
  String get kanban_board_summary_as_of_fixture => '示例';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return '节点：$nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return '连接：$edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from 到 $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return '分组 $name：$members';
  }

  @override
  String get surface_diagram_expand => '展开图表';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个节点',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => '在画布中打开';

  @override
  String get surface_diagram_canvas_unavailable => '此连接无法打开画布。';

  @override
  String get surface_diagram_canvas_failed => '无法打开画布。';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 条连线放不进画布，已省略。',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个参与者',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => '显示所有参与者';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return '参与者：$actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 到 $to：$label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 到 $to，无需等待：$label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 回复 $to：$label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from，对自身：$label';
  }

  @override
  String get surface_frames_previous => '上一步';

  @override
  String get surface_frames_next => '下一步';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return '第 $current 步，共 $total 步：$note';
  }

  @override
  String get surface_frames_list => '全部步骤';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => '推荐';

  @override
  String get surface_choose => '选择';

  @override
  String surface_a11y_choose(Object option) {
    return '选择 $option';
  }

  @override
  String get surface_a11y_file => '文件';

  @override
  String get surface_a11y_file_image => '图片文件';

  @override
  String get surface_a11y_file_artifact => '工件';

  @override
  String get surface_form_closed_interrupted => '此表单已关闭：本轮已停止。';

  @override
  String get surface_form_closed_timeout => '此表单已关闭：未在限定时间内作答。';

  @override
  String surface_answer_receipt(Object answer) {
    return '你的回答：$answer';
  }

  @override
  String surface_source_mcp(String source) {
    return '来自 $source';
  }

  @override
  String get surface_inspector_setting_title => '卡片检查器';

  @override
  String get surface_inspector_setting_subtitle =>
      '长按交互式卡片可查看其 ID、修订号和数据。用于调试。';

  @override
  String get surface_inspector_title => '卡片详情';

  @override
  String get surface_inspector_id => '界面 ID';

  @override
  String get surface_inspector_name => '名称';

  @override
  String get surface_inspector_renderer => '渲染器';

  @override
  String get surface_inspector_catalog => '目录';

  @override
  String get surface_inspector_revision => '修订号';

  @override
  String get surface_inspector_status => '状态';

  @override
  String get surface_inspector_validation => '校验';

  @override
  String get surface_inspector_valid => '有效：已绘制';

  @override
  String surface_inspector_fallback(Object reason) {
    return '正在显示备用文本（$reason）';
  }

  @override
  String get surface_inspector_payload => '数据 (JSON)';

  @override
  String get surface_inspector_no_payload => '此卡片没有数据。';

  @override
  String get surface_inspector_fallback_text => '备用文本';

  @override
  String get surface_inspector_show_fallback => '显示备用文本';

  @override
  String get surface_inspector_hide_fallback => '隐藏备用文本';

  @override
  String get surface_inspector_copy => '复制 JSON';

  @override
  String get surface_inspector_copied => '已复制 JSON';

  @override
  String surface_list_more(Object count) {
    return '再显示 $count 项';
  }

  @override
  String get surface_form_closed => '此表单已在未回答的情况下关闭。';

  @override
  String get canvas_note_ref_stale => 'Hermes 无法读取此卡片指向的内容，因此没有可打开的内容。';

  @override
  String get canvas_note_action_sent => '已发送给 Hermes。回复在聊天中。';

  @override
  String get canvas_note_action_failed => '未能发送。请重试。';

  @override
  String get canvas_stopped => '画布已停止。内容没有丢失：重新加载即可继续。';

  @override
  String get canvas_reload => '重新加载画布';

  @override
  String get canvas_ask_selection => '询问所选内容';

  @override
  String get canvas_open_ref_title => '要打开此项吗？';

  @override
  String get canvas_open_ref_untitled => 'Hermes 未读取到标题。';

  @override
  String get canvas_open_ref_open => '打开';

  @override
  String get canvas_open_ref_cancel => '取消';

  @override
  String get canvas_new => '新建画布';

  @override
  String get canvas_new_title_label => '画布标题';

  @override
  String get canvas_new_create => '创建';

  @override
  String get canvas_new_failed => '无法创建画布。';

  @override
  String get project_folder_label => '文件夹';

  @override
  String get project_folder_new_default => '新文件夹(自动创建)';

  @override
  String get project_folder_use_existing => '使用现有文件夹';

  @override
  String get project_folder_clear => '改用新文件夹';

  @override
  String get folder_picker_title => '选择文件夹';

  @override
  String get folder_picker_use_this => '使用此文件夹';

  @override
  String get folder_picker_up => '上一级';

  @override
  String get folder_picker_empty_title => '这里没有文件夹';

  @override
  String get folder_picker_empty_message => '此文件夹没有子文件夹,仍可直接使用。';

  @override
  String get folder_picker_error_title => '无法加载文件夹';

  @override
  String project_created_folder_not_attached(Object error) {
    return '项目已创建,但无法关联文件夹:$error';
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
  String get project_filter_chats => '筛选聊天';

  @override
  String get project_show_all => '全部显示';

  @override
  String get project_close_search => '关闭搜索';

  @override
  String get project_no_filtered_chats => '此筛选条件下没有聊天';

  @override
  String get project_no_filtered_chats_message => '选择其他筛选条件。';

  @override
  String get project_no_reported_subfolders => '没有已报告的子文件夹';

  @override
  String get project_no_reported_subfolders_message =>
      '“文件”显示的是网关报告的文件夹路径,而不是主机文件系统的内容。';

  @override
  String get process_complete_kind => '后台进程';

  @override
  String get process_complete_fallback => '后台进程已结束';

  @override
  String get process_complete_report => '发送给 Hermes 的报告';

  @override
  String get process_complete_report_empty => '未保存报告文本';

  @override
  String get user_image_open => '打开图片';

  @override
  String get reply_branch_new_chat => '在新聊天中分支';

  @override
  String get reply_branch_unavailable => '此网关暂不支持从特定回复分支';

  @override
  String get reply_branch_not_saved => '此回复仍在保存中，请稍后再试。';

  @override
  String get reply_branch_refused => '无法从此回复分支';

  @override
  String get reply_branch_uncertain => '无法确认分支。再次点按“在新聊天中分支”即可打开。';

  @override
  String get reply_to_message => '回复';

  @override
  String get reply_quote_label => '回复 Hermes';

  @override
  String get reply_quote_remove => '移除引用';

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
  String get approval_card_tool_terminal => '终端';

  @override
  String get approval_card_title => '允许此命令？';

  @override
  String get approval_card_title_action => '允许此操作？';

  @override
  String get approval_outcome_once => '已允许一次';

  @override
  String get approval_outcome_session => '已在本次会话中允许';

  @override
  String get approval_outcome_always => '已始终允许';

  @override
  String get approval_outcome_deny => '已拒绝';

  @override
  String get approval_outcome_expired => '已过期 — 未允许';

  @override
  String get approval_outcome_withdrawn => '已撤回 — 未允许';

  @override
  String get approval_outcome_resolved => '已在别处答复 — 此处不知道所选内容';

  @override
  String get approval_outcome_unknown => '已结束 — 此处结果未知';

  @override
  String get approval_card_inactive => '此处未激活 — 未发送任何答复';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept => '代码不会保存在此设备上';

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
  String get canvas_chat_title => '聊天';

  @override
  String get canvas_chat_waiting => '正在等待 Hermes…';

  @override
  String get canvas_chat_waiting_semantics => '正在等待 Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条新回复',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读回复',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => '没有未读回复';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return '聊天。$status。$action';
  }

  @override
  String get canvas_chat_open => '打开';

  @override
  String get canvas_chat_collapse => '收起';

  @override
  String get canvas_chat_hide => '隐藏聊天';

  @override
  String get canvas_chat_show => '显示聊天';

  @override
  String get canvas_chat_expand => '展开聊天';

  @override
  String get canvas_chat_show_less => '缩小聊天';

  @override
  String get canvas_chat_new_divider => '新';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes 已回复。$status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes 已回复。';

  @override
  String canvas_chat_asked(String label) {
    return '已就 $label 询问 Hermes。正在等待回复。';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '（$tool）';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return '工具：$tool';
  }

  @override
  String get tool_name_terminal => '终端';

  @override
  String get tool_name_read_file => '读取文件';

  @override
  String get tool_name_write_file => '写入文件';

  @override
  String get tool_name_edit_file => '编辑文件';

  @override
  String get tool_name_search_files => '搜索文件';

  @override
  String get tool_name_session_search => '搜索历史对话';

  @override
  String get tool_name_web_search => '网页搜索';

  @override
  String get tool_name_web_page => '网页';

  @override
  String get tool_name_browser => '浏览器';

  @override
  String get tool_name_code => '代码';

  @override
  String get tool_name_read_skill => '读取技能';

  @override
  String get tool_name_inspect_image => '检查图片';

  @override
  String get approval_action_approve_once => '批准一次';

  @override
  String get approval_action_session => '仅限本次会话';

  @override
  String get approval_card_title_decided => '命令审批';

  @override
  String get approval_card_title_action_decided => '操作审批';

  @override
  String get approval_card_show_command => '显示命令';

  @override
  String get approval_card_hide_command => '隐藏命令';

  @override
  String approval_card_decided_by_you(String time) {
    return '由你 · $time';
  }

  @override
  String get approval_notice_title => '等待审批';

  @override
  String approval_notice_in_chat(String chat) {
    return '在 $chat 中';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes 在提问';

  @override
  String get inline_ask_suggested => '建议';

  @override
  String get inline_ask_skipped => '已跳过';

  @override
  String get inline_ask_closed => '已不再需要';

  @override
  String get inline_secret_eyebrow => 'Hermes 需要一个密钥';

  @override
  String get inline_secret_saved => '已保存，已隐藏';

  @override
  String get inline_secret_sent => '已发送，已隐藏';

  @override
  String get inline_secret_show => '显示值';

  @override
  String get inline_secret_hide => '隐藏值';

  @override
  String get inline_secret_where => '直接发送到 Hermes 网关用于其设置。此应用不会保存，也不会在聊天中显示。';

  @override
  String get inline_secret_where_sudo =>
      '仅为此命令直接发送到 Hermes 网关。此应用不会保存，也不会在聊天中显示。';

  @override
  String thread_replied_at(String time) {
    return '你已回复 · $time';
  }

  @override
  String get thread_reply_send => '发送回复';

  @override
  String get agent_sudo_not_now => '暂不';

  @override
  String inline_requests_waiting(int count) {
    return '$count 个请求等待中';
  }

  @override
  String model_progress_loading(String model) {
    return '正在加载 $model';
  }

  @override
  String get model_progress_loading_model => '正在加载模型';

  @override
  String get model_progress_reading => '正在阅读你的消息';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens 个令牌的聊天记录';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return '加载用时 $seconds 秒';
  }

  @override
  String get model_timing_already_loaded => '已加载';

  @override
  String model_timing_read_in(String seconds) {
    return '阅读用时 $seconds 秒';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '每秒 $rate 个令牌';
  }

  @override
  String get project_board_title => '看板';

  @override
  String project_board_open_count(int count) {
    return '$count 个未关闭';
  }

  @override
  String get project_board_updated_now => '刚刚更新';

  @override
  String project_board_updated_minutes(int minutes) {
    return '$minutes 分钟前更新';
  }

  @override
  String get project_board_col_in_progress => '进行中';

  @override
  String get project_board_col_ready => '就绪';

  @override
  String get project_board_col_blocked => '已阻塞';

  @override
  String get project_board_col_done => '已完成';

  @override
  String get project_board_col_other => '其他未关闭';

  @override
  String project_board_run_title(String epic) {
    return 'Epic 运行 · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '已完成 $done/$total · $live 个进行中';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count 个需要你处理';
  }

  @override
  String get project_board_run_watch => '查看';

  @override
  String get project_board_run_show_all => '显示全部';

  @override
  String get project_board_phase_queued => '排队中';

  @override
  String get project_board_phase_working => '工作中';

  @override
  String get project_board_phase_handed_off => '已移交';

  @override
  String get project_board_phase_verifying => '验证中';

  @override
  String get project_board_phase_landing => '合入中';

  @override
  String get project_board_phase_landed => '已合入';

  @override
  String get project_board_phase_done => '已完成';

  @override
  String get project_board_phase_needs_you => '需要你处理';

  @override
  String project_board_attempt(int n) {
    return '第 $n 次尝试';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String project_board_waiting_on(int count) {
    return '等待 $count 个';
  }

  @override
  String project_board_unlocks(int count) {
    return '解锁 $count 个';
  }

  @override
  String get project_board_unassigned => '未分配';

  @override
  String get project_board_unsupported_title => '此 Hermes 暂不支持';

  @override
  String get project_board_unsupported_body =>
      '此 Hermes 无法读取项目看板。请更新 Hermes，以便在此查看该项目的问题。';

  @override
  String get project_board_no_beads_title => '此项目中没有 Beads';

  @override
  String get project_board_no_beads_body =>
      '此项目的文件夹中没有 .beads 文件夹。请让 Hermes 创建一个，或打开其他项目。';

  @override
  String get project_board_failed_title => '无法读取看板';

  @override
  String get project_board_retry => '重试';

  @override
  String project_board_stale(int minutes) {
    return '$minutes 分钟前的看板 · 正在重新连接';
  }

  @override
  String get project_board_truncated => '仅显示前 500 个未关闭的问题';

  @override
  String get project_board_empty_column => '暂无内容';

  @override
  String project_board_done_newest(int shown, int total) {
    return '显示最新的 $shown 个，共 $total 个';
  }

  @override
  String project_issue_now(String epic) {
    return '当前 · $epic';
  }

  @override
  String get project_issue_open_execution => '打开执行详情';

  @override
  String get project_issue_acceptance => '验收标准';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '已显示的 $total 项中满足 $met 项';
  }

  @override
  String get project_issue_no_evidence => '暂无证据';

  @override
  String project_issue_evidence(String evidence) {
    return '移交证据 · $evidence';
  }

  @override
  String get project_issue_verified => '已通过 Hermes 检查验证';

  @override
  String get project_issue_check_failed => 'Hermes 检查未通过';

  @override
  String get project_issue_description => '描述';

  @override
  String get project_issue_design => '设计';

  @override
  String get project_issue_notes => '备注';

  @override
  String get project_issue_show_more => '显示更多';

  @override
  String get project_issue_show_less => '收起';

  @override
  String get project_issue_unlocks => '解锁';

  @override
  String get project_issue_waiting_on => '等待';

  @override
  String get project_issue_part_of => '所属';

  @override
  String get project_issue_details => '详细信息';

  @override
  String get project_issue_assignee => '负责人';

  @override
  String get project_issue_created => '创建时间';

  @override
  String get project_issue_comments => '评论';

  @override
  String project_issue_closed_because(String reason) {
    return '已关闭：$reason';
  }

  @override
  String get project_issue_copy_id => '复制问题 ID';

  @override
  String get project_issue_copied => '问题 ID 已复制';

  @override
  String get project_issue_failed => '无法读取此问题';

  @override
  String get project_exec_title => '执行';

  @override
  String get project_exec_so_far => '迄今';

  @override
  String get project_exec_attempts => '次尝试';

  @override
  String get project_exec_picked_up => '已领取';

  @override
  String get project_exec_worked => '已处理';

  @override
  String get project_exec_handed_off => '已移交';

  @override
  String get project_exec_verifying => '验证中';

  @override
  String get project_exec_verified => '已验证';

  @override
  String get project_exec_landed => '已合入';

  @override
  String get project_exec_closed => '已在 Beads 中关闭';

  @override
  String get project_exec_not_reported => '未上报';

  @override
  String get project_exec_not_yet => '尚未';

  @override
  String get project_exec_now => '现在';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return '第 $n 次尝试 · $outcome';
  }

  @override
  String get project_exec_attempt_running => '运行中';

  @override
  String project_exec_files(int count) {
    return '已更改 $count 个文件';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count 项标准有证据';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return '已合入于 $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return '失败：$reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return '基于 $sha 的全新检出';
  }

  @override
  String get project_exec_landing_pending => '验证后合并到本次运行的分支';

  @override
  String get project_exec_closed_pending => 'Hermes 仅在合入后才会在 Beads 中关闭该问题';

  @override
  String get project_exec_failed_read => '无法读取此卡片';

  @override
  String get project_board_chip_open => '未关闭';

  @override
  String get project_board_entry => '看板';

  @override
  String get now_line_working => '工作中';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => '当前步骤';

  @override
  String now_line_stalled(int minutes) {
    return '$minutes 分钟没有进展';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current/$total';
  }

  @override
  String get live_step_show_calls => '显示此步骤的工具调用';

  @override
  String get live_step_hide_calls => '隐藏此步骤的工具调用';

  @override
  String get activity_sheet_hermes_said => 'Hermes 说';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此步骤 $count 个调用之一',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return '已启动线程：$title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return '需要你：$question';
  }

  @override
  String thread_marker_failed(String error) {
    return '失败：$error';
  }

  @override
  String get thread_marker_stopped => '已由你停止';

  @override
  String get thread_answer => '回答';

  @override
  String get thread_reply_more => '回复…';

  @override
  String get thread_retry => '重试';

  @override
  String get thread_show => '显示';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个需要你',
      one: '$count 个需要你',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个失败',
      one: '$count 个失败',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个运行中',
      one: '$count 个运行中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个等待中',
      one: '$count 个等待中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已完成',
      one: '$count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程',
      one: '$count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程运行中',
      one: '$count 个线程运行中',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程已完成',
      one: '$count 个线程已完成',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => '打开线程托盘';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已完成',
      one: '$count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => '关闭线程托盘';

  @override
  String thread_announce_needs_you(String title) {
    return '$title 需要你';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title 失败了';
  }

  @override
  String get thread_filter_all => '全部';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 份线程报告',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => '全部完成';

  @override
  String thread_reports_stopped(int count) {
    return '$count 个已停止';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本轮 · $count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此聊天较早 · $count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '还有 $count 个';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '模型 · $count 次运行',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个不同',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => '不同';

  @override
  String get thread_model_same => '相同模型';

  @override
  String get thread_model_not_reported => '未报告';

  @override
  String thread_model_asked_for(String model) {
    return '请求：$model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条警告',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage => '来自 Claude 对本次运行的用量记录。';

  @override
  String get thread_model_source_response => '来自 Codex 服务器回复中的模型名称。';

  @override
  String get thread_model_source_store => '来自 agy 对这一轮的自身记录。';

  @override
  String get thread_model_source_other => '来自 CLI 对本次运行的自身记录。';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '回答的是 $served，而不是 $requested。';
  }

  @override
  String get thread_model_no_record =>
      'CLI 没有记录本次运行，因此不知道是哪个模型回答的。不会假定是所请求的模型。';

  @override
  String thread_model_ran(String duration) {
    return '运行 $duration';
  }

  @override
  String get thread_model_unfinished => '未完成';

  @override
  String thread_worker_requested(String model) {
    return '$model（已请求）';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return '模型 $model，已由工作者确认';
  }

  @override
  String thread_worker_model_default(String model) {
    return '模型 $model，工作者默认值';
  }

  @override
  String thread_worker_model_configured(String model) {
    return '模型 $model，按配置';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return '已请求模型 $model，尚未确认';
  }

  @override
  String thread_worker_model_plain(String model) {
    return '模型 $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return '请求的模型 $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return '推理强度 $effort，服务器已确认收到';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return '推理强度 $effort，工作者默认值';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return '推理强度 $effort，按配置';
  }

  @override
  String get thread_worker_effort_unavailable => '工作者不提供推理强度设置';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return '已请求推理强度 $effort，尚未确认收到';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return '推理强度 $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return '请求的推理强度 $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次工具调用',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => '工具调用';

  @override
  String get thread_checkpoint_update => '更新';

  @override
  String get thread_checkpoint_question => '问题';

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
  String get mock_open_studio => '打开 Studio';

  @override
  String get mock_state_populated => '有数据';

  @override
  String get mock_state_loading => '加载中';

  @override
  String get mock_state_empty => '空';

  @override
  String get mock_state_error => '错误';

  @override
  String get mock_width_compact => '紧凑';

  @override
  String get mock_width_medium => '中等';

  @override
  String get mock_width_expanded => '展开';

  @override
  String get mock_platform_group => '平台';

  @override
  String get mock_width_group => '宽度';

  @override
  String get mock_state_group => '状态';

  @override
  String get mock_more_platforms => '更多平台';

  @override
  String get mock_keep_platforms => '保留平台';

  @override
  String get mock_comment => '评论';

  @override
  String get mock_artboard => '画板';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => '模型稿详情';

  @override
  String get mock_findings_open => '检查结果';

  @override
  String get mock_findings_title => '被检查规则拒绝';

  @override
  String get mock_waive => '对此模型稿豁免';

  @override
  String mock_waive_title(String rule) {
    return '豁免 $rule？';
  }

  @override
  String get mock_waive_reason => '原因';

  @override
  String get mock_waive_reason_hint => '为什么此规则不适用于这里';

  @override
  String get mock_waive_confirm => '豁免';

  @override
  String get mock_waive_failed => '无法豁免该规则。';

  @override
  String get mock_waivers_title => '已豁免的规则';

  @override
  String get mock_no_waivers => '没有已豁免的规则。';

  @override
  String get mock_waiver_remove => '移除豁免';

  @override
  String get mock_comment_hint => '你的评论';

  @override
  String get mock_send_now => '立即发送';

  @override
  String get mock_comment_add => '添加';

  @override
  String get mock_comment_send => '发送';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条评论',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '已完成 $done · 未完成 $open';
  }

  @override
  String get mock_review => '查看';

  @override
  String get mock_send_limit => '一次最多发送 20 条';

  @override
  String get mock_send_unavailable => '此网关暂不支持对模型稿评论。';

  @override
  String get mock_send_failed => '发送失败。你的评论已保留。';

  @override
  String get mock_review_title => '评论';

  @override
  String get mock_review_unsent => '未发送';

  @override
  String get mock_review_open => '未完成';

  @override
  String get mock_review_done => '已完成';

  @override
  String get mock_review_note => '整批备注（可选）';

  @override
  String get mock_show_done_pins => '显示已完成的标记';

  @override
  String get mock_comment_on_part => '评论某个部分…';

  @override
  String get mock_parts_title => '此模型稿的部分';

  @override
  String get mock_parts_empty => '此状态下没有带标签的部分。';

  @override
  String get mock_edit_comment => '编辑评论';

  @override
  String get mock_delete_comment => '删除评论';

  @override
  String get mock_part_removed => '部分已删除';

  @override
  String get mock_reopen => '重新打开';

  @override
  String mock_reopens(int n) {
    return '重新打开 $n';
  }

  @override
  String get mock_done_your_comment => '你的评论';

  @override
  String get mock_done_reply => '回复';

  @override
  String get mock_new_comment => '新评论';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary => '订阅的 Antigravity 和按量计费的 Gemini API';

  @override
  String get route_label_subscription => '订阅';

  @override
  String get route_label_metered => '按量计费';

  @override
  String get route_label_experimental => '实验性';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      '通过 Mac 上的 agy CLI 使用 Gemini，由你的 Antigravity 订阅支付。';

  @override
  String get gemini_status_ready => '就绪';

  @override
  String get gemini_status_not_signed_in => '未登录';

  @override
  String get gemini_status_not_installed => '未安装';

  @override
  String get gemini_status_unknown => '尚未检查';

  @override
  String get gemini_status_unknown_detail =>
      'Antigravity 对话开始或刷新模型列表时，Hermes 会得知此状态。';

  @override
  String get gemini_sign_in_instruction => '在 Mac 上运行一次 `agy` 以登录';

  @override
  String get gemini_install_instruction => '在 Mac 上安装 Antigravity CLI';

  @override
  String get gemini_default_model => '默认模型';

  @override
  String get gemini_agy_default => 'Antigravity 自身的默认值';

  @override
  String get gemini_idle_timeout => '空闲会话关闭时间';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => '使用 Gemini API';

  @override
  String get gemini_paid_per_call => '按调用次数从你的 Google 开发者额度中扣费。';

  @override
  String get gemini_estimate_note => '此处显示的花费是 Hermes 的估算，不是 Google 的账单。';

  @override
  String get gemini_key_ref_label => '1Password 引用';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper => 'Hermes 从 1Password 读取密钥，只保存在内存中。';

  @override
  String get gemini_key_ref_needed => '请先输入密钥的 1Password 引用';

  @override
  String get gemini_key_ref_invalid => '引用以 op:// 开头。密钥本身绝不会被接受。';

  @override
  String get gemini_key_test => '测试';

  @override
  String get gemini_key_works => '密钥可用';

  @override
  String get gemini_key_refused => '来自 1Password 的 Gemini API 密钥被拒绝';

  @override
  String get gemini_key_unreachable => '无法连接 1Password Connect';

  @override
  String get gemini_use_for => '将 Gemini API 用于';

  @override
  String get gemini_use_chats => '对话';

  @override
  String get gemini_use_chats_detail => '你设为 Gemini API 模型的对话';

  @override
  String get gemini_use_delegation => '委派的任务';

  @override
  String get gemini_use_delegation_detail => '要求在 Gemini API 模型上运行的线程和工作进程';

  @override
  String get gemini_use_background => '后台任务';

  @override
  String get gemini_use_background_detail => '标题、摘要、压缩及其他辅助调用';

  @override
  String get gemini_budget => '每月预算（美元）';

  @override
  String get gemini_budget_note => '依据你填写的 Google 开发者额度；未经核实';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '本月 $spent / $budget（估算）';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini API 预算，本月已用 $spent / $budget（估算）';
  }

  @override
  String get gemini_budget_reached => '已达预算';

  @override
  String gemini_budget_warning(int percent) {
    return '已用本月预算的 $percent%';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '本月 $tokens 个令牌 · $calls 次调用';
  }

  @override
  String get gemini_at_limit => '达到上限时';

  @override
  String get gemini_at_limit_stop => '停止';

  @override
  String get gemini_at_limit_fallback => '回退';

  @override
  String gemini_fallback_model(String model, String provider) {
    return '回退会将对话切换到 $model（$provider）';
  }

  @override
  String get route_reason_turn_on_gemini => '请在设置中开启 Gemini API';

  @override
  String get route_reason_link_key => '请在设置中关联 Gemini API 密钥的 1Password 引用';

  @override
  String get route_reason_not_listed => 'Gemini API 未列出此模型';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity 未登录。在 Mac 上运行一次 `agy` 以登录。';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '本月 $spent / $budget';
  }

  @override
  String get route_error_change_model => '更换模型';

  @override
  String get vega_lite_open_live_hint => '打开实时图表，可在其中框选和筛选';

  @override
  String scope_decision_receipt_bound(String project) {
    return '已绑定到 $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return '已切换到 $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => '已允许一次';

  @override
  String get scope_decision_receipt_denied => '已拒绝';

  @override
  String chat_title_binding(String name) {
    return '正在绑定到 $name';
  }

  @override
  String get scope_decision_title_project => '项目访问请求';

  @override
  String get scope_decision_title_cross_project => '跨项目访问请求';

  @override
  String get scope_decision_label_current_scope => '当前范围';

  @override
  String get scope_decision_label_destination => '目标';

  @override
  String get scope_decision_label_actor => '请求方';

  @override
  String get scope_decision_label_worker_goal => '工作者目标';

  @override
  String get scope_decision_label_operation => '操作';

  @override
  String get scope_decision_label_target => '路径';

  @override
  String get scope_decision_action_allow_once => '允许一次';

  @override
  String get scope_decision_action_switch => '切换项目';

  @override
  String get scope_decision_action_bind => '绑定项目';

  @override
  String get scope_decision_action_deny => '拒绝';

  @override
  String get scope_decision_scope_current_project => '当前项目';

  @override
  String get scope_decision_scope_quick_chat => '快速聊天（未分配）';

  @override
  String get scope_decision_scope_unassigned => '未分配';

  @override
  String get scope_decision_actor_main => '主聊天代理';

  @override
  String scope_decision_actor_worker(String id) {
    return '工作者（$id）';
  }

  @override
  String get scope_decision_actor_worker_unnamed => '工作者';

  @override
  String get mcp_app_open_on_mac => '在 Mac 上打开';

  @override
  String get mcp_app_open_on_mac_sent => '已发送到 Mac。';

  @override
  String get mcp_app_open_on_mac_detached => 'Mac 已不再连接。结果保留在这里。';

  @override
  String get mcp_app_open_on_mac_failed => '无法在 Mac 上打开。';

  @override
  String mcp_app_view_off(String server) {
    return '此手机上 $server 的 MCP 应用已关闭。';
  }

  @override
  String get mcp_app_view_failed => '无法显示界面。';

  @override
  String get mcp_app_view_replaced => '已打开另一个应用视图，因此关闭了此视图。';

  @override
  String get mcp_apps_setting_title => '此手机上的 MCP 应用';

  @override
  String get mcp_apps_setting_off => '所有服务器均关闭';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已为 $count 个服务器开启',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'MCP 应用会在此手机上运行服务器自己的代码。此手机的 WebView 无法阻止来自空白框架的 WebRTC 或 preconnect，因此无论应用声明了什么网络策略，它都可能把显示的内容发送到任何主机。';

  @override
  String mcp_apps_confirm_title(String server) {
    return '为 $server 开启 MCP 应用？';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return '仅适用于 $server，从下次连接开始生效。你可以随时在这里关闭。';
  }

  @override
  String get mcp_apps_confirm_action => '开启';

  @override
  String get mcp_apps_servers => '服务器';

  @override
  String get mcp_apps_no_servers => '此网关没有 MCP 服务器。';

  @override
  String get mcp_apps_load_failed => '无法读取网关的 MCP 服务器。已开启的服务器仍会列出。';

  @override
  String get keys_title => '密钥';

  @override
  String get keys_setting_summary => '插件和服务商的密钥与登录';

  @override
  String get keys_intro => '插件使用的密钥和登录。Hermes 将其保存在 1Password 中，且不再显示。';

  @override
  String get keys_group_attention => '需要处理';

  @override
  String get keys_group_plugins => '插件和 MCP 服务器';

  @override
  String get keys_group_providers => '模型和语音服务商';

  @override
  String get keys_working => '正常';

  @override
  String keys_ends_in(String last4) {
    return '尾号 $last4';
  }

  @override
  String get keys_signed_in => '已登录 · 自动续期';

  @override
  String get keys_set_untested => '已设置 · 尚未使用';

  @override
  String get keys_set_in_dotenv => '在 .env 中设置';

  @override
  String get keys_no_key => '无密钥';

  @override
  String get keys_needs_sign_in => '需要登录';

  @override
  String get keys_rejected => '密钥被拒绝';

  @override
  String keys_rejected_code(String code) {
    return '密钥被拒绝 ($code)';
  }

  @override
  String get keys_sign_in_failed => '登录失败';

  @override
  String get keys_status_unknown => '状态未知';

  @override
  String get keys_fix => '修复';

  @override
  String get keys_add => '添加';

  @override
  String get keys_sign_in => '登录';

  @override
  String get keys_stored_in_1password => '存储在 1Password 中';

  @override
  String keys_stored_in_vault(String vault) {
    return '存储在 1Password 中 · $vault 保险库';
  }

  @override
  String get keys_empty => '没有插件、服务器或服务商需要密钥。';

  @override
  String get keys_load_failed => '无法读取网关的密钥';

  @override
  String get keys_unsupported => '此 Hermes 尚不能列出密钥。请更新网关以在此管理密钥。';

  @override
  String get keys_owner_mcp => 'MCP 服务器';

  @override
  String get keys_owner_plugin => '插件';

  @override
  String get keys_owner_provider => '服务商';

  @override
  String get keys_section_key => '密钥';

  @override
  String get keys_hidden_for_good => '永久隐藏。如需更改，请替换。';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return '添加于 $date';
  }

  @override
  String keys_added_from(String device) {
    return '来自 $device';
  }

  @override
  String keys_item_named(String title) {
    return '1Password 项目“$title”';
  }

  @override
  String get keys_in_1password => '在 1Password 中';

  @override
  String keys_vault(String vault) {
    return '$vault 保险库';
  }

  @override
  String get keys_dotenv_detail => '在网关的 .env 文件中，尚未存入 1Password。';

  @override
  String get keys_replace => '替换密钥';

  @override
  String get keys_add_key => '添加密钥';

  @override
  String get keys_test_now => '立即测试';

  @override
  String get keys_testing => '正在测试…';

  @override
  String get keys_remove => '移除密钥';

  @override
  String keys_remove_title(String name) {
    return '移除 $name 的密钥？';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner 将立即停止使用它。1Password 项目会保留，之后可以恢复该密钥。';
  }

  @override
  String get keys_remove_confirm => '移除';

  @override
  String get keys_action_failed => '无法连接网关，请重试。';

  @override
  String keys_last_used(String when) {
    return '上次使用：$when。';
  }

  @override
  String keys_last_checked_at(String time) {
    return '上次检查于 $time。';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return '替换 $name 密钥';
  }

  @override
  String keys_sheet_add_title(String name) {
    return '添加 $name 密钥';
  }

  @override
  String keys_sheet_body(String owner) {
    return '粘贴来自 $owner 的新密钥。它会直接发送到 Hermes，之后不再显示。';
  }

  @override
  String get keys_sheet_field_label => '新密钥';

  @override
  String get keys_sheet_field_hint => '粘贴密钥';

  @override
  String get keys_sheet_paste => '粘贴';

  @override
  String get keys_sheet_nothing_pasted => '尚未粘贴';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return '已粘贴 · 尾号 $last4';
  }

  @override
  String get keys_confirm_title => '确认是你本人';

  @override
  String get keys_confirm_body => '保存密钥会改变 Hermes 能访问的内容。';

  @override
  String get keys_confirm_touch => '请触摸传感器';

  @override
  String get keys_confirm_reason => '确认以更改 Hermes 密钥';

  @override
  String get keys_confirm_unavailable => '请在此手机上设置指纹或面部解锁后再更改密钥。';

  @override
  String keys_sheet_saving(String owner) {
    return '正在保存到 1Password 并用 $owner 测试…';
  }

  @override
  String get keys_sheet_saved => '密钥已保存';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner 已接受。现在尾号为 $last4。';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return '已保存。现在尾号为 $last4。下次使用 $owner 时 Hermes 会检查它。';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return '旧密钥已从 Hermes 移除；也请在 $owner 中撤销它。';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner 拒绝了新密钥';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return '尾号 $last4 的密钥已保存，但无法使用。请恢复之前的密钥，或换一个试试。';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return '尾号 $last4 的密钥已保存，但无法使用。请换一个密钥试试。';
  }

  @override
  String get keys_sheet_restore => '恢复之前的密钥';

  @override
  String get keys_sheet_try_another => '换一个密钥';

  @override
  String get keys_sheet_restoring => '正在恢复之前的密钥…';

  @override
  String get keys_sheet_restored => '已恢复之前的密钥';

  @override
  String keys_sheet_restored_body(String last4) {
    return '尾号再次为 $last4。';
  }

  @override
  String get keys_done => '完成';

  @override
  String get keys_error_nonce => '确认已过期。请重新保存。';

  @override
  String get keys_error_write_failed => '无法保存到 1Password。未做任何更改。';

  @override
  String get keys_error_move_failed => '无法将密钥保存到 1Password。未做任何更改；密钥仍在 .env 中。';

  @override
  String get keys_error_not_hermes => '此 1Password 项目不是 Hermes 创建的，因此不会更改它。';

  @override
  String get keys_error_nothing_to_restore => '已没有可恢复的旧密钥。';

  @override
  String get keys_error_unsupported => '此 Hermes 还不能更改密钥。请更新网关后在此更改密钥。';

  @override
  String get keys_sign_in_unavailable => '此网关暂不支持登录。';

  @override
  String get keys_sign_in_started => '已在网关上开始登录。';

  @override
  String get keys_sign_in_in_browser => '请在浏览器中完成登录。';

  @override
  String get keys_move => '移到 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes 会复制它，确认 $owner 仍可正常使用，然后从 .env 中移除。';
  }

  @override
  String get keys_moving => '正在移动…';

  @override
  String get keys_moved => '已移到 1Password';

  @override
  String get keys_move_undone => '已撤销移动';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner 未通过检查，因此密钥仍保留在 .env 中。';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get all_servers => '所有服务器';

  @override
  String server_menu(String label) {
    return '服务器 $label：切换或设置';
  }

  @override
  String get ask_hermes => '询问 Hermes';

  @override
  String get search_chats_and_projects => '搜索聊天和项目';

  @override
  String get no_chats_or_projects_match => '没有匹配的聊天或项目。';

  @override
  String get new_chat_action => '新聊天';

  @override
  String get summarizing_conversation => '正在总结对话…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      '一次性问题。将在 72 小时后自动归档；任何值得保留的内容都会被记住。';

  @override
  String get ai_full_text => 'AI + 全文';

  @override
  String get ai_search_model => 'AI 搜索模型';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'AI 已搜索：$aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'AI 辅助归档';

  @override
  String get api_key => 'API 密钥';

  @override
  String get api_server_key_from_hermes_env =>
      '来自 ~/.hermes/.env 的 API_SERVER_KEY';

  @override
  String get active => '活跃';

  @override
  String get activity => '活动';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      '活动功能会读取持久化轮次日志以了解 Hermes 正在执行的操作。请检查网关是否可访问，然后重试。';

  @override
  String get add => '添加';

  @override
  String get add_connection => '添加连接';

  @override
  String get add_cron_job => '添加 Cron 任务';

  @override
  String get add_gateway_connection => '添加网关连接';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      '从备份中添加和更新连接，其余保持不变。';

  @override
  String get add_attachment => '添加附件';

  @override
  String get add_new_cron_job => '添加新 Cron 任务';

  @override
  String get add_to_chat => '添加到聊天';

  @override
  String get all_chats => '所有聊天';

  @override
  String get all_stored_message_content => '所有已存储的消息内容';

  @override
  String get allow_for_this_session => '本次会话允许';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      '在此 Hermes 会话结束前允许匹配的命令。';

  @override
  String get allow_once => '允许一次';

  @override
  String get always_allow => '总是允许';

  @override
  String get apply_to_this_chat => '应用到此聊天';

  @override
  String get approval_needed => '需要审批';

  @override
  String get approval_needed_description => '有命令正在等待你的批准或拒绝。';

  @override
  String get approve => '批准';

  @override
  String get archive => '归档';

  @override
  String get archive_project => '归档项目';

  @override
  String archive_2(Object projectName) {
    return '归档 $projectName？';
  }

  @override
  String archive_3(Object name) {
    return '归档 $name？';
  }

  @override
  String get archived => '已归档';

  @override
  String get archived_conversations_appear_here => '已归档的对话将显示在这里。';

  @override
  String get archived_quick_chats => '已归档的快速聊天';

  @override
  String get artifacts_attachments_and_generated_media => '构件、附件和生成的内容';

  @override
  String get ask_ai_to_find_a_conversation => '让 AI 查找对话';

  @override
  String get assets => '资产';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      '资产需要在 Hermes 网关中建立服务器权威资产索引，然后才能按项目显示。';

  @override
  String get assets_unavailable => '资产不可用';

  @override
  String get attach_image_or_file => '附加图片或文件';

  @override
  String get attachment_drafts => '附件草稿';

  @override
  String attachment_of(Object index, Object total) {
    return '附件 $index / $total';
  }

  @override
  String get auto_device_default => '自动（设备默认）';

  @override
  String get auto_archives_after_72_hours => '72 小时后自动归档';

  @override
  String get automation => '自动化';

  @override
  String get autonomous_agents => '自主智能体';

  @override
  String get legacy_notice_recovery_off => '此聊天已关闭后台恢复';

  @override
  String get background_task_completed => '后台任务完成';

  @override
  String get background_task_completed_description => '后台终端命令已完成。';

  @override
  String get backup_restore => '备份与恢复';

  @override
  String backup_exported(Object destination) {
    return '备份已导出 — $destination';
  }

  @override
  String get base_url => '基础 URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      '二进制预览不可用。请下载文件后打开。';

  @override
  String get branch => '分支';

  @override
  String get branch_chat => '分支聊天';

  @override
  String get branch_created_in_hermes_history => '已在 Hermes 历史记录中创建分支。';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      '通过手机浏览和管理你的 Hermes Agent 会话。连接至运行在本地网络上的 Hermes 仪表盘。';

  @override
  String get browse_server_files => '浏览服务器文件';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      '浏览项目背后的 miniserver 文件夹';

  @override
  String get cancel => '取消';

  @override
  String get cancel_voice_input => '取消语音输入';

  @override
  String cannot_reach(Object host, Object port) {
    return '无法连接至 $host:$port。';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return '无法连接至 $host:$port。请检查主机和端口。';
  }

  @override
  String get change_ai_search_model => '更改 AI 搜索模型';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return '更改 $label 的默认值。在聊天中使用选择器可仅覆盖当前对话。';
  }

  @override
  String get chat_actions => '聊天操作';

  @override
  String get chats => '聊天';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      '此网关中的聊天尚未分组。分组状态将保留在此手机上，直到网关能够托管项目。';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      '此项目中的聊天将在此处显示其状态和最后活动。';

  @override
  String get chats_that_are_not_assigned_to_a_project => '未分配至项目的聊天';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      '你在此项目中发起的聊天将显示在此处，并同步到登录此 Hermes 的所有设备上。';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      '请检查网关是否正在运行且可达，然后重试。';

  @override
  String get check_the_dashboard_connection_and_try_again => '请检查仪表盘连接并重试。';

  @override
  String get check_the_connection_and_try_again => '请检查连接并重试。';

  @override
  String get choose_a_small_model_to_rewrite_queries => '选择一个小模型来重写查询';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      '请在使用 AI 搜索前选择一个 AI 搜索模型。';

  @override
  String get choose_an_active_project_next => '接下来选择一个活动项目';

  @override
  String get choose_files => '选择文件';

  @override
  String get choose_image => '选择图片';

  @override
  String get choose_images => '选择图片';

  @override
  String get choose_its_destination_space => '选择其目标空间';

  @override
  String get clear_search => '清除搜索';

  @override
  String get close => '关闭';

  @override
  String get code_copied => '代码已复制';

  @override
  String approval_code_formatted(String language) {
    return '$language 格式化';
  }

  @override
  String get approval_code_original => '原文';

  @override
  String get approval_code_copy_original => '复制原文';

  @override
  String get approval_code_copied => '已复制';

  @override
  String get approval_code_layout => '代码布局';

  @override
  String get coming_next => '敬请期待';

  @override
  String get command => '命令';

  @override
  String get command_line_chats => '命令行聊天';

  @override
  String get compatibility_mode => '兼容模式';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      '在附加文件前，请先配置有效的 Desktop Gateway URL。';

  @override
  String get confirm_always_allow => '确认始终允许';

  @override
  String get confirm_passphrase => '确认密码短语';

  @override
  String connecting_to(Object baseUrl) {
    return '正在连接至 $baseUrl...';
  }

  @override
  String get connection_issue => '连接问题';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      '连接已切换 — 正在进行的回复将在服务器上继续，并会自动重新附加。';

  @override
  String get connection_appearance_and_device_preferences => '连接、外观和设备偏好设置';

  @override
  String context_tokens(Object effectiveContextLength) {
    return '上下文：$effectiveContextLength Token';
  }

  @override
  String get continue_label => '继续';

  @override
  String get continue_working => '继续工作';

  @override
  String get conversations_in_this_project => '此项目中的对话';

  @override
  String get copy_code => '复制代码';

  @override
  String get copy_message => '复制消息';

  @override
  String could_not_branch_chat(Object error) {
    return '无法创建聊天分支：$error';
  }

  @override
  String could_not_delete_session(Object error) {
    return '无法删除会话：$error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return '无法拒绝该命令：$error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return '无法加载 AI 搜索模型：$error';
  }

  @override
  String get could_not_load_conversations => '无法加载对话';

  @override
  String get could_not_load_files => '无法加载文件';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return '无法为该配置档案加载模型：$error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return '无法加载更多聊天：$error';
  }

  @override
  String get could_not_open_the_hermes_dashboard => '无法打开 Hermes 仪表盘。';

  @override
  String get could_not_open_this_project => '无法打开此项目';

  @override
  String get could_not_preview_file => '无法预览文件';

  @override
  String get could_not_reach_hermes => '无法连接至 Hermes';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return '无法连接/验证位于 $host:$dashboardPort 的仪表盘。请检查端口和凭据。';
  }

  @override
  String get could_not_read_activity => '无法读取活动';

  @override
  String could_not_rename_chat(Object error) {
    return '无法重命名聊天：$error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return '无法发送审批：$error';
  }

  @override
  String get could_not_skip_the_hermes_question => '无法跳过 Hermes 的问题。';

  @override
  String could_not_the_project(Object action, Object error) {
    return '无法 $action 该项目：$error';
  }

  @override
  String get couldn_t_delete_project => '无法删除项目';

  @override
  String couldn_t_load_runs(Object error) {
    return '无法加载运行记录：$error';
  }

  @override
  String get couldn_t_move_conversation => '无法移动对话';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return '无法移动至 $label：$reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files => '无法准备共享文件。';

  @override
  String get couldn_t_promote_conversation => '无法提升会话';

  @override
  String couldn_t_project(Object action) {
    return '无法 $action 项目';
  }

  @override
  String get create => '创建';

  @override
  String get create_a_project => '创建项目';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      '请先创建一个项目，聊天内容即可存放在其中。';

  @override
  String get create_a_space_to_separate_related_conversations =>
      '创建一个空间以区分相关的聊天。';

  @override
  String get create_branch => '创建分支';

  @override
  String get credit_notifications => '额度通知';

  @override
  String get credit_notifications_description => '额度使用已停止或恢复。';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cron 任务';

  @override
  String get cron_job_added => 'Cron 任务已添加';

  @override
  String get cron_job_updated => 'Cron 任务已更新';

  @override
  String get cron_run => 'Cron 运行';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      '跨设备排序与可撤销的批量整理';

  @override
  String get current_profile_default => '当前配置档案默认值';

  @override
  String get custom_proxy_and_dashboard_details => '自定义代理与仪表盘详情';

  @override
  String get dark => '深色';

  @override
  String get dashboard_proxy_settings => '仪表盘 / 代理设置';

  @override
  String get dashboard_password_optional => '仪表盘密码（可选）';

  @override
  String get dashboard_port => '仪表盘端口';

  @override
  String get dashboard_username_optional => '仪表盘用户名（可选）';

  @override
  String get dashboard_behind_proxy => '位于代理后的仪表盘';

  @override
  String get dashboard_path_prefix => '仪表盘路径前缀';

  @override
  String delegated_task(Object goal) {
    return '委派任务：$goal';
  }

  @override
  String get delete => '删除';

  @override
  String delete_2(Object name) {
    return '删除“$name”？';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '从远程 Hermes 历史记录中删除“$title”？此操作不可撤销。';
  }

  @override
  String get delete_cron_job => '删除 Cron 任务';

  @override
  String get delete_connections_that_are_not_in_the_backup => '删除不在备份中的连接。';

  @override
  String delete_failed(Object error) {
    return '删除失败：$error';
  }

  @override
  String get delete_project => '删除项目';

  @override
  String get delete_session => '删除会话？';

  @override
  String delete_3(Object projectName) {
    return '删除 $projectName？';
  }

  @override
  String deleted(Object name) {
    return '已删除“$name”';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      '发送状态不确定；正在恢复且不重新发送……';

  @override
  String get desktop_gateway_url_optional => 'Desktop Gateway URL（可选）';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      '此连接未配置 Desktop Gateway。';

  @override
  String get desktop_app => '桌面应用';

  @override
  String get developer_tool_calls => '开发者工具调用';

  @override
  String get discord_chats => 'Discord 聊天';

  @override
  String get dismiss => '忽略';

  @override
  String get do_not_run_this_command => '请勿运行此命令。';

  @override
  String get documents_archives_audio_video_or_data => '文档、压缩包、音频、视频或数据';

  @override
  String get download => '下载';

  @override
  String download_failed(Object error) {
    return '下载失败：$error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you => 'Hermes 记录的关于你的持久事实';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      '项目内的持久工作内容，已与 Desktop 共享。';

  @override
  String get edit => '编辑';

  @override
  String get edit_connection => '编辑连接';

  @override
  String get edit_cron_job => '编辑 Cron 任务';

  @override
  String get edit_gateway_connection => '编辑网关连接';

  @override
  String get edit_and_resend => '编辑并重发';

  @override
  String get enable_notifications => '启用通知';

  @override
  String get enable_notifications_description => '关闭后将禁用以下所有通知。';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      '允许通过 Desktop 远程网关发送文件附件。';

  @override
  String get enter_a_name => '输入名称';

  @override
  String get enter_a_passphrase => '请输入密码短语。';

  @override
  String get enter_the_passphrase_for_this_backup => '请输入此备份的密码短语。';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      '所有对话均已分配至某个项目。';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      '所有尚未原生支持的功能，均可在已认证的 Web 仪表盘中查看';

  @override
  String get explain_the_attached_content_clearly => '清晰解释附件内容。';

  @override
  String explain_this_content_clearly(Object text) {
    return '清晰解释此内容：\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      '显式选择将调整 Android 无障碍文字大小；选择“系统”则保持不变。';

  @override
  String get export_label => '导出';

  @override
  String get export_share => '导出 / 分享';

  @override
  String get external_api_clients => '外部 API 客户端';

  @override
  String get extra_high => '极高';

  @override
  String get extract_tasks => '提取任务';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      '从附件内容中提取决策、截止日期、负责人以及可执行的操作项。';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return '从以下内容中提取决策、截止日期、负责人以及可执行的操作项：\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return '添加任务失败：$error';
  }

  @override
  String get failed_to_load_cron_jobs => '加载 Cron 任务失败';

  @override
  String get failed_to_load_memory => '加载记忆失败';

  @override
  String get failed_to_load_messages => '加载消息失败';

  @override
  String get failed_to_load_settings => '加载设置失败';

  @override
  String get failed_to_load_skills => '加载技能失败';

  @override
  String failed_to_update_job(Object error) {
    return '更新任务失败：$error';
  }

  @override
  String failed(Object error) {
    return '失败：$error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      '已添加文件附件；文档目录注册正在等待处理。';

  @override
  String get file_reference_added_to_chat => '文件引用已添加至聊天';

  @override
  String get files => '文件';

  @override
  String get fill_from_document => '从文档填充';

  @override
  String get folder_is_empty => '文件夹为空';

  @override
  String get folders => '文件夹';

  @override
  String get full_text => '全文';

  @override
  String get gateway_api_access => '网关 API 访问';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      '网关已连接，但无法访问仪表盘或未能通过身份验证。请检查仪表盘详细信息，或清除它们以跳过。';

  @override
  String get gateway_path_prefix => '网关路径前缀';

  @override
  String get go_to_end => '转到末尾';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Android 版 Hermes Agent';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes 无法接受此回答，请重试。';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes 无法加载你保存的连接';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes 未能接受此响应，请重试。';

  @override
  String get hermes_is_responding => 'Hermes 正在响应…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes 正在等待输入…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes 保持 Android 辅助功能文字缩放处于活动状态。';

  @override
  String get hermes_needs_your_input => 'Hermes 需要你的输入';

  @override
  String get hermes_profile_optional => 'Hermes 配置档案（可选）';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Hermes 配置档案必须是纯粹的档案名称（例如 “sol”），而不能是路径。';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermes 恢复不可用：$error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes 已安全停止恢复。未重新发送任何提示词。';

  @override
  String get hide_passphrase => '隐藏密码短语';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      '首页需要你最近的聊天记录来了解哪些内容值得你关注。请检查网关是否可达，然后重试。';

  @override
  String get host => '主机';

  @override
  String get image_selection_was_interrupted_try_again => '图片选择被中断，请重试。';

  @override
  String get import_label => '导入';

  @override
  String get inbox => '收件箱';

  @override
  String get inbox_is_clear => '收件箱为空';

  @override
  String get input_needed => '需要输入';

  @override
  String get input_needed_description => 'Hermes 提出了问题，或需要密码或密钥。';

  @override
  String get insert_a_remote_file_reference => '插入远程 @file 引用';

  @override
  String get invalid_port_number => '无效的端口号。';

  @override
  String get job_paused => '任务已暂停';

  @override
  String get job_resumed => '任务已恢复';

  @override
  String get job_triggered => '任务已触发';

  @override
  String get label => '标签';

  @override
  String last_activity(Object day, Object month, Object year) {
    return '最后活动于 $year年$month月$day日';
  }

  @override
  String last(Object lastRun) {
    return '最后运行：$lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      '留空则使用默认值（8642；使用 https 时为 443）';

  @override
  String get leave_blank_for_default_9119 => '留空则使用默认值 (9119)';

  @override
  String get light => '浅色';

  @override
  String listening(Object elapsed) {
    return '正在聆听 • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return '正在聆听，已耗时 $elapsed';
  }

  @override
  String get load_more => '加载更多…';

  @override
  String get loading => '正在加载';

  @override
  String get location => '位置';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      '请确保网关 API Server 正在运行\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return '匹配项 $name · $assigned';
  }

  @override
  String get memory => '记忆';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      '记忆条目是 Agent 跨会话记住的事实。\n它们在 ~/.hermes/config.yaml 中进行配置';

  @override
  String get merge => '合并';

  @override
  String get message => '消息';

  @override
  String get message_hermes => '给 Hermes 发消息…';

  @override
  String get composer_tap_to_type => '点按即可输入…';

  @override
  String get message_actions => '消息操作';

  @override
  String get message_copied => '已复制消息';

  @override
  String get migrating => '正在迁移…';

  @override
  String get migration_complete => '迁移完成';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      '迁移失败。本地空间保持不变。';

  @override
  String get migration_incomplete => '迁移未完成';

  @override
  String get migration_preview => '迁移预览';

  @override
  String get model => '模型';

  @override
  String get model_and_thinking_for_this_chat => '此聊天的模型和思考状态';

  @override
  String model_was_not_changed(Object error) {
    return '模型未更改：$error';
  }

  @override
  String get move_attachment_next => '将附件移至下一个';

  @override
  String get move_attachment_previous => '将附件移至上一个';

  @override
  String get move_chat => '移动聊天';

  @override
  String get move_conversation => '移动会话';

  @override
  String get move_to_project => '移动到项目';

  @override
  String get move_to_space => '移动到空间';

  @override
  String get moved_to_a_project => '已移动到项目';

  @override
  String moved_to(Object label) {
    return '已移动到 $label';
  }

  @override
  String get name => '名称';

  @override
  String get name_prompt_and_schedule_are_required => '名称、提示词和计划均为必填项';

  @override
  String get nav_activity => '活动';

  @override
  String get nav_projects => '项目';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Hermes 网关中需要具备支持纠错感知的文件归档契约。';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      '需要可访问的 Hermes 仪表盘。请检查此连接的主机、端口和凭据。';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Hermes 网关中需要具备服务端权威的资产索引。';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Hermes 网关中需要具备持久化的置顶排序、批量变更和撤销契约。';

  @override
  String get needs_you => '需要你';

  @override
  String get new_label => '新';

  @override
  String get new_chat => '新聊天';

  @override
  String get new_chat_2 => '新聊天';

  @override
  String new_chat_3(Object projectName) {
    return '新聊天 · $projectName';
  }

  @override
  String get new_project => '新建项目';

  @override
  String get new_space => '新建空间';

  @override
  String next(Object nextRun) {
    return '下次运行：$nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx 注入认证 — 应用发送干净请求';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      '未找到 TTS 语音。\n请安装 Google Text-to-Speech 并下载语音数据。';

  @override
  String get no_active_projects_on_this_gateway => '此网关上暂无活动项目';

  @override
  String get no_activity_yet => '暂无活动';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      '没有被阻塞、运行中或等待恢复的聊天。准备好后随时可以开始新聊天。';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return '此项目中没有与“$searchQuery”匹配的聊天。';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      '此空间暂无聊天。轻点 + 开始聊天。';

  @override
  String get no_chats_yet => '暂无聊天';

  @override
  String get no_connections => '无连接';

  @override
  String get no_conversation_matches_this_view => '没有与此视图匹配的对话。';

  @override
  String get no_cron_jobs => '暂无 Cron 任务';

  @override
  String get no_folders_yet => '暂无文件夹';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      '在此连接中未找到本地空间，因此项目已是此处的唯一组织方式。';

  @override
  String get no_matches => '无匹配项';

  @override
  String get no_memory_entries => '暂无记忆条目';

  @override
  String get no_message_content_matches => '无匹配的消息内容';

  @override
  String get no_new_messages => '暂无新消息';

  @override
  String get no_projects_yet => '暂无项目';

  @override
  String get no_runs_yet => '暂无运行记录。';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return '没有与此名称匹配的服务端项目 · $assigned';
  }

  @override
  String get no_sessions_yet => '暂无会话';

  @override
  String get no_skills_found => '未找到技能';

  @override
  String get no_spaces_on_this_device => '此设备上无空间';

  @override
  String get no_text_shared => '未共享文本';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      '没有被阻塞、进行中或最近完成的轮次。你开始的工作会显示在这里。';

  @override
  String get no_turn_needs_your_input_or_has_failed => '没有需要你输入或失败的轮次。';

  @override
  String get no_unassigned_chats => '暂无未分配的聊天。';

  @override
  String get nothing_changed_in_the_last_seven_days => '最近七天无更改。';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      '尚未移动任何内容 — 这只是迁移将执行的操作。';

  @override
  String get nothing_here => '这里什么也没有';

  @override
  String get nothing_is_running => '没有正在运行的内容';

  @override
  String get nothing_needs_you => '一切正常，无需处理';

  @override
  String get nothing_to_migrate => '无需迁移';

  @override
  String get notifications => '通知';

  @override
  String get notifications_permission_denied =>
      '系统已阻止通知。请在 Android 设置中允许此应用发送通知。';

  @override
  String get off_no_thinking => '关闭（无思考）';

  @override
  String get offline_showing_the_last_known_activity => '离线 — 显示最后已知的活动。';

  @override
  String get offline_showing_the_last_known_chats => '离线 — 显示最后已知的聊天';

  @override
  String get offline_showing_the_last_known_projects => '离线 — 正在显示最后已知的项目。';

  @override
  String get on_this_device => '此设备上';

  @override
  String get on_device => '端侧';

  @override
  String get open_inbox => '打开收件箱';

  @override
  String open_inbox_2(Object count) {
    return '打开收件箱（$count）';
  }

  @override
  String get open_the_hermes_dashboard => '打开 Hermes 仪表盘';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      '可选。用于“记忆”、“Cron”、“技能”、“设置”标签页。留空则使用默认仪表盘端口（9119）且无需登录。';

  @override
  String get organization => '组织';

  @override
  String get other_answer => '其他回答';

  @override
  String get overview => '概览';

  @override
  String get passphrase => '密码短语';

  @override
  String get password_optional => '密码（可选）';

  @override
  String get phone_or_tablet => '手机或平板电脑';

  @override
  String get pin_batch_and_undo => '置顶、批量操作与撤销';

  @override
  String get plugin_notifications => '插件通知';

  @override
  String get plugin_notifications_description => '应用在后台时，网关发来了通知。';

  @override
  String get port => '端口';

  @override
  String get preparing_attachments => '正在准备附件…';

  @override
  String get preview_truncated => '预览已截断';

  @override
  String get preview_unavailable => '预览不可用';

  @override
  String get profile => '配置档案';

  @override
  String get profile_default_model => '配置档案默认模型';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return '配置档案默认值已设为 $selectedModel。拥有独立模型的聊天将保留该覆盖设置。';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      '当仪表盘服务于多个配置档案时，为此连接的聊天指定配置档案。留空则使用独立的单配置档案仪表盘。';

  @override
  String get project => '项目';

  @override
  String get project_actions => '项目操作';

  @override
  String get project_chat => '项目聊天';

  @override
  String get project_chats_unavailable => '项目聊天不可用';

  @override
  String get projects => '项目';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      '项目将相关的聊天、文件和活动进行分组，并与你电脑上的 Hermes 保持同步。';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      '项目需要 Desktop Gateway 连接。请将 Desktop Gateway URL 添加到此连接，以便跨设备管理聊天。';

  @override
  String get projects_unavailable => '项目不可用';

  @override
  String get projects_activity_new_navigation => '项目、活动 — 新导航';

  @override
  String get promote_to_project => '提升为项目';

  @override
  String get prompt => '提示词';

  @override
  String get protect_this_backup => '保护此备份';

  @override
  String get provider => '提供方';

  @override
  String get proxy_injects_auth_app_sends_clean_requests => '代理注入认证信息；应用发送纯净请求';

  @override
  String get quick_chat => '快速聊天';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      '快速聊天将在保留期过后显示在此处。';

  @override
  String get read_aloud => '朗读';

  @override
  String get read_aloud_is_unavailable_on_this_device => '此设备不支持朗读功能';

  @override
  String get reading_response_aloud => '正在朗读回复';

  @override
  String get ready_to_upload => '准备上传';

  @override
  String get reasoning => '推理';

  @override
  String get recently_completed => '最近完成';

  @override
  String get recently_active => '最近活跃';

  @override
  String get recovering_hermes => '正在恢复 Hermes…';

  @override
  String get refresh => '刷新';

  @override
  String get regenerate_response => '重新生成回复';

  @override
  String get remove_attachment => '移除附件';

  @override
  String get rename => '重命名';

  @override
  String get rename_chat => '重命名聊天';

  @override
  String get rename_project => '重命名项目';

  @override
  String get rename_space => '重命名空间';

  @override
  String rename_2(Object projectName) {
    return '重命名 $projectName';
  }

  @override
  String rename_3(Object name) {
    return '重命名 $name';
  }

  @override
  String get replace => '替换';

  @override
  String get repositories => '代码库';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      '研究附件内容，核实重要主张并引用来源。';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return '研究此内容，核实重要主张并引用来源：\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return '重置失败：$retryError。安全存储可能需要重新安装。';
  }

  @override
  String get reset_saved_connections => '重置已保存的连接';

  @override
  String get responding => '正在响应…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return '响应已在本地关闭；网关停止失败：$error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      '响应已在本地关闭；未找到活动的网关轮次。';

  @override
  String get response_complete => '响应完成';

  @override
  String get response_complete_description => '应用在后台时，一轮对话已完成。';

  @override
  String get response_ready => '回复就绪';

  @override
  String get response_stopped => '回复已停止。';

  @override
  String get restore => '恢复';

  @override
  String get restore_configuration => '恢复配置';

  @override
  String get restore_project => '恢复项目';

  @override
  String get retry => '重试';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return '$name 重试失败。草稿和提示词已保留。';
  }

  @override
  String get retry_upload => '重试上传';

  @override
  String retrying(Object name) {
    return '正在重试 $name…';
  }

  @override
  String get review_local_spaces => '检查本地空间';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      '查看或提升超出保留期限的快速聊天';

  @override
  String get review_the_attached_content => '查看附件内容。';

  @override
  String get run_only_this_command => '仅运行此命令。';

  @override
  String get running_now => '正在运行';

  @override
  String get save => '保存';

  @override
  String get save_changes => '保存更改';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      '在 Hermes 配置中保存永久规则。';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      '将附件内容中的持久事实保存到记忆中，然后确认保留的内容。';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return '将此内容中的持久事实保存到记忆中，然后确认保留的内容：\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      '将连接与设置保存到加密文件中，以便在重新安装或在其他设备上时恢复它们。';

  @override
  String save_2(Object filename) {
    return '保存 $filename';
  }

  @override
  String get schedule => '计划';

  @override
  String get scheduled_jobs_and_their_last_runs => '计划任务及其最近运行情况';

  @override
  String get scheduled_tasks => '计划任务';

  @override
  String get script_only_no_agent => '仅脚本（无 Agent）';

  @override
  String get scroll_horizontally => '水平滚动';

  @override
  String get search_all_chats => '搜索所有聊天';

  @override
  String get search_all_message_content => '搜索所有消息内容';

  @override
  String get search_chats => '搜索聊天';

  @override
  String get search_conversations => '搜索对话';

  @override
  String get search_loaded_chats => '搜索已加载的聊天';

  @override
  String get search_mode => '搜索模式';

  @override
  String get select_one_option_or_enter_another_answer => '选择一个选项，或输入其他答案。';

  @override
  String get select_one_or_more_options_then_continue => '选择一个或多个选项，然后继续。';

  @override
  String get select_text => '选择文本';

  @override
  String get send => '发送';

  @override
  String send_failed(Object error) {
    return '发送失败：$error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm => '已发送 — 正在等待 Hermes 确认。';

  @override
  String get sent_hermes_is_still_working => '已发送 — Hermes 仍在处理。完成后回复会显示在这里。';

  @override
  String get send_message => '发送消息';

  @override
  String get send_test_notification => '发送测试通知';

  @override
  String get session_sources => '会话来源';

  @override
  String get session_deleted_from_remote_hermes => '已从远程 Hermes 中删除会话。';

  @override
  String session_search_failed(Object error) {
    return '会话搜索失败：$error';
  }

  @override
  String get set_profile_default => '设为默认配置档案';

  @override
  String get settings => '设置';

  @override
  String get share_to_hermes => '分享到 Hermes';

  @override
  String get show_passphrase => '显示密码短语';

  @override
  String get show_message_metadata_description => '用于调试：显示每条消息存储的字段';

  @override
  String get signal_messages => 'Signal 消息';

  @override
  String get skills => '技能';

  @override
  String skills_2(Object count) {
    return '技能（$count）';
  }

  @override
  String get skills_and_tools => '技能与工具';

  @override
  String get skip => '跳过';

  @override
  String get slack_chats => 'Slack 聊天';

  @override
  String source(Object source) {
    return '来源：$source';
  }

  @override
  String get space_actions => '空间操作';

  @override
  String get spaces => '空间';

  @override
  String get speak_to_hermes => '对 Hermes 说话';

  @override
  String get speech_recognition_is_unavailable => '语音识别不可用';

  @override
  String get spoken_replies => '语音回复';

  @override
  String get spoken_replies_off => '语音回复已关闭';

  @override
  String get spoken_replies_on => '语音回复已开启';

  @override
  String get stalled_no_update_from_hermes => '已停滞 — 未收到来自 Hermes 的更新';

  @override
  String get start_something_new => '开启新任务';

  @override
  String get start_voice_input => '开始语音输入';

  @override
  String get starting_hermes => '正在启动 Hermes…';

  @override
  String design_artifact_revision(int n) {
    return '修订版 $n';
  }

  @override
  String get design_artifact_superseded => '已被取代';

  @override
  String get design_artifact_latest => '最新';

  @override
  String get design_artifact_current => '当前显示';

  @override
  String get design_artifact_revisions => '修订版';

  @override
  String get design_artifact_open_full_view => '在完整视图中打开';

  @override
  String design_artifact_based_on(int n) {
    return '基于修订版 $n';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title，修订版 $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title，修订版 $n，已被取代';
  }

  @override
  String get full_view_reply => '回复';

  @override
  String get still_loading_your_projects => '正在加载你的项目。';

  @override
  String get stop => '停止';

  @override
  String get stop_response => '停止响应';

  @override
  String get stop_voice_input => '停止语音输入';

  @override
  String get submitted_waiting_for_hermes => '已提交，等待 Hermes 响应';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      '建议项目并从你的更正中学习';

  @override
  String get summarize_the_attached_content => '总结附件内容。';

  @override
  String summarize_this_content(Object text) {
    return '总结此内容：\n\n$text';
  }

  @override
  String get switch_profile => '切换配置档案';

  @override
  String get system => '系统';

  @override
  String get take_photo => '拍照';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      '点击 + 添加远程 Hermes 网关\n(API Server，端口 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat => '点击 + 按钮开始新的聊天';

  @override
  String get telegram_messages => 'Telegram 消息';

  @override
  String get terminal_sessions => '终端会话';

  @override
  String get test_notification_body => '如果你能看到这条通知，说明通知功能正常。';

  @override
  String get test_notification_sent => '已发送测试通知。';

  @override
  String get test_notification_title => 'Hermes 通知测试';

  @override
  String get test_notification_unsupported => '无法发送通知——请检查系统是否允许通知。';

  @override
  String get text_size => '文字大小';

  @override
  String get text_size_preview => '文字大小预览';

  @override
  String text_size_2(Object label) {
    return '文字大小：$label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely => '无法安全存储 API 密钥。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      '该项目将移至“已归档”。其聊天和文件将保持完整，你可以随时恢复它。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      '该项目将移至“已归档”。其聊天和文件将保持完整，你可以稍后恢复它。';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      '当前配置档案未返回任何可选模型。';

  @override
  String get the_backup_could_not_be_exported => '无法导出备份。';

  @override
  String get the_backup_could_not_be_restored => '无法恢复备份。';

  @override
  String get the_connection_could_not_be_deleted_safely => '无法安全删除连接。';

  @override
  String get the_connection_could_not_be_stored_securely => '无法安全存储连接。';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      '无法安全存储仪表盘凭据。';

  @override
  String get the_detached_reply_failed => '已分离的回复失败。';

  @override
  String the_detached_reply_failed_2(Object error) {
    return '已分离的回复失败：$error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      '该文件包含你的 API 密钥和仪表盘密码，因此已加密。没有此密码短语，备份将无法恢复。';

  @override
  String get the_last_turn_failed => '上一轮对话失败';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return '本地连接存储似乎已损坏 ($errorType)。你可以重置已保存的连接并重新开始。网关上的聊天记录不受影响。';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      '该模型仅将你的问题重写为简短的全文查询。Hermes 使用已在主机上配置的提供方凭据。';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      '服务器尚未报告此项目的文件夹。全局文件仍可在“更多”中查看。';

  @override
  String get the_turn_failed => '本轮对话失败';

  @override
  String get the_two_passphrases_do_not_match => '两次输入的密码短语不匹配。';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      '该值将直接发送至当前活动的 Hermes 网关，不会被此 Android 应用保存。';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      '此服务器文件夹中没有可见文件。';

  @override
  String get thinking_effort => '思考强度';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      '此 Hermes 网关尚不支持打开项目。请更新服务器上的 Hermes 以在手机上浏览项目。';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      '此 Hermes 网关版本旧于服务端项目功能，因此聊天仅在此设备上分组。请更新 Hermes 以在多台设备间共享相同项目。';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      '此项目需要先添加文件夹才能在其中开始聊天。添加文件夹后请重试。';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      '此聊天在 Desktop 会话中暂无可用消息。';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      '这将在 Hermes 中创建永久规则。确认前请仔细检查完整命令。';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      '此网关尚不支持托管项目。请更新网关以在各设备间整理聊天。';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      '这将永久删除该项目。聊天记录不会被删除；它们将返回至未分配状态。';

  @override
  String get legacy_notice_live_only => '回复不会在后台继续';

  @override
  String get this_week => '本周';

  @override
  String get titles_previews_and_models => '标题、预览与模型';

  @override
  String get trigger_now => '立即触发';

  @override
  String get turn_completed => '本轮对话已完成';

  @override
  String get turn_failed => '对话失败';

  @override
  String get turn_failed_description => '后台对话以错误结束。';

  @override
  String get turn_recovery_failed => '对话恢复失败';

  @override
  String get unable_to_prepare_this_file_try_another_one => '无法准备此文件，请尝试其他文件。';

  @override
  String get unable_to_prepare_this_image_try_another_one => '无法准备此图片，请尝试其他图片。';

  @override
  String unable_to_prepare(Object name) {
    return '无法准备 $name。';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      '无法读取所选图片，已保留当前选择。';

  @override
  String get unassigned => '未分配';

  @override
  String get unassigned_chats => '未分配的聊天';

  @override
  String get untitled_chat => '未命名聊天';

  @override
  String get untitled_session => '未命名会话';

  @override
  String get update_api_key => '更新 API 密钥';

  @override
  String get upload_failed => '上传失败';

  @override
  String get upload_failed_tap_retry => '上传失败 • 点击重试';

  @override
  String uploading(Object index, Object name, Object total) {
    return '正在上传 $index/$total：$name';
  }

  @override
  String get use_as_is => '直接使用';

  @override
  String get use_at_least_8_characters => '请使用至少 8 个字符。';

  @override
  String get use_for_cron_jobs_backed_by_scripts => '用于由脚本支持的 Cron 任务。';

  @override
  String get use_on_device => '使用设备端';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      '使用附件内容识别并填写相关文档或表单字段。提交任何内容前请先询问。';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return '使用此内容识别并填写相关文档或表单字段。提交任何内容前请先询问：\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      '用于托管路径前缀以及“设置”、“记忆”、“技能”和“Cron”标签页。若需开放仪表盘，可将用户名/密码留空；若反向代理已注入仪表盘认证，请启用代理模式。';

  @override
  String get username_optional => '用户名（可选）';

  @override
  String using(Object displayName) {
    return '正在使用 $displayName…';
  }

  @override
  String get show_message_metadata => '显示消息元数据';

  @override
  String get voice => '语音';

  @override
  String voice_setup_failed(Object error) {
    return '语音设置失败：$error';
  }

  @override
  String get waiting_for_your_input => '等待你的输入';

  @override
  String get what_hermes_knows_how_to_do => 'Hermes 能够做的事情';

  @override
  String get what_should_the_agent_do => '要让 Agent 做什么？';

  @override
  String get whatsapp_messages => 'WhatsApp 消息';

  @override
  String get which_project => '哪个项目？';

  @override
  String get workspace => '工作区';

  @override
  String get wrap_lines => '自动换行';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return '最多可附加 $maxRemoteAttachmentDrafts 个项目。';
  }

  @override
  String get your_answer => '你的回答';

  @override
  String get e_g_dashboard => '例如 /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      '例如 /dashboard（/api/ 之前的代理路径）';

  @override
  String get e_g_profile_peter => '例如 /profile/peter';

  @override
  String get e_g_sol => '例如 sol';

  @override
  String get e_g_0_9_or_every_2h => '例如 0 9 * * * 或 every 2h';

  @override
  String get e_g_daily_backup => '例如每日备份';

  @override
  String downloaded(Object filename) {
    return '已下载 $filename';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50、100.x.y.z 或 hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      '例如 /profile/peter（/api/ 和 /v1/ 之前的代理路径）';

  @override
  String and_more(Object count) {
    return '以及另外 $count 个';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个聊天',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · 仅在此设备上';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个空间',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => '无需创建新项目';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个项目待创建',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '已迁移 $linkedSessions 个聊天 · 已创建 $createdProjects 个项目';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions 个聊天保留在本地空间中，可安全重试。';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • 推荐：小巧且经济';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count 条消息 • $model • $time';
  }

  @override
  String get this_chat => '此聊天';

  @override
  String get profile_default => '配置档案默认值';

  @override
  String minutes_ago(Object count) {
    return '$count 分钟前';
  }

  @override
  String hours_ago(Object count) {
    return '$count 小时前';
  }

  @override
  String days_ago(Object count) {
    return '$count 天前';
  }

  @override
  String get now_label => '刚刚';

  @override
  String get latest_label => '最新';

  @override
  String get new_activity_label => '新动态';

  @override
  String new_count_indicator(Object count) {
    return '$count 条新消息';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条新消息',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '已完成 $count 个委派任务';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '$count 个委派任务进行中';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## 你';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => '操作';

  @override
  String get destination_label => '目标';

  @override
  String get preview_label => '预览';

  @override
  String get share_action_summarize => '总结';

  @override
  String get share_action_explain => '解释';

  @override
  String get share_action_research => '研究';

  @override
  String get share_action_remember => '记住';

  @override
  String get text_size_small => '小';

  @override
  String get text_size_default => '默认';

  @override
  String get text_size_large => '大';

  @override
  String get text_size_extra_large => '特大';

  @override
  String get text_size_use_system_description => '完全使用 Android 辅助功能文字大小。';

  @override
  String text_size_percent_description(Object percent) {
    return 'Android 文字大小的 $percent%。';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '已跳过 $count 个文件：超出限制、大小超限、无法读取或文件名包含敏感信息。';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort 现仅应用于此聊天。';
  }

  @override
  String get reasoning_minimal => '极简';

  @override
  String get reasoning_low => '低';

  @override
  String get reasoning_medium => '中';

  @override
  String get reasoning_high => '高';

  @override
  String get reasoning_max => '最大';

  @override
  String get reasoning_ultra => '极致';

  @override
  String get status_running => '运行中';

  @override
  String get status_failed => '已失败';

  @override
  String get status_done => '完成';

  @override
  String get status_idle => '空闲';

  @override
  String get upload_status_uploading => '正在上传';

  @override
  String get upload_status_uploaded => '已上传';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个附件',
    );
    return '$_temp0';
  }

  @override
  String get action_create => '创建';

  @override
  String get action_rename => '重命名';

  @override
  String get action_archive => '归档';

  @override
  String get action_restore => '恢复';

  @override
  String get action_delete => '删除';

  @override
  String get migrate => '迁移';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已分配聊天',
    );
    return '$_temp0';
  }

  @override
  String get date_today => '今天';

  @override
  String get date_yesterday => '昨天';

  @override
  String get date_earlier => '更早';

  @override
  String get nav_home => '主页';

  @override
  String get nav_more => '更多';

  @override
  String get status_completed => '已完成';

  @override
  String get filter_all => '全部';

  @override
  String get filter_recent => '最近';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  密钥：$status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \n通过 `$provider`';
  }

  @override
  String get deny => '拒绝';

  @override
  String get connect => '连接';

  @override
  String get appearance => '外观';

  @override
  String get connection_section => '连接';

  @override
  String get about => '关于';

  @override
  String version_label(Object version) {
    return '版本 $version';
  }

  @override
  String get matched => '已匹配';

  @override
  String get search => '搜索';

  @override
  String get on => '开';

  @override
  String get off => '关';

  @override
  String get reasoning_off => '关';

  @override
  String get hermes_response_ready => 'Hermes 回复已就绪';

  @override
  String get admin_password_needed => '需要管理员密码';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      'Hermes 需要 sudo 密码来执行挂起的终端命令。';

  @override
  String get sudo_password => 'sudo 密码';

  @override
  String get secret_needed => '需要密钥';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes 需要为待处理的技能提供一个密钥。';

  @override
  String get secret_value => '密钥值';

  @override
  String get attached_file => '已附加文件';

  @override
  String get pin_on_this_device => '在此设备上置顶';

  @override
  String get unpin_on_this_device => '在此设备上取消置顶';

  @override
  String get pinned_on_this_device => '在此设备上置顶的聊天';

  @override
  String get could_not_save_chat_pin => '无法在此设备上保存聊天置顶';

  @override
  String get update_available => '有可用更新';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'GitHub 上已有更新的 Hermes Android 版本。';

  @override
  String get release_notes => '发行说明';

  @override
  String get view_release => '查看发行版';

  @override
  String get skip_this_version => '跳过此版本';

  @override
  String get later => '稍后';

  @override
  String get check_for_updates => '检查更新';

  @override
  String get check_for_updates_on_launch => '启动时检查更新';

  @override
  String get you_re_on_the_latest_version => '已是最新版本。';

  @override
  String get couldn_t_check_for_updates => '无法检查更新。';

  @override
  String get chat_density => '聊天密度';

  @override
  String chat_density_2(Object label) {
    return '聊天密度：$label';
  }

  @override
  String get chat_density_comfortable => '舒适';

  @override
  String get chat_density_compact => '紧凑';

  @override
  String get chat_density_comfortable_description => '每条消息上方带有发送者标签的更宽松气泡。';

  @override
  String get chat_density_compact_description => '更紧凑的无标签气泡，屏幕上可以显示更多消息。';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      '紧凑模式会去掉 You 和 Hermes 标签，并缩小气泡内边距、间距和两侧边距。';

  @override
  String get material_you_fork_build => 'Material You 分支版';

  @override
  String get fork_repository_on_github => 'GitHub 上的分支';

  @override
  String get upstream_project => '上游项目';

  @override
  String get color_label => '颜色';

  @override
  String get color_wallpaper => '壁纸';

  @override
  String get color_hermes_gold => 'Hermes 金';

  @override
  String get color_blue => '蓝色';

  @override
  String get color_green => '绿色';

  @override
  String get color_purple => '紫色';

  @override
  String get color_pink => '粉色';

  @override
  String get color_wallpaper_description => '与壁纸一致';

  @override
  String get color_wallpaper_unavailable => '壁纸取色需要 Android 12 或更高版本';

  @override
  String get pure_black => '纯黑';

  @override
  String get pure_black_description => '深色主题使用黑色背景';

  @override
  String search_connection(String label) {
    return '搜索 $label';
  }

  @override
  String get more_approval_options => '更多允许方式';

  @override
  String get appearance_summary => '主题、颜色、文字大小和聊天密度';

  @override
  String get theme_label => '主题';

  @override
  String get text_and_chats => '文字和聊天';

  @override
  String get appearance_preview_question => '回复会是什么样子？';

  @override
  String get appearance_preview_answer => '就像这样——你的颜色，你的文字大小。';

  @override
  String get chat_icons => '聊天图标';

  @override
  String get chat_icons_letter => '字母';

  @override
  String get chat_icons_on_device => '设备上';

  @override
  String get chat_icons_by_hermes => '由 Hermes 选择';

  @override
  String get chat_icons_letter_blurb => '使用聊天标题的首字母，所有聊天使用同一形状。';

  @override
  String get chat_icons_on_device_blurb => '在本机根据聊天标题匹配图标。即时且私密，但只认识常见话题。';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes 读取每个聊天标题，从 Material 图标中选择一个。在 Hermes 回复前，新聊天显示设备上匹配的图标。';

  @override
  String get chat_icons_mixed_shapes => '多种形状';

  @override
  String get chat_icons_mixed_shapes_description => '每个聊天保留一个随机选择的形状';

  @override
  String get chat_icons_relabel => '重新标记所有聊天';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return 'Hermes 已标记 $labelled 个 · $waiting 个等待中';
  }

  @override
  String chat_icons_privacy(String connection) {
    return '只会把聊天标题分批发送到 $connection 上的一个隐藏聊天，并使用此配置文件的默认模型。';
  }

  @override
  String get activity_thinking => '思考中';

  @override
  String activity_failed_label(String summary) {
    return '失败：$summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return '已停止：$summary';
  }

  @override
  String get activity_state_running => '运行中';

  @override
  String get activity_state_completed => '已完成';

  @override
  String get activity_state_failed => '失败';

  @override
  String get activity_show_details => '显示详情';

  @override
  String get improvement_label => '改进：';

  @override
  String get activity_hide_details => '隐藏详情';

  @override
  String activity_completed_in(String duration) {
    return '用时 $duration 完成';
  }

  @override
  String activity_failed_after(String duration) {
    return '$duration 后失败';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return '已工作 $duration';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已执行 $count 个步骤',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个失败',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => '显示步骤';

  @override
  String get turn_fold_hide_steps => '隐藏步骤';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours小时$minutes分';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes分$seconds秒';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds秒';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已运行 $count 条命令',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已读取 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已编辑 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已执行 $count 次搜索',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已使用 $tool $count 次',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => '命令执行';

  @override
  String get activity_sheet_arguments => '参数';

  @override
  String get activity_sheet_output => '输出';

  @override
  String get activity_sheet_output_truncated => '输出已截断';

  @override
  String get activity_sheet_details => '详情';

  @override
  String get thread_state_running => '运行中';

  @override
  String get thread_state_needs_you => '需要你处理';

  @override
  String get thread_state_done => '已完成';

  @override
  String get thread_state_failed => '失败';

  @override
  String get thread_state_stopped => '已停止';

  @override
  String get thread_state_queued => '排队中';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => '线程';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => '运行中';

  @override
  String get kanban_status_queued => '排队中';

  @override
  String get kanban_status_blocked => '已阻塞';

  @override
  String get kanban_status_review => '审核中';

  @override
  String get kanban_status_done => '已完成';

  @override
  String get kanban_read_only => '此处只读 · 无法引导或停止';

  @override
  String get kanban_latest_update => '最新进展';

  @override
  String get kanban_why_blocked => '阻塞原因';

  @override
  String get kanban_run_transcript => '运行记录';

  @override
  String get kanban_run_history => '运行历史';

  @override
  String kanban_run_label(int number, String status) {
    return '第 $number 次运行 · $status';
  }

  @override
  String get kanban_run_interrupted => '已中断';

  @override
  String get kanban_run_failed => '失败';

  @override
  String get kanban_run_timed_out => '超时';

  @override
  String get kanban_run_released => '已退回队列';

  @override
  String get kanban_run_unknown => '状态未知';

  @override
  String get kanban_no_run_yet => '尚未运行';

  @override
  String get kanban_no_run_yet_body => '任务正在排队。工作进程启动后，活动会显示在这里。';

  @override
  String get kanban_no_transcript => '此次运行没有可用记录。';

  @override
  String get kanban_transcript_failed => '无法加载记录。';

  @override
  String get threads_all => '全部';

  @override
  String get threads_paused_chip => '已暂停';

  @override
  String get threads_title => '线程';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '已使用 $used/$limit 个槽位';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个活动线程',
      zero: '没有运行中的线程',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => '较早的线程';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此对话中已完成 $count 个',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => '停止线程';

  @override
  String get threads_stop_all => '全部停止';

  @override
  String get threads_stop_all_title => '停止所有线程？';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这会中断此对话中正在运行的 $count 个线程。',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => '暂停新线程';

  @override
  String get threads_resume_new => '恢复新线程';

  @override
  String get threads_pause_gateway_wide => '暂停此网关上所有对话的新线程。正在运行的线程会继续。';

  @override
  String get threads_paused_gateway_wide => '此网关上所有对话的新线程均已暂停。';

  @override
  String threads_action_failed(String error) {
    return '无法连接网关：$error';
  }

  @override
  String get threads_already_finished => '该线程已经结束。';

  @override
  String thread_of_chat(String chat) {
    return '$chat 的线程';
  }

  @override
  String get thread_live => '实时';

  @override
  String get thread_task_title => '协调者交给的任务';

  @override
  String get thread_history_unavailable => '无法加载已保存的记录。';

  @override
  String get thread_history_partial => '更早的步骤不可用。';

  @override
  String get thread_live_tail_truncated => '正在显示最近的活动。更早的步骤会在线程结束后显示。';

  @override
  String get thread_no_activity_yet => '此线程暂无内容。';

  @override
  String get thread_live_unavailable => '此线程的实时进度目前不可用。完整记录会在线程结束后显示。';

  @override
  String get thread_live_failed => '无法加载实时进度。将自动重试。';

  @override
  String get thread_queued_waiting => '正在等待空闲槽位';

  @override
  String thread_queue_position(int position) {
    return '排在第 $position 位';
  }

  @override
  String get thread_steer_hint => '引导此线程…';

  @override
  String get thread_steer_send => '引导';

  @override
  String get thread_steer_sent => '引导已排队，将在线程的下一步生效。';

  @override
  String get thread_steer_acknowledged => '线程已收到你的引导。';

  @override
  String get thread_steer_did_not_land => '线程在引导送达前已结束。文字已保留，你可以把它作为后续请求发送。';

  @override
  String get thread_steer_unsupported => '此线程不接受引导。';

  @override
  String get thread_steer_unavailable_gateway => '此网关无法引导线程。';

  @override
  String thread_steer_failed(String error) {
    return '无法发送引导：$error';
  }

  @override
  String get thread_follow_up_hint => '发送后续请求…';

  @override
  String get thread_follow_up_send => '继续线程';

  @override
  String get thread_continue_queued => '后续请求已排队，有空闲槽位时开始。';

  @override
  String get thread_continue_started => '线程已重新运行。';

  @override
  String thread_continue_rejected(String reason) {
    return '网关拒绝了后续请求：$reason';
  }

  @override
  String thread_continue_failed(String error) {
    return '无法发送后续请求：$error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已启动 $count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · 已完成';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · 失败';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · 已停止';
  }

  @override
  String get thread_report_no_summary => '线程没有返回摘要。';

  @override
  String get thread_report_show_full => '显示完整报告';

  @override
  String get thread_report_show_less => '收起';

  @override
  String get thread_open => '打开线程';

  @override
  String thread_continue_dialog_title(String goal) {
    return '继续 $goal';
  }

  @override
  String get thread_continue_dialog_hint => '接下来要它做什么？';

  @override
  String thread_update_title(String goal) {
    return '$goal · 进展';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal 提问';
  }

  @override
  String thread_updates_merged(int count) {
    return '已合并 $count 条进展';
  }

  @override
  String get thread_reply => '回复';

  @override
  String get thread_let_coordinator_decide => '交给协调者决定';

  @override
  String thread_reply_dialog_title(String goal) {
    return '回复 $goal';
  }

  @override
  String get thread_reply_hint => '你的回答';

  @override
  String thread_question_answered_by_you(String answer) {
    return '你的回答：$answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return '协调者的回答：$answer';
  }

  @override
  String get thread_question_answered => '已回答。';

  @override
  String get thread_question_answered_coordinator_plain => '协调者已回答。';

  @override
  String get thread_question_deciding => '已请协调者决定…';

  @override
  String get thread_question_expired => '未获回答已过期。线程已继续执行。';

  @override
  String get thread_question_cancelled => '线程已不再等待。';

  @override
  String get thread_question_closed => '已不再等待回答。';

  @override
  String thread_reply_failed(String error) {
    return '无法发送回复：$error';
  }

  @override
  String get coordinator_mode => '协调者模式';

  @override
  String get coordinator_mode_subtitle => '把耗时的工作交给线程';

  @override
  String get coordinator_mode_unavailable => '需要更新网关';

  @override
  String get coordinator_default_new_chats => '新对话使用协调者模式';

  @override
  String get coordinator_default_new_chats_subtitle => '主对话会把较长的工作交给后台线程。';

  @override
  String coordinator_mode_failed(String error) {
    return '无法更改协调者模式：$error';
  }

  @override
  String approval_from_thread(String goal) {
    return '来自线程：$goal';
  }

  @override
  String get thread_notification_finished_title => '线程已完成';

  @override
  String get thread_notification_failed_title => '线程失败';

  @override
  String get thread_notification_question_title => '有线程需要你处理';

  @override
  String get thread_notification_private_finished => '有线程已结束。';

  @override
  String get thread_notification_private_attention => '有线程需要你关注。';

  @override
  String get notification_hide_content => '隐藏通知内容';

  @override
  String get notification_hide_content_subtitle => '线程通知只提示线程已结束或需要关注。';

  @override
  String get surfaces_setting_title => '允许 Hermes 显示交互式卡片';

  @override
  String get surfaces_setting_subtitle => '回答可以以带控件的卡片形式出现。从下次连接起生效。';

  @override
  String get surface_untitled => '卡片';

  @override
  String get surface_status_streaming => 'Hermes 正在绘制此卡片…';

  @override
  String get surface_stream_drawing => '正在绘制…';

  @override
  String get surface_stream_drawing_controls => '正在绘制… 卡片完成后按钮即可使用';

  @override
  String get surface_stream_arriving => '卡片即将到达';

  @override
  String surface_stream_ready(Object title) {
    return '$title，卡片已就绪';
  }

  @override
  String get surface_stream_failed => '无法完成此卡片。';

  @override
  String get surface_status_waiting => 'Hermes 正在等待你的回答';

  @override
  String get surface_status_answered => '已回答';

  @override
  String get surface_status_loading => '正在加载卡片…';

  @override
  String get surface_note_unsupported => '显示文本：此应用还无法绘制这张卡片。';

  @override
  String get text_only_turn_mark => '由本地模型回答，仅文本';

  @override
  String get surface_note_failed => '显示文本：无法绘制这张卡片。';

  @override
  String get surface_note_removed => '此卡片已移除。';

  @override
  String get surface_note_error => 'Hermes 未能完成这张卡片。';

  @override
  String get surface_note_unavailable => '显示文本：无法加载卡片。';

  @override
  String get surface_action_failed => '未能发送，请重试。';

  @override
  String get surface_action_busy => 'Hermes 正忙，请稍后重试。';

  @override
  String get surface_action_stale => '此卡片已更改，正在显示最新版本。';

  @override
  String get surface_action_closed => '此卡片不再接受操作。';

  @override
  String get surface_action_sent => '已发送给 Hermes';

  @override
  String get surface_local_change_not_kept => '您之前的更改未保留，此卡片在此期间已更新。';

  @override
  String get artifact_poster_capture_failed => '无法为此页面生成预览。';

  @override
  String get surface_a11y_status_ok => '正常';

  @override
  String get surface_a11y_status_warning => '警告';

  @override
  String get surface_a11y_status_error => '错误';

  @override
  String get surface_a11y_status_info => '信息';

  @override
  String get surface_a11y_status_pending => '待处理';

  @override
  String get surface_a11y_status_running => '进行中';

  @override
  String get surface_a11y_trend_up => '上升';

  @override
  String get surface_a11y_trend_down => '下降';

  @override
  String get surface_a11y_trend_flat => '无变化';

  @override
  String get surface_a11y_progress_unknown => '进行中';

  @override
  String get surface_expand => '展开';

  @override
  String get canvas_empty => '此画布为空。打开它开始绘制。';

  @override
  String canvas_elements_count(Object count) {
    return '元素：$count';
  }

  @override
  String canvas_edges_count(Object count) {
    return '连线：$count';
  }

  @override
  String canvas_edited(Object time) {
    return '编辑于 $time';
  }

  @override
  String canvas_preview_partial(Object count) {
    return '此预览中未显示：$count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return '画布预览。$summary';
  }

  @override
  String get canvas_card_stale => '已过期';

  @override
  String canvas_card_stale_since(Object time) {
    return '已过期 · 上次读取 $time';
  }

  @override
  String get canvas_card_never_read => '已过期 · 从未读取';

  @override
  String get canvas_status_running => '运行中';

  @override
  String get canvas_status_waiting => '等待中';

  @override
  String get canvas_status_done => '已完成';

  @override
  String get canvas_status_failed => '失败';

  @override
  String get canvas_status_open => '打开';

  @override
  String get canvas_status_closed => '已关闭';

  @override
  String get canvas_status_unknown => '未知';

  @override
  String get canvas_mode_edit => '编辑中';

  @override
  String get canvas_mode_read => '只读';

  @override
  String get canvas_read_unsupported => '此网关无法保存画布编辑。';

  @override
  String get canvas_read_closed => '此画布已关闭。';

  @override
  String get canvas_read_offline => '已离线。重新连接后可继续编辑。';

  @override
  String get canvas_offline_queued => '已离线。重新连接后将保存你的编辑。';

  @override
  String get canvas_note_edits_lost => '部分编辑未能保存。正在显示已保存的画布。';

  @override
  String get canvas_note_refused => '该编辑被拒绝。正在显示已保存的画布。';

  @override
  String canvas_note_limit(Object limit) {
    return '该编辑超出画布限制：$limit。';
  }

  @override
  String get canvas_note_action_unavailable => '此网关尚不支持从画布执行该操作。';

  @override
  String get canvas_note_ref_unavailable => '无法打开。';

  @override
  String get canvas_note_export_failed => '无法导出画布。';

  @override
  String get canvas_note_image_failed => '无法添加该图片。';

  @override
  String get canvas_note_dismiss => '关闭';

  @override
  String get canvas_share => '以图片分享';

  @override
  String get canvas_add_image => '添加图片';

  @override
  String get canvas_unavailable => '此设备无法显示画布。';

  @override
  String get mock_studio_unavailable => '此设备无法显示 Studio。下方是模型稿的说明。';

  @override
  String canvas_selection_chip(Object label) {
    return '关于：$label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return '关于：$label，+$count';
  }

  @override
  String get canvas_selection_clear => '清除画布选择';

  @override
  String get canvas_selection_not_sent => '此网关尚不能接收画布选择。你的消息将不带选择发送。';

  @override
  String canvas_ref_last_read(Object time) {
    return '上次读取 $time';
  }

  @override
  String get canvas_ref_thread => '线程';

  @override
  String get canvas_ref_bead => '任务';

  @override
  String get canvas_ref_session => '聊天';

  @override
  String get canvas_ref_artifact => '文件';

  @override
  String get canvas_ref_close => '关闭';

  @override
  String get workspace_close => '关闭工作区';

  @override
  String get workspace_divider_label => '调整窗格大小';

  @override
  String surface_action_chose(Object choice) {
    return '你选择了：$choice';
  }

  @override
  String get surface_image_load => '加载图片';

  @override
  String get surface_image_placeholder => '图片';

  @override
  String get surface_table_yes => '是';

  @override
  String get surface_table_no => '否';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return '表格，$rows 行。列：$columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return '最新值 $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count 个值，从 $low 到 $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return '数值：$values';
  }

  @override
  String get surface_source_not_stated => '未注明来源';

  @override
  String get surface_provenance_estimate => '估计';

  @override
  String get surface_provenance_illustration => '示意';

  @override
  String get surface_a11y_estimated => '估计值';

  @override
  String get surface_a11y_illustrative => '示意性';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level 区间';
  }

  @override
  String get surface_a11y_interval => '含区间';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return '区间 $lo 至 $hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return '以表格显示：$reason';
  }

  @override
  String get surface_chart_table_x => '项目';

  @override
  String get surface_chart_table_value => '数值';

  @override
  String surface_chart_unfit_slices(int count) {
    return '$count 个扇区超出饼图可显示的数量';
  }

  @override
  String get surface_chart_unfit_mixed_x => 'x 值混合了数字和文本';

  @override
  String get surface_chart_unfit_values => '部分值不是数字';

  @override
  String get surface_chart_unfit_points => '点数超出图表可绘制的上限';

  @override
  String get surface_chart_unfit_failed => '无法绘制图表';

  @override
  String get kanban_board_summary_as_of_fixture => '示例';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return '节点：$nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return '连接：$edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from 到 $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return '分组 $name：$members';
  }

  @override
  String get surface_diagram_expand => '展开图表';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个节点',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => '在画布中打开';

  @override
  String get surface_diagram_canvas_unavailable => '此连接无法打开画布。';

  @override
  String get surface_diagram_canvas_failed => '无法打开画布。';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 条连线放不进画布，已省略。',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个参与者',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => '显示所有参与者';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return '参与者：$actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 到 $to：$label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 到 $to，无需等待：$label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from 回复 $to：$label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from，对自身：$label';
  }

  @override
  String get surface_frames_previous => '上一步';

  @override
  String get surface_frames_next => '下一步';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return '第 $current 步，共 $total 步：$note';
  }

  @override
  String get surface_frames_list => '全部步骤';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => '推荐';

  @override
  String get surface_choose => '选择';

  @override
  String surface_a11y_choose(Object option) {
    return '选择 $option';
  }

  @override
  String get surface_a11y_file => '文件';

  @override
  String get surface_a11y_file_image => '图片文件';

  @override
  String get surface_a11y_file_artifact => '工件';

  @override
  String get surface_form_closed_interrupted => '此表单已关闭：本轮已停止。';

  @override
  String get surface_form_closed_timeout => '此表单已关闭：未在限定时间内作答。';

  @override
  String surface_answer_receipt(Object answer) {
    return '你的回答：$answer';
  }

  @override
  String surface_source_mcp(String source) {
    return '来自 $source';
  }

  @override
  String get surface_inspector_setting_title => '卡片检查器';

  @override
  String get surface_inspector_setting_subtitle =>
      '长按交互式卡片可查看其 ID、修订号和数据。用于调试。';

  @override
  String get surface_inspector_title => '卡片详情';

  @override
  String get surface_inspector_id => '界面 ID';

  @override
  String get surface_inspector_name => '名称';

  @override
  String get surface_inspector_renderer => '渲染器';

  @override
  String get surface_inspector_catalog => '目录';

  @override
  String get surface_inspector_revision => '修订号';

  @override
  String get surface_inspector_status => '状态';

  @override
  String get surface_inspector_validation => '校验';

  @override
  String get surface_inspector_valid => '有效：已绘制';

  @override
  String surface_inspector_fallback(Object reason) {
    return '正在显示备用文本（$reason）';
  }

  @override
  String get surface_inspector_payload => '数据 (JSON)';

  @override
  String get surface_inspector_no_payload => '此卡片没有数据。';

  @override
  String get surface_inspector_fallback_text => '备用文本';

  @override
  String get surface_inspector_show_fallback => '显示备用文本';

  @override
  String get surface_inspector_hide_fallback => '隐藏备用文本';

  @override
  String get surface_inspector_copy => '复制 JSON';

  @override
  String get surface_inspector_copied => '已复制 JSON';

  @override
  String surface_list_more(Object count) {
    return '再显示 $count 项';
  }

  @override
  String get surface_form_closed => '此表单已在未回答的情况下关闭。';

  @override
  String get canvas_note_ref_stale => 'Hermes 无法读取此卡片指向的内容，因此没有可打开的内容。';

  @override
  String get canvas_note_action_sent => '已发送给 Hermes。回复在聊天中。';

  @override
  String get canvas_note_action_failed => '未能发送。请重试。';

  @override
  String get canvas_stopped => '画布已停止。内容没有丢失：重新加载即可继续。';

  @override
  String get canvas_reload => '重新加载画布';

  @override
  String get canvas_ask_selection => '询问所选内容';

  @override
  String get canvas_open_ref_title => '要打开此项吗？';

  @override
  String get canvas_open_ref_untitled => 'Hermes 未读取到标题。';

  @override
  String get canvas_open_ref_open => '打开';

  @override
  String get canvas_open_ref_cancel => '取消';

  @override
  String get canvas_new => '新建画布';

  @override
  String get canvas_new_title_label => '画布标题';

  @override
  String get canvas_new_create => '创建';

  @override
  String get canvas_new_failed => '无法创建画布。';

  @override
  String get project_folder_label => '文件夹';

  @override
  String get project_folder_new_default => '新文件夹(自动创建)';

  @override
  String get project_folder_use_existing => '使用现有文件夹';

  @override
  String get project_folder_clear => '改用新文件夹';

  @override
  String get folder_picker_title => '选择文件夹';

  @override
  String get folder_picker_use_this => '使用此文件夹';

  @override
  String get folder_picker_up => '上一级';

  @override
  String get folder_picker_empty_title => '这里没有文件夹';

  @override
  String get folder_picker_empty_message => '此文件夹没有子文件夹,仍可直接使用。';

  @override
  String get folder_picker_error_title => '无法加载文件夹';

  @override
  String project_created_folder_not_attached(Object error) {
    return '项目已创建,但无法关联文件夹:$error';
  }

  @override
  String get project_filter_chats => '筛选聊天';

  @override
  String get project_show_all => '全部显示';

  @override
  String get project_close_search => '关闭搜索';

  @override
  String get project_no_filtered_chats => '此筛选条件下没有聊天';

  @override
  String get project_no_filtered_chats_message => '选择其他筛选条件。';

  @override
  String get project_no_reported_subfolders => '没有已报告的子文件夹';

  @override
  String get project_no_reported_subfolders_message =>
      '“文件”显示的是网关报告的文件夹路径,而不是主机文件系统的内容。';

  @override
  String get process_complete_kind => '后台进程';

  @override
  String get process_complete_fallback => '后台进程已结束';

  @override
  String get process_complete_report => '发送给 Hermes 的报告';

  @override
  String get process_complete_report_empty => '未保存报告文本';

  @override
  String get user_image_open => '打开图片';

  @override
  String get reply_branch_new_chat => '在新聊天中分支';

  @override
  String get reply_branch_unavailable => '此网关暂不支持从特定回复分支';

  @override
  String get reply_branch_not_saved => '此回复仍在保存中，请稍后再试。';

  @override
  String get reply_branch_refused => '无法从此回复分支';

  @override
  String get reply_branch_uncertain => '无法确认分支。再次点按“在新聊天中分支”即可打开。';

  @override
  String get reply_to_message => '回复';

  @override
  String get reply_quote_label => '回复 Hermes';

  @override
  String get reply_quote_remove => '移除引用';

  @override
  String get approval_card_tool_terminal => '终端';

  @override
  String get approval_card_title => '允许此命令？';

  @override
  String get approval_card_title_action => '允许此操作？';

  @override
  String get approval_outcome_once => '已允许一次';

  @override
  String get approval_outcome_session => '已在本次会话中允许';

  @override
  String get approval_outcome_always => '已始终允许';

  @override
  String get approval_outcome_deny => '已拒绝';

  @override
  String get approval_outcome_expired => '已过期 — 未允许';

  @override
  String get approval_outcome_withdrawn => '已撤回 — 未允许';

  @override
  String get approval_outcome_resolved => '已在别处答复 — 此处不知道所选内容';

  @override
  String get approval_outcome_unknown => '已结束 — 此处结果未知';

  @override
  String get approval_card_inactive => '此处未激活 — 未发送任何答复';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept => '代码不会保存在此设备上';

  @override
  String get canvas_chat_title => '聊天';

  @override
  String get canvas_chat_waiting => '正在等待 Hermes…';

  @override
  String get canvas_chat_waiting_semantics => '正在等待 Hermes';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条新回复',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读回复',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => '没有未读回复';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return '聊天。$status。$action';
  }

  @override
  String get canvas_chat_open => '打开';

  @override
  String get canvas_chat_collapse => '收起';

  @override
  String get canvas_chat_hide => '隐藏聊天';

  @override
  String get canvas_chat_show => '显示聊天';

  @override
  String get canvas_chat_expand => '展开聊天';

  @override
  String get canvas_chat_show_less => '缩小聊天';

  @override
  String get canvas_chat_new_divider => '新';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes 已回复。$status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes 已回复。';

  @override
  String canvas_chat_asked(String label) {
    return '已就 $label 询问 Hermes。正在等待回复。';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '（$tool）';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return '工具：$tool';
  }

  @override
  String get tool_name_terminal => '终端';

  @override
  String get tool_name_read_file => '读取文件';

  @override
  String get tool_name_write_file => '写入文件';

  @override
  String get tool_name_edit_file => '编辑文件';

  @override
  String get tool_name_search_files => '搜索文件';

  @override
  String get tool_name_session_search => '搜索历史对话';

  @override
  String get tool_name_web_search => '网页搜索';

  @override
  String get tool_name_web_page => '网页';

  @override
  String get tool_name_browser => '浏览器';

  @override
  String get tool_name_code => '代码';

  @override
  String get tool_name_read_skill => '读取技能';

  @override
  String get tool_name_inspect_image => '检查图片';

  @override
  String get approval_action_approve_once => '批准一次';

  @override
  String get approval_action_session => '仅限本次会话';

  @override
  String get approval_card_title_decided => '命令审批';

  @override
  String get approval_card_title_action_decided => '操作审批';

  @override
  String get approval_card_show_command => '显示命令';

  @override
  String get approval_card_hide_command => '隐藏命令';

  @override
  String approval_card_decided_by_you(String time) {
    return '由你 · $time';
  }

  @override
  String get approval_notice_title => '等待审批';

  @override
  String approval_notice_in_chat(String chat) {
    return '在 $chat 中';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes 在提问';

  @override
  String get inline_ask_suggested => '建议';

  @override
  String get inline_ask_skipped => '已跳过';

  @override
  String get inline_ask_closed => '已不再需要';

  @override
  String get inline_secret_eyebrow => 'Hermes 需要一个密钥';

  @override
  String get inline_secret_saved => '已保存，已隐藏';

  @override
  String get inline_secret_sent => '已发送，已隐藏';

  @override
  String get inline_secret_show => '显示值';

  @override
  String get inline_secret_hide => '隐藏值';

  @override
  String get inline_secret_where => '直接发送到 Hermes 网关用于其设置。此应用不会保存，也不会在聊天中显示。';

  @override
  String get inline_secret_where_sudo =>
      '仅为此命令直接发送到 Hermes 网关。此应用不会保存，也不会在聊天中显示。';

  @override
  String thread_replied_at(String time) {
    return '你已回复 · $time';
  }

  @override
  String get thread_reply_send => '发送回复';

  @override
  String get agent_sudo_not_now => '暂不';

  @override
  String inline_requests_waiting(int count) {
    return '$count 个请求等待中';
  }

  @override
  String model_progress_loading(String model) {
    return '正在加载 $model';
  }

  @override
  String get model_progress_loading_model => '正在加载模型';

  @override
  String get model_progress_reading => '正在阅读你的消息';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '$tokens 个令牌的聊天记录';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return '加载用时 $seconds 秒';
  }

  @override
  String get model_timing_already_loaded => '已加载';

  @override
  String model_timing_read_in(String seconds) {
    return '阅读用时 $seconds 秒';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '每秒 $rate 个令牌';
  }

  @override
  String get project_board_title => '看板';

  @override
  String project_board_open_count(int count) {
    return '$count 个未关闭';
  }

  @override
  String get project_board_updated_now => '刚刚更新';

  @override
  String project_board_updated_minutes(int minutes) {
    return '$minutes 分钟前更新';
  }

  @override
  String get project_board_col_in_progress => '进行中';

  @override
  String get project_board_col_ready => '就绪';

  @override
  String get project_board_col_blocked => '已阻塞';

  @override
  String get project_board_col_done => '已完成';

  @override
  String get project_board_col_other => '其他未关闭';

  @override
  String project_board_run_title(String epic) {
    return 'Epic 运行 · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '已完成 $done/$total · $live 个进行中';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count 个需要你处理';
  }

  @override
  String get project_board_run_watch => '查看';

  @override
  String get project_board_run_show_all => '显示全部';

  @override
  String get project_board_phase_queued => '排队中';

  @override
  String get project_board_phase_working => '工作中';

  @override
  String get project_board_phase_handed_off => '已移交';

  @override
  String get project_board_phase_verifying => '验证中';

  @override
  String get project_board_phase_landing => '合入中';

  @override
  String get project_board_phase_landed => '已合入';

  @override
  String get project_board_phase_done => '已完成';

  @override
  String get project_board_phase_needs_you => '需要你处理';

  @override
  String project_board_attempt(int n) {
    return '第 $n 次尝试';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String project_board_waiting_on(int count) {
    return '等待 $count 个';
  }

  @override
  String project_board_unlocks(int count) {
    return '解锁 $count 个';
  }

  @override
  String get project_board_unassigned => '未分配';

  @override
  String get project_board_unsupported_title => '此 Hermes 暂不支持';

  @override
  String get project_board_unsupported_body =>
      '此 Hermes 无法读取项目看板。请更新 Hermes，以便在此查看该项目的问题。';

  @override
  String get project_board_no_beads_title => '此项目中没有 Beads';

  @override
  String get project_board_no_beads_body =>
      '此项目的文件夹中没有 .beads 文件夹。请让 Hermes 创建一个，或打开其他项目。';

  @override
  String get project_board_failed_title => '无法读取看板';

  @override
  String get project_board_retry => '重试';

  @override
  String project_board_stale(int minutes) {
    return '$minutes 分钟前的看板 · 正在重新连接';
  }

  @override
  String get project_board_truncated => '仅显示前 500 个未关闭的问题';

  @override
  String get project_board_empty_column => '暂无内容';

  @override
  String project_board_done_newest(int shown, int total) {
    return '显示最新的 $shown 个，共 $total 个';
  }

  @override
  String project_issue_now(String epic) {
    return '当前 · $epic';
  }

  @override
  String get project_issue_open_execution => '打开执行详情';

  @override
  String get project_issue_acceptance => '验收标准';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '已显示的 $total 项中满足 $met 项';
  }

  @override
  String get project_issue_no_evidence => '暂无证据';

  @override
  String project_issue_evidence(String evidence) {
    return '移交证据 · $evidence';
  }

  @override
  String get project_issue_verified => '已通过 Hermes 检查验证';

  @override
  String get project_issue_check_failed => 'Hermes 检查未通过';

  @override
  String get project_issue_description => '描述';

  @override
  String get project_issue_design => '设计';

  @override
  String get project_issue_notes => '备注';

  @override
  String get project_issue_show_more => '显示更多';

  @override
  String get project_issue_show_less => '收起';

  @override
  String get project_issue_unlocks => '解锁';

  @override
  String get project_issue_waiting_on => '等待';

  @override
  String get project_issue_part_of => '所属';

  @override
  String get project_issue_details => '详细信息';

  @override
  String get project_issue_assignee => '负责人';

  @override
  String get project_issue_created => '创建时间';

  @override
  String get project_issue_comments => '评论';

  @override
  String project_issue_closed_because(String reason) {
    return '已关闭：$reason';
  }

  @override
  String get project_issue_copy_id => '复制问题 ID';

  @override
  String get project_issue_copied => '问题 ID 已复制';

  @override
  String get project_issue_failed => '无法读取此问题';

  @override
  String get project_exec_title => '执行';

  @override
  String get project_exec_so_far => '迄今';

  @override
  String get project_exec_attempts => '次尝试';

  @override
  String get project_exec_picked_up => '已领取';

  @override
  String get project_exec_worked => '已处理';

  @override
  String get project_exec_handed_off => '已移交';

  @override
  String get project_exec_verifying => '验证中';

  @override
  String get project_exec_verified => '已验证';

  @override
  String get project_exec_landed => '已合入';

  @override
  String get project_exec_closed => '已在 Beads 中关闭';

  @override
  String get project_exec_not_reported => '未上报';

  @override
  String get project_exec_not_yet => '尚未';

  @override
  String get project_exec_now => '现在';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return '第 $n 次尝试 · $outcome';
  }

  @override
  String get project_exec_attempt_running => '运行中';

  @override
  String project_exec_files(int count) {
    return '已更改 $count 个文件';
  }

  @override
  String project_exec_criteria(int count) {
    return '$count 项标准有证据';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return '已合入于 $sha';
  }

  @override
  String project_exec_failed(String reason) {
    return '失败：$reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return '基于 $sha 的全新检出';
  }

  @override
  String get project_exec_landing_pending => '验证后合并到本次运行的分支';

  @override
  String get project_exec_closed_pending => 'Hermes 仅在合入后才会在 Beads 中关闭该问题';

  @override
  String get project_exec_failed_read => '无法读取此卡片';

  @override
  String get project_board_chip_open => '未关闭';

  @override
  String get project_board_entry => '看板';

  @override
  String get now_line_working => '工作中';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => '当前步骤';

  @override
  String now_line_stalled(int minutes) {
    return '$minutes 分钟没有进展';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current/$total';
  }

  @override
  String get live_step_show_calls => '显示此步骤的工具调用';

  @override
  String get live_step_hide_calls => '隐藏此步骤的工具调用';

  @override
  String get activity_sheet_hermes_said => 'Hermes 说';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此步骤 $count 个调用之一',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return '已启动线程：$title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return '需要你：$question';
  }

  @override
  String thread_marker_failed(String error) {
    return '失败：$error';
  }

  @override
  String get thread_marker_stopped => '已由你停止';

  @override
  String get thread_answer => '回答';

  @override
  String get thread_reply_more => '回复…';

  @override
  String get thread_retry => '重试';

  @override
  String get thread_show => '显示';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个需要你',
      one: '$count 个需要你',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个失败',
      one: '$count 个失败',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个运行中',
      one: '$count 个运行中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个等待中',
      one: '$count 个等待中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已完成',
      one: '$count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程',
      one: '$count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程运行中',
      one: '$count 个线程运行中',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个线程已完成',
      one: '$count 个线程已完成',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => '打开线程托盘';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已完成',
      one: '$count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => '关闭线程托盘';

  @override
  String thread_announce_needs_you(String title) {
    return '$title 需要你';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title 失败了';
  }

  @override
  String get thread_filter_all => '全部';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 份线程报告',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => '全部完成';

  @override
  String thread_reports_stopped(int count) {
    return '$count 个已停止';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本轮 · $count 个线程',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此聊天较早 · $count 个已完成',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '还有 $count 个';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '模型 · $count 次运行',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个不同',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => '不同';

  @override
  String get thread_model_same => '相同模型';

  @override
  String get thread_model_not_reported => '未报告';

  @override
  String thread_model_asked_for(String model) {
    return '请求：$model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条警告',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage => '来自 Claude 对本次运行的用量记录。';

  @override
  String get thread_model_source_response => '来自 Codex 服务器回复中的模型名称。';

  @override
  String get thread_model_source_store => '来自 agy 对这一轮的自身记录。';

  @override
  String get thread_model_source_other => '来自 CLI 对本次运行的自身记录。';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '回答的是 $served，而不是 $requested。';
  }

  @override
  String get thread_model_no_record =>
      'CLI 没有记录本次运行，因此不知道是哪个模型回答的。不会假定是所请求的模型。';

  @override
  String thread_model_ran(String duration) {
    return '运行 $duration';
  }

  @override
  String get thread_model_unfinished => '未完成';

  @override
  String thread_worker_requested(String model) {
    return '$model（已请求）';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return '模型 $model，已由工作者确认';
  }

  @override
  String thread_worker_model_default(String model) {
    return '模型 $model，工作者默认值';
  }

  @override
  String thread_worker_model_configured(String model) {
    return '模型 $model，按配置';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return '已请求模型 $model，尚未确认';
  }

  @override
  String thread_worker_model_plain(String model) {
    return '模型 $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return '请求的模型 $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return '推理强度 $effort，服务器已确认收到';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return '推理强度 $effort，工作者默认值';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return '推理强度 $effort，按配置';
  }

  @override
  String get thread_worker_effort_unavailable => '工作者不提供推理强度设置';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return '已请求推理强度 $effort，尚未确认收到';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return '推理强度 $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return '请求的推理强度 $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次工具调用',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => '工具调用';

  @override
  String get thread_checkpoint_update => '更新';

  @override
  String get thread_checkpoint_question => '问题';

  @override
  String get mock_open_studio => '打开 Studio';

  @override
  String get mock_state_populated => '有数据';

  @override
  String get mock_state_loading => '加载中';

  @override
  String get mock_state_empty => '空';

  @override
  String get mock_state_error => '错误';

  @override
  String get mock_width_compact => '紧凑';

  @override
  String get mock_width_medium => '中等';

  @override
  String get mock_width_expanded => '展开';

  @override
  String get mock_platform_group => '平台';

  @override
  String get mock_width_group => '宽度';

  @override
  String get mock_state_group => '状态';

  @override
  String get mock_more_platforms => '更多平台';

  @override
  String get mock_keep_platforms => '保留平台';

  @override
  String get mock_comment => '评论';

  @override
  String get mock_artboard => '画板';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => '模型稿详情';

  @override
  String get mock_findings_open => '检查结果';

  @override
  String get mock_findings_title => '被检查规则拒绝';

  @override
  String get mock_waive => '对此模型稿豁免';

  @override
  String mock_waive_title(String rule) {
    return '豁免 $rule？';
  }

  @override
  String get mock_waive_reason => '原因';

  @override
  String get mock_waive_reason_hint => '为什么此规则不适用于这里';

  @override
  String get mock_waive_confirm => '豁免';

  @override
  String get mock_waive_failed => '无法豁免该规则。';

  @override
  String get mock_waivers_title => '已豁免的规则';

  @override
  String get mock_no_waivers => '没有已豁免的规则。';

  @override
  String get mock_waiver_remove => '移除豁免';

  @override
  String get mock_comment_hint => '你的评论';

  @override
  String get mock_send_now => '立即发送';

  @override
  String get mock_comment_add => '添加';

  @override
  String get mock_comment_send => '发送';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条评论',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '已完成 $done · 未完成 $open';
  }

  @override
  String get mock_review => '查看';

  @override
  String get mock_send_limit => '一次最多发送 20 条';

  @override
  String get mock_send_unavailable => '此网关暂不支持对模型稿评论。';

  @override
  String get mock_send_failed => '发送失败。你的评论已保留。';

  @override
  String get mock_review_title => '评论';

  @override
  String get mock_review_unsent => '未发送';

  @override
  String get mock_review_open => '未完成';

  @override
  String get mock_review_done => '已完成';

  @override
  String get mock_review_note => '整批备注（可选）';

  @override
  String get mock_show_done_pins => '显示已完成的标记';

  @override
  String get mock_comment_on_part => '评论某个部分…';

  @override
  String get mock_parts_title => '此模型稿的部分';

  @override
  String get mock_parts_empty => '此状态下没有带标签的部分。';

  @override
  String get mock_edit_comment => '编辑评论';

  @override
  String get mock_delete_comment => '删除评论';

  @override
  String get mock_part_removed => '部分已删除';

  @override
  String get mock_reopen => '重新打开';

  @override
  String mock_reopens(int n) {
    return '重新打开 $n';
  }

  @override
  String get mock_done_your_comment => '你的评论';

  @override
  String get mock_done_reply => '回复';

  @override
  String get mock_new_comment => '新评论';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary => '订阅的 Antigravity 和按量计费的 Gemini API';

  @override
  String get route_label_subscription => '订阅';

  @override
  String get route_label_metered => '按量计费';

  @override
  String get route_label_experimental => '实验性';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      '通过 Mac 上的 agy CLI 使用 Gemini，由你的 Antigravity 订阅支付。';

  @override
  String get gemini_status_ready => '就绪';

  @override
  String get gemini_status_not_signed_in => '未登录';

  @override
  String get gemini_status_not_installed => '未安装';

  @override
  String get gemini_status_unknown => '尚未检查';

  @override
  String get gemini_status_unknown_detail =>
      'Antigravity 对话开始或刷新模型列表时，Hermes 会得知此状态。';

  @override
  String get gemini_sign_in_instruction => '在 Mac 上运行一次 `agy` 以登录';

  @override
  String get gemini_install_instruction => '在 Mac 上安装 Antigravity CLI';

  @override
  String get gemini_default_model => '默认模型';

  @override
  String get gemini_agy_default => 'Antigravity 自身的默认值';

  @override
  String get gemini_idle_timeout => '空闲会话关闭时间';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => '使用 Gemini API';

  @override
  String get gemini_paid_per_call => '按调用次数从你的 Google 开发者额度中扣费。';

  @override
  String get gemini_estimate_note => '此处显示的花费是 Hermes 的估算，不是 Google 的账单。';

  @override
  String get gemini_key_ref_label => '1Password 引用';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper => 'Hermes 从 1Password 读取密钥，只保存在内存中。';

  @override
  String get gemini_key_ref_needed => '请先输入密钥的 1Password 引用';

  @override
  String get gemini_key_ref_invalid => '引用以 op:// 开头。密钥本身绝不会被接受。';

  @override
  String get gemini_key_test => '测试';

  @override
  String get gemini_key_works => '密钥可用';

  @override
  String get gemini_key_refused => '来自 1Password 的 Gemini API 密钥被拒绝';

  @override
  String get gemini_key_unreachable => '无法连接 1Password Connect';

  @override
  String get gemini_use_for => '将 Gemini API 用于';

  @override
  String get gemini_use_chats => '对话';

  @override
  String get gemini_use_chats_detail => '你设为 Gemini API 模型的对话';

  @override
  String get gemini_use_delegation => '委派的任务';

  @override
  String get gemini_use_delegation_detail => '要求在 Gemini API 模型上运行的线程和工作进程';

  @override
  String get gemini_use_background => '后台任务';

  @override
  String get gemini_use_background_detail => '标题、摘要、压缩及其他辅助调用';

  @override
  String get gemini_budget => '每月预算（美元）';

  @override
  String get gemini_budget_note => '依据你填写的 Google 开发者额度；未经核实';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '本月 $spent / $budget（估算）';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini API 预算，本月已用 $spent / $budget（估算）';
  }

  @override
  String get gemini_budget_reached => '已达预算';

  @override
  String gemini_budget_warning(int percent) {
    return '已用本月预算的 $percent%';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '本月 $tokens 个令牌 · $calls 次调用';
  }

  @override
  String get gemini_at_limit => '达到上限时';

  @override
  String get gemini_at_limit_stop => '停止';

  @override
  String get gemini_at_limit_fallback => '回退';

  @override
  String gemini_fallback_model(String model, String provider) {
    return '回退会将对话切换到 $model（$provider）';
  }

  @override
  String get route_reason_turn_on_gemini => '请在设置中开启 Gemini API';

  @override
  String get route_reason_link_key => '请在设置中关联 Gemini API 密钥的 1Password 引用';

  @override
  String get route_reason_not_listed => 'Gemini API 未列出此模型';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity 未登录。在 Mac 上运行一次 `agy` 以登录。';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '本月 $spent / $budget';
  }

  @override
  String get route_error_change_model => '更换模型';

  @override
  String get vega_lite_open_live_hint => '打开实时图表，可在其中框选和筛选';

  @override
  String scope_decision_receipt_bound(String project) {
    return '已绑定到 $project';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return '已切换到 $project';
  }

  @override
  String get scope_decision_receipt_allowed_once => '已允许一次';

  @override
  String get scope_decision_receipt_denied => '已拒绝';

  @override
  String chat_title_binding(String name) {
    return '正在绑定到 $name';
  }

  @override
  String get scope_decision_title_project => '项目访问请求';

  @override
  String get scope_decision_title_cross_project => '跨项目访问请求';

  @override
  String get scope_decision_label_current_scope => '当前范围';

  @override
  String get scope_decision_label_destination => '目标';

  @override
  String get scope_decision_label_actor => '请求方';

  @override
  String get scope_decision_label_worker_goal => '工作者目标';

  @override
  String get scope_decision_label_operation => '操作';

  @override
  String get scope_decision_label_target => '路径';

  @override
  String get scope_decision_action_allow_once => '允许一次';

  @override
  String get scope_decision_action_switch => '切换项目';

  @override
  String get scope_decision_action_bind => '绑定项目';

  @override
  String get scope_decision_action_deny => '拒绝';

  @override
  String get scope_decision_scope_current_project => '当前项目';

  @override
  String get scope_decision_scope_quick_chat => '快速聊天（未分配）';

  @override
  String get scope_decision_scope_unassigned => '未分配';

  @override
  String get scope_decision_actor_main => '主聊天代理';

  @override
  String scope_decision_actor_worker(String id) {
    return '工作者（$id）';
  }

  @override
  String get scope_decision_actor_worker_unnamed => '工作者';

  @override
  String get mcp_app_open_on_mac => '在 Mac 上打开';

  @override
  String get mcp_app_open_on_mac_sent => '已发送到 Mac。';

  @override
  String get mcp_app_open_on_mac_detached => 'Mac 已不再连接。结果保留在这里。';

  @override
  String get mcp_app_open_on_mac_failed => '无法在 Mac 上打开。';

  @override
  String mcp_app_view_off(String server) {
    return '此手机上 $server 的 MCP 应用已关闭。';
  }

  @override
  String get mcp_app_view_failed => '无法显示界面。';

  @override
  String get mcp_app_view_replaced => '已打开另一个应用视图，因此关闭了此视图。';

  @override
  String get mcp_apps_setting_title => '此手机上的 MCP 应用';

  @override
  String get mcp_apps_setting_off => '所有服务器均关闭';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已为 $count 个服务器开启',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'MCP 应用会在此手机上运行服务器自己的代码。此手机的 WebView 无法阻止来自空白框架的 WebRTC 或 preconnect，因此无论应用声明了什么网络策略，它都可能把显示的内容发送到任何主机。';

  @override
  String mcp_apps_confirm_title(String server) {
    return '为 $server 开启 MCP 应用？';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return '仅适用于 $server，从下次连接开始生效。你可以随时在这里关闭。';
  }

  @override
  String get mcp_apps_confirm_action => '开启';

  @override
  String get mcp_apps_servers => '服务器';

  @override
  String get mcp_apps_no_servers => '此网关没有 MCP 服务器。';

  @override
  String get mcp_apps_load_failed => '无法读取网关的 MCP 服务器。已开启的服务器仍会列出。';

  @override
  String get keys_title => '密钥';

  @override
  String get keys_setting_summary => '插件和服务商的密钥与登录';

  @override
  String get keys_intro => '插件使用的密钥和登录。Hermes 将其保存在 1Password 中，且不再显示。';

  @override
  String get keys_group_attention => '需要处理';

  @override
  String get keys_group_plugins => '插件和 MCP 服务器';

  @override
  String get keys_group_providers => '模型和语音服务商';

  @override
  String get keys_working => '正常';

  @override
  String keys_ends_in(String last4) {
    return '尾号 $last4';
  }

  @override
  String get keys_signed_in => '已登录 · 自动续期';

  @override
  String get keys_set_untested => '已设置 · 尚未使用';

  @override
  String get keys_set_in_dotenv => '在 .env 中设置';

  @override
  String get keys_no_key => '无密钥';

  @override
  String get keys_needs_sign_in => '需要登录';

  @override
  String get keys_rejected => '密钥被拒绝';

  @override
  String keys_rejected_code(String code) {
    return '密钥被拒绝 ($code)';
  }

  @override
  String get keys_sign_in_failed => '登录失败';

  @override
  String get keys_status_unknown => '状态未知';

  @override
  String get keys_fix => '修复';

  @override
  String get keys_add => '添加';

  @override
  String get keys_sign_in => '登录';

  @override
  String get keys_stored_in_1password => '存储在 1Password 中';

  @override
  String keys_stored_in_vault(String vault) {
    return '存储在 1Password 中 · $vault 保险库';
  }

  @override
  String get keys_empty => '没有插件、服务器或服务商需要密钥。';

  @override
  String get keys_load_failed => '无法读取网关的密钥';

  @override
  String get keys_unsupported => '此 Hermes 尚不能列出密钥。请更新网关以在此管理密钥。';

  @override
  String get keys_owner_mcp => 'MCP 服务器';

  @override
  String get keys_owner_plugin => '插件';

  @override
  String get keys_owner_provider => '服务商';

  @override
  String get keys_section_key => '密钥';

  @override
  String get keys_hidden_for_good => '永久隐藏。如需更改，请替换。';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return '添加于 $date';
  }

  @override
  String keys_added_from(String device) {
    return '来自 $device';
  }

  @override
  String keys_item_named(String title) {
    return '1Password 项目“$title”';
  }

  @override
  String get keys_in_1password => '在 1Password 中';

  @override
  String keys_vault(String vault) {
    return '$vault 保险库';
  }

  @override
  String get keys_dotenv_detail => '在网关的 .env 文件中，尚未存入 1Password。';

  @override
  String get keys_replace => '替换密钥';

  @override
  String get keys_add_key => '添加密钥';

  @override
  String get keys_test_now => '立即测试';

  @override
  String get keys_testing => '正在测试…';

  @override
  String get keys_remove => '移除密钥';

  @override
  String keys_remove_title(String name) {
    return '移除 $name 的密钥？';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner 将立即停止使用它。1Password 项目会保留，之后可以恢复该密钥。';
  }

  @override
  String get keys_remove_confirm => '移除';

  @override
  String get keys_action_failed => '无法连接网关，请重试。';

  @override
  String keys_last_used(String when) {
    return '上次使用：$when。';
  }

  @override
  String keys_last_checked_at(String time) {
    return '上次检查于 $time。';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return '替换 $name 密钥';
  }

  @override
  String keys_sheet_add_title(String name) {
    return '添加 $name 密钥';
  }

  @override
  String keys_sheet_body(String owner) {
    return '粘贴来自 $owner 的新密钥。它会直接发送到 Hermes，之后不再显示。';
  }

  @override
  String get keys_sheet_field_label => '新密钥';

  @override
  String get keys_sheet_field_hint => '粘贴密钥';

  @override
  String get keys_sheet_paste => '粘贴';

  @override
  String get keys_sheet_nothing_pasted => '尚未粘贴';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return '已粘贴 · 尾号 $last4';
  }

  @override
  String get keys_confirm_title => '确认是你本人';

  @override
  String get keys_confirm_body => '保存密钥会改变 Hermes 能访问的内容。';

  @override
  String get keys_confirm_touch => '请触摸传感器';

  @override
  String get keys_confirm_reason => '确认以更改 Hermes 密钥';

  @override
  String get keys_confirm_unavailable => '请在此手机上设置指纹或面部解锁后再更改密钥。';

  @override
  String keys_sheet_saving(String owner) {
    return '正在保存到 1Password 并用 $owner 测试…';
  }

  @override
  String get keys_sheet_saved => '密钥已保存';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner 已接受。现在尾号为 $last4。';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return '已保存。现在尾号为 $last4。下次使用 $owner 时 Hermes 会检查它。';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return '旧密钥已从 Hermes 移除；也请在 $owner 中撤销它。';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner 拒绝了新密钥';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return '尾号 $last4 的密钥已保存，但无法使用。请恢复之前的密钥，或换一个试试。';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return '尾号 $last4 的密钥已保存，但无法使用。请换一个密钥试试。';
  }

  @override
  String get keys_sheet_restore => '恢复之前的密钥';

  @override
  String get keys_sheet_try_another => '换一个密钥';

  @override
  String get keys_sheet_restoring => '正在恢复之前的密钥…';

  @override
  String get keys_sheet_restored => '已恢复之前的密钥';

  @override
  String keys_sheet_restored_body(String last4) {
    return '尾号再次为 $last4。';
  }

  @override
  String get keys_done => '完成';

  @override
  String get keys_error_nonce => '确认已过期。请重新保存。';

  @override
  String get keys_error_write_failed => '无法保存到 1Password。未做任何更改。';

  @override
  String get keys_error_move_failed => '无法将密钥保存到 1Password。未做任何更改；密钥仍在 .env 中。';

  @override
  String get keys_error_not_hermes => '此 1Password 项目不是 Hermes 创建的，因此不会更改它。';

  @override
  String get keys_error_nothing_to_restore => '已没有可恢复的旧密钥。';

  @override
  String get keys_error_unsupported => '此 Hermes 还不能更改密钥。请更新网关后在此更改密钥。';

  @override
  String get keys_sign_in_unavailable => '此网关暂不支持登录。';

  @override
  String get keys_sign_in_started => '已在网关上开始登录。';

  @override
  String get keys_sign_in_in_browser => '请在浏览器中完成登录。';

  @override
  String get keys_move => '移到 1Password';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes 会复制它，确认 $owner 仍可正常使用，然后从 .env 中移除。';
  }

  @override
  String get keys_moving => '正在移动…';

  @override
  String get keys_moved => '已移到 1Password';

  @override
  String get keys_move_undone => '已撤销移动';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner 未通过检查，因此密钥仍保留在 .env 中。';
  }
}
