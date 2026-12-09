// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get all_servers => 'すべてのサーバー';

  @override
  String server_menu(String label) {
    return 'サーバー $label：切り替えまたは設定';
  }

  @override
  String get ask_hermes => 'Hermes に聞く';

  @override
  String get search_chats_and_projects => 'チャットとプロジェクトを検索';

  @override
  String get no_chats_or_projects_match => '一致するチャットやプロジェクトはありません。';

  @override
  String get new_chat_action => '新しいチャット';

  @override
  String get summarizing_conversation => '会話を要約しています…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      '単発の質問用。72時間後に自動アーカイブされますが、残す価値のある内容は記憶されます。';

  @override
  String get ai_full_text => 'AI + 全文';

  @override
  String get ai_search_model => 'AI検索モデル';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'AI検索: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'AIによる仕分け';

  @override
  String get api_key => 'APIキー';

  @override
  String get api_server_key_from_hermes_env =>
      '~/.hermes/.env の API_SERVER_KEY';

  @override
  String get active => 'アクティブ';

  @override
  String get activity => 'アクティビティ';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      'アクティビティは永続的なターンジャーナルを読み取り、Hermesの動作を把握します。ゲートウェイに到達できることを確認して、もう一度お試しください。';

  @override
  String get add => '追加';

  @override
  String get add_connection => '接続を追加';

  @override
  String get add_cron_job => 'Cronジョブを追加';

  @override
  String get add_gateway_connection => 'ゲートウェイ接続を追加';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      'バックアップの接続を追加・更新し、それ以外はそのままにします。';

  @override
  String get add_attachment => '添付を追加';

  @override
  String get add_new_cron_job => '新しいCronジョブを追加';

  @override
  String get add_to_chat => 'チャットに追加';

  @override
  String get all_chats => 'すべてのチャット';

  @override
  String get all_stored_message_content => '保存されている全メッセージ内容';

  @override
  String get allow_for_this_session => 'このセッション中は許可';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      'このHermesセッションが終了するまで、一致するコマンドを許可します。';

  @override
  String get allow_once => '1回だけ許可';

  @override
  String get always_allow => '常に許可';

  @override
  String get apply_to_this_chat => 'このチャットに適用';

  @override
  String get approval_needed => '承認が必要';

  @override
  String get approval_needed_description => 'コマンドが承認または拒否を待っています。';

  @override
  String get approve => '承認';

  @override
  String get archive => 'アーカイブ';

  @override
  String get archive_project => 'プロジェクトをアーカイブ';

  @override
  String archive_2(Object projectName) {
    return '$projectNameをアーカイブしますか？';
  }

  @override
  String archive_3(Object name) {
    return '$nameをアーカイブしますか？';
  }

  @override
  String get archived => 'アーカイブ済み';

  @override
  String get archived_conversations_appear_here => 'アーカイブした会話がここに表示されます。';

  @override
  String get archived_quick_chats => 'アーカイブ済みクイックチャット';

  @override
  String get artifacts_attachments_and_generated_media => '成果物、添付ファイル、生成メディア';

  @override
  String get ask_ai_to_find_a_conversation => 'AIに会話を探させる';

  @override
  String get assets => 'アセット';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      'プロジェクトごとに表示するには、Hermesゲートウェイにサーバー権威のアセットインデックスが必要です。';

  @override
  String get assets_unavailable => 'アセットを利用できません';

  @override
  String get attach_image_or_file => '画像またはファイルを添付';

  @override
  String get attachment_drafts => '添付ドラフト';

  @override
  String attachment_of(Object index, Object total) {
    return '添付 $index/$total';
  }

  @override
  String get auto_device_default => '自動（端末のデフォルト）';

  @override
  String get auto_archives_after_72_hours => '72時間後に自動アーカイブ';

  @override
  String get automation => '自動化';

  @override
  String get autonomous_agents => '自律エージェント';

  @override
  String get legacy_notice_recovery_off => 'このチャットではバックグラウンド復旧がオフです';

  @override
  String get background_task_completed => 'バックグラウンドタスク完了';

  @override
  String get background_task_completed_description =>
      'バックグラウンドのターミナルコマンドが完了しました。';

  @override
  String get backup_restore => 'バックアップと復元';

  @override
  String backup_exported(Object destination) {
    return 'バックアップを書き出しました — $destination';
  }

  @override
  String get base_url => 'ベースURL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      'バイナリのプレビューはできません。ファイルをダウンロードして開いてください。';

  @override
  String get branch => 'ブランチ';

  @override
  String get branch_chat => 'チャットを分岐';

  @override
  String get branch_created_in_hermes_history => 'Hermes履歴にブランチを作成しました。';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      'スマホからHermes Agentのセッションを閲覧・管理できます。ローカルネットワーク上のHermesダッシュボードに接続します。';

  @override
  String get browse_server_files => 'サーバーファイルを閲覧';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      'プロジェクトの背後にあるminiserverフォルダを閲覧';

  @override
  String get cancel => 'キャンセル';

  @override
  String get cancel_voice_input => '音声入力をキャンセル';

  @override
  String cannot_reach(Object host, Object port) {
    return '$host:$port に接続できません。';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return '$host:$port に接続できません。ホストとポートを確認してください。';
  }

  @override
  String get change_ai_search_model => 'AI検索モデルを変更';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return '$labelのデフォルトを変更します。チャット内のセレクターで、その会話だけ上書きできます。';
  }

  @override
  String get chat_actions => 'チャット操作';

  @override
  String get chats => 'チャット';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      'このゲートウェイのチャットはまだグループ化されていません。ゲートウェイがプロジェクトをホストできるようになるまで、グループ化はこの端末内のみです。';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      'このプロジェクトで開始したチャットは、ここに状態と最近のアクティビティを表示します。';

  @override
  String get chats_that_are_not_assigned_to_a_project =>
      'プロジェクトに割り当てられていないチャット';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      'このプロジェクトで開始したチャットは、このHermesにサインインしているすべての端末でここに表示されます。';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      'ゲートウェイが起動していて到達可能か確認して、もう一度お試しください。';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      'ダッシュボード接続を確認して、もう一度お試しください。';

  @override
  String get check_the_connection_and_try_again => '接続を確認して、もう一度お試しください。';

  @override
  String get choose_a_small_model_to_rewrite_queries => 'クエリを書き換える小型モデルを選択';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'AI検索を使う前に、AI検索モデルを選択してください。';

  @override
  String get choose_an_active_project_next => '次にアクティブなプロジェクトを選択';

  @override
  String get choose_files => 'ファイルを選択';

  @override
  String get choose_image => '画像を選択';

  @override
  String get choose_images => '画像を選択';

  @override
  String get choose_its_destination_space => '移動先スペースを選択';

  @override
  String get clear_search => '検索をクリア';

  @override
  String get close => '閉じる';

  @override
  String get code_copied => 'コードをコピーしました';

  @override
  String approval_code_formatted(String language) {
    return '$language（整形済み）';
  }

  @override
  String get approval_code_original => '元のコード';

  @override
  String get approval_code_copy_original => '元のコードをコピー';

  @override
  String get approval_code_copied => 'コピーしました';

  @override
  String get approval_code_layout => 'コードの表示';

  @override
  String get coming_next => '近日対応';

  @override
  String get command => 'コマンド';

  @override
  String get command_line_chats => 'コマンドラインのチャット';

  @override
  String get compatibility_mode => '互換モード';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      'ファイルを添付する前に、有効なDesktop Gateway URLを設定してください。';

  @override
  String get confirm_always_allow => '常に許可を確認';

  @override
  String get confirm_passphrase => 'パスフレーズを確認';

  @override
  String connecting_to(Object baseUrl) {
    return '$baseUrl に接続中…';
  }

  @override
  String get connection_issue => '接続の問題';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      '接続を切り替えました — 実行中の応答はサーバー側で継続し、自動的に再アタッチされます。';

  @override
  String get connection_appearance_and_device_preferences => '接続・外観・端末の設定';

  @override
  String context_tokens(Object effectiveContextLength) {
    return 'コンテキスト: $effectiveContextLength トークン';
  }

  @override
  String get continue_label => '続行';

  @override
  String get continue_working => '作業を続ける';

  @override
  String get conversations_in_this_project => 'このプロジェクトの会話';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => 'コードをコピー';

  @override
  String get copy_message => 'メッセージをコピー';

  @override
  String could_not_branch_chat(Object error) {
    return 'チャットを分岐できませんでした: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return 'セッションを削除できませんでした: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return 'コマンドを拒否できませんでした: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'AI検索モデルを読み込めませんでした: $error';
  }

  @override
  String get could_not_load_conversations => '会話を読み込めませんでした';

  @override
  String get could_not_load_files => 'ファイルを読み込めませんでした';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return 'このプロファイルのモデルを読み込めませんでした: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return 'これ以上チャットを読み込めませんでした: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard => 'Hermesダッシュボードを開けませんでした。';

  @override
  String get could_not_open_this_project => 'このプロジェクトを開けませんでした';

  @override
  String get could_not_preview_file => 'ファイルをプレビューできませんでした';

  @override
  String get could_not_reach_hermes => 'Hermesに接続できませんでした';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return '$host:$dashboardPort のダッシュボードに到達できないか、認証に失敗しました。ポートと認証情報を確認してください。';
  }

  @override
  String get could_not_read_activity => 'アクティビティを読み込めませんでした';

  @override
  String could_not_rename_chat(Object error) {
    return 'チャット名を変更できませんでした: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return '承認を送信できませんでした: $error';
  }

  @override
  String get could_not_skip_the_hermes_question => 'Hermesの質問をスキップできませんでした。';

  @override
  String could_not_the_project(Object action, Object error) {
    return 'プロジェクトの$actionに失敗しました: $error';
  }

  @override
  String get couldn_t_delete_project => 'プロジェクトを削除できませんでした';

  @override
  String couldn_t_load_runs(Object error) {
    return '実行履歴を読み込めませんでした: $error';
  }

  @override
  String get couldn_t_move_conversation => '会話を移動できませんでした';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return '$labelに移動できませんでした: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files => '共有ファイルを準備できませんでした。';

  @override
  String get couldn_t_promote_conversation => '会話を昇格できませんでした';

  @override
  String couldn_t_project(Object action) {
    return 'プロジェクトの$actionに失敗しました';
  }

  @override
  String get create => '作成';

  @override
  String get create_a_project => 'プロジェクトを作成';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      'まずプロジェクトを作成すると、その中にチャットを置けます。';

  @override
  String get create_a_space_to_separate_related_conversations =>
      '関連する会話を分けるスペースを作成します。';

  @override
  String get create_branch => 'ブランチを作成';

  @override
  String get credit_notifications => 'クレジット通知';

  @override
  String get credit_notifications_description => 'クレジットの利用が停止または復旧しました。';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cronジョブ';

  @override
  String get cron_job_added => 'Cronジョブを追加しました';

  @override
  String get cron_job_updated => 'Cronジョブを更新しました';

  @override
  String get cron_run => 'Cron実行';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      '端末間の並び順と、取り消し可能な一括整理';

  @override
  String get current_profile_default => '現在のプロファイルのデフォルト';

  @override
  String get custom_proxy_and_dashboard_details => 'カスタムプロキシとダッシュボードの詳細';

  @override
  String get dark => 'ダーク';

  @override
  String get dashboard_proxy_settings => 'ダッシュボード / プロキシ設定';

  @override
  String get dashboard_password_optional => 'ダッシュボードのパスワード（任意）';

  @override
  String get dashboard_port => 'ダッシュボードのポート';

  @override
  String get dashboard_username_optional => 'ダッシュボードのユーザー名（任意）';

  @override
  String get dashboard_behind_proxy => 'ダッシュボードがプロキシの背後にある';

  @override
  String get dashboard_path_prefix => 'ダッシュボードのパスプレフィックス';

  @override
  String delegated_task(Object goal) {
    return '委任されたタスク: $goal';
  }

  @override
  String get delete => '削除';

  @override
  String delete_2(Object name) {
    return '「$name」を削除しますか？';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '「$title」をリモートのHermes履歴から削除しますか？この操作は取り消せません。';
  }

  @override
  String get delete_cron_job => 'Cronジョブを削除';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      'バックアップにない接続を削除します。';

  @override
  String delete_failed(Object error) {
    return '削除に失敗しました: $error';
  }

  @override
  String get delete_project => 'プロジェクトを削除';

  @override
  String get delete_session => 'セッションを削除しますか？';

  @override
  String delete_3(Object projectName) {
    return '$projectNameを削除しますか？';
  }

  @override
  String deleted(Object name) {
    return '「$name」を削除しました';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      '配信状況が不明です。再送せずに復旧しています…';

  @override
  String get desktop_gateway_url_optional => 'Desktop Gateway URL（任意）';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      'この接続にはDesktop Gatewayが設定されていません。';

  @override
  String get desktop_app => 'デスクトップアプリ';

  @override
  String get developer_tool_calls => '開発ツールの呼び出し';

  @override
  String get discord_chats => 'Discordのチャット';

  @override
  String get dismiss => '閉じる';

  @override
  String get do_not_run_this_command => 'このコマンドを実行しない。';

  @override
  String get documents_archives_audio_video_or_data =>
      'ドキュメント、アーカイブ、音声、動画、データなど';

  @override
  String get download => 'ダウンロード';

  @override
  String download_failed(Object error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you => 'Hermesが記憶している永続的な情報';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'プロジェクト内の永続的な作業。Desktopと共有されます。';

  @override
  String get edit => '編集';

  @override
  String get edit_connection => '接続を編集';

  @override
  String get edit_cron_job => 'Cronジョブを編集';

  @override
  String get edit_gateway_connection => 'ゲートウェイ接続を編集';

  @override
  String get edit_and_resend => '編集して再送信';

  @override
  String get enable_notifications => '通知を有効にする';

  @override
  String get enable_notifications_description => 'オフで以下の通知をすべて無効にします。';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Desktopリモートゲートウェイ経由のファイル添付を有効にします。';

  @override
  String get enter_a_name => '名前を入力';

  @override
  String get enter_a_passphrase => 'パスフレーズを入力してください。';

  @override
  String get enter_the_passphrase_for_this_backup =>
      'このバックアップのパスフレーズを入力してください。';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      'すべての会話はすでにプロジェクトに割り当てられています。';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      'まだネイティブ対応していないすべての機能（認証済みWebダッシュボード）';

  @override
  String get explain_the_attached_content_clearly => '添付コンテンツをわかりやすく説明して。';

  @override
  String explain_this_content_clearly(Object text) {
    return 'この内容をわかりやすく説明して:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      '明示的に選ぶとAndroidのアクセシビリティ文字サイズを調整します。「システム」は変更しません。';

  @override
  String get export_label => 'エクスポート';

  @override
  String get export_share => 'エクスポート / 共有';

  @override
  String get external_api_clients => '外部APIクライアント';

  @override
  String get extra_high => '最高';

  @override
  String get extract_tasks => 'タスクを抽出';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      '添付コンテンツから、決定事項・締め切り・担当者・実行可能なアクション項目を抽出して。';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return 'この内容から、決定事項・締め切り・担当者・実行可能なアクション項目を抽出して:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return 'ジョブの追加に失敗しました: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Cronジョブを読み込めませんでした';

  @override
  String get failed_to_load_memory => 'メモリを読み込めませんでした';

  @override
  String get failed_to_load_messages => 'メッセージを読み込めませんでした';

  @override
  String get failed_to_load_settings => '設定を読み込めませんでした';

  @override
  String get failed_to_load_skills => 'スキルを読み込めませんでした';

  @override
  String failed_to_update_job(Object error) {
    return 'ジョブの更新に失敗しました: $error';
  }

  @override
  String failed(Object error) {
    return '失敗: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      'ファイルを添付しました。ドキュメントカタログへの登録は保留中です。';

  @override
  String get file_reference_added_to_chat => 'ファイル参照をチャットに追加しました';

  @override
  String get files => 'ファイル';

  @override
  String get fill_from_document => '書類から記入';

  @override
  String get folder_is_empty => 'フォルダは空です';

  @override
  String get folders => 'フォルダ';

  @override
  String get full_text => '全文';

  @override
  String get gateway_api_access => 'ゲートウェイAPIアクセス';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      'ゲートウェイには接続しましたが、ダッシュボードに到達できないか認証に失敗しました。ダッシュボードの設定を確認するか、空にしてスキップしてください。';

  @override
  String get gateway_path_prefix => 'ゲートウェイのパスプレフィックス';

  @override
  String get go_to_end => '末尾へ';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Hermes Agent for Android';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermesが回答を受け付けられませんでした。もう一度お試しください。';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      '保存された接続を読み込めませんでした';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermesが応答を受け付けませんでした。もう一度お試しください。';

  @override
  String get hermes_is_responding => 'Hermesが応答中…';

  @override
  String get hermes_is_waiting_for_input => 'Hermesが入力を待っています…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'HermesはAndroidのアクセシビリティ文字拡大を有効に保ちます。';

  @override
  String get hermes_needs_your_input => 'Hermesが入力を求めています';

  @override
  String get hermes_profile_optional => 'Hermesプロファイル（任意）';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Hermesプロファイルは「sol」のような単純な名前で入力してください。パスは使えません。';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermesの復旧は利用できません: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermesはプロンプトを再送せず、安全に復旧を停止しました。';

  @override
  String get hide_passphrase => 'パスフレーズを隠す';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      'ホームで最近のチャットを表示するには接続が必要です。ゲートウェイに到達できるか確認して、もう一度お試しください。';

  @override
  String get host => 'ホスト';

  @override
  String get image_selection_was_interrupted_try_again =>
      '画像の選択が中断されました。もう一度お試しください。';

  @override
  String get import_label => 'インポート';

  @override
  String get inbox => '受信トレイ';

  @override
  String get inbox_is_clear => '受信トレイは空です';

  @override
  String get input_needed => '入力が必要';

  @override
  String get input_needed_description => 'Hermes が質問したか、パスワードやシークレットを必要としています。';

  @override
  String get insert_a_remote_file_reference => 'リモートの@file参照を挿入';

  @override
  String get invalid_port_number => 'ポート番号が無効です。';

  @override
  String get job_paused => 'ジョブを一時停止しました';

  @override
  String get job_resumed => 'ジョブを再開しました';

  @override
  String get job_triggered => 'ジョブを実行しました';

  @override
  String get label => 'ラベル';

  @override
  String last_activity(Object day, Object month, Object year) {
    return '最終アクティビティ $year/$month/$day';
  }

  @override
  String last(Object lastRun) {
    return '前回: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      '空欄でデフォルト（8642、https時は443）';

  @override
  String get leave_blank_for_default_9119 => '空欄でデフォルト（9119）';

  @override
  String get light => 'ライト';

  @override
  String listening(Object elapsed) {
    return '聞き取り中 • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return '聞き取り中、経過 $elapsed';
  }

  @override
  String get load_more => 'もっと読み込む…';

  @override
  String get loading => '読み込み中';

  @override
  String get location => '場所';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      'ゲートウェイAPIサーバーが起動していることを確認してください\n（hermes gateway status）';

  @override
  String matches(Object assigned, Object name) {
    return '$name に一致 · $assigned';
  }

  @override
  String get memory => 'メモリ';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      'メモリは、エージェントが記憶するセッション横断の事実です。\n~/.hermes/config.yaml で設定します';

  @override
  String get merge => 'マージ';

  @override
  String get message => 'メッセージ';

  @override
  String get message_hermes => 'Hermesにメッセージ…';

  @override
  String get composer_tap_to_type => 'タップして入力…';

  @override
  String get message_actions => 'メッセージ操作';

  @override
  String get message_copied => 'メッセージをコピーしました';

  @override
  String get migrating => '移行中…';

  @override
  String get migration_complete => '移行完了';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      '移行に失敗しました。ローカルスペースは変更されていません。';

  @override
  String get migration_incomplete => '移行未完了';

  @override
  String get migration_preview => '移行プレビュー';

  @override
  String get model => 'モデル';

  @override
  String get model_and_thinking_for_this_chat => 'このチャットのモデルと思考';

  @override
  String model_was_not_changed(Object error) {
    return 'モデルは変更されませんでした: $error';
  }

  @override
  String get move_attachment_next => '添付を次へ移動';

  @override
  String get move_attachment_previous => '添付を前へ移動';

  @override
  String get move_chat => 'チャットを移動';

  @override
  String get move_conversation => '会話を移動';

  @override
  String get move_to_project => 'プロジェクトへ移動';

  @override
  String get move_to_space => 'スペースへ移動';

  @override
  String get moved_to_a_project => 'プロジェクトに移動しました';

  @override
  String moved_to(Object label) {
    return '$labelに移動しました';
  }

  @override
  String get name => '名前';

  @override
  String get name_prompt_and_schedule_are_required => '名前・プロンプト・スケジュールは必須です';

  @override
  String get nav_activity => '活動';

  @override
  String get nav_projects => '案件';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Hermesゲートウェイに訂正対応の仕分けコントラクトが必要です。';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      '到達可能なHermesダッシュボードが必要です。この接続のホスト・ポート・認証情報を確認してください。';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Hermesゲートウェイにサーバー権威のアセットインデックスが必要です。';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Hermesゲートウェイに永続的なピン順序・バッチ変更・取り消しのコントラクトが必要です。';

  @override
  String get needs_you => '対応が必要';

  @override
  String get new_label => '新規';

  @override
  String get new_chat => '新しいチャット';

  @override
  String get new_chat_2 => '新しいチャット';

  @override
  String new_chat_3(Object projectName) {
    return '新しいチャット · $projectName';
  }

  @override
  String get new_project => '新しいプロジェクト';

  @override
  String get new_space => '新しいスペース';

  @override
  String next(Object nextRun) {
    return '次回: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginxが認証を付与 — アプリは素のリクエストを送信';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      'TTS音声が見つかりません。\nGoogle Text-to-Speechをインストールして音声データをダウンロードしてください。';

  @override
  String get no_active_projects_on_this_gateway =>
      'このゲートウェイにアクティブなプロジェクトはありません';

  @override
  String get no_activity_yet => 'まだアクティビティはありません';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      '対応が必要なチャットも、実行中・再開待ちのチャットもありません。準備ができたら新しいチャットを始めましょう。';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return 'このプロジェクトに「$searchQuery」に一致するチャットはありません。';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      'このスペースにはまだチャットがありません。+ をタップして開始してください。';

  @override
  String get no_chats_yet => 'まだチャットはありません';

  @override
  String get no_connections => '接続がありません';

  @override
  String get no_conversation_matches_this_view => 'このビューに一致する会話はありません。';

  @override
  String get no_cron_jobs => 'Cronジョブはありません';

  @override
  String get no_folders_yet => 'まだフォルダはありません';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      'この接続にローカルスペースは見つかりませんでした。プロジェクトがすでに唯一の整理手段として使われています。';

  @override
  String get no_matches => '一致なし';

  @override
  String get no_memory_entries => 'メモリエントリはありません';

  @override
  String get no_message_content_matches => 'メッセージ内容に一致はありません';

  @override
  String get no_new_messages => '新しいメッセージはありません';

  @override
  String get no_projects_yet => 'まだプロジェクトはありません';

  @override
  String get no_runs_yet => 'まだ実行履歴はありません。';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return 'この名前に一致するサーバープロジェクトはありません · $assigned';
  }

  @override
  String get no_sessions_yet => 'まだセッションはありません';

  @override
  String get no_skills_found => 'スキルが見つかりません';

  @override
  String get no_spaces_on_this_device => 'この端末にスペースはありません';

  @override
  String get no_text_shared => '共有されたテキストはありません';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      '保留中・実行中・最近完了したターンはありません。開始した作業はここに表示されます。';

  @override
  String get no_turn_needs_your_input_or_has_failed =>
      '入力が必要なターンや失敗したターンはありません。';

  @override
  String get no_unassigned_chats => '未割り当てのチャットはありません。';

  @override
  String get nothing_changed_in_the_last_seven_days => '過去7日間に変更はありません。';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      'まだ何も移動していません — これは移行のプレビューです。';

  @override
  String get nothing_here => 'ここには何もありません';

  @override
  String get nothing_is_running => '実行中のものはありません';

  @override
  String get nothing_needs_you => '対応が必要なものはありません';

  @override
  String get nothing_to_migrate => '移行するものはありません';

  @override
  String get notifications => '通知';

  @override
  String get notifications_permission_denied =>
      '通知がOS側で許可されていません。Androidの設定からこのアプリの通知を有効にしてください。';

  @override
  String get off_no_thinking => 'オフ（思考なし）';

  @override
  String get offline_showing_the_last_known_activity =>
      'オフライン — 最後に確認できたアクティビティを表示中。';

  @override
  String get offline_showing_the_last_known_chats => 'オフライン — 最後に確認できたチャットを表示中';

  @override
  String get offline_showing_the_last_known_projects =>
      'オフライン — 最後に確認できたプロジェクトを表示中。';

  @override
  String get on_this_device => 'この端末内';

  @override
  String get on_device => '端末内';

  @override
  String get open_inbox => '受信トレイを開く';

  @override
  String open_inbox_2(Object count) {
    return '受信トレイを開く（$count）';
  }

  @override
  String get open_the_hermes_dashboard => 'Hermesダッシュボードを開く';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      '任意。メモリ/Cron/スキル/設定タブで使用します。空欄のままにすると、デフォルトのダッシュボードポート（9119）をログインなしで使用します。';

  @override
  String get organization => '整理';

  @override
  String get other_answer => 'その他の回答';

  @override
  String get overview => '概要';

  @override
  String get passphrase => 'パスフレーズ';

  @override
  String get password_optional => 'パスワード（任意）';

  @override
  String get phone_or_tablet => 'スマホまたはタブレット';

  @override
  String get pin_batch_and_undo => 'ピン留め・一括操作・取り消し';

  @override
  String get plugin_notifications => 'プラグイン通知';

  @override
  String get plugin_notifications_description =>
      'アプリがバックグラウンドの間に、ゲートウェイから通知が届きました。';

  @override
  String get port => 'ポート';

  @override
  String get preparing_attachments => '添付を準備中…';

  @override
  String get preview_truncated => 'プレビューは省略表示';

  @override
  String get preview_unavailable => 'プレビュー不可';

  @override
  String get profile => 'プロファイル';

  @override
  String get profile_default_model => 'プロファイルのデフォルトモデル';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return 'プロファイルのデフォルトを$selectedModelに設定しました。独自のモデルを使うチャットはそのまま維持されます。';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      'ダッシュボードが複数のプロファイルを提供する場合に、この接続がどのプロファイルとしてチャットするか。空欄にするとプロファイルごとに分離されたダッシュボードになります。';

  @override
  String get project => 'プロジェクト';

  @override
  String get project_actions => 'プロジェクト操作';

  @override
  String get project_chat => 'プロジェクトチャット';

  @override
  String get project_chats_unavailable => 'プロジェクトのチャットを利用できません';

  @override
  String get projects => 'プロジェクト';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      'プロジェクトは関連するチャット・ファイル・アクティビティをまとめ、お使いのPC上のHermesと同期します。';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      'プロジェクトにはDesktop Gateway接続が必要です。この接続にDesktop Gateway URLを追加すると、端末間でチャットを整理できます。';

  @override
  String get projects_unavailable => 'プロジェクトを利用できません';

  @override
  String get projects_activity_new_navigation => 'プロジェクト、アクティビティ — 新しいナビゲーション';

  @override
  String get promote_to_project => 'プロジェクトに昇格';

  @override
  String get prompt => 'プロンプト';

  @override
  String get protect_this_backup => 'このバックアップを保護';

  @override
  String get provider => 'プロバイダー';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      'プロキシが認証を付与; アプリは素のリクエストを送信';

  @override
  String get quick_chat => 'クイックチャット';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      'クイックチャットは保持期間を過ぎるとここに表示されます。';

  @override
  String get read_aloud => '読み上げ';

  @override
  String get read_aloud_is_unavailable_on_this_device => 'この端末では読み上げを利用できません';

  @override
  String get reading_response_aloud => '応答を読み上げ中';

  @override
  String get ready_to_upload => 'アップロード準備完了';

  @override
  String get reasoning => '推論';

  @override
  String get recently_completed => '最近完了';

  @override
  String get recently_active => '最近アクティブ';

  @override
  String get recovering_hermes => 'Hermesを復旧中…';

  @override
  String get refresh => '更新';

  @override
  String get regenerate_response => '応答を再生成';

  @override
  String get remove_attachment => '添付を削除';

  @override
  String get rename => '名前を変更';

  @override
  String get rename_chat => 'チャット名を変更';

  @override
  String get rename_project => 'プロジェクト名を変更';

  @override
  String get rename_space => 'スペース名を変更';

  @override
  String rename_2(Object projectName) {
    return '$projectNameの名前を変更';
  }

  @override
  String rename_3(Object name) {
    return '$nameの名前を変更';
  }

  @override
  String get replace => '置き換え';

  @override
  String get repositories => 'リポジトリ';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      '添付コンテンツを調査し、重要な主張を検証して、出典を引用して。';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return 'この内容を調査し、重要な主張を検証して、出典を引用して:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return 'リセットに失敗しました: $retryError。セキュアストレージの再インストールが必要かもしれません。';
  }

  @override
  String get reset_saved_connections => '保存された接続をリセット';

  @override
  String get responding => '応答中…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return '応答はローカルで終了しましたが、ゲートウェイの停止に失敗しました: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      '応答はローカルで終了しました。アクティブなゲートウェイターンは見つかりませんでした。';

  @override
  String get response_complete => '応答完了';

  @override
  String get response_complete_description => 'バックグラウンド中にターンが完了しました。';

  @override
  String get response_ready => '応答が完了';

  @override
  String get response_stopped => '応答を停止しました。';

  @override
  String get restore => '復元';

  @override
  String get restore_configuration => '設定を復元';

  @override
  String get restore_project => 'プロジェクトを復元';

  @override
  String get retry => '再試行';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return '$nameの再試行に失敗しました。ドラフトとプロンプトは保持されています。';
  }

  @override
  String get retry_upload => 'アップロードを再試行';

  @override
  String retrying(Object name) {
    return '$nameを再試行中…';
  }

  @override
  String get review_local_spaces => 'ローカルスペースを確認';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      '保持期間を過ぎたクイックチャットを確認または昇格';

  @override
  String get review_the_attached_content => '添付コンテンツを確認して。';

  @override
  String get run_only_this_command => 'このコマンドだけを実行します。';

  @override
  String get running_now => '実行中';

  @override
  String get save => '保存';

  @override
  String get save_changes => '変更を保存';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Hermes設定に永続的なルールを保存します。';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      '添付コンテンツの永続的な事実をメモリに保存し、保存された内容を確認して。';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return 'この内容の永続的な事実をメモリに保存し、保存された内容を確認して:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      '接続と設定を暗号化ファイルに保存し、再インストール後や別の端末で復元できます。';

  @override
  String save_2(Object filename) {
    return '$filenameを保存';
  }

  @override
  String get schedule => 'スケジュール';

  @override
  String get scheduled_jobs_and_their_last_runs => 'スケジュールされたジョブと前回の実行';

  @override
  String get scheduled_tasks => 'スケジュールされたタスク';

  @override
  String get script_only_no_agent => 'スクリプトのみ（エージェントなし）';

  @override
  String get scroll_horizontally => '横にスクロール';

  @override
  String get search_all_chats => 'すべてのチャットを検索';

  @override
  String get search_all_message_content => '全メッセージ内容を検索';

  @override
  String get search_chats => 'チャットを検索';

  @override
  String get search_conversations => '会話を検索';

  @override
  String get search_loaded_chats => '読み込み済みチャットを検索';

  @override
  String get search_mode => '検索モード';

  @override
  String get select_one_option_or_enter_another_answer =>
      '1つ選択するか、別の回答を入力してください。';

  @override
  String get select_one_or_more_options_then_continue => '1つ以上選択して続行してください。';

  @override
  String get select_text => 'テキストを選択';

  @override
  String get send => '送信';

  @override
  String send_failed(Object error) {
    return '送信に失敗しました: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm => '送信済み — Hermes の確認を待っています。';

  @override
  String get sent_hermes_is_still_working =>
      '送信済み — Hermes はまだ作業中です。完了すると返信がここに表示されます。';

  @override
  String get send_message => 'メッセージを送信';

  @override
  String get send_test_notification => 'テスト通知を送信';

  @override
  String get session_sources => 'セッションのソース';

  @override
  String get session_deleted_from_remote_hermes => 'リモートのHermesからセッションを削除しました。';

  @override
  String session_search_failed(Object error) {
    return 'セッション検索に失敗しました: $error';
  }

  @override
  String get set_profile_default => 'プロファイルのデフォルトに設定';

  @override
  String get settings => '設定';

  @override
  String get share_to_hermes => 'Hermesに共有';

  @override
  String get show_passphrase => 'パスフレーズを表示';

  @override
  String get show_message_metadata_description =>
      'デバッグ用: 各メッセージに保存されたフィールドを表示します';

  @override
  String get signal_messages => 'Signalのメッセージ';

  @override
  String get skills => 'スキル';

  @override
  String skills_2(Object count) {
    return 'スキル（$count）';
  }

  @override
  String get skills_and_tools => 'スキルとツール';

  @override
  String get skip => 'スキップ';

  @override
  String get slack_chats => 'Slackのチャット';

  @override
  String source(Object source) {
    return 'ソース: $source';
  }

  @override
  String get space_actions => 'スペース操作';

  @override
  String get spaces => 'スペース';

  @override
  String get speak_to_hermes => 'Hermesに話しかける';

  @override
  String get speech_recognition_is_unavailable => '音声認識を利用できません';

  @override
  String get spoken_replies => '読み上げ応答';

  @override
  String get spoken_replies_off => '読み上げオフ';

  @override
  String get spoken_replies_on => '読み上げオン';

  @override
  String get stalled_no_update_from_hermes => '停滞 — Hermesからの更新がありません';

  @override
  String get start_something_new => '新しく始める';

  @override
  String get start_voice_input => '音声入力を開始';

  @override
  String get starting_hermes => 'Hermesを起動中…';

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
    return 'リビジョン $n';
  }

  @override
  String get design_artifact_superseded => '置き換え済み';

  @override
  String get design_artifact_latest => '最新';

  @override
  String get design_artifact_current => '表示中';

  @override
  String get design_artifact_revisions => 'リビジョン';

  @override
  String get design_artifact_open_full_view => 'フルビューで開く';

  @override
  String design_artifact_based_on(int n) {
    return 'リビジョン $n に基づく';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title、リビジョン $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title、リビジョン $n、置き換え済み';
  }

  @override
  String get full_view_reply => '返信';

  @override
  String get still_loading_your_projects => 'プロジェクトを読み込み中です。';

  @override
  String get stop => '停止';

  @override
  String get stop_response => '応答を停止';

  @override
  String get stop_voice_input => '音声入力を停止';

  @override
  String get submitted_waiting_for_hermes => '送信済み、Hermesの応答待ち';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      'プロジェクトを提案し、あなたの修正から学習します';

  @override
  String get summarize_the_attached_content => '添付コンテンツを要約して。';

  @override
  String summarize_this_content(Object text) {
    return 'この内容を要約して:\n\n$text';
  }

  @override
  String get switch_profile => 'プロファイルを切り替え';

  @override
  String get system => 'システム';

  @override
  String get take_photo => '写真を撮る';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      '+ をタップしてリモートHermesゲートウェイを追加\n（APIサーバー、ポート8642）';

  @override
  String get tap_the_button_to_start_a_new_chat => '+ ボタンをタップして新しいチャットを開始';

  @override
  String get telegram_messages => 'Telegramのメッセージ';

  @override
  String get terminal_sessions => 'ターミナルセッション';

  @override
  String get test_notification_body => 'この通知が見えていれば、通知機能は正常に動作しています。';

  @override
  String get test_notification_sent => 'テスト通知を送信しました。';

  @override
  String get test_notification_title => 'Hermes 通知テスト';

  @override
  String get test_notification_unsupported =>
      '通知を送信できませんでした。OS側で通知が許可されているか確認してください。';

  @override
  String get text_size => '文字サイズ';

  @override
  String get text_size_preview => '文字サイズのプレビュー';

  @override
  String text_size_2(Object label) {
    return '文字サイズ: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely => 'APIキーを安全に保存できませんでした。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      'プロジェクトはアーカイブ済みに移動します。チャットとファイルはそのまま残り、いつでも復元できます。';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      'プロジェクトはアーカイブ済みに移動します。チャットとファイルはそのまま残り、後で復元できます。';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      'アクティブなプロファイルに選択可能なモデルがありません。';

  @override
  String get the_backup_could_not_be_exported => 'バックアップを書き出せませんでした。';

  @override
  String get the_backup_could_not_be_restored => 'バックアップを復元できませんでした。';

  @override
  String get the_connection_could_not_be_deleted_safely => '接続を安全に削除できませんでした。';

  @override
  String get the_connection_could_not_be_stored_securely => '接続を安全に保存できませんでした。';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      'ダッシュボードの認証情報を安全に保存できませんでした。';

  @override
  String get the_detached_reply_failed => '切り離された応答が失敗しました。';

  @override
  String the_detached_reply_failed_2(Object error) {
    return '切り離された応答が失敗しました: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      'このファイルにはAPIキーとダッシュボードのパスワードが含まれるため、暗号化されます。このパスフレーズがないとバックアップを復元できません。';

  @override
  String get the_last_turn_failed => '最後のターンが失敗しました';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return 'ローカルの接続ストアが破損しているようです（$errorType）。保存された接続をリセットして最初からやり直せます。ゲートウェイ上のチャットは影響を受けません。';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      'モデルは質問を短い全文検索クエリに書き換えるだけです。Hermesはホスト側に設定済みのプロバイダー認証情報を使用します。';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      'サーバーはまだこのプロジェクトのフォルダを報告していません。グローバルなファイルは「その他」から引き続き利用できます。';

  @override
  String get the_turn_failed => 'ターンが失敗しました';

  @override
  String get the_two_passphrases_do_not_match => '2つのパスフレーズが一致しません。';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      '入力した値はアクティブなHermesゲートウェイに直接送信され、このAndroidアプリには保存されません。';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      'このサーバーフォルダに見えるファイルはありません。';

  @override
  String get thinking_effort => '思考の強度';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      'このHermesゲートウェイはまだプロジェクトを開く機能に対応していません。サーバー上のHermesを更新すると、スマホからプロジェクトを閲覧できます。';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      'このHermesゲートウェイはサーバーサイドプロジェクトより古いため、チャットのグループ化はこの端末内のみになります。端末間で同じプロジェクトを共有するにはHermesを更新してください。';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      'このプロジェクトでチャットを開始するにはフォルダが必要です。フォルダを追加してから再試行してください。';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      'このチャットには、まだDesktopセッションで利用できるメッセージがありません。';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      'Hermesに永続的なルールを作成します。確認する前にコマンド全体を確認してください。';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      'このゲートウェイはまだプロジェクトをホストしていません。端末間でチャットを整理するにはゲートウェイを更新してください。';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      'プロジェクトを完全に削除します。チャットは削除されず、未割り当てに戻ります。';

  @override
  String get legacy_notice_live_only => '返信はバックグラウンドで再開されません';

  @override
  String get this_week => '今週';

  @override
  String get titles_previews_and_models => 'タイトル・プレビュー・モデル';

  @override
  String get trigger_now => '今すぐ実行';

  @override
  String get turn_completed => 'ターン完了';

  @override
  String get turn_failed => 'ターン失敗';

  @override
  String get turn_failed_description => 'バックグラウンドのターンがエラーで終了しました。';

  @override
  String get turn_recovery_failed => 'ターンの復旧に失敗しました';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      'このファイルを準備できませんでした。別のファイルをお試しください。';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      'この画像を準備できませんでした。別の画像をお試しください。';

  @override
  String unable_to_prepare(Object name) {
    return '$nameを準備できませんでした。';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      '選択した画像を読み込めませんでした。選択内容は保持されています。';

  @override
  String get unassigned => '未割り当て';

  @override
  String get unassigned_chats => '未割り当てのチャット';

  @override
  String get untitled_chat => '無題のチャット';

  @override
  String get untitled_session => '無題のセッション';

  @override
  String get update_api_key => 'APIキーを更新';

  @override
  String get upload_failed => 'アップロード失敗';

  @override
  String get upload_failed_tap_retry => 'アップロード失敗 • タップで再試行';

  @override
  String uploading(Object index, Object name, Object total) {
    return 'アップロード中 $index/$total: $name';
  }

  @override
  String get use_as_is => 'そのまま使用';

  @override
  String get use_at_least_8_characters => '8文字以上で入力してください。';

  @override
  String get use_for_cron_jobs_backed_by_scripts => 'スクリプトで実行するCronジョブ向けです。';

  @override
  String get use_on_device => '端末内で使用';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      '添付コンテンツを使って、関連する書類やフォームの項目を特定して記入して。送信する前には必ず確認して。';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return 'この内容を使って、関連する書類やフォームの項目を特定して記入して。送信する前には必ず確認して:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      'Settings・Memory・Skills・Cronタブや、ホスト型のパスプレフィックスで使用します。ユーザー名/パスワードが空欄の場合はオープンなダッシュボードとして扱われ、リバースプロキシがダッシュボード認証を付与する場合はプロキシモードを有効にしてください。';

  @override
  String get username_optional => 'ユーザー名（任意）';

  @override
  String using(Object displayName) {
    return '$displayNameを使用中…';
  }

  @override
  String get show_message_metadata => 'メッセージのメタデータを表示';

  @override
  String get voice => '音声';

  @override
  String voice_setup_failed(Object error) {
    return '音声のセットアップに失敗しました: $error';
  }

  @override
  String get waiting_for_your_input => '入力待ち';

  @override
  String get what_hermes_knows_how_to_do => 'Hermesにできること';

  @override
  String get what_should_the_agent_do => 'エージェントに何をさせますか？';

  @override
  String get whatsapp_messages => 'WhatsAppのメッセージ';

  @override
  String get which_project => 'どのプロジェクト？';

  @override
  String get workspace => 'ワークスペース';

  @override
  String get wrap_lines => '折り返し';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return '最大$maxRemoteAttachmentDrafts個まで添付できます。';
  }

  @override
  String get your_answer => '回答';

  @override
  String get e_g_dashboard => '例: /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      '例: /dashboard（/api/ より前のプロキシパス）';

  @override
  String get e_g_profile_peter => '例: /profile/peter';

  @override
  String get e_g_sol => '例: sol';

  @override
  String get e_g_0_9_or_every_2h => '例: 0 9 * * * または every 2h';

  @override
  String get e_g_daily_backup => '例: 毎日のバックアップ';

  @override
  String downloaded(Object filename) {
    return '$filenameをダウンロードしました';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50、100.x.y.z、または hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      '例: /profile/peter（/api/ と /v1/ より前のプロキシパス）';

  @override
  String and_more(Object count) {
    return 'ほか$count件';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'チャット$count件',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · この端末のみ';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'スペース$count件',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => '新しいプロジェクトは不要';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'プロジェクトを$count件作成',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '$linkedSessions件のチャットを移行 · $createdProjects件のプロジェクトを作成';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '$unlinkedSessions件のチャットはローカルスペースに残ります。安全に再試行できます。';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • 推奨: 小型で低コスト';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '$count件のメッセージ • $model • $time';
  }

  @override
  String get this_chat => 'このチャット';

  @override
  String get profile_default => 'プロファイルのデフォルト';

  @override
  String minutes_ago(Object count) {
    return '$count分前';
  }

  @override
  String hours_ago(Object count) {
    return '$count時間前';
  }

  @override
  String days_ago(Object count) {
    return '$count日前';
  }

  @override
  String get now_label => 'たった今';

  @override
  String get latest_label => '最新';

  @override
  String get new_activity_label => '新しいアクティビティ';

  @override
  String new_count_indicator(Object count) {
    return '新着$count件';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新着メッセージ$count件',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '委任タスク$count件が完了';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '委任タスク$count件が実行中';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## あなた';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => 'アクション';

  @override
  String get destination_label => '移動先';

  @override
  String get preview_label => 'プレビュー';

  @override
  String get share_action_summarize => '要約';

  @override
  String get share_action_explain => '説明';

  @override
  String get share_action_research => '調査';

  @override
  String get share_action_remember => '記憶';

  @override
  String get text_size_small => '小';

  @override
  String get text_size_default => '標準';

  @override
  String get text_size_large => '大';

  @override
  String get text_size_extra_large => '特大';

  @override
  String get text_size_use_system_description =>
      'Androidのアクセシビリティ文字サイズをそのまま使用します。';

  @override
  String text_size_percent_description(Object percent) {
    return 'Androidの文字サイズの$percent%';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '$count件のファイルをスキップしました: 上限・サイズ・読み取り不可・機密ファイル名';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort はこのチャットのみに適用されます。';
  }

  @override
  String get reasoning_minimal => '最小';

  @override
  String get reasoning_low => '低';

  @override
  String get reasoning_medium => '中';

  @override
  String get reasoning_high => '高';

  @override
  String get reasoning_max => '最大';

  @override
  String get reasoning_ultra => 'ウルトラ';

  @override
  String get status_running => '実行中';

  @override
  String get status_failed => '失敗';

  @override
  String get status_done => '完了';

  @override
  String get status_idle => '待機中';

  @override
  String get upload_status_uploading => 'アップロード中';

  @override
  String get upload_status_uploaded => 'アップロード済み';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '添付$count件',
    );
    return '$_temp0';
  }

  @override
  String get action_create => '作成';

  @override
  String get action_rename => '名前の変更';

  @override
  String get action_archive => 'アーカイブ';

  @override
  String get action_restore => '復元';

  @override
  String get action_delete => '削除';

  @override
  String get migrate => '移行';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '割り当て済みチャット$count件',
    );
    return '$_temp0';
  }

  @override
  String get date_today => '今日';

  @override
  String get date_yesterday => '昨日';

  @override
  String get date_earlier => 'それ以前';

  @override
  String get nav_home => 'ホーム';

  @override
  String get nav_more => 'その他';

  @override
  String get status_completed => '完了';

  @override
  String get filter_all => 'すべて';

  @override
  String get filter_recent => '最近';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  キー: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \n`$provider` 経由';
  }

  @override
  String get deny => '拒否';

  @override
  String get connect => '接続';

  @override
  String get appearance => '外観';

  @override
  String get connection_section => '接続';

  @override
  String get about => 'このアプリ';

  @override
  String version_label(Object version) {
    return 'バージョン $version';
  }

  @override
  String get matched => '一致';

  @override
  String get search => '検索';

  @override
  String get on => 'オン';

  @override
  String get off => 'オフ';

  @override
  String get reasoning_off => 'オフ';

  @override
  String get hermes_response_ready => 'Hermesの応答';

  @override
  String get admin_password_needed => '管理者パスワードが必要です';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      '保留中のターミナルコマンドの実行にsudoパスワードが必要です。';

  @override
  String get sudo_password => 'sudoパスワード';

  @override
  String get secret_needed => 'シークレットが必要です';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      '保留中のスキルの実行にシークレットが必要です。';

  @override
  String get secret_value => 'シークレットの値';

  @override
  String get attached_file => '添付ファイル';

  @override
  String get pin_on_this_device => 'この端末でピン留め';

  @override
  String get unpin_on_this_device => 'この端末でピン留めを解除';

  @override
  String get pinned_on_this_device => 'この端末でピン留め中';

  @override
  String get could_not_save_chat_pin => 'この端末でチャットのピン留めを保存できませんでした';

  @override
  String get update_available => '更新があります';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'GitHub で新しい Hermes Android ビルドが公開されています。';

  @override
  String get release_notes => 'リリースノート';

  @override
  String get view_release => 'リリースを見る';

  @override
  String get skip_this_version => 'このバージョンをスキップ';

  @override
  String get later => 'あとで';

  @override
  String get check_for_updates => 'アップデートを確認';

  @override
  String get check_for_updates_on_launch => '起動時にアップデートを確認';

  @override
  String get you_re_on_the_latest_version => 'すでに最新バージョンです。';

  @override
  String get couldn_t_check_for_updates => 'アップデートを確認できませんでした。';

  @override
  String get chat_density => 'チャットの密度';

  @override
  String chat_density_2(Object label) {
    return 'チャットの密度: $label';
  }

  @override
  String get chat_density_comfortable => 'ゆったり';

  @override
  String get chat_density_compact => 'コンパクト';

  @override
  String get chat_density_comfortable_description =>
      '各メッセージの上に送信者ラベルが付いた、ゆったりとした吹き出し。';

  @override
  String get chat_density_compact_description =>
      'ラベルなしの詰まった吹き出しで、より多くのメッセージを表示します。';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      'コンパクトでは「You」「Hermes」のラベルを外し、吹き出しの余白・間隔・左右のマージンを詰めます。';

  @override
  String get material_you_fork_build => 'Material You フォーク';

  @override
  String get fork_repository_on_github => 'GitHub のフォーク';

  @override
  String get upstream_project => 'アップストリームのプロジェクト';

  @override
  String get color_label => 'カラー';

  @override
  String get color_wallpaper => '壁紙';

  @override
  String get color_hermes_gold => 'Hermes ゴールド';

  @override
  String get color_blue => 'ブルー';

  @override
  String get color_green => 'グリーン';

  @override
  String get color_purple => 'パープル';

  @override
  String get color_pink => 'ピンク';

  @override
  String get color_wallpaper_description => '壁紙に合わせます';

  @override
  String get color_wallpaper_unavailable => '壁紙の色には Android 12 以降が必要です';

  @override
  String get pure_black => 'ピュアブラック';

  @override
  String get pure_black_description => 'ダークテーマで黒い背景を使用します';

  @override
  String search_connection(String label) {
    return '$label を検索';
  }

  @override
  String get more_approval_options => 'その他の許可方法';

  @override
  String get appearance_summary => 'テーマ、色、文字サイズ、チャットの密度';

  @override
  String get theme_label => 'テーマ';

  @override
  String get text_and_chats => 'テキストとチャット';

  @override
  String get appearance_preview_question => '返信はどう見えますか？';

  @override
  String get appearance_preview_answer => 'こんな感じです。あなたの色と文字サイズで。';

  @override
  String get chat_icons => 'チャットのアイコン';

  @override
  String get chat_icons_letter => '文字';

  @override
  String get chat_icons_on_device => '端末上';

  @override
  String get chat_icons_by_hermes => 'Hermes が選択';

  @override
  String get chat_icons_letter_blurb => 'チャットのタイトルの最初の文字を、すべて同じ形で表示します。';

  @override
  String get chat_icons_on_device_blurb =>
      'この端末でチャットのタイトルに合うアイコンを選びます。すぐに表示されプライベートですが、一般的な話題にしか対応しません。';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes が各チャットのタイトルを読み、Material のアイコンから選びます。新しいチャットは Hermes が答えるまで端末上の候補を表示します。';

  @override
  String get chat_icons_mixed_shapes => 'いろいろな形';

  @override
  String get chat_icons_mixed_shapes_description => 'チャットごとにランダムに選んだ形を保ちます';

  @override
  String get chat_icons_relabel => 'すべてのチャットを再判定';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return 'Hermes が $labelled 件を判定 · $waiting 件待機中';
  }

  @override
  String chat_icons_privacy(String connection) {
    return 'チャットのタイトルだけが、まとめて $connection の非表示のチャットに送られます。このプロファイルの既定のモデルを使います。';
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
    return '失敗: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return '停止済み: $summary';
  }

  @override
  String get activity_state_running => '実行中';

  @override
  String get activity_state_completed => '完了';

  @override
  String get activity_state_failed => '失敗';

  @override
  String get activity_show_details => '詳細を表示';

  @override
  String get improvement_label => '改善:';

  @override
  String get activity_hide_details => '詳細を非表示';

  @override
  String activity_completed_in(String duration) {
    return '$durationで完了';
  }

  @override
  String activity_failed_after(String duration) {
    return '$duration後に失敗';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return '$duration作業しました';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countステップを実行',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件失敗',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => 'ステップを表示';

  @override
  String get turn_fold_hide_steps => 'ステップを非表示';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours時間$minutes分';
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
      other: 'コマンドを$count件実行',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ファイルを$count件読み取り',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ファイルを$count件編集',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '検索を$count件実行',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$toolを$count回使用',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => 'コマンドの実行';

  @override
  String get activity_sheet_arguments => '引数';

  @override
  String get activity_sheet_output => '出力';

  @override
  String get activity_sheet_output_truncated => '出力を一部省略';

  @override
  String get activity_sheet_details => '詳細';

  @override
  String get thread_state_running => '実行中';

  @override
  String get thread_state_needs_you => '対応が必要';

  @override
  String get thread_state_done => '完了';

  @override
  String get thread_state_failed => '失敗';

  @override
  String get thread_state_stopped => '停止済み';

  @override
  String get thread_state_queued => '待機中';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ツール$count件',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => 'スレッド';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => '実行中';

  @override
  String get kanban_status_queued => '待機中';

  @override
  String get kanban_status_blocked => 'ブロック中';

  @override
  String get kanban_status_review => 'レビュー中';

  @override
  String get kanban_status_done => '完了';

  @override
  String get kanban_read_only => 'ここでは閲覧のみ · 指示・停止はできません';

  @override
  String get kanban_latest_update => '最新の更新';

  @override
  String get kanban_why_blocked => 'ブロックされている理由';

  @override
  String get kanban_run_transcript => '実行の記録';

  @override
  String get kanban_run_history => '実行履歴';

  @override
  String kanban_run_label(int number, String status) {
    return '実行 $number · $status';
  }

  @override
  String get kanban_run_interrupted => '中断';

  @override
  String get kanban_run_failed => '失敗';

  @override
  String get kanban_run_timed_out => 'タイムアウト';

  @override
  String get kanban_run_released => 'キューに戻されました';

  @override
  String get kanban_run_unknown => '状態不明';

  @override
  String get kanban_no_run_yet => 'まだ実行されていません';

  @override
  String get kanban_no_run_yet_body => 'タスクは待機中です。ワーカーが開始するとここにアクティビティが表示されます。';

  @override
  String get kanban_no_transcript => 'この実行の記録はありません。';

  @override
  String get kanban_transcript_failed => '記録を読み込めませんでした。';

  @override
  String get threads_all => 'すべて';

  @override
  String get threads_paused_chip => '一時停止中';

  @override
  String get threads_title => 'スレッド';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '$limitスロット中$usedを使用中';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '実行中のスレッド$count件',
      zero: '実行中のスレッドはありません',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => '以前のスレッド';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このチャットで$count件完了',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => 'スレッドを停止';

  @override
  String get threads_stop_all => 'すべて停止';

  @override
  String get threads_stop_all_title => 'すべてのスレッドを停止しますか？';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このチャットで実行中のスレッド$count件を中断します。',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => '新しいスレッドを一時停止';

  @override
  String get threads_resume_new => '新しいスレッドを再開';

  @override
  String get threads_pause_gateway_wide =>
      'このゲートウェイのすべてのチャットで新しいスレッドを一時停止します。実行中のスレッドは継続します。';

  @override
  String get threads_paused_gateway_wide =>
      'このゲートウェイのすべてのチャットで新しいスレッドが一時停止されています。';

  @override
  String threads_action_failed(String error) {
    return 'ゲートウェイに接続できませんでした: $error';
  }

  @override
  String get threads_already_finished => 'そのスレッドはすでに終了していました。';

  @override
  String thread_of_chat(String chat) {
    return '$chat のスレッド';
  }

  @override
  String get thread_live => 'ライブ';

  @override
  String get thread_task_title => 'コーディネーターからのタスク';

  @override
  String get thread_history_unavailable => '保存された記録を読み込めませんでした。';

  @override
  String get thread_history_partial => 'これより前の手順は利用できません。';

  @override
  String get thread_live_tail_truncated =>
      '最新のアクティビティを表示しています。以前の手順はスレッドの終了後に表示されます。';

  @override
  String get thread_no_activity_yet => 'このスレッドからはまだ何もありません。';

  @override
  String get thread_live_unavailable =>
      'このスレッドのライブ進捗は現在利用できません。完全な記録はスレッドの終了後に表示されます。';

  @override
  String get thread_live_failed => 'ライブ進捗を読み込めませんでした。自動的に再試行します。';

  @override
  String get thread_queued_waiting => '空きスロットを待っています';

  @override
  String thread_queue_position(int position) {
    return '待ち順 $position 番目';
  }

  @override
  String get thread_steer_hint => 'このスレッドに指示…';

  @override
  String get thread_steer_send => '指示を送信';

  @override
  String get thread_steer_sent => 'スレッドの次のステップに向けて指示を送りました。';

  @override
  String get thread_steer_acknowledged => 'スレッドが指示を受け取りました。';

  @override
  String get thread_steer_did_not_land =>
      '指示が届く前にスレッドが終了しました。テキストは残してあるので、フォローアップとして送信できます。';

  @override
  String get thread_steer_unsupported => 'このスレッドは指示を受け付けません。';

  @override
  String get thread_steer_unavailable_gateway => 'このゲートウェイではスレッドに指示を送れません。';

  @override
  String thread_steer_failed(String error) {
    return '指示を送信できませんでした: $error';
  }

  @override
  String get thread_follow_up_hint => 'フォローアップを送信…';

  @override
  String get thread_follow_up_send => 'スレッドを続行';

  @override
  String get thread_continue_queued => 'フォローアップを待機させました。スロットが空くと開始します。';

  @override
  String get thread_continue_started => 'スレッドを再開しました。';

  @override
  String thread_continue_rejected(String reason) {
    return 'ゲートウェイがフォローアップを拒否しました: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return 'フォローアップを送信できませんでした: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'スレッドを$count件開始',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · 完了';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · 失敗';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · 停止';
  }

  @override
  String get thread_report_no_summary => 'スレッドは要約を返しませんでした。';

  @override
  String get thread_report_show_full => 'レポート全体を表示';

  @override
  String get thread_report_show_less => '表示を減らす';

  @override
  String get thread_open => 'スレッドを開く';

  @override
  String thread_continue_dialog_title(String goal) {
    return '$goal を続行';
  }

  @override
  String get thread_continue_dialog_hint => '次に何をさせますか？';

  @override
  String thread_update_title(String goal) {
    return '$goal · 進捗';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal からの質問';
  }

  @override
  String thread_updates_merged(int count) {
    return '$count件の進捗をまとめました';
  }

  @override
  String get thread_reply => '返信';

  @override
  String get thread_let_coordinator_decide => 'コーディネーターに任せる';

  @override
  String thread_reply_dialog_title(String goal) {
    return '$goal に返信';
  }

  @override
  String get thread_reply_hint => '回答';

  @override
  String thread_question_answered_by_you(String answer) {
    return 'あなたの回答: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return 'コーディネーターの回答: $answer';
  }

  @override
  String get thread_question_answered => '回答済み。';

  @override
  String get thread_question_answered_coordinator_plain => 'コーディネーターが回答しました。';

  @override
  String get thread_question_deciding => 'コーディネーターに判断を依頼しました…';

  @override
  String get thread_question_expired => '回答がないまま期限切れになりました。スレッドは作業を続けました。';

  @override
  String get thread_question_cancelled => 'スレッドは回答待ちをやめました。';

  @override
  String get thread_question_closed => '回答待ちは終了しました。';

  @override
  String thread_reply_failed(String error) {
    return '返信を送信できませんでした: $error';
  }

  @override
  String get coordinator_mode => 'コーディネーターモード';

  @override
  String get coordinator_mode_subtitle => '時間のかかる作業をスレッドに任せる';

  @override
  String get coordinator_mode_unavailable => 'ゲートウェイの更新が必要です';

  @override
  String get coordinator_default_new_chats => '新しいチャットでコーディネーターモードを使う';

  @override
  String get coordinator_default_new_chats_subtitle =>
      'メインチャットが時間のかかる作業をバックグラウンドのスレッドに任せます。';

  @override
  String coordinator_mode_failed(String error) {
    return 'コーディネーターモードを変更できませんでした: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return 'スレッド: $goal';
  }

  @override
  String get thread_notification_finished_title => 'スレッドが完了しました';

  @override
  String get thread_notification_failed_title => 'スレッドが失敗しました';

  @override
  String get thread_notification_question_title => 'スレッドが対応を待っています';

  @override
  String get thread_notification_private_finished => 'スレッドが終了しました。';

  @override
  String get thread_notification_private_attention => 'スレッドが確認を必要としています。';

  @override
  String get notification_hide_content => '通知の内容を隠す';

  @override
  String get notification_hide_content_subtitle =>
      'スレッドの通知には、終了したことや確認が必要なことだけを表示します。';

  @override
  String get surfaces_setting_title => 'Hermes にインタラクティブなカードの表示を許可';

  @override
  String get surfaces_setting_subtitle =>
      '回答が操作できるカードとして届くことがあります。次回の接続から適用されます。';

  @override
  String get surface_untitled => 'カード';

  @override
  String get surface_status_streaming => 'Hermes がこのカードを作成中…';

  @override
  String get surface_stream_drawing => '作成中…';

  @override
  String get surface_stream_drawing_controls => '作成中… カードが完成するとボタンが使えます';

  @override
  String get surface_stream_arriving => 'カードを受信中';

  @override
  String surface_stream_ready(Object title) {
    return '$title、カードの準備ができました';
  }

  @override
  String get surface_stream_failed => 'カードを完成できませんでした。';

  @override
  String get surface_status_waiting => 'Hermes が回答を待っています';

  @override
  String get surface_status_answered => '回答済み';

  @override
  String get surface_status_loading => 'カードを読み込み中…';

  @override
  String get surface_note_unsupported => 'テキストを表示中: このアプリはまだこのカードを表示できません。';

  @override
  String get text_only_turn_mark => 'ローカルモデルが回答（テキストのみ）';

  @override
  String get surface_note_failed => 'テキストを表示中: このカードを表示できませんでした。';

  @override
  String get surface_note_removed => 'このカードは削除されました。';

  @override
  String get surface_note_error => 'Hermes はこのカードを完成できませんでした。';

  @override
  String get surface_note_unavailable => 'テキストを表示中: カードを読み込めませんでした。';

  @override
  String get surface_action_failed => '送信できませんでした。もう一度お試しください。';

  @override
  String get surface_action_busy => 'Hermes は処理中です。少ししてからお試しください。';

  @override
  String get surface_action_stale => 'このカードは更新されました。最新版を表示しています。';

  @override
  String get surface_action_closed => 'このカードは操作を受け付けなくなりました。';

  @override
  String get surface_action_sent => 'Hermes に送信しました';

  @override
  String get surface_local_change_not_kept =>
      '以前の変更は保持されませんでした。その後カードが更新されています。';

  @override
  String get artifact_poster_capture_failed => 'このページのプレビューを作成できませんでした。';

  @override
  String get surface_a11y_status_ok => 'OK';

  @override
  String get surface_a11y_status_warning => '警告';

  @override
  String get surface_a11y_status_error => 'エラー';

  @override
  String get surface_a11y_status_info => '情報';

  @override
  String get surface_a11y_status_pending => '保留中';

  @override
  String get surface_a11y_status_running => '実行中';

  @override
  String get surface_a11y_trend_up => '上昇';

  @override
  String get surface_a11y_trend_down => '下降';

  @override
  String get surface_a11y_trend_flat => '変化なし';

  @override
  String get surface_a11y_progress_unknown => '進行中';

  @override
  String get surface_expand => '拡大';

  @override
  String get canvas_empty => 'このキャンバスは空です。開いて描き始めましょう。';

  @override
  String canvas_elements_count(Object count) {
    return '要素: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return 'リンク: $count';
  }

  @override
  String canvas_edited(Object time) {
    return '$time に編集';
  }

  @override
  String canvas_preview_partial(Object count) {
    return 'このプレビューに表示されていない要素: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return 'キャンバスのプレビュー。$summary';
  }

  @override
  String get canvas_card_stale => '古い情報';

  @override
  String canvas_card_stale_since(Object time) {
    return '古い情報 · 最終読み取り $time';
  }

  @override
  String get canvas_card_never_read => '古い情報 · 未読み取り';

  @override
  String get canvas_status_running => '実行中';

  @override
  String get canvas_status_waiting => '待機中';

  @override
  String get canvas_status_done => '完了';

  @override
  String get canvas_status_failed => '失敗';

  @override
  String get canvas_status_open => 'オープン';

  @override
  String get canvas_status_closed => 'クローズ';

  @override
  String get canvas_status_unknown => '不明';

  @override
  String get canvas_mode_edit => '編集中';

  @override
  String get canvas_mode_read => '読み取り専用';

  @override
  String get canvas_read_unsupported => 'このゲートウェイはキャンバスの編集を保存できません。';

  @override
  String get canvas_read_closed => 'このキャンバスは閉じられています。';

  @override
  String get canvas_read_offline => 'オフラインです。再接続すると編集を続けられます。';

  @override
  String get canvas_offline_queued => 'オフラインです。再接続時に編集が保存されます。';

  @override
  String get canvas_note_edits_lost => '一部の編集を保存できませんでした。保存済みのキャンバスを表示しています。';

  @override
  String get canvas_note_refused => 'その編集は拒否されました。保存済みのキャンバスを表示しています。';

  @override
  String canvas_note_limit(Object limit) {
    return 'その編集はキャンバスの上限を超えます: $limit。';
  }

  @override
  String get canvas_note_action_unavailable =>
      'このゲートウェイはキャンバスからの操作にまだ対応していません。';

  @override
  String get canvas_note_ref_unavailable => '開けませんでした。';

  @override
  String get canvas_note_export_failed => 'キャンバスを書き出せませんでした。';

  @override
  String get canvas_note_image_failed => '画像を追加できませんでした。';

  @override
  String get canvas_note_dismiss => '閉じる';

  @override
  String get canvas_share => '画像として共有';

  @override
  String get canvas_add_image => '画像を追加';

  @override
  String get canvas_unavailable => 'このデバイスではキャンバスを表示できません。';

  @override
  String get mock_studio_unavailable => 'このデバイスではStudioを表示できません。モックの説明は下にあります。';

  @override
  String canvas_selection_chip(Object label) {
    return '対象: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return '対象: $label、+$count';
  }

  @override
  String get canvas_selection_clear => 'キャンバスの選択を解除';

  @override
  String get canvas_selection_not_sent =>
      'このゲートウェイはまだキャンバスの選択を受け取れません。メッセージは選択なしで送信されます。';

  @override
  String canvas_ref_last_read(Object time) {
    return '最終読み取り $time';
  }

  @override
  String get canvas_ref_thread => 'スレッド';

  @override
  String get canvas_ref_bead => 'タスク';

  @override
  String get canvas_ref_session => 'チャット';

  @override
  String get canvas_ref_artifact => 'ファイル';

  @override
  String get canvas_ref_close => '閉じる';

  @override
  String get workspace_close => 'ワークスペースを閉じる';

  @override
  String get workspace_divider_label => 'ペインのサイズを変更';

  @override
  String surface_action_chose(Object choice) {
    return '選択: $choice';
  }

  @override
  String get surface_image_load => '画像を読み込む';

  @override
  String get surface_image_placeholder => '画像';

  @override
  String get surface_table_yes => 'はい';

  @override
  String get surface_table_no => 'いいえ';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return '表、$rows 行。列: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return '最新 $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '$count 個の値、$low から $high';
  }

  @override
  String surface_a11y_values(Object values) {
    return '値: $values';
  }

  @override
  String get surface_source_not_stated => '出典不明';

  @override
  String get surface_provenance_estimate => '推定';

  @override
  String get surface_provenance_illustration => '例示';

  @override
  String get surface_a11y_estimated => '推定値';

  @override
  String get surface_a11y_illustrative => '例示用';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level区間';
  }

  @override
  String get surface_a11y_interval => '区間あり';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return '区間 $lo〜$hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return '表として表示: $reason';
  }

  @override
  String get surface_chart_table_x => '項目';

  @override
  String get surface_chart_table_value => '値';

  @override
  String surface_chart_unfit_slices(int count) {
    return '円グラフには$count個の区分は多すぎます';
  }

  @override
  String get surface_chart_unfit_mixed_x => 'x の値に数値と文字列が混在しています';

  @override
  String get surface_chart_unfit_values => '数値でない値があります';

  @override
  String get surface_chart_unfit_points => 'グラフに描ける点の数を超えています';

  @override
  String get surface_chart_unfit_failed => 'グラフを描画できませんでした';

  @override
  String get kanban_board_summary_as_of_fixture => 'サンプル';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return 'ノード: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return '接続: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from から $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return 'グループ $name: $members';
  }

  @override
  String get surface_diagram_expand => '図を拡大';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個のノード',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => 'キャンバスで開く';

  @override
  String get surface_diagram_canvas_unavailable => 'この接続ではキャンバスを開けません。';

  @override
  String get surface_diagram_canvas_failed => 'キャンバスを開けませんでした。';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 本の接続はキャンバスに入りきらないため省略されます。',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ほかに$count人のアクター',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => 'すべてのアクターを表示';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return 'アクター: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $fromから$toへ: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $fromから$toへ（待たずに）: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $fromが$toに応答: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $fromが自身に: $label';
  }

  @override
  String get surface_frames_previous => '前のステップ';

  @override
  String get surface_frames_next => '次のステップ';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return 'ステップ $current/$total: $note';
  }

  @override
  String get surface_frames_list => 'すべてのステップ';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => 'おすすめ';

  @override
  String get surface_choose => '選ぶ';

  @override
  String surface_a11y_choose(Object option) {
    return '$option を選ぶ';
  }

  @override
  String get surface_a11y_file => 'ファイル';

  @override
  String get surface_a11y_file_image => '画像ファイル';

  @override
  String get surface_a11y_file_artifact => 'アーティファクト';

  @override
  String get surface_form_closed_interrupted => 'このフォームは閉じられました: ターンが停止されました。';

  @override
  String get surface_form_closed_timeout => 'このフォームは閉じられました: 時間内に回答がありませんでした。';

  @override
  String surface_answer_receipt(Object answer) {
    return 'あなたの回答: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return '$source から';
  }

  @override
  String get surface_inspector_setting_title => 'カードインスペクター';

  @override
  String get surface_inspector_setting_subtitle =>
      'インタラクティブカードを長押しすると、ID、リビジョン、ペイロードを表示します。デバッグ用です。';

  @override
  String get surface_inspector_title => 'カードの詳細';

  @override
  String get surface_inspector_id => 'サーフェス ID';

  @override
  String get surface_inspector_name => '名前';

  @override
  String get surface_inspector_renderer => 'レンダラー';

  @override
  String get surface_inspector_catalog => 'カタログ';

  @override
  String get surface_inspector_revision => 'リビジョン';

  @override
  String get surface_inspector_status => 'ステータス';

  @override
  String get surface_inspector_validation => '検証';

  @override
  String get surface_inspector_valid => '有効: 描画済み';

  @override
  String surface_inspector_fallback(Object reason) {
    return 'フォールバックを表示中 ($reason)';
  }

  @override
  String get surface_inspector_payload => 'ペイロード (JSON)';

  @override
  String get surface_inspector_no_payload => 'このカードのペイロードはありません。';

  @override
  String get surface_inspector_fallback_text => 'フォールバックテキスト';

  @override
  String get surface_inspector_show_fallback => 'フォールバックを表示';

  @override
  String get surface_inspector_hide_fallback => 'フォールバックを非表示';

  @override
  String get surface_inspector_copy => 'JSON をコピー';

  @override
  String get surface_inspector_copied => 'JSON をコピーしました';

  @override
  String surface_list_more(Object count) {
    return 'さらに$count件を表示';
  }

  @override
  String get surface_form_closed => 'このフォームは回答なしで閉じられました。';

  @override
  String get canvas_note_ref_stale =>
      'Hermes はこのカードの参照先を読み取れなかったため、開けるものがありません。';

  @override
  String get canvas_note_action_sent => 'Hermes に送信しました。返信はチャットに表示されます。';

  @override
  String get canvas_note_action_failed => '送信できませんでした。もう一度お試しください。';

  @override
  String get canvas_stopped => 'キャンバスが停止しました。内容は失われていません。再読み込みして続けてください。';

  @override
  String get canvas_reload => 'キャンバスを再読み込み';

  @override
  String get canvas_ask_selection => '選択範囲について質問';

  @override
  String get canvas_open_ref_title => 'これを開きますか？';

  @override
  String get canvas_open_ref_untitled => 'Hermes はタイトルを読み取っていません。';

  @override
  String get canvas_open_ref_open => '開く';

  @override
  String get canvas_open_ref_cancel => 'キャンセル';

  @override
  String get canvas_new => '新しいキャンバス';

  @override
  String get canvas_new_title_label => 'キャンバスのタイトル';

  @override
  String get canvas_new_create => '作成';

  @override
  String get canvas_new_failed => 'キャンバスを作成できませんでした。';

  @override
  String get project_folder_label => 'フォルダ';

  @override
  String get project_folder_new_default => '新しいフォルダ(自動で作成)';

  @override
  String get project_folder_use_existing => '既存のフォルダを使う';

  @override
  String get project_folder_clear => '新しいフォルダに戻す';

  @override
  String get folder_picker_title => 'フォルダを選択';

  @override
  String get folder_picker_use_this => 'このフォルダを使う';

  @override
  String get folder_picker_up => '1つ上の階層へ';

  @override
  String get folder_picker_empty_title => 'フォルダがありません';

  @override
  String get folder_picker_empty_message =>
      'このフォルダにはサブフォルダがありません。このまま使うこともできます。';

  @override
  String get folder_picker_error_title => 'フォルダを読み込めませんでした';

  @override
  String project_created_folder_not_attached(Object error) {
    return 'プロジェクトは作成されましたが、フォルダを関連付けられませんでした: $error';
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
  String get project_filter_chats => 'チャットを絞り込む';

  @override
  String get project_show_all => 'すべて表示';

  @override
  String get project_close_search => '検索を閉じる';

  @override
  String get project_no_filtered_chats => 'このフィルターにチャットはありません';

  @override
  String get project_no_filtered_chats_message => '別のフィルターを選んでください。';

  @override
  String get project_no_reported_subfolders => '報告されたサブフォルダはありません';

  @override
  String get project_no_reported_subfolders_message =>
      'ファイルにはゲートウェイが報告したフォルダパスが表示されます。ホストのファイルシステムの内容ではありません。';

  @override
  String get process_complete_kind => 'バックグラウンドプロセス';

  @override
  String get process_complete_fallback => 'バックグラウンドプロセスが終了しました';

  @override
  String get process_complete_report => 'Hermes に送信されたレポート';

  @override
  String get process_complete_report_empty => 'レポートのテキストは保存されていません';

  @override
  String get user_image_open => '画像を開く';

  @override
  String get reply_branch_new_chat => '新しいチャットに分岐';

  @override
  String get reply_branch_unavailable => 'このゲートウェイはまだ特定の返信から分岐できません';

  @override
  String get reply_branch_not_saved => 'この返信はまだ保存中です。しばらくしてからもう一度お試しください。';

  @override
  String get reply_branch_refused => 'この返信からは分岐できません';

  @override
  String get reply_branch_uncertain =>
      '分岐を確認できませんでした。もう一度「新しいチャットに分岐」をタップすると開きます。';

  @override
  String get reply_to_message => '返信';

  @override
  String get reply_quote_label => 'Hermes への返信';

  @override
  String get reply_quote_remove => '引用を削除';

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
  String get approval_card_tool_terminal => 'ターミナル';

  @override
  String get approval_card_title => 'このコマンドを許可しますか？';

  @override
  String get approval_card_title_action => 'この操作を許可しますか？';

  @override
  String get approval_outcome_once => '1回だけ許可済み';

  @override
  String get approval_outcome_session => 'このセッションで許可済み';

  @override
  String get approval_outcome_always => '常に許可';

  @override
  String get approval_outcome_deny => '拒否済み';

  @override
  String get approval_outcome_expired => '期限切れ — 許可されていません';

  @override
  String get approval_outcome_withdrawn => '取り下げ — 許可されていません';

  @override
  String get approval_outcome_resolved => '別の場所で応答済み — ここでは選択内容は不明';

  @override
  String get approval_outcome_unknown => '終了 — ここでは結果は不明';

  @override
  String get approval_card_inactive => 'ここでは無効 — 応答は送信されていません';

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
  String get approval_card_code_not_kept => 'コードはこのデバイスに保存されません';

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
  String get canvas_chat_title => 'チャット';

  @override
  String get canvas_chat_waiting => 'Hermes の応答を待っています…';

  @override
  String get canvas_chat_waiting_semantics => 'Hermes の応答を待っています';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新しい返信 $count 件',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未読の返信 $count 件',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => '未読の返信はありません';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return 'チャット。$status。$action';
  }

  @override
  String get canvas_chat_open => '開く';

  @override
  String get canvas_chat_collapse => '折りたたむ';

  @override
  String get canvas_chat_hide => 'チャットを隠す';

  @override
  String get canvas_chat_show => 'チャットを表示';

  @override
  String get canvas_chat_expand => 'チャットを広げる';

  @override
  String get canvas_chat_show_less => 'チャットを小さくする';

  @override
  String get canvas_chat_new_divider => '新着';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes が返信しました。$status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes が返信しました。';

  @override
  String canvas_chat_asked(String label) {
    return '$label について Hermes に質問しました。返信を待っています。';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '（$tool）';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return 'ツール: $tool';
  }

  @override
  String get tool_name_terminal => 'ターミナル';

  @override
  String get tool_name_read_file => 'ファイルを読む';

  @override
  String get tool_name_write_file => 'ファイルを書く';

  @override
  String get tool_name_edit_file => 'ファイルを編集';

  @override
  String get tool_name_search_files => 'ファイル検索';

  @override
  String get tool_name_session_search => '過去のチャットを検索';

  @override
  String get tool_name_web_search => 'ウェブ検索';

  @override
  String get tool_name_web_page => 'ウェブページ';

  @override
  String get tool_name_browser => 'ブラウザ';

  @override
  String get tool_name_code => 'コード';

  @override
  String get tool_name_read_skill => 'スキルを読む';

  @override
  String get tool_name_inspect_image => '画像を調べる';

  @override
  String get approval_action_approve_once => '1回だけ承認';

  @override
  String get approval_action_session => 'このセッションのみ';

  @override
  String get approval_card_title_decided => 'コマンドの承認';

  @override
  String get approval_card_title_action_decided => '操作の承認';

  @override
  String get approval_card_show_command => 'コマンドを表示';

  @override
  String get approval_card_hide_command => 'コマンドを非表示';

  @override
  String approval_card_decided_by_you(String time) {
    return 'あなた · $time';
  }

  @override
  String get approval_notice_title => '承認待ち';

  @override
  String approval_notice_in_chat(String chat) {
    return '$chat 内';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes からの質問';

  @override
  String get inline_ask_suggested => 'おすすめ';

  @override
  String get inline_ask_skipped => 'スキップしました';

  @override
  String get inline_ask_closed => '不要になりました';

  @override
  String get inline_secret_eyebrow => 'Hermes がシークレットを必要としています';

  @override
  String get inline_secret_saved => '保存済み（非表示）';

  @override
  String get inline_secret_sent => '送信済み（非表示）';

  @override
  String get inline_secret_show => '値を表示';

  @override
  String get inline_secret_hide => '値を隠す';

  @override
  String get inline_secret_where =>
      'Hermes ゲートウェイの設定用に直接送信されます。このアプリは保存せず、チャットにも表示しません。';

  @override
  String get inline_secret_where_sudo =>
      'このコマンドのためだけに Hermes ゲートウェイへ直接送信されます。このアプリは保存せず、チャットにも表示しません。';

  @override
  String thread_replied_at(String time) {
    return '返信しました · $time';
  }

  @override
  String get thread_reply_send => '返信を送信';

  @override
  String get agent_sudo_not_now => '今はしない';

  @override
  String inline_requests_waiting(int count) {
    return '$count 件のリクエストが待機中';
  }

  @override
  String model_progress_loading(String model) {
    return '$model を読み込み中';
  }

  @override
  String get model_progress_loading_model => 'モデルを読み込み中';

  @override
  String get model_progress_reading => 'メッセージを読んでいます';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return 'チャット履歴 $tokens トークン';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return '$seconds 秒で読み込み';
  }

  @override
  String get model_timing_already_loaded => '読み込み済み';

  @override
  String model_timing_read_in(String seconds) {
    return '$seconds 秒で読了';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '$rate トークン/秒';
  }

  @override
  String get project_board_title => 'ボード';

  @override
  String project_board_open_count(int count) {
    return 'オープン $count件';
  }

  @override
  String get project_board_updated_now => 'たった今更新';

  @override
  String project_board_updated_minutes(int minutes) {
    return '$minutes分前に更新';
  }

  @override
  String get project_board_col_in_progress => '進行中';

  @override
  String get project_board_col_ready => '着手可能';

  @override
  String get project_board_col_blocked => 'ブロック中';

  @override
  String get project_board_col_done => '完了';

  @override
  String get project_board_col_other => 'その他のオープン';

  @override
  String project_board_run_title(String epic) {
    return 'エピック実行 · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$total件中$done件完了 · $live件作業中';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count件が対応待ち';
  }

  @override
  String get project_board_run_watch => '見る';

  @override
  String get project_board_run_show_all => 'すべて表示';

  @override
  String get project_board_phase_queued => '待機中';

  @override
  String get project_board_phase_working => '作業中';

  @override
  String get project_board_phase_handed_off => '引き渡し済み';

  @override
  String get project_board_phase_verifying => '検証中';

  @override
  String get project_board_phase_landing => '統合中';

  @override
  String get project_board_phase_landed => '統合済み';

  @override
  String get project_board_phase_done => '完了';

  @override
  String get project_board_phase_needs_you => '対応が必要';

  @override
  String project_board_attempt(int n) {
    return '試行 $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes分';
  }

  @override
  String project_board_waiting_on(int count) {
    return '$count件待ち';
  }

  @override
  String project_board_unlocks(int count) {
    return '$count件を解放';
  }

  @override
  String get project_board_unassigned => '未割り当て';

  @override
  String get project_board_unsupported_title => 'このHermesではまだ利用できません';

  @override
  String get project_board_unsupported_body =>
      'このHermesはプロジェクトボードを読み込めません。Hermesを更新すると、このプロジェクトの課題をここで確認できます。';

  @override
  String get project_board_no_beads_title => 'このプロジェクトにBeadsはありません';

  @override
  String get project_board_no_beads_body =>
      'このプロジェクトのフォルダに.beadsフォルダがありません。Hermesに作成を依頼するか、別のプロジェクトを開いてください。';

  @override
  String get project_board_failed_title => 'ボードを読み込めませんでした';

  @override
  String get project_board_retry => '再試行';

  @override
  String project_board_stale(int minutes) {
    return '$minutes分前のボード · 再接続中';
  }

  @override
  String get project_board_truncated => '最初の500件のオープンな課題を表示中';

  @override
  String get project_board_empty_column => 'ここには何もありません';

  @override
  String project_board_done_newest(int shown, int total) {
    return '$total件中、最新の$shown件を表示中';
  }

  @override
  String project_issue_now(String epic) {
    return '現在 · $epic';
  }

  @override
  String get project_issue_open_execution => '実行を開く';

  @override
  String get project_issue_acceptance => '受け入れ基準';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '表示中の$total件中$met件を達成';
  }

  @override
  String get project_issue_no_evidence => 'まだ証拠がありません';

  @override
  String project_issue_evidence(String evidence) {
    return '引き渡しの証拠 · $evidence';
  }

  @override
  String get project_issue_verified => 'Hermesのチェックで検証済み';

  @override
  String get project_issue_check_failed => 'Hermesのチェックに失敗';

  @override
  String get project_issue_description => '説明';

  @override
  String get project_issue_design => '設計';

  @override
  String get project_issue_notes => 'メモ';

  @override
  String get project_issue_show_more => 'もっと見る';

  @override
  String get project_issue_show_less => '表示を減らす';

  @override
  String get project_issue_unlocks => '解放する課題';

  @override
  String get project_issue_waiting_on => '待っている課題';

  @override
  String get project_issue_part_of => '親';

  @override
  String get project_issue_details => '詳細';

  @override
  String get project_issue_assignee => '担当者';

  @override
  String get project_issue_created => '作成日';

  @override
  String get project_issue_comments => 'コメント';

  @override
  String project_issue_closed_because(String reason) {
    return 'クローズ: $reason';
  }

  @override
  String get project_issue_copy_id => '課題IDをコピー';

  @override
  String get project_issue_copied => '課題IDをコピーしました';

  @override
  String get project_issue_failed => 'この課題を読み込めませんでした';

  @override
  String get project_exec_title => '実行';

  @override
  String get project_exec_so_far => 'これまで';

  @override
  String get project_exec_attempts => '試行回数';

  @override
  String get project_exec_picked_up => '着手';

  @override
  String get project_exec_worked => '作業';

  @override
  String get project_exec_handed_off => '引き渡し';

  @override
  String get project_exec_verifying => '検証中';

  @override
  String get project_exec_verified => '検証済み';

  @override
  String get project_exec_landed => '統合済み';

  @override
  String get project_exec_closed => 'Beadsでクローズ';

  @override
  String get project_exec_not_reported => '報告なし';

  @override
  String get project_exec_not_yet => 'まだ';

  @override
  String get project_exec_now => '現在';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return '試行 $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => '実行中';

  @override
  String project_exec_files(int count) {
    return '$count個のファイルを変更';
  }

  @override
  String project_exec_criteria(int count) {
    return '証拠のある基準 $count件';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return '$shaで統合';
  }

  @override
  String project_exec_failed(String reason) {
    return '失敗: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return '$shaのクリーンなチェックアウト';
  }

  @override
  String get project_exec_landing_pending => '検証後に実行のブランチへマージされます';

  @override
  String get project_exec_closed_pending => 'Hermesは統合後にのみBeadsで課題をクローズします';

  @override
  String get project_exec_failed_read => 'このカードを読み込めませんでした';

  @override
  String get project_board_chip_open => 'オープン';

  @override
  String get project_board_entry => 'ボード';

  @override
  String get now_line_working => '作業中';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ツール$count件',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => '現在のステップ';

  @override
  String now_line_stalled(int minutes) {
    return '$minutes分間進捗なし';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current/$total';
  }

  @override
  String get live_step_show_calls => 'このステップのツール呼び出しを表示';

  @override
  String get live_step_hide_calls => 'このステップのツール呼び出しを隠す';

  @override
  String get activity_sheet_hermes_said => 'Hermesのメモ';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このステップの$count件の呼び出しの1つ',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return 'スレッドを開始: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return '対応が必要: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return '失敗: $error';
  }

  @override
  String get thread_marker_stopped => 'あなたが停止';

  @override
  String get thread_answer => '回答';

  @override
  String get thread_reply_more => '返信…';

  @override
  String get thread_retry => '再試行';

  @override
  String get thread_show => '表示';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件が対応待ち',
      one: '$count 件が対応待ち',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件失敗',
      one: '$count 件失敗',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件実行中',
      one: '$count 件実行中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件待機中',
      one: '$count 件待機中',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件完了',
      one: '$count 件完了',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のスレッド',
      one: '$count 件のスレッド',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のスレッドが実行中',
      one: '$count 件のスレッドが実行中',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のスレッドが完了',
      one: '$count 件のスレッドが完了',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => 'スレッドトレイを開きます';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件完了',
      one: '$count 件完了',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => 'スレッドトレイを閉じる';

  @override
  String thread_announce_needs_you(String title) {
    return '$title が対応を求めています';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title が失敗しました';
  }

  @override
  String get thread_filter_all => 'すべて';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'スレッドレポート $count 件',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => 'すべて完了';

  @override
  String thread_reports_stopped(int count) {
    return '$count 件停止';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このラウンド · $count 件のスレッド',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このチャットの以前 · $count 件完了',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '他 $count 件';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'モデル · $count 回',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件が異なる',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => '異なる';

  @override
  String get thread_model_same => '同じモデル';

  @override
  String get thread_model_not_reported => '記録なし';

  @override
  String thread_model_asked_for(String model) {
    return '指定: $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '警告 $count 件',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage => 'Claude の使用記録より。';

  @override
  String get thread_model_source_response => 'Codex のサーバー応答のモデル名より。';

  @override
  String get thread_model_source_store => 'agy 自身のこのターンの記録より。';

  @override
  String get thread_model_source_other => 'CLI 自身のこの実行の記録より。';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$requested ではなく $served が応答しました。';
  }

  @override
  String get thread_model_no_record =>
      'CLI はこの実行を記録していないため、応答したモデルは不明です。指定したモデルだったとはみなしません。';

  @override
  String thread_model_ran(String duration) {
    return '実行時間 $duration';
  }

  @override
  String get thread_model_unfinished => '完了せず';

  @override
  String thread_worker_requested(String model) {
    return '$model（リクエスト）';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return 'モデル $model（ワーカーが確認済み）';
  }

  @override
  String thread_worker_model_default(String model) {
    return 'モデル $model（ワーカーの既定値）';
  }

  @override
  String thread_worker_model_configured(String model) {
    return 'モデル $model（設定どおり）';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return 'モデル $model をリクエスト、未確認';
  }

  @override
  String thread_worker_model_plain(String model) {
    return 'モデル $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return 'リクエストしたモデル $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return '推論レベル $effort（サーバーが受領）';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return '推論レベル $effort（ワーカーの既定値）';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return '推論レベル $effort（設定どおり）';
  }

  @override
  String get thread_worker_effort_unavailable => 'ワーカーに推論レベルの設定はありません';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return '推論レベル $effort をリクエスト、未受領';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return '推論レベル $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return 'リクエストした推論レベル $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ツール呼び出し $count 件',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => 'ツール呼び出し';

  @override
  String get thread_checkpoint_update => '更新';

  @override
  String get thread_checkpoint_question => '質問';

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
  String get mock_open_studio => 'Studio を開く';

  @override
  String get mock_state_populated => 'データあり';

  @override
  String get mock_state_loading => '読み込み中';

  @override
  String get mock_state_empty => '空';

  @override
  String get mock_state_error => 'エラー';

  @override
  String get mock_width_compact => 'コンパクト';

  @override
  String get mock_width_medium => 'ミディアム';

  @override
  String get mock_width_expanded => '拡大';

  @override
  String get mock_platform_group => 'プラットフォーム';

  @override
  String get mock_width_group => '幅';

  @override
  String get mock_state_group => '状態';

  @override
  String get mock_more_platforms => '他のプラットフォーム';

  @override
  String get mock_keep_platforms => 'プラットフォームを保持';

  @override
  String get mock_comment => 'コメント';

  @override
  String get mock_artboard => 'アートボード';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => 'モックの詳細';

  @override
  String get mock_findings_open => 'Lint の指摘';

  @override
  String get mock_findings_title => 'Lint ルールで拒否';

  @override
  String get mock_waive => 'このモックでは免除';

  @override
  String mock_waive_title(String rule) {
    return '$rule を免除しますか？';
  }

  @override
  String get mock_waive_reason => '理由';

  @override
  String get mock_waive_reason_hint => 'このルールがここで当てはまらない理由';

  @override
  String get mock_waive_confirm => '免除';

  @override
  String get mock_waive_failed => 'ルールを免除できませんでした。';

  @override
  String get mock_waivers_title => '免除したルール';

  @override
  String get mock_no_waivers => '免除したルールはありません。';

  @override
  String get mock_waiver_remove => '免除を解除';

  @override
  String get mock_comment_hint => 'コメント';

  @override
  String get mock_send_now => 'すぐに送信';

  @override
  String get mock_comment_add => '追加';

  @override
  String get mock_comment_send => '送信';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コメント $count 件',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '完了 $done · 未完了 $open';
  }

  @override
  String get mock_review => '確認';

  @override
  String get mock_send_limit => '一度に送信できるのは 20 件までです';

  @override
  String get mock_send_unavailable => 'このゲートウェイはまだモックへのコメントを受け付けません。';

  @override
  String get mock_send_failed => '送信できませんでした。コメントは保持されています。';

  @override
  String get mock_review_title => 'コメント';

  @override
  String get mock_review_unsent => '未送信';

  @override
  String get mock_review_open => '未完了';

  @override
  String get mock_review_done => '完了';

  @override
  String get mock_review_note => 'まとめてのメモ（任意）';

  @override
  String get mock_show_done_pins => '完了したピンを表示';

  @override
  String get mock_comment_on_part => 'パーツにコメント…';

  @override
  String get mock_parts_title => 'このモックのパーツ';

  @override
  String get mock_parts_empty => 'この状態にはラベル付きのパーツがありません。';

  @override
  String get mock_edit_comment => 'コメントを編集';

  @override
  String get mock_delete_comment => 'コメントを削除';

  @override
  String get mock_part_removed => 'パーツは削除されました';

  @override
  String get mock_reopen => '再開';

  @override
  String mock_reopens(int n) {
    return '$n を再開';
  }

  @override
  String get mock_done_your_comment => 'あなたのコメント';

  @override
  String get mock_done_reply => '返信';

  @override
  String get mock_new_comment => '新しいコメント';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary =>
      'サブスクリプションの Antigravity と従量課金の Gemini API';

  @override
  String get route_label_subscription => 'サブスクリプション';

  @override
  String get route_label_metered => '従量課金';

  @override
  String get route_label_experimental => '試験運用';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Mac の agy CLI 経由の Gemini。Antigravity のサブスクリプションで支払われます。';

  @override
  String get gemini_status_ready => '準備完了';

  @override
  String get gemini_status_not_signed_in => '未サインイン';

  @override
  String get gemini_status_not_installed => '未インストール';

  @override
  String get gemini_status_unknown => '未確認';

  @override
  String get gemini_status_unknown_detail =>
      'Antigravity のチャット開始時かモデル一覧の更新時に確認されます。';

  @override
  String get gemini_sign_in_instruction => 'Mac で `agy` を一度実行してサインインしてください';

  @override
  String get gemini_install_instruction =>
      'Mac に Antigravity CLI をインストールしてください';

  @override
  String get gemini_default_model => '既定のモデル';

  @override
  String get gemini_agy_default => 'Antigravity の既定';

  @override
  String get gemini_idle_timeout => 'アイドル状態のセッションを閉じるまで';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes 分';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => 'Gemini API を使う';

  @override
  String get gemini_paid_per_call => '呼び出しごとに Google デベロッパー クレジットから支払われます。';

  @override
  String get gemini_estimate_note =>
      'ここに表示される費用は Hermes の推定で、Google の請求額ではありません。';

  @override
  String get gemini_key_ref_label => '1Password の参照';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper =>
      'Hermes はキーを 1Password から読み取り、メモリ内にのみ保持します。';

  @override
  String get gemini_key_ref_needed => '先にキーの 1Password 参照を入力してください';

  @override
  String get gemini_key_ref_invalid => '参照は op:// で始まります。キーそのものは受け付けません。';

  @override
  String get gemini_key_test => 'テスト';

  @override
  String get gemini_key_works => 'キーは有効です';

  @override
  String get gemini_key_refused => '1Password の Gemini API キーが拒否されました';

  @override
  String get gemini_key_unreachable => '1Password Connect に接続できません';

  @override
  String get gemini_use_for => 'Gemini API の用途';

  @override
  String get gemini_use_chats => 'チャット';

  @override
  String get gemini_use_chats_detail => 'Gemini API のモデルを設定したチャット';

  @override
  String get gemini_use_delegation => '委任タスク';

  @override
  String get gemini_use_delegation_detail =>
      'Gemini API のモデルで実行するよう指定されたスレッドとワーカー';

  @override
  String get gemini_use_background => 'バックグラウンド タスク';

  @override
  String get gemini_use_background_detail => 'タイトル、要約、圧縮などの補助的な呼び出し';

  @override
  String get gemini_budget => '月間予算 (USD)';

  @override
  String get gemini_budget_note => '申告された Google デベロッパー クレジットに基づく値。未確認';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '今月 $budget 中 $spent（推定）';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini API の予算、今月 $budget 中 $spent を使用（推定）';
  }

  @override
  String get gemini_budget_reached => '予算に達しました';

  @override
  String gemini_budget_warning(int percent) {
    return '今月の予算の $percent% を使用';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '今月 $tokens トークン・$calls 回の呼び出し';
  }

  @override
  String get gemini_at_limit => '上限に達したら';

  @override
  String get gemini_at_limit_stop => '停止';

  @override
  String get gemini_at_limit_fallback => '切り替え';

  @override
  String gemini_fallback_model(String model, String provider) {
    return '切り替えるとチャットは $model（$provider）になります';
  }

  @override
  String get route_reason_turn_on_gemini => '設定で Gemini API をオンにしてください';

  @override
  String get route_reason_link_key =>
      '設定で Gemini API キーの 1Password 参照をリンクしてください';

  @override
  String get route_reason_not_listed => 'Gemini API にこのモデルはありません';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity にサインインしていません。Mac で `agy` を一度実行してサインインしてください。';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '今月 $budget 中 $spent';
  }

  @override
  String get route_error_change_model => 'モデルを変更';

  @override
  String get vega_lite_open_live_hint => 'ライブチャートを開きます。範囲を選んで絞り込めます';

  @override
  String scope_decision_receipt_bound(String project) {
    return '$project にバインドしました';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return '$project に切り替えました';
  }

  @override
  String get scope_decision_receipt_allowed_once => '今回のみ許可';

  @override
  String get scope_decision_receipt_denied => '拒否しました';

  @override
  String chat_title_binding(String name) {
    return '$name にバインド中';
  }

  @override
  String get scope_decision_title_project => 'プロジェクトへのアクセス要求';

  @override
  String get scope_decision_title_cross_project => 'プロジェクト間アクセス要求';

  @override
  String get scope_decision_label_current_scope => '現在のスコープ';

  @override
  String get scope_decision_label_destination => '移動先';

  @override
  String get scope_decision_label_actor => '要求元';

  @override
  String get scope_decision_label_worker_goal => 'ワーカーの目的';

  @override
  String get scope_decision_label_operation => '操作';

  @override
  String get scope_decision_label_target => '対象';

  @override
  String get scope_decision_action_allow_once => '1回だけ許可';

  @override
  String get scope_decision_action_switch => 'プロジェクトを切り替え';

  @override
  String get scope_decision_action_bind => 'プロジェクトにバインド';

  @override
  String get scope_decision_action_deny => '拒否';

  @override
  String get scope_decision_scope_current_project => '現在のプロジェクト';

  @override
  String get scope_decision_scope_quick_chat => 'クイックチャット（未割り当て）';

  @override
  String get scope_decision_scope_unassigned => '未割り当て';

  @override
  String get scope_decision_actor_main => 'メインチャットのエージェント';

  @override
  String scope_decision_actor_worker(String id) {
    return 'ワーカー（$id）';
  }

  @override
  String get scope_decision_actor_worker_unnamed => 'ワーカー';

  @override
  String get mcp_app_open_on_mac => 'Mac で開く';

  @override
  String get mcp_app_open_on_mac_sent => 'Mac に送信しました。';

  @override
  String get mcp_app_open_on_mac_detached => 'Mac との接続が切れました。結果はここに残ります。';

  @override
  String get mcp_app_open_on_mac_failed => 'Mac で開けませんでした。';

  @override
  String mcp_app_view_off(String server) {
    return 'このスマートフォンでは $server の MCP アプリはオフです。';
  }

  @override
  String get mcp_app_view_failed => 'インターフェースを表示できませんでした。';

  @override
  String get mcp_app_view_replaced => '別のアプリ表示を開いたため、この表示は閉じました。';

  @override
  String get mcp_apps_setting_title => 'このスマートフォンの MCP アプリ';

  @override
  String get mcp_apps_setting_off => 'すべてのサーバーでオフ';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のサーバーでオン',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'MCP アプリは、サーバー独自のコードをこのスマートフォンで実行します。このスマートフォンの WebView は空のフレームからの WebRTC や preconnect をブロックできないため、アプリは宣言したネットワークポリシーに関係なく、表示内容を任意のホストに送信できます。';

  @override
  String mcp_apps_confirm_title(String server) {
    return '$server の MCP アプリをオンにしますか？';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return '$server にのみ、次回の接続から適用されます。ここでいつでもオフにできます。';
  }

  @override
  String get mcp_apps_confirm_action => 'オンにする';

  @override
  String get mcp_apps_servers => 'サーバー';

  @override
  String get mcp_apps_no_servers => 'このゲートウェイには MCP サーバーがありません。';

  @override
  String get mcp_apps_load_failed =>
      'ゲートウェイの MCP サーバーを読み込めませんでした。オンにしたサーバーは引き続き表示されます。';

  @override
  String get keys_title => 'キー';

  @override
  String get keys_setting_summary => 'プラグインとプロバイダーのキーとサインイン';

  @override
  String get keys_intro =>
      'プラグインが使うキーとサインイン。Hermes は 1Password に保管し、二度と表示しません。';

  @override
  String get keys_group_attention => '対応が必要';

  @override
  String get keys_group_plugins => 'プラグインと MCP サーバー';

  @override
  String get keys_group_providers => 'モデルと音声のプロバイダー';

  @override
  String get keys_working => '動作中';

  @override
  String keys_ends_in(String last4) {
    return '末尾 $last4';
  }

  @override
  String get keys_signed_in => 'サインイン済み · 自動で更新';

  @override
  String get keys_set_untested => '設定済み · 未使用';

  @override
  String get keys_set_in_dotenv => '.env で設定';

  @override
  String get keys_no_key => 'キーなし';

  @override
  String get keys_needs_sign_in => 'サインインが必要';

  @override
  String get keys_rejected => 'キーが拒否されました';

  @override
  String keys_rejected_code(String code) {
    return 'キーが拒否されました ($code)';
  }

  @override
  String get keys_sign_in_failed => 'サインインに失敗';

  @override
  String get keys_status_unknown => '状態不明';

  @override
  String get keys_fix => '修正';

  @override
  String get keys_add => '追加';

  @override
  String get keys_sign_in => 'サインイン';

  @override
  String get keys_stored_in_1password => '1Password に保管';

  @override
  String keys_stored_in_vault(String vault) {
    return '1Password に保管 · $vault 保管庫';
  }

  @override
  String get keys_empty => 'キーが必要なプラグイン、サーバー、プロバイダーはありません。';

  @override
  String get keys_load_failed => 'ゲートウェイのキーを読み取れませんでした';

  @override
  String get keys_unsupported =>
      'この Hermes はまだキーを一覧表示できません。ここで管理するにはゲートウェイを更新してください。';

  @override
  String get keys_owner_mcp => 'MCP サーバー';

  @override
  String get keys_owner_plugin => 'プラグイン';

  @override
  String get keys_owner_provider => 'プロバイダー';

  @override
  String get keys_section_key => 'キー';

  @override
  String get keys_hidden_for_good => '表示されることはありません。変更するには置き換えてください。';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return '$date に追加';
  }

  @override
  String keys_added_from(String device) {
    return '$device から';
  }

  @override
  String keys_item_named(String title) {
    return '1Password のアイテム「$title」';
  }

  @override
  String get keys_in_1password => '1Password 内';

  @override
  String keys_vault(String vault) {
    return '$vault 保管庫';
  }

  @override
  String get keys_dotenv_detail => 'ゲートウェイの .env ファイル内。まだ 1Password にはありません。';

  @override
  String get keys_replace => 'キーを置き換え';

  @override
  String get keys_add_key => 'キーを追加';

  @override
  String get keys_test_now => '今すぐテスト';

  @override
  String get keys_testing => 'テスト中…';

  @override
  String get keys_remove => 'キーを削除';

  @override
  String keys_remove_title(String name) {
    return '$name のキーを削除しますか？';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner はすぐに使用を停止します。1Password のアイテムは残るため、後でキーを復元できます。';
  }

  @override
  String get keys_remove_confirm => '削除';

  @override
  String get keys_action_failed => 'ゲートウェイに接続できませんでした。もう一度お試しください。';

  @override
  String keys_last_used(String when) {
    return '最終使用: $when。';
  }

  @override
  String keys_last_checked_at(String time) {
    return '最終確認 $time。';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ツール $count 個',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return '$name のキーを置き換え';
  }

  @override
  String keys_sheet_add_title(String name) {
    return '$name のキーを追加';
  }

  @override
  String keys_sheet_body(String owner) {
    return '$owner の新しいキーを貼り付けてください。キーは Hermes に直接送られ、二度と表示されません。';
  }

  @override
  String get keys_sheet_field_label => '新しいキー';

  @override
  String get keys_sheet_field_hint => 'キーを貼り付け';

  @override
  String get keys_sheet_paste => '貼り付け';

  @override
  String get keys_sheet_nothing_pasted => 'まだ貼り付けられていません';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return '貼り付け済み · 末尾 $last4';
  }

  @override
  String get keys_confirm_title => '本人確認';

  @override
  String get keys_confirm_body => 'キーを保存すると、Hermes がアクセスできる範囲が変わります。';

  @override
  String get keys_confirm_touch => 'センサーに触れてください';

  @override
  String get keys_confirm_reason => 'Hermes のキーを変更するには確認してください';

  @override
  String get keys_confirm_unavailable =>
      'キーを変更するには、このスマートフォンで指紋認証または顔認証を設定してください。';

  @override
  String keys_sheet_saving(String owner) {
    return '1Password に保存し、$owner でテストしています…';
  }

  @override
  String get keys_sheet_saved => 'キーを保存しました';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner が受け入れました。末尾は $last4 になりました。';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return '保存しました。末尾は $last4 です。次に $owner を使うときに Hermes が確認します。';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return '古いキーは Hermes から削除されました。$owner でも無効にしてください。';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner が新しいキーを拒否しました';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return '末尾 $last4 のキーは保存されましたが、機能しません。以前のキーを復元するか、別のキーを試してください。';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return '末尾 $last4 のキーは保存されましたが、機能しません。別のキーを試してください。';
  }

  @override
  String get keys_sheet_restore => '以前のキーを復元';

  @override
  String get keys_sheet_try_another => '別のキーを試す';

  @override
  String get keys_sheet_restoring => '以前のキーを復元しています…';

  @override
  String get keys_sheet_restored => '以前のキーを復元しました';

  @override
  String keys_sheet_restored_body(String last4) {
    return '末尾は再び $last4 です。';
  }

  @override
  String get keys_done => '完了';

  @override
  String get keys_error_nonce => '確認の有効期限が切れました。もう一度保存してください。';

  @override
  String get keys_error_write_failed => '1Password に保存できませんでした。何も変更されていません。';

  @override
  String get keys_error_move_failed =>
      'キーを 1Password に保存できませんでした。何も変更されていません。キーは .env に残っています。';

  @override
  String get keys_error_not_hermes =>
      'この 1Password アイテムは Hermes が作成したものではないため、変更しません。';

  @override
  String get keys_error_nothing_to_restore => '復元できる以前のキーはもうありません。';

  @override
  String get keys_error_unsupported =>
      'この Hermes はまだキーを変更できません。ここでキーを変更するにはゲートウェイを更新してください。';

  @override
  String get keys_sign_in_unavailable => 'このゲートウェイではまだサインインを利用できません。';

  @override
  String get keys_sign_in_started => 'ゲートウェイでサインインを開始しました。';

  @override
  String get keys_sign_in_in_browser => 'ブラウザでサインインを完了してください。';

  @override
  String get keys_move => '1Password に移動';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes がコピーし、$owner が動作することを確認してから .env から削除します。';
  }

  @override
  String get keys_moving => '移動しています…';

  @override
  String get keys_moved => '1Password に移動しました';

  @override
  String get keys_move_undone => '移動を元に戻しました';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner の確認に失敗したため、キーは .env に残ります。';
  }
}
