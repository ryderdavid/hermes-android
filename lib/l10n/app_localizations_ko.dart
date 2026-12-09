// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get all_servers => '모든 서버';

  @override
  String server_menu(String label) {
    return '서버 $label: 전환 또는 설정';
  }

  @override
  String get ask_hermes => 'Hermes에게 묻기';

  @override
  String get search_chats_and_projects => '채팅 및 프로젝트 검색';

  @override
  String get no_chats_or_projects_match => '일치하는 채팅이나 프로젝트가 없습니다.';

  @override
  String get new_chat_action => '새 채팅';

  @override
  String get summarizing_conversation => '대화를 요약하는 중…';

  @override
  String get a_one_off_question_archives_itself_after_72_hours_anything =>
      '일회성 질문입니다. 72시간 후에 자동으로 보관 처리되며, 보관할 가치가 있는 내용은 기억에 유지됩니다.';

  @override
  String get ai_full_text => 'AI + 전문 검색';

  @override
  String get ai_search_model => 'AI 검색 모델';

  @override
  String ai_searched_for(Object aiRewrittenQuery) {
    return 'AI 검색어: $aiRewrittenQuery';
  }

  @override
  String get ai_assisted_filing => 'AI 지원 정리';

  @override
  String get api_key => 'API 키';

  @override
  String get api_server_key_from_hermes_env => '~/.hermes/.env의 API_SERVER_KEY';

  @override
  String get active => '활성';

  @override
  String get activity => '활동';

  @override
  String get activity_reads_the_durable_turn_journal_to_know_what_hermes =>
      '활동 기능은 영구 턴 저널을 읽어 Hermes의 작업 내용을 파악합니다. 게이트웨이 연결 상태를 확인한 후 다시 시도하세요.';

  @override
  String get add => '추가';

  @override
  String get add_connection => '연결 추가';

  @override
  String get add_cron_job => 'Cron 작업 추가';

  @override
  String get add_gateway_connection => '게이트웨이 연결 추가';

  @override
  String get add_and_update_connections_from_the_backup_keep_the_rest =>
      '백업에서 연결을 추가 및 업데이트하고 나머지는 유지합니다.';

  @override
  String get add_attachment => '첨부 파일 추가';

  @override
  String get add_new_cron_job => '새 Cron 작업 추가';

  @override
  String get add_to_chat => '채팅에 추가';

  @override
  String get all_chats => '모든 채팅';

  @override
  String get all_stored_message_content => '저장된 모든 메시지 콘텐츠';

  @override
  String get allow_for_this_session => '이번 세션 동안 허용';

  @override
  String get allow_matching_commands_until_this_hermes_session_ends =>
      '이 Hermes 세션이 끝날 때까지 일치하는 명령을 허용합니다.';

  @override
  String get allow_once => '한 번 허용';

  @override
  String get always_allow => '항상 허용';

  @override
  String get apply_to_this_chat => '이 채팅에 적용';

  @override
  String get approval_needed => '승인 필요';

  @override
  String get approval_needed_description => '명령이 승인 또는 거부를 기다리고 있습니다.';

  @override
  String get approve => '승인';

  @override
  String get archive => '보관';

  @override
  String get archive_project => '프로젝트 보관';

  @override
  String archive_2(Object projectName) {
    return '$projectName을(를) 보관하시겠습니까?';
  }

  @override
  String archive_3(Object name) {
    return '$name을(를) 보관하시겠습니까?';
  }

  @override
  String get archived => '보관됨';

  @override
  String get archived_conversations_appear_here => '보관된 대화가 여기에 표시됩니다.';

  @override
  String get archived_quick_chats => '보관된 빠른 채팅';

  @override
  String get artifacts_attachments_and_generated_media =>
      '아티팩트, 첨부 파일, 생성된 미디어';

  @override
  String get ask_ai_to_find_a_conversation => 'AI에게 대화 찾기 요청';

  @override
  String get assets => '에셋';

  @override
  String get assets_need_a_server_authoritative_assets_index_in_the_hermes =>
      '에셋을 프로젝트별로 표시하려면 Hermes 게이트웨이에 서버 권한 에셋 색인이 필요합니다.';

  @override
  String get assets_unavailable => '에셋을 사용할 수 없음';

  @override
  String get attach_image_or_file => '이미지 또는 파일 첨부';

  @override
  String get attachment_drafts => '첨부 파일 초안';

  @override
  String attachment_of(Object index, Object total) {
    return '첨부 파일 $index/$total';
  }

  @override
  String get auto_device_default => '자동 (기기 기본값)';

  @override
  String get auto_archives_after_72_hours => '72시간 후 자동 보관';

  @override
  String get automation => '자동화';

  @override
  String get autonomous_agents => '자율 에이전트';

  @override
  String get legacy_notice_recovery_off => '이 채팅에서는 백그라운드 복구가 꺼져 있습니다';

  @override
  String get background_task_completed => '백그라운드 작업 완료';

  @override
  String get background_task_completed_description => '백그라운드 터미널 명령이 완료되었습니다.';

  @override
  String get backup_restore => '백업 및 복원';

  @override
  String backup_exported(Object destination) {
    return '백업 내보내기 완료 — $destination';
  }

  @override
  String get base_url => '기본 URL';

  @override
  String get binary_preview_is_unavailable_download_the_file_to_open_it =>
      '이진 미리보기를 사용할 수 없습니다. 파일을 다운로드하여 여세요.';

  @override
  String get branch => '분기';

  @override
  String get branch_chat => '채팅 분기';

  @override
  String get branch_created_in_hermes_history => 'Hermes 기록에 분기가 생성되었습니다.';

  @override
  String get browse_and_manage_your_hermes_agent_sessions_from_your_phone =>
      '휴대전화에서 Hermes Agent 세션을 탐색하고 관리하세요. 로컬 네트워크에서 실행 중인 Hermes 대시보드에 연결합니다.';

  @override
  String get browse_server_files => '서버 파일 찾아보기';

  @override
  String get browse_the_miniserver_folders_behind_your_projects =>
      '프로젝트 뒤에 있는 miniserver 폴더 찾아보기';

  @override
  String get cancel => '취소';

  @override
  String get cancel_voice_input => '음성 입력 취소';

  @override
  String cannot_reach(Object host, Object port) {
    return '$host:$port에 연결할 수 없습니다.';
  }

  @override
  String cannot_reach_check_the_host_and_port(Object host, Object port) {
    return '$host:$port에 연결할 수 없습니다. 호스트와 포트를 확인하세요.';
  }

  @override
  String get change_ai_search_model => 'AI 검색 모델 변경';

  @override
  String changes_the_default_for_use_the_selector_in_a_chat(Object label) {
    return '$label의 기본값을 변경합니다. 해당 대화에서만 재정의하려면 채팅 내 선택기를 사용하세요.';
  }

  @override
  String get chat_actions => '채팅 작업';

  @override
  String get chats => '채팅';

  @override
  String get chats_from_this_gateway_are_not_grouped_yet_grouping_stays =>
      '이 게이트웨이의 채팅은 아직 그룹화되지 않았습니다. 그룹화는 게이트웨이가 프로젝트를 호스팅할 수 있을 때까지 이 휴대전화에 유지됩니다.';

  @override
  String get chats_in_this_project_will_show_their_state_and_last =>
      '이 프로젝트의 채팅은 여기에 상태와 마지막 활동을 표시합니다.';

  @override
  String get chats_that_are_not_assigned_to_a_project => '프로젝트에 할당되지 않은 채팅';

  @override
  String get chats_you_start_in_this_project_will_appear_here_on =>
      '이 프로젝트에서 시작한 채팅은 이 Hermes에 로그인된 모든 기기에 여기에 표시됩니다.';

  @override
  String get check_that_the_gateway_is_running_and_reachable_then_try =>
      '게이트웨이가 실행 중이고 도달 가능한지 확인한 후 다시 시도하세요.';

  @override
  String get check_the_dashboard_connection_and_try_again =>
      '대시보드 연결을 확인하고 다시 시도하세요.';

  @override
  String get check_the_connection_and_try_again => '연결을 확인하고 다시 시도하세요.';

  @override
  String get choose_a_small_model_to_rewrite_queries => '쿼리를 재작성할 소형 모델을 선택하세요';

  @override
  String get choose_an_ai_search_model_before_using_ai_search =>
      'AI 검색을 사용하기 전에 AI 검색 모델을 선택하세요.';

  @override
  String get choose_an_active_project_next => '다음으로 활성 프로젝트 선택';

  @override
  String get choose_files => '파일 선택';

  @override
  String get choose_image => '이미지 선택';

  @override
  String get choose_images => '이미지 선택';

  @override
  String get choose_its_destination_space => '대상 스페이스 선택';

  @override
  String get clear_search => '검색 지우기';

  @override
  String get close => '닫기';

  @override
  String get code_copied => '코드가 복사되었습니다';

  @override
  String approval_code_formatted(String language) {
    return '$language 서식 적용';
  }

  @override
  String get approval_code_original => '원본';

  @override
  String get approval_code_copy_original => '원본 복사';

  @override
  String get approval_code_copied => '복사됨';

  @override
  String get approval_code_layout => '코드 레이아웃';

  @override
  String get coming_next => '예정된 기능';

  @override
  String get command => '명령';

  @override
  String get command_line_chats => '명령줄 채팅';

  @override
  String get compatibility_mode => '호환성 모드';

  @override
  String get configure_a_valid_desktop_gateway_url_before_attaching_files =>
      '파일을 첨부하기 전에 올바른 Desktop Gateway URL을 설정하세요.';

  @override
  String get confirm_always_allow => '항상 허용 확인';

  @override
  String get confirm_passphrase => '패스프레이즈 확인';

  @override
  String connecting_to(Object baseUrl) {
    return '$baseUrl에 연결 중...';
  }

  @override
  String get connection_issue => '연결 문제';

  @override
  String
  get connection_switched_the_running_reply_continues_on_the_server_and =>
      '연결이 전환되었습니다. 실행 중인 응답은 서버에서 계속 진행되며 자동으로 다시 연결됩니다.';

  @override
  String get connection_appearance_and_device_preferences => '연결, 외관 및 기기 환경설정';

  @override
  String context_tokens(Object effectiveContextLength) {
    return '컨텍스트: $effectiveContextLength 토큰';
  }

  @override
  String get continue_label => '계속';

  @override
  String get continue_working => '작업 계속하기';

  @override
  String get conversations_in_this_project => '이 프로젝트의 대화';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get copy_code => '코드 복사';

  @override
  String get copy_message => '메시지 복사';

  @override
  String could_not_branch_chat(Object error) {
    return '채팅을 분기할 수 없습니다: $error';
  }

  @override
  String could_not_delete_session(Object error) {
    return '세션을 삭제할 수 없습니다: $error';
  }

  @override
  String could_not_deny_the_command(Object error) {
    return '명령을 거부할 수 없습니다: $error';
  }

  @override
  String could_not_load_ai_search_models(Object error) {
    return 'AI 검색 모델을 불러올 수 없습니다: $error';
  }

  @override
  String get could_not_load_conversations => '대화를 불러올 수 없습니다';

  @override
  String get could_not_load_files => '파일을 불러올 수 없습니다';

  @override
  String could_not_load_models_for_this_profile(Object error) {
    return '이 프로필의 모델을 불러올 수 없습니다: $error';
  }

  @override
  String could_not_load_more_chats(Object error) {
    return '채팅을 더 불러올 수 없습니다: $error';
  }

  @override
  String get could_not_open_the_hermes_dashboard => 'Hermes 대시보드를 열 수 없습니다.';

  @override
  String get could_not_open_this_project => '이 프로젝트를 열 수 없습니다';

  @override
  String get could_not_preview_file => '파일을 미리 볼 수 없습니다';

  @override
  String get could_not_reach_hermes => 'Hermes에 연결할 수 없습니다';

  @override
  String could_not_reach_authenticate_the_dashboard_at_check_the_port(
    Object dashboardPort,
    Object host,
  ) {
    return '$host:$dashboardPort의 대시보드에 연결하거나 인증할 수 없습니다. 포트와 자격 증명을 확인하세요.';
  }

  @override
  String get could_not_read_activity => '활동을 읽을 수 없습니다';

  @override
  String could_not_rename_chat(Object error) {
    return '채팅 이름을 변경할 수 없습니다: $error';
  }

  @override
  String could_not_send_the_approval(Object error) {
    return '승인을 보낼 수 없습니다: $error';
  }

  @override
  String get could_not_skip_the_hermes_question => 'Hermes 질문을 건너뛸 수 없습니다.';

  @override
  String could_not_the_project(Object action, Object error) {
    return '프로젝트를 $action할 수 없습니다: $error';
  }

  @override
  String get couldn_t_delete_project => '프로젝트를 삭제할 수 없습니다';

  @override
  String couldn_t_load_runs(Object error) {
    return '실행 기록을 불러올 수 없습니다: $error';
  }

  @override
  String get couldn_t_move_conversation => '대화를 이동할 수 없습니다';

  @override
  String couldn_t_move_to(Object label, Object reason) {
    return '$label(으)로 이동할 수 없습니다: $reason';
  }

  @override
  String get couldn_t_prepare_the_shared_files => '공유 파일을 준비할 수 없습니다.';

  @override
  String get couldn_t_promote_conversation => '대화를 승격할 수 없습니다';

  @override
  String couldn_t_project(Object action) {
    return '프로젝트를 $action할 수 없습니다';
  }

  @override
  String get create => '만들기';

  @override
  String get create_a_project => '프로젝트 만들기';

  @override
  String get create_a_project_first_then_chats_can_live_inside_it =>
      '프로젝트를 먼저 만들면 그 안에 채팅을 보관할 수 있습니다.';

  @override
  String get create_a_space_to_separate_related_conversations =>
      '관련 대화를 분리할 스페이스를 만드세요.';

  @override
  String get create_branch => '분기 만들기';

  @override
  String get credit_notifications => '크레딧 알림';

  @override
  String get credit_notifications_description => '크레딧 사용이 중지되거나 복구되었습니다.';

  @override
  String get cron => 'Cron';

  @override
  String get cron_jobs => 'Cron 작업';

  @override
  String get cron_job_added => 'Cron 작업이 추가되었습니다';

  @override
  String get cron_job_updated => 'Cron 작업이 업데이트되었습니다';

  @override
  String get cron_run => 'Cron 실행';

  @override
  String get cross_device_ordering_and_reversible_bulk_organization =>
      '기기 간 정렬 및 되돌리기 가능한 일괄 정리';

  @override
  String get current_profile_default => '현재 프로필 기본값';

  @override
  String get custom_proxy_and_dashboard_details => '사용자 정의 프록시 및 대시보드 세부 정보';

  @override
  String get dark => '다크';

  @override
  String get dashboard_proxy_settings => '대시보드 / 프록시 설정';

  @override
  String get dashboard_password_optional => '대시보드 비밀번호 (선택 사항)';

  @override
  String get dashboard_port => '대시보드 포트';

  @override
  String get dashboard_username_optional => '대시보드 사용자 이름 (선택 사항)';

  @override
  String get dashboard_behind_proxy => '프록시 뒤의 대시보드';

  @override
  String get dashboard_path_prefix => '대시보드 경로 접두사';

  @override
  String delegated_task(Object goal) {
    return '위임된 작업: $goal';
  }

  @override
  String get delete => '삭제';

  @override
  String delete_2(Object name) {
    return '\"$name\"을(를) 삭제하시겠습니까?';
  }

  @override
  String delete_from_the_remote_hermes_history_this_cannot_be_undone(
    Object title,
  ) {
    return '원격 Hermes 기록에서 \"$title\"을(를) 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get delete_cron_job => 'Cron 작업 삭제';

  @override
  String get delete_connections_that_are_not_in_the_backup =>
      '백업에 없는 연결을 삭제합니다.';

  @override
  String delete_failed(Object error) {
    return '삭제 실패: $error';
  }

  @override
  String get delete_project => '프로젝트 삭제';

  @override
  String get delete_session => '세션을 삭제하시겠습니까?';

  @override
  String delete_3(Object projectName) {
    return '$projectName을(를) 삭제하시겠습니까?';
  }

  @override
  String deleted(Object name) {
    return '\"$name\"이(가) 삭제되었습니다';
  }

  @override
  String get delivery_is_uncertain_recovering_without_resending =>
      '전송 상태가 불확실합니다. 재전송하지 않고 복구하는 중…';

  @override
  String get desktop_gateway_url_optional => 'Desktop Gateway URL (선택 사항)';

  @override
  String get desktop_gateway_is_not_configured_for_this_connection =>
      '이 연결에는 Desktop Gateway가 구성되어 있지 않습니다.';

  @override
  String get desktop_app => '데스크톱 앱';

  @override
  String get developer_tool_calls => '개발자 도구 호출';

  @override
  String get discord_chats => 'Discord 채팅';

  @override
  String get dismiss => '닫기';

  @override
  String get do_not_run_this_command => '이 명령을 실행하지 마세요.';

  @override
  String get documents_archives_audio_video_or_data =>
      '문서, 아카이브, 오디오, 비디오 또는 데이터';

  @override
  String get download => '다운로드';

  @override
  String download_failed(Object error) {
    return '다운로드 실패: $error';
  }

  @override
  String get durable_facts_hermes_keeps_about_you => 'Hermes가 기억하는 지속적인 정보';

  @override
  String get durable_work_inside_one_of_your_projects_shared_with_desktop =>
      'Desktop과 공유되는 프로젝트 내의 지속적인 작업입니다.';

  @override
  String get edit => '편집';

  @override
  String get edit_connection => '연결 편집';

  @override
  String get edit_cron_job => 'Cron 작업 편집';

  @override
  String get edit_gateway_connection => '게이트웨이 연결 편집';

  @override
  String get edit_and_resend => '편집 후 다시 보내기';

  @override
  String get enable_notifications => '알림 사용';

  @override
  String get enable_notifications_description => '끄면 아래의 모든 알림이 비활성화됩니다.';

  @override
  String get enables_file_attachments_through_the_desktop_remote_gateway =>
      'Desktop 원격 게이트웨이를 통한 파일 첨부를 활성화합니다.';

  @override
  String get enter_a_name => '이름을 입력하세요';

  @override
  String get enter_a_passphrase => '패스프레이즈를 입력하세요.';

  @override
  String get enter_the_passphrase_for_this_backup => '이 백업의 패스프레이즈를 입력하세요.';

  @override
  String get every_conversation_is_already_assigned_to_a_project =>
      '모든 대화가 이미 프로젝트에 할당되어 있습니다.';

  @override
  String get everything_not_yet_native_in_the_authenticated_web_dashboard =>
      '아직 네이티브로 구현되지 않은 모든 기능은 인증된 웹 대시보드에서 확인하세요.';

  @override
  String get explain_the_attached_content_clearly => '첨부된 내용을 명확하게 설명하세요.';

  @override
  String explain_this_content_clearly(Object text) {
    return '이 내용을 명확하게 설명하세요:\n\n$text';
  }

  @override
  String
  get explicit_choices_adjust_android_accessibility_text_size_system_leaves_it =>
      '직접 선택하여 Android 접근성 텍스트 크기를 조정하거나, 시스템 설정을 따르세요.';

  @override
  String get export_label => '내보내기';

  @override
  String get export_share => '내보내기 / 공유';

  @override
  String get external_api_clients => '외부 API 클라이언트';

  @override
  String get extra_high => '매우 높음';

  @override
  String get extract_tasks => '작업 추출';

  @override
  String
  get extract_the_decisions_deadlines_owners_and_actionable_action_items_from =>
      '첨부된 내용에서 결정 사항, 마감 기한, 담당자 및 실행 가능한 작업 항목을 추출하세요.';

  @override
  String
  extract_the_decisions_deadlines_owners_and_actionable_action_items_from_2(
    Object text,
  ) {
    return '이 내용에서 결정 사항, 마감 기한, 담당자 및 실행 가능한 작업 항목을 추출하세요:\n\n$text';
  }

  @override
  String failed_to_add_job(Object error) {
    return '작업 추가 실패: $error';
  }

  @override
  String get failed_to_load_cron_jobs => 'Cron 작업 불러오기 실패';

  @override
  String get failed_to_load_memory => '메모리 불러오기 실패';

  @override
  String get failed_to_load_messages => '메시지 불러오기 실패';

  @override
  String get failed_to_load_settings => '설정 불러오기 실패';

  @override
  String get failed_to_load_skills => '스킬 불러오기 실패';

  @override
  String failed_to_update_job(Object error) {
    return '작업 업데이트 실패: $error';
  }

  @override
  String failed(Object error) {
    return '실패: $error';
  }

  @override
  String get file_attached_document_catalog_registration_is_pending =>
      '파일이 첨부되었습니다. 문서 카탈로그 등록이 진행 중입니다.';

  @override
  String get file_reference_added_to_chat => '채팅에 파일 참조가 추가되었습니다';

  @override
  String get files => '파일';

  @override
  String get fill_from_document => '문서에서 채우기';

  @override
  String get folder_is_empty => '폴더가 비어 있습니다';

  @override
  String get folders => '폴더';

  @override
  String get full_text => '전체 텍스트';

  @override
  String get gateway_api_access => '게이트웨이 API 액세스';

  @override
  String get gateway_connected_but_the_dashboard_could_not_be_reached_or =>
      '게이트웨이에 연결되었으나 대시보드에 도달할 수 없거나 인증되지 않았습니다. 대시보드 세부 정보를 확인하거나, 건너뛰려면 지우세요.';

  @override
  String get gateway_path_prefix => '게이트웨이 경로 접두사';

  @override
  String get go_to_end => '끝으로 이동';

  @override
  String get hermes_agent => 'Hermes Agent';

  @override
  String get hermes_agent_for_android => 'Android용 Hermes Agent';

  @override
  String get hermes_could_not_accept_the_answer_please_try_again =>
      'Hermes가 답변을 수락하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get hermes_could_not_load_your_saved_connections =>
      'Hermes가 저장된 연결을 불러올 수 없습니다';

  @override
  String get hermes_did_not_accept_the_response_please_try_again =>
      'Hermes가 응답을 수락하지 않았습니다. 다시 시도해 주세요.';

  @override
  String get hermes_is_responding => 'Hermes가 응답 중입니다…';

  @override
  String get hermes_is_waiting_for_input => 'Hermes가 입력을 기다리는 중입니다…';

  @override
  String get hermes_keeps_android_accessibility_text_scaling_active =>
      'Hermes는 Android 접근성 텍스트 크기 조정을 활성 상태로 유지합니다.';

  @override
  String get hermes_needs_your_input => 'Hermes에 입력이 필요합니다';

  @override
  String get hermes_profile_optional => 'Hermes 프로필 (선택 사항)';

  @override
  String get hermes_profile_must_be_a_plain_profile_name_such_as =>
      'Hermes 프로필은 경로가 아닌 \"sol\"과 같은 일반적인 프로필 이름이어야 합니다.';

  @override
  String hermes_recovery_is_unavailable(Object error) {
    return 'Hermes 복구를 사용할 수 없습니다: $error';
  }

  @override
  String get hermes_stopped_recovery_safely_no_prompt_was_resent =>
      'Hermes가 안전하게 복구를 중단했습니다. 프롬프트가 다시 전송되지 않았습니다.';

  @override
  String get hide_passphrase => '패스프레이즈 숨기기';

  @override
  String get home_needs_your_recent_chats_to_know_what_deserves_your =>
      '홈 화면에서 주의가 필요한 항목을 파악하려면 최근 채팅이 필요합니다. 게이트웨이에 연결할 수 있는지 확인한 후 다시 시도하세요.';

  @override
  String get host => '호스트';

  @override
  String get image_selection_was_interrupted_try_again =>
      '이미지 선택이 중단되었습니다. 다시 시도하세요.';

  @override
  String get import_label => '가져오기';

  @override
  String get inbox => '받은편지함';

  @override
  String get inbox_is_clear => '받은편지함이 비어 있습니다';

  @override
  String get input_needed => '입력 필요';

  @override
  String get input_needed_description => 'Hermes가 질문했거나 비밀번호 또는 시크릿이 필요합니다.';

  @override
  String get insert_a_remote_file_reference => '원격 @file 참조 삽입';

  @override
  String get invalid_port_number => '유효하지 않은 포트 번호입니다.';

  @override
  String get job_paused => '작업 일시 중지됨';

  @override
  String get job_resumed => '작업 재개됨';

  @override
  String get job_triggered => '작업 트리거됨';

  @override
  String get label => '라벨';

  @override
  String last_activity(Object day, Object month, Object year) {
    return '최근 활동 $year/$month/$day';
  }

  @override
  String last(Object lastRun) {
    return '마지막: $lastRun';
  }

  @override
  String get leave_blank_for_default_8642_443_with_https =>
      '기본값(8642; https 사용 시 443)을 사용하려면 비워 두세요';

  @override
  String get leave_blank_for_default_9119 => '기본값(9119)을 사용하려면 비워 두세요';

  @override
  String get light => '라이트';

  @override
  String listening(Object elapsed) {
    return '듣는 중 • $elapsed';
  }

  @override
  String listening_elapsed(Object elapsed) {
    return '듣는 중, 경과 시간 $elapsed';
  }

  @override
  String get load_more => '더 불러오기…';

  @override
  String get loading => '불러오는 중';

  @override
  String get location => '위치';

  @override
  String get make_sure_the_gateway_api_server_is_running_hermes_gateway =>
      '게이트웨이 API 서버가 실행 중인지 확인하세요\n(hermes gateway status)';

  @override
  String matches(Object assigned, Object name) {
    return '$name · $assigned 일치';
  }

  @override
  String get memory => '메모리';

  @override
  String get memory_entries_are_cross_session_facts_the_agent_remembers_they =>
      '메모리 항목은 에이전트가 기억하는 세션 간 정보입니다.\n~/.hermes/config.yaml에서 설정할 수 있습니다.';

  @override
  String get merge => '병합';

  @override
  String get message => '메시지';

  @override
  String get message_hermes => 'Hermes에게 메시지 보내기…';

  @override
  String get composer_tap_to_type => '탭하여 입력…';

  @override
  String get message_actions => '메시지 작업';

  @override
  String get message_copied => '메시지가 복사되었습니다';

  @override
  String get migrating => '마이그레이션 중…';

  @override
  String get migration_complete => '마이그레이션 완료';

  @override
  String get migration_failed_local_spaces_were_kept_unchanged =>
      '마이그레이션에 실패했습니다. 로컬 스페이스는 변경되지 않았습니다.';

  @override
  String get migration_incomplete => '마이그레이션이 완료되지 않았습니다';

  @override
  String get migration_preview => '마이그레이션 미리보기';

  @override
  String get model => '모델';

  @override
  String get model_and_thinking_for_this_chat => '이 채팅을 위한 모델 및 추론';

  @override
  String model_was_not_changed(Object error) {
    return '모델이 변경되지 않았습니다: $error';
  }

  @override
  String get move_attachment_next => '첨부 파일을 다음으로 이동';

  @override
  String get move_attachment_previous => '첨부 파일을 이전으로 이동';

  @override
  String get move_chat => '채팅 이동';

  @override
  String get move_conversation => '대화 이동';

  @override
  String get move_to_project => '프로젝트로 이동';

  @override
  String get move_to_space => '스페이스로 이동';

  @override
  String get moved_to_a_project => '프로젝트로 이동됨';

  @override
  String moved_to(Object label) {
    return '$label(으)로 이동됨';
  }

  @override
  String get name => '이름';

  @override
  String get name_prompt_and_schedule_are_required => '이름, 프롬프트, 스케줄은 필수 항목입니다';

  @override
  String get nav_activity => '활동';

  @override
  String get nav_projects => '프로젝트';

  @override
  String get needs_a_correction_aware_filing_contract_in_the_hermes_gateway =>
      'Hermes 게이트웨이에 수정 인식 파일링 계약이 필요합니다.';

  @override
  String get needs_a_reachable_hermes_dashboard_check_the_host_port_and =>
      '연결 가능한 Hermes 대시보드가 필요합니다. 이 연결의 호스트, 포트 및 자격 증명을 확인하세요.';

  @override
  String get needs_a_server_authoritative_assets_index_in_the_hermes_gateway =>
      'Hermes 게이트웨이에 서버 권한 자산 인덱스가 필요합니다.';

  @override
  String get needs_durable_pin_ordering_batch_mutation_and_undo_contracts_in =>
      'Hermes 게이트웨이에 영구 고정 순서 지정, 일괄 변경 및 실행 취소 계약이 필요합니다.';

  @override
  String get needs_you => '확인 필요';

  @override
  String get new_label => '신규';

  @override
  String get new_chat => '새 채팅';

  @override
  String get new_chat_2 => '새 채팅';

  @override
  String new_chat_3(Object projectName) {
    return '새 채팅 · $projectName';
  }

  @override
  String get new_project => '새 프로젝트';

  @override
  String get new_space => '새 스페이스';

  @override
  String next(Object nextRun) {
    return '다음: $nextRun';
  }

  @override
  String get nginx_injects_auth_app_sends_clean_requests =>
      'Nginx가 인증을 주입합니다 — 앱은 깔끔한 요청을 보냅니다';

  @override
  String get no_tts_voices_found_ninstall_google_text_to_speech_and =>
      '사용 가능한 TTS 음성이 없습니다.\nGoogle Text-to-Speech를 설치하고 음성 데이터를 다운로드하세요.';

  @override
  String get no_active_projects_on_this_gateway => '이 게이트웨이에 활성 프로젝트가 없습니다';

  @override
  String get no_activity_yet => '아직 활동이 없습니다';

  @override
  String get no_chat_is_blocked_running_or_waiting_to_be_resumed =>
      '차단되었거나 실행 중이거나 재개 대기 중인 채팅이 없습니다. 준비되면 언제든 새 채팅을 시작하세요.';

  @override
  String no_chats_in_this_project_match(Object searchQuery) {
    return '이 프로젝트에서 “$searchQuery”와(과) 일치하는 채팅이 없습니다.';
  }

  @override
  String get no_chats_in_this_space_yet_tap_to_start_one =>
      '이 스페이스에 아직 채팅이 없습니다. +를 눌러 시작하세요.';

  @override
  String get no_chats_yet => '아직 채팅이 없습니다';

  @override
  String get no_connections => '연결 없음';

  @override
  String get no_conversation_matches_this_view => '이 보기와 일치하는 대화가 없습니다.';

  @override
  String get no_cron_jobs => 'Cron 작업 없음';

  @override
  String get no_folders_yet => '아직 폴더가 없습니다';

  @override
  String get no_local_spaces_were_found_for_this_connection_so_projects =>
      '이 연결에서 로컬 스페이스를 찾지 못했으므로 프로젝트가 이미 여기서 사용되는 유일한 정리 방식입니다.';

  @override
  String get no_matches => '일치하는 항목 없음';

  @override
  String get no_memory_entries => '메모리 항목 없음';

  @override
  String get no_message_content_matches => '메시지 내용과 일치하는 항목 없음';

  @override
  String get no_new_messages => '새 메시지 없음';

  @override
  String get no_projects_yet => '아직 프로젝트가 없습니다';

  @override
  String get no_runs_yet => '아직 실행 기록이 없습니다.';

  @override
  String no_server_project_matches_this_name(Object assigned) {
    return '이 이름과 일치하는 서버 프로젝트가 없습니다 · $assigned';
  }

  @override
  String get no_sessions_yet => '아직 세션이 없습니다';

  @override
  String get no_skills_found => '스킬을 찾을 수 없습니다';

  @override
  String get no_spaces_on_this_device => '이 기기에 스페이스가 없습니다';

  @override
  String get no_text_shared => '공유된 텍스트 없음';

  @override
  String get no_turn_is_blocked_in_flight_or_recently_finished_work =>
      '차단되었거나, 진행 중이거나, 최근에 완료된 턴이 없습니다. 작업을 시작하면 여기에 표시됩니다.';

  @override
  String get no_turn_needs_your_input_or_has_failed => '입력이 필요하거나 실패한 턴이 없습니다.';

  @override
  String get no_unassigned_chats => '할당되지 않은 채팅이 없습니다.';

  @override
  String get nothing_changed_in_the_last_seven_days => '지난 7일 동안 변경된 내용이 없습니다.';

  @override
  String get nothing_has_moved_yet_this_is_only_what_a_migration =>
      '아직 이동된 항목이 없습니다 — 마이그레이션이 수행할 작업의 미리보기입니다.';

  @override
  String get nothing_here => '항목이 없습니다';

  @override
  String get nothing_is_running => '실행 중인 작업이 없습니다';

  @override
  String get nothing_needs_you => '조치가 필요한 항목이 없습니다';

  @override
  String get nothing_to_migrate => '마이그레이션할 항목이 없습니다';

  @override
  String get notifications => '알림';

  @override
  String get notifications_permission_denied =>
      'OS 수준에서 알림이 차단되어 있습니다. Android 설정에서 이 앱의 알림을 허용하세요.';

  @override
  String get off_no_thinking => '끔 (추론 없음)';

  @override
  String get offline_showing_the_last_known_activity =>
      '오프라인 — 마지막으로 확인된 활동을 표시하는 중입니다.';

  @override
  String get offline_showing_the_last_known_chats =>
      '오프라인 — 마지막으로 확인된 채팅을 표시하는 중입니다';

  @override
  String get offline_showing_the_last_known_projects =>
      '오프라인 — 마지막으로 확인된 프로젝트를 표시합니다.';

  @override
  String get on_this_device => '이 기기';

  @override
  String get on_device => '온디바이스';

  @override
  String get open_inbox => '받은편지함 열기';

  @override
  String open_inbox_2(Object count) {
    return '받은편지함 열기 ($count)';
  }

  @override
  String get open_the_hermes_dashboard => 'Hermes 대시보드 열기';

  @override
  String get optional_for_the_memory_cron_skills_settings_tabs_leave_blank =>
      '선택 사항입니다. 메모리/Cron/스킬/설정 탭에 사용됩니다. 기본 대시보드 포트(9119)를 로그인 없이 사용하려면 비워 두세요.';

  @override
  String get organization => '조직';

  @override
  String get other_answer => '다른 답변';

  @override
  String get overview => '개요';

  @override
  String get passphrase => '패스프레이즈';

  @override
  String get password_optional => '비밀번호 (선택 사항)';

  @override
  String get phone_or_tablet => '휴대전화 또는 태블릿';

  @override
  String get pin_batch_and_undo => '고정, 일괄 처리 및 실행 취소';

  @override
  String get plugin_notifications => '플러그인 알림';

  @override
  String get plugin_notifications_description =>
      '앱이 백그라운드일 때 게이트웨이가 알림을 보냈습니다.';

  @override
  String get port => '포트';

  @override
  String get preparing_attachments => '첨부 파일 준비 중…';

  @override
  String get preview_truncated => '미리보기가 잘렸습니다';

  @override
  String get preview_unavailable => '미리보기를 사용할 수 없습니다';

  @override
  String get profile => '프로필';

  @override
  String get profile_default_model => '프로필 기본 모델';

  @override
  String profile_default_set_to_chats_with_their_own_model_keep(
    Object selectedModel,
  ) {
    return '프로필 기본값이 $selectedModel(으)로 설정되었습니다. 자체 모델을 사용하는 채팅은 해당 설정을 유지합니다.';
  }

  @override
  String
  get profile_this_connection_chats_as_when_the_dashboard_serves_several =>
      '대시보드가 여러 프로필을 제공할 때 이 연결이 채팅할 프로필입니다. 프로필별로 분리된 대시보드를 사용하려면 비워 두세요.';

  @override
  String get project => '프로젝트';

  @override
  String get project_actions => '프로젝트 작업';

  @override
  String get project_chat => '프로젝트 채팅';

  @override
  String get project_chats_unavailable => '프로젝트 채팅을 사용할 수 없습니다';

  @override
  String get projects => '프로젝트';

  @override
  String get projects_group_related_chats_files_and_activity_and_stay_in =>
      '프로젝트는 관련 채팅, 파일, 활동을 그룹화하며 컴퓨터의 Hermes와 동기화 상태를 유지합니다.';

  @override
  String
  get projects_need_a_desktop_gateway_connection_add_the_desktop_gateway =>
      '프로젝트를 사용하려면 Desktop Gateway 연결이 필요합니다. 기기 간 채팅을 정리하려면 이 연결에 Desktop Gateway URL을 추가하세요.';

  @override
  String get projects_unavailable => '프로젝트를 사용할 수 없습니다';

  @override
  String get projects_activity_new_navigation => '프로젝트, 활동 — 새로운 탐색';

  @override
  String get promote_to_project => '프로젝트로 승격';

  @override
  String get prompt => '프롬프트';

  @override
  String get protect_this_backup => '이 백업 보호하기';

  @override
  String get provider => '제공자';

  @override
  String get proxy_injects_auth_app_sends_clean_requests =>
      '프록시가 인증을 주입하며, 앱은 정리된 요청을 보냅니다';

  @override
  String get quick_chat => '빠른 채팅';

  @override
  String get quick_chats_appear_here_after_their_retention_period =>
      '빠른 채팅은 보관 기간이 지나면 여기에 나타납니다.';

  @override
  String get read_aloud => '소리 내어 읽기';

  @override
  String get read_aloud_is_unavailable_on_this_device =>
      '이 기기에서는 소리 내어 읽기를 사용할 수 없습니다';

  @override
  String get reading_response_aloud => '응답을 소리 내어 읽는 중';

  @override
  String get ready_to_upload => '업로드 준비 완료';

  @override
  String get reasoning => '추론';

  @override
  String get recently_completed => '최근 완료됨';

  @override
  String get recently_active => '최근 활동';

  @override
  String get recovering_hermes => 'Hermes 복구 중…';

  @override
  String get refresh => '새로고침';

  @override
  String get regenerate_response => '응답 재생성';

  @override
  String get remove_attachment => '첨부 파일 제거';

  @override
  String get rename => '이름 바꾸기';

  @override
  String get rename_chat => '채팅 이름 바꾸기';

  @override
  String get rename_project => '프로젝트 이름 바꾸기';

  @override
  String get rename_space => '스페이스 이름 바꾸기';

  @override
  String rename_2(Object projectName) {
    return '$projectName 이름 바꾸기';
  }

  @override
  String rename_3(Object name) {
    return '$name 이름 바꾸기';
  }

  @override
  String get replace => '바꾸기';

  @override
  String get repositories => '저장소';

  @override
  String
  get research_the_attached_content_verify_the_important_claims_and_cite =>
      '첨부된 콘텐츠를 조사하고, 중요한 주장을 검증한 뒤 출처를 인용하세요.';

  @override
  String research_this_content_verify_the_important_claims_and_cite_sources(
    Object text,
  ) {
    return '이 콘텐츠를 조사하고, 중요한 주장을 검증한 뒤 출처를 인용하세요:\n\n$text';
  }

  @override
  String reset_failed_the_secure_storage_may_need_reinstall(Object retryError) {
    return '재설정 실패: $retryError. 보안 저장소를 재설치해야 할 수도 있습니다.';
  }

  @override
  String get reset_saved_connections => '저장된 연결 재설정';

  @override
  String get responding => '응답 중…';

  @override
  String response_closed_locally_gateway_stop_failed(Object error) {
    return '로컬에서 응답이 종료되었습니다. 게이트웨이 중지 실패: $error';
  }

  @override
  String get response_closed_locally_no_active_gateway_turn_was_found =>
      '로컬에서 응답이 종료되었습니다. 활성 게이트웨이 턴을 찾을 수 없습니다.';

  @override
  String get response_complete => '응답 완료';

  @override
  String get response_complete_description => '앱이 백그라운드일 때 턴이 완료되었습니다.';

  @override
  String get response_ready => '응답 준비 완료';

  @override
  String get response_stopped => '응답이 중단되었습니다.';

  @override
  String get restore => '복원';

  @override
  String get restore_configuration => '구성 복원';

  @override
  String get restore_project => '프로젝트 복원';

  @override
  String get retry => '재시도';

  @override
  String retry_failed_for_the_draft_and_prompt_were_kept(Object name) {
    return '$name 재시도에 실패했습니다. 초안과 프롬프트는 유지되었습니다.';
  }

  @override
  String get retry_upload => '업로드 재시도';

  @override
  String retrying(Object name) {
    return '$name 재시도 중…';
  }

  @override
  String get review_local_spaces => '로컬 스페이스 검토';

  @override
  String get review_or_promote_quick_chats_past_their_retention_period =>
      '보존 기간이 지난 빠른 채팅을 검토하거나 승격하세요';

  @override
  String get review_the_attached_content => '첨부된 콘텐츠를 검토하세요.';

  @override
  String get run_only_this_command => '이 명령만 실행하세요.';

  @override
  String get running_now => '실행 중';

  @override
  String get save => '저장';

  @override
  String get save_changes => '변경 사항 저장';

  @override
  String get save_a_permanent_rule_in_the_hermes_configuration =>
      'Hermes 구성에 영구 규칙을 저장하세요.';

  @override
  String get save_the_durable_facts_from_the_attached_content_to_memory =>
      '첨부된 콘텐츠에서 지속적인 사실을 메모리에 저장한 다음, 무엇이 보존되었는지 확인하세요.';

  @override
  String save_the_durable_facts_from_this_content_to_memory_then(Object text) {
    return '이 콘텐츠에서 지속적인 사실을 메모리에 저장한 다음, 무엇이 보존되었는지 확인하세요:\n\n$text';
  }

  @override
  String get save_your_connections_and_settings_to_an_encrypted_file_then =>
      '연결 및 설정을 암호화된 파일로 저장한 후, 재설치 시 또는 다른 기기에서 복원하세요.';

  @override
  String save_2(Object filename) {
    return '$filename 저장';
  }

  @override
  String get schedule => '일정';

  @override
  String get scheduled_jobs_and_their_last_runs => '예약된 작업 및 마지막 실행 기록';

  @override
  String get scheduled_tasks => '예약된 작업';

  @override
  String get script_only_no_agent => '스크립트 전용 (에이전트 없음)';

  @override
  String get scroll_horizontally => '가로로 스크롤';

  @override
  String get search_all_chats => '모든 채팅 검색';

  @override
  String get search_all_message_content => '모든 메시지 내용 검색';

  @override
  String get search_chats => '채팅 검색';

  @override
  String get search_conversations => '대화 검색';

  @override
  String get search_loaded_chats => '불러온 채팅 검색';

  @override
  String get search_mode => '검색 모드';

  @override
  String get select_one_option_or_enter_another_answer =>
      '옵션 중 하나를 선택하거나 다른 답변을 입력하세요.';

  @override
  String get select_one_or_more_options_then_continue =>
      '하나 이상의 옵션을 선택한 후 계속하세요.';

  @override
  String get select_text => '텍스트 선택';

  @override
  String get send => '보내기';

  @override
  String send_failed(Object error) {
    return '전송 실패: $error';
  }

  @override
  String get sent_waiting_for_hermes_to_confirm =>
      '전송됨 — Hermes의 확인을 기다리는 중입니다.';

  @override
  String get sent_hermes_is_still_working =>
      '전송됨 — Hermes가 아직 작업 중입니다. 완료되면 답변이 여기에 표시됩니다.';

  @override
  String get send_message => '메시지 보내기';

  @override
  String get send_test_notification => '테스트 알림 보내기';

  @override
  String get session_sources => '세션 소스';

  @override
  String get session_deleted_from_remote_hermes => '원격 Hermes에서 세션이 삭제되었습니다.';

  @override
  String session_search_failed(Object error) {
    return '세션 검색 실패: $error';
  }

  @override
  String get set_profile_default => '프로필 기본값으로 설정';

  @override
  String get settings => '설정';

  @override
  String get share_to_hermes => 'Hermes에 공유';

  @override
  String get show_passphrase => '패스프레이즈 표시';

  @override
  String get show_message_metadata_description => '디버깅용: 각 메시지에 저장된 필드를 표시합니다';

  @override
  String get signal_messages => 'Signal 메시지';

  @override
  String get skills => '스킬';

  @override
  String skills_2(Object count) {
    return '스킬 ($count)';
  }

  @override
  String get skills_and_tools => '스킬 및 도구';

  @override
  String get skip => '건너뛰기';

  @override
  String get slack_chats => 'Slack 채팅';

  @override
  String source(Object source) {
    return '소스: $source';
  }

  @override
  String get space_actions => '스페이스 작업';

  @override
  String get spaces => '스페이스';

  @override
  String get speak_to_hermes => 'Hermes에게 말하기';

  @override
  String get speech_recognition_is_unavailable => '음성 인식 기능을 사용할 수 없습니다';

  @override
  String get spoken_replies => '음성 응답';

  @override
  String get spoken_replies_off => '음성 답변 끄기';

  @override
  String get spoken_replies_on => '음성 답변 켜기';

  @override
  String get stalled_no_update_from_hermes => '지연됨 — Hermes에서 업데이트가 없습니다';

  @override
  String get start_something_new => '새로운 작업 시작하기';

  @override
  String get start_voice_input => '음성 입력 시작';

  @override
  String get starting_hermes => 'Hermes 시작 중…';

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
    return '리비전 $n';
  }

  @override
  String get design_artifact_superseded => '대체됨';

  @override
  String get design_artifact_latest => '최신';

  @override
  String get design_artifact_current => '표시 중';

  @override
  String get design_artifact_revisions => '리비전';

  @override
  String get design_artifact_open_full_view => '전체 보기로 열기';

  @override
  String design_artifact_based_on(int n) {
    return '리비전 $n 기반';
  }

  @override
  String design_artifact_card_semantics(String title, int n) {
    return '$title, 리비전 $n';
  }

  @override
  String design_artifact_card_semantics_superseded(String title, int n) {
    return '$title, 리비전 $n, 대체됨';
  }

  @override
  String get full_view_reply => '답장';

  @override
  String get still_loading_your_projects => '프로젝트를 불러오는 중입니다.';

  @override
  String get stop => '중지';

  @override
  String get stop_response => '응답 중지';

  @override
  String get stop_voice_input => '음성 입력 중지';

  @override
  String get submitted_waiting_for_hermes => '전송됨, Hermes 대기 중';

  @override
  String get suggest_projects_and_learn_from_your_corrections =>
      '프로젝트 제안 및 수정 사항 학습';

  @override
  String get summarize_the_attached_content => '첨부된 콘텐츠 요약하기';

  @override
  String summarize_this_content(Object text) {
    return '다음 콘텐츠 요약:\n\n$text';
  }

  @override
  String get switch_profile => '프로필 전환';

  @override
  String get system => '시스템';

  @override
  String get take_photo => '사진 촬영';

  @override
  String get tap_to_add_a_remote_hermes_gateway_api_server_port =>
      '+를 눌러 원격 Hermes 게이트웨이 추가\n(API 서버, 포트 8642)';

  @override
  String get tap_the_button_to_start_a_new_chat => '+ 버튼을 눌러 새 채팅 시작하기';

  @override
  String get telegram_messages => 'Telegram 메시지';

  @override
  String get terminal_sessions => '터미널 세션';

  @override
  String get test_notification_body => '이 알림이 보이면 알림 기능이 정상입니다.';

  @override
  String get test_notification_sent => '테스트 알림을 보냈습니다.';

  @override
  String get test_notification_title => 'Hermes 알림 테스트';

  @override
  String get test_notification_unsupported =>
      '알림을 보낼 수 없습니다. OS에서 알림이 허용되어 있는지 확인하세요.';

  @override
  String get text_size => '텍스트 크기';

  @override
  String get text_size_preview => '텍스트 크기 미리보기';

  @override
  String text_size_2(Object label) {
    return '텍스트 크기: $label';
  }

  @override
  String get the_api_key_could_not_be_stored_securely =>
      'API 키를 안전하게 저장할 수 없습니다.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files =>
      '프로젝트가 \'보관됨\'으로 이동합니다. 채팅과 파일은 그대로 유지되며 언제든지 복원할 수 있습니다.';

  @override
  String get the_project_will_move_to_archived_its_chats_and_files_2 =>
      '프로젝트가 \'보관됨\'으로 이동합니다. 채팅과 파일은 그대로 유지되며 나중에 복원할 수 있습니다.';

  @override
  String get the_active_profile_did_not_return_any_selectable_models =>
      '활성 프로필에서 선택 가능한 모델을 찾을 수 없습니다.';

  @override
  String get the_backup_could_not_be_exported => '백업을 내보낼 수 없습니다.';

  @override
  String get the_backup_could_not_be_restored => '백업을 복원할 수 없습니다.';

  @override
  String get the_connection_could_not_be_deleted_safely =>
      '연결을 안전하게 삭제할 수 없습니다.';

  @override
  String get the_connection_could_not_be_stored_securely =>
      '연결 정보를 안전하게 저장할 수 없습니다.';

  @override
  String get the_dashboard_credentials_could_not_be_stored_securely =>
      '대시보드 자격 증명을 안전하게 저장할 수 없습니다.';

  @override
  String get the_detached_reply_failed => '분리된 응답에 실패했습니다.';

  @override
  String the_detached_reply_failed_2(Object error) {
    return '분리된 응답에 실패했습니다: $error';
  }

  @override
  String get the_file_contains_your_api_keys_and_dashboard_password_so =>
      '이 파일에는 API 키와 대시보드 비밀번호가 포함되어 있어 암호화되어 있습니다. 이 패스프레이즈 없이는 백업을 복원할 수 없습니다.';

  @override
  String get the_last_turn_failed => '마지막 턴이 실패했습니다';

  @override
  String the_local_connection_store_looks_damaged_you_can_reset_the(
    Object errorType,
  ) {
    return '로컬 연결 저장소가 손상된 것으로 보입니다 ($errorType). 저장된 연결을 초기화하고 새로 시작할 수 있습니다. 게이트웨이의 채팅은 영향을 받지 않습니다.';
  }

  @override
  String get the_model_only_rewrites_your_question_into_a_short_full =>
      '모델이 질문을 짧은 전체 텍스트 쿼리로 다시 작성하기만 합니다. Hermes는 호스트에 이미 구성된 제공자 자격 증명을 사용합니다.';

  @override
  String get the_server_has_not_reported_folders_for_this_project_yet =>
      '서버가 아직 이 프로젝트의 폴더를 보고하지 않았습니다. \'더 보기\'에서 전체 파일을 계속 사용할 수 있습니다.';

  @override
  String get the_turn_failed => '턴이 실패했습니다';

  @override
  String get the_two_passphrases_do_not_match => '두 패스프레이즈가 일치하지 않습니다.';

  @override
  String get the_value_is_sent_directly_to_the_active_hermes_gateway =>
      '이 값은 활성 Hermes 게이트웨이로 직접 전송되며 이 Android 앱에는 저장되지 않습니다.';

  @override
  String get there_are_no_visible_files_in_this_server_folder =>
      '이 서버 폴더에 표시되는 파일이 없습니다.';

  @override
  String get thinking_effort => '추론 수준';

  @override
  String get this_hermes_gateway_does_not_support_opening_a_project_yet =>
      '이 Hermes 게이트웨이는 아직 프로젝트 열기를 지원하지 않습니다. 휴대폰에서 프로젝트를 탐색하려면 서버의 Hermes를 업데이트하세요.';

  @override
  String get this_hermes_gateway_is_older_than_server_side_projects_so =>
      '이 Hermes 게이트웨이는 서버 측 프로젝트보다 구버전이므로 채팅이 이 기기에만 그룹화됩니다. 기기 간에 동일한 프로젝트를 공유하려면 Hermes를 업데이트하세요.';

  @override
  String get this_project_has_no_folder_to_open_the_chat_in =>
      '이 프로젝트에서 채팅을 시작하려면 폴더가 필요합니다. 폴더를 추가한 후 다시 시도하세요.';

  @override
  String get this_chat_has_no_messages_available_in_the_desktop_session =>
      '이 채팅에는 아직 Desktop 세션에서 사용할 수 있는 메시지가 없습니다.';

  @override
  String get this_creates_a_permanent_rule_in_hermes_review_the_full =>
      '이 작업은 Hermes에 영구적인 규칙을 생성합니다. 확인하기 전에 전체 명령을 검토하세요.';

  @override
  String get this_gateway_does_not_host_projects_yet_update_the_gateway =>
      '이 게이트웨이는 아직 프로젝트를 호스팅하지 않습니다. 기기 간에 채팅을 정리하려면 게이트웨이를 업데이트하세요.';

  @override
  String get this_permanently_deletes_the_project_chats_will_not_be_deleted =>
      '이 프로젝트를 영구적으로 삭제합니다. 채팅은 삭제되지 않으며 미할당 상태로 돌아갑니다.';

  @override
  String get legacy_notice_live_only => '답장은 백그라운드에서 재개되지 않습니다';

  @override
  String get this_week => '이번 주';

  @override
  String get titles_previews_and_models => '제목, 미리보기 및 모델';

  @override
  String get trigger_now => '지금 트리거';

  @override
  String get turn_completed => '턴 완료';

  @override
  String get turn_failed => '턴 실패';

  @override
  String get turn_failed_description => '백그라운드 턴이 오류로 종료되었습니다.';

  @override
  String get turn_recovery_failed => '턴 복구 실패';

  @override
  String get unable_to_prepare_this_file_try_another_one =>
      '이 파일을 준비할 수 없습니다. 다른 파일을 시도하세요.';

  @override
  String get unable_to_prepare_this_image_try_another_one =>
      '이 이미지를 준비할 수 없습니다. 다른 이미지를 시도하세요.';

  @override
  String unable_to_prepare(Object name) {
    return '$name을(를) 준비할 수 없습니다.';
  }

  @override
  String get unable_to_read_the_selected_image_the_selection_was_kept =>
      '선택한 이미지를 읽을 수 없습니다. 선택 항목은 유지되었습니다.';

  @override
  String get unassigned => '미할당';

  @override
  String get unassigned_chats => '미할당 채팅';

  @override
  String get untitled_chat => '제목 없는 채팅';

  @override
  String get untitled_session => '제목 없는 세션';

  @override
  String get update_api_key => 'API 키 업데이트';

  @override
  String get upload_failed => '업로드 실패';

  @override
  String get upload_failed_tap_retry => '업로드 실패 • 탭하여 재시도';

  @override
  String uploading(Object index, Object name, Object total) {
    return '업로드 중 $index/$total: $name';
  }

  @override
  String get use_as_is => '있는 그대로 사용';

  @override
  String get use_at_least_8_characters => '8자 이상 사용하세요.';

  @override
  String get use_for_cron_jobs_backed_by_scripts => '스크립트 기반 Cron 작업에 사용하세요.';

  @override
  String get use_on_device => '기기 내 사용';

  @override
  String get use_the_attached_content_to_identify_and_fill_the_relevant =>
      '첨부된 콘텐츠를 사용하여 관련 문서 또는 양식 필드를 식별하고 채우세요. 제출하기 전에 확인하세요.';

  @override
  String use_this_content_to_identify_and_fill_the_relevant_document(
    Object text,
  ) {
    return '이 콘텐츠를 사용하여 관련 문서 또는 양식 필드를 식별하고 채우세요. 제출하기 전에 확인하세요:\n\n$text';
  }

  @override
  String get used_for_hosted_path_prefixes_and_for_the_settings_memory =>
      '호스팅된 경로 접두사와 설정, 메모리, 스킬 및 Cron 탭에 사용됩니다. 대시보드를 공개하려면 사용자 이름/비밀번호를 비워두거나, 리버스 프록시가 대시보드 인증을 주입할 때 프록시 모드를 활성화하세요.';

  @override
  String get username_optional => '사용자 이름 (선택 사항)';

  @override
  String using(Object displayName) {
    return '$displayName 사용 중…';
  }

  @override
  String get show_message_metadata => '메시지 메타데이터 표시';

  @override
  String get voice => '음성';

  @override
  String voice_setup_failed(Object error) {
    return '음성 설정 실패: $error';
  }

  @override
  String get waiting_for_your_input => '입력을 기다리는 중';

  @override
  String get what_hermes_knows_how_to_do => 'Hermes가 할 수 있는 작업';

  @override
  String get what_should_the_agent_do => '에이전트가 무엇을 해야 하나요?';

  @override
  String get whatsapp_messages => 'WhatsApp 메시지';

  @override
  String get which_project => '어떤 프로젝트인가요?';

  @override
  String get workspace => '워크스페이스';

  @override
  String get wrap_lines => '줄 바꿈';

  @override
  String you_can_attach_up_to_items(Object maxRemoteAttachmentDrafts) {
    return '최대 $maxRemoteAttachmentDrafts개까지 첨부할 수 있습니다.';
  }

  @override
  String get your_answer => '답변';

  @override
  String get e_g_dashboard => '예: /dashboard';

  @override
  String get e_g_dashboard_proxy_path_before_api =>
      '예: /dashboard (/api/ 이전의 프록시 경로)';

  @override
  String get e_g_profile_peter => '예: /profile/peter';

  @override
  String get e_g_sol => '예: sol';

  @override
  String get e_g_0_9_or_every_2h => '예: 0 9 * * * 또는 every 2h';

  @override
  String get e_g_daily_backup => '예: 일일 백업';

  @override
  String downloaded(Object filename) {
    return '$filename 다운로드 완료';
  }

  @override
  String connection_status_label(Object connectionLabel, Object label) {
    return '$connectionLabel $label';
  }

  @override
  String get example_host_hint =>
      '192.168.1.50, 100.x.y.z 또는 hermes-machine.tailnet.ts.net';

  @override
  String get example_profile_prefix_hint_full =>
      '예: /profile/peter (/api/ 및 /v1/ 이전의 프록시 경로)';

  @override
  String and_more(Object count) {
    return '외 $count개';
  }

  @override
  String chats_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '채팅 $count개',
    );
    return '$_temp0';
  }

  @override
  String on_this_device_only(Object chats) {
    return '$chats · 이 기기에서만';
  }

  @override
  String spaces_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스페이스 $count개',
    );
    return '$_temp0';
  }

  @override
  String get no_new_projects_needed => '새 프로젝트 불필요';

  @override
  String projects_to_create(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '생성할 프로젝트 $count개',
    );
    return '$_temp0';
  }

  @override
  String chats_migrated_projects_created(
    Object createdProjects,
    Object linkedSessions,
  ) {
    return '채팅 $linkedSessions개 마이그레이션됨 · 프로젝트 $createdProjects개 생성됨';
  }

  @override
  String chats_stayed_in_local_spaces(Object unlinkedSessions) {
    return '채팅 $unlinkedSessions개가 로컬 스페이스에 유지되었으며 안전하게 재시도할 수 있습니다.';
  }

  @override
  String model_recommended(Object provider) {
    return '$provider • 추천: 작고 저렴함';
  }

  @override
  String session_meta(Object count, Object model, Object time) {
    return '메시지 $count개 • $model • $time';
  }

  @override
  String get this_chat => '현재 채팅';

  @override
  String get profile_default => '프로필 기본값';

  @override
  String minutes_ago(Object count) {
    return '$count분 전';
  }

  @override
  String hours_ago(Object count) {
    return '$count시간 전';
  }

  @override
  String days_ago(Object count) {
    return '$count일 전';
  }

  @override
  String get now_label => '지금';

  @override
  String get latest_label => '최신';

  @override
  String get new_activity_label => '새 활동';

  @override
  String new_count_indicator(Object count) {
    return '새 항목 $count개';
  }

  @override
  String new_messages(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '새 메시지 $count개',
    );
    return '$_temp0';
  }

  @override
  String delegated_tasks_completed(Object count) {
    return '위임된 작업 $count개 완료';
  }

  @override
  String delegated_tasks_active(Object count) {
    return '위임된 작업 $count개 진행 중';
  }

  @override
  String branch_main(Object label) {
    return '$label · main';
  }

  @override
  String get you_heading => '## 사용자';

  @override
  String get hermes_heading => '## Hermes';

  @override
  String get action_label => '작업';

  @override
  String get destination_label => '대상';

  @override
  String get preview_label => '미리보기';

  @override
  String get share_action_summarize => '요약';

  @override
  String get share_action_explain => '설명';

  @override
  String get share_action_research => '조사';

  @override
  String get share_action_remember => '기억';

  @override
  String get text_size_small => '작게';

  @override
  String get text_size_default => '기본';

  @override
  String get text_size_large => '크게';

  @override
  String get text_size_extra_large => '아주 크게';

  @override
  String get text_size_use_system_description =>
      'Android 접근성 텍스트 크기를 그대로 사용합니다.';

  @override
  String text_size_percent_description(Object percent) {
    return 'Android 텍스트 크기의 $percent%.';
  }

  @override
  String text_size_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String files_skipped(Object count) {
    return '파일 $count개를 건너뛰었습니다: 제한 초과, 크기, 읽을 수 없음 또는 민감한 파일명.';
  }

  @override
  String model_scope_applied(Object effort, Object model) {
    return '$model • $effort 이 채팅에만 적용됩니다.';
  }

  @override
  String get reasoning_minimal => '최소';

  @override
  String get reasoning_low => '낮음';

  @override
  String get reasoning_medium => '보통';

  @override
  String get reasoning_high => '높음';

  @override
  String get reasoning_max => '최대';

  @override
  String get reasoning_ultra => '울트라';

  @override
  String get status_running => '실행 중';

  @override
  String get status_failed => '실패';

  @override
  String get status_done => '완료';

  @override
  String get status_idle => '대기 중';

  @override
  String get upload_status_uploading => '업로드 중';

  @override
  String get upload_status_uploaded => '업로드 완료';

  @override
  String attachment_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '첨부 파일 $count개',
    );
    return '$_temp0';
  }

  @override
  String get action_create => '생성';

  @override
  String get action_rename => '이름 변경';

  @override
  String get action_archive => '보관';

  @override
  String get action_restore => '복원';

  @override
  String get action_delete => '삭제';

  @override
  String get migrate => '마이그레이션';

  @override
  String assigned_chats(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '할당된 채팅 $count개',
    );
    return '$_temp0';
  }

  @override
  String get date_today => '오늘';

  @override
  String get date_yesterday => '어제';

  @override
  String get date_earlier => '이전';

  @override
  String get nav_home => '홈';

  @override
  String get nav_more => '더 보기';

  @override
  String get status_completed => '완료됨';

  @override
  String get filter_all => '전체';

  @override
  String get filter_recent => '최근';

  @override
  String connection_address_key(Object address, Object status) {
    return '$address  •  키: $status';
  }

  @override
  String model_via_provider(Object model, Object provider) {
    return '$model  \n`$provider` 경유';
  }

  @override
  String get deny => '거부';

  @override
  String get connect => '연결';

  @override
  String get appearance => '모양';

  @override
  String get connection_section => '연결';

  @override
  String get about => '정보';

  @override
  String version_label(Object version) {
    return '버전 $version';
  }

  @override
  String get matched => '일치함';

  @override
  String get search => '검색';

  @override
  String get on => '켜짐';

  @override
  String get off => '꺼짐';

  @override
  String get reasoning_off => '꺼짐';

  @override
  String get hermes_response_ready => 'Hermes 응답 준비 완료';

  @override
  String get admin_password_needed => '관리자 비밀번호 필요';

  @override
  String get hermes_needs_a_sudo_password_for_the_pending_terminal_command =>
      '대기 중인 터미널 명령을 실행하려면 Hermes에 sudo 비밀번호가 필요합니다.';

  @override
  String get sudo_password => 'sudo 비밀번호';

  @override
  String get secret_needed => '시크릿 필요';

  @override
  String get hermes_needs_a_secret_for_the_pending_skill =>
      'Hermes가 보류 중인 스킬을 위해 시크릿이 필요합니다.';

  @override
  String get secret_value => '시크릿 값';

  @override
  String get attached_file => '첨부 파일';

  @override
  String get pin_on_this_device => '이 기기에서 고정';

  @override
  String get unpin_on_this_device => '이 기기에서 고정 해제';

  @override
  String get pinned_on_this_device => '이 기기에서 고정됨';

  @override
  String get could_not_save_chat_pin => '이 기기에 채팅 고정을 저장할 수 없습니다';

  @override
  String get update_available => '업데이트 있음';

  @override
  String get a_newer_hermes_android_build_is_available_on_github =>
      'GitHub에 더 새로운 Hermes Android 빌드가 있습니다.';

  @override
  String get release_notes => '릴리스 노트';

  @override
  String get view_release => '릴리스 보기';

  @override
  String get skip_this_version => '이 버전 건너뛰기';

  @override
  String get later => '나중에';

  @override
  String get check_for_updates => '업데이트 확인';

  @override
  String get check_for_updates_on_launch => '시작할 때 업데이트 확인';

  @override
  String get you_re_on_the_latest_version => '이미 최신 버전입니다.';

  @override
  String get couldn_t_check_for_updates => '업데이트를 확인할 수 없습니다.';

  @override
  String get chat_density => '채팅 밀도';

  @override
  String chat_density_2(Object label) {
    return '채팅 밀도: $label';
  }

  @override
  String get chat_density_comfortable => '여유';

  @override
  String get chat_density_compact => '컴팩트';

  @override
  String get chat_density_comfortable_description =>
      '각 메시지 위에 발신자 라벨이 있는 넉넉한 말풍선.';

  @override
  String get chat_density_compact_description =>
      '라벨이 없는 촘촘한 말풍선으로 더 많은 메시지를 볼 수 있습니다.';

  @override
  String chat_density_label_description(Object description, Object label) {
    return '$label — $description';
  }

  @override
  String
  get compact_removes_the_you_and_hermes_labels_and_trims_bubble_padding_spacing_and_side_margins =>
      '컴팩트는 You 및 Hermes 라벨을 없애고 말풍선 여백, 간격, 좌우 여백을 줄입니다.';

  @override
  String get material_you_fork_build => 'Material You 포크';

  @override
  String get fork_repository_on_github => 'GitHub의 포크';

  @override
  String get upstream_project => '업스트림 프로젝트';

  @override
  String get color_label => '색상';

  @override
  String get color_wallpaper => '배경화면';

  @override
  String get color_hermes_gold => 'Hermes 골드';

  @override
  String get color_blue => '파란색';

  @override
  String get color_green => '초록색';

  @override
  String get color_purple => '보라색';

  @override
  String get color_pink => '분홍색';

  @override
  String get color_wallpaper_description => '배경화면에 맞춤';

  @override
  String get color_wallpaper_unavailable => '배경화면 색상은 Android 12 이상이 필요합니다';

  @override
  String get pure_black => '완전한 검정';

  @override
  String get pure_black_description => '어두운 테마에서 검은색 배경 사용';

  @override
  String search_connection(String label) {
    return '$label 검색';
  }

  @override
  String get more_approval_options => '다른 허용 방법';

  @override
  String get appearance_summary => '테마, 색상, 텍스트 크기, 채팅 밀도';

  @override
  String get theme_label => '테마';

  @override
  String get text_and_chats => '텍스트 및 채팅';

  @override
  String get appearance_preview_question => '답장은 어떻게 보이나요?';

  @override
  String get appearance_preview_answer => '이렇게요. 내 색상과 텍스트 크기로요.';

  @override
  String get chat_icons => '채팅 아이콘';

  @override
  String get chat_icons_letter => '글자';

  @override
  String get chat_icons_on_device => '기기에서';

  @override
  String get chat_icons_by_hermes => 'Hermes가 선택';

  @override
  String get chat_icons_letter_blurb => '채팅 제목의 첫 글자를 모든 채팅에 같은 모양으로 표시합니다.';

  @override
  String get chat_icons_on_device_blurb =>
      '이 휴대전화에서 채팅 제목에 맞는 아이콘을 고릅니다. 즉시 표시되고 비공개이지만 흔한 주제만 알아봅니다.';

  @override
  String get chat_icons_hermes_blurb =>
      'Hermes가 각 채팅 제목을 읽고 Material 아이콘 중에서 고릅니다. 새 채팅은 Hermes가 답할 때까지 기기에서 고른 아이콘을 표시합니다.';

  @override
  String get chat_icons_mixed_shapes => '다양한 모양';

  @override
  String get chat_icons_mixed_shapes_description => '채팅마다 무작위로 고른 모양을 유지합니다';

  @override
  String get chat_icons_relabel => '모든 채팅 다시 지정';

  @override
  String chat_icons_relabel_status(int labelled, int waiting) {
    return 'Hermes가 $labelled개 지정 · $waiting개 대기 중';
  }

  @override
  String chat_icons_privacy(String connection) {
    return '채팅 제목만 $connection의 숨겨진 채팅으로 묶어서 보냅니다. 이 프로필의 기본 모델을 사용합니다.';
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
  String get activity_thinking => '생각 중';

  @override
  String activity_failed_label(String summary) {
    return '실패: $summary';
  }

  @override
  String activity_stopped_label(String summary) {
    return '중지됨: $summary';
  }

  @override
  String get activity_state_running => '실행 중';

  @override
  String get activity_state_completed => '완료';

  @override
  String get activity_state_failed => '실패';

  @override
  String get activity_show_details => '세부정보 보기';

  @override
  String get improvement_label => '개선:';

  @override
  String get activity_hide_details => '세부정보 숨기기';

  @override
  String activity_completed_in(String duration) {
    return '$duration 만에 완료';
  }

  @override
  String activity_failed_after(String duration) {
    return '$duration 후 실패';
  }

  @override
  String turn_fold_worked_for(String duration) {
    return '$duration 동안 작업함';
  }

  @override
  String turn_fold_steps(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count단계 수행',
    );
    return '$_temp0';
  }

  @override
  String turn_fold_failed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count건 실패',
    );
    return '$_temp0';
  }

  @override
  String get turn_fold_show_steps => '단계 표시';

  @override
  String get turn_fold_hide_steps => '단계 숨기기';

  @override
  String duration_hours_minutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String duration_minutes_seconds(int minutes, int seconds) {
    return '$minutes분 $seconds초';
  }

  @override
  String duration_seconds(int seconds) {
    return '$seconds초';
  }

  @override
  String activity_group_commands(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '명령 $count개 실행',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_read(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개 읽음',
    );
    return '$_temp0';
  }

  @override
  String activity_group_files_edited(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개 수정',
    );
    return '$_temp0';
  }

  @override
  String activity_group_searches(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '검색 $count회 실행',
    );
    return '$_temp0';
  }

  @override
  String activity_group_generic(String tool, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tool $count회 사용',
    );
    return '$_temp0';
  }

  @override
  String get activity_sheet_command_executions => '명령 실행';

  @override
  String get activity_sheet_arguments => '인수';

  @override
  String get activity_sheet_output => '출력';

  @override
  String get activity_sheet_output_truncated => '출력이 잘림';

  @override
  String get activity_sheet_details => '세부정보';

  @override
  String get thread_state_running => '실행 중';

  @override
  String get thread_state_needs_you => '확인 필요';

  @override
  String get thread_state_done => '완료';

  @override
  String get thread_state_failed => '실패';

  @override
  String get thread_state_stopped => '중지됨';

  @override
  String get thread_state_queued => '대기 중';

  @override
  String thread_tools_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 $count개',
    );
    return '$_temp0';
  }

  @override
  String get thread_untitled => '스레드';

  @override
  String get kanban_badge => 'Kanban';

  @override
  String get kanban_status_running => '실행 중';

  @override
  String get kanban_status_queued => '대기 중';

  @override
  String get kanban_status_blocked => '차단됨';

  @override
  String get kanban_status_review => '검토 중';

  @override
  String get kanban_status_done => '완료';

  @override
  String get kanban_read_only => '여기서는 읽기 전용 · 조정이나 중지 불가';

  @override
  String get kanban_latest_update => '최신 업데이트';

  @override
  String get kanban_why_blocked => '차단된 이유';

  @override
  String get kanban_run_transcript => '실행 기록';

  @override
  String get kanban_run_history => '실행 내역';

  @override
  String kanban_run_label(int number, String status) {
    return '실행 $number · $status';
  }

  @override
  String get kanban_run_interrupted => '중단됨';

  @override
  String get kanban_run_failed => '실패';

  @override
  String get kanban_run_timed_out => '시간 초과';

  @override
  String get kanban_run_released => '대기열로 반환됨';

  @override
  String get kanban_run_unknown => '상태 알 수 없음';

  @override
  String get kanban_no_run_yet => '아직 실행 없음';

  @override
  String get kanban_no_run_yet_body => '작업이 대기 중입니다. 워커가 시작하면 여기에 활동이 표시됩니다.';

  @override
  String get kanban_no_transcript => '이 실행의 기록이 없습니다.';

  @override
  String get kanban_transcript_failed => '기록을 불러오지 못했습니다.';

  @override
  String get threads_all => '전체';

  @override
  String get threads_paused_chip => '일시 중지됨';

  @override
  String get threads_title => '스레드';

  @override
  String threads_slots_in_use(int used, int limit) {
    return '슬롯 $limit개 중 $used개 사용 중';
  }

  @override
  String threads_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '활성 스레드 $count개',
      zero: '실행 중인 스레드 없음',
    );
    return '$_temp0';
  }

  @override
  String get threads_earlier => '이전 스레드';

  @override
  String threads_earlier_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 채팅에서 $count개 완료',
    );
    return '$_temp0';
  }

  @override
  String get threads_stop_tooltip => '스레드 중지';

  @override
  String get threads_stop_all => '모두 중지';

  @override
  String get threads_stop_all_title => '모든 스레드를 중지할까요?';

  @override
  String threads_stop_all_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 채팅에서 실행 중인 스레드 $count개를 중단합니다.',
    );
    return '$_temp0';
  }

  @override
  String get threads_pause_new => '새 스레드 일시 중지';

  @override
  String get threads_resume_new => '새 스레드 다시 허용';

  @override
  String get threads_pause_gateway_wide =>
      '이 게이트웨이의 모든 채팅에서 새 스레드를 일시 중지합니다. 실행 중인 스레드는 계속됩니다.';

  @override
  String get threads_paused_gateway_wide =>
      '이 게이트웨이의 모든 채팅에서 새 스레드가 일시 중지되었습니다.';

  @override
  String threads_action_failed(String error) {
    return '게이트웨이에 연결할 수 없습니다: $error';
  }

  @override
  String get threads_already_finished => '해당 스레드는 이미 끝났습니다.';

  @override
  String thread_of_chat(String chat) {
    return '$chat의 스레드';
  }

  @override
  String get thread_live => '실시간';

  @override
  String get thread_task_title => '코디네이터가 맡긴 작업';

  @override
  String get thread_history_unavailable => '저장된 기록을 불러오지 못했습니다.';

  @override
  String get thread_history_partial => '이전 단계는 불러올 수 없습니다.';

  @override
  String get thread_live_tail_truncated =>
      '최근 활동만 표시합니다. 이전 단계는 스레드가 끝나면 표시됩니다.';

  @override
  String get thread_no_activity_yet => '이 스레드에는 아직 활동이 없습니다.';

  @override
  String get thread_live_unavailable =>
      '지금은 이 스레드의 실시간 진행 상황을 볼 수 없습니다. 전체 기록은 스레드가 끝나면 표시됩니다.';

  @override
  String get thread_live_failed => '실시간 진행 상황을 불러오지 못했습니다. 자동으로 다시 시도합니다.';

  @override
  String get thread_queued_waiting => '빈 슬롯을 기다리는 중';

  @override
  String thread_queue_position(int position) {
    return '대기 순서 $position번';
  }

  @override
  String get thread_steer_hint => '이 스레드에 방향 지시…';

  @override
  String get thread_steer_send => '방향 지시';

  @override
  String get thread_steer_sent => '스레드의 다음 단계에 지시가 전달되도록 대기 중입니다.';

  @override
  String get thread_steer_acknowledged => '스레드가 지시를 받았습니다.';

  @override
  String get thread_steer_did_not_land =>
      '지시가 전달되기 전에 스레드가 끝났습니다. 내용은 그대로 남아 있어 후속 요청으로 보낼 수 있습니다.';

  @override
  String get thread_steer_unsupported => '이 스레드는 방향 지시를 받지 않습니다.';

  @override
  String get thread_steer_unavailable_gateway =>
      '이 게이트웨이는 스레드 방향 지시를 지원하지 않습니다.';

  @override
  String thread_steer_failed(String error) {
    return '지시를 보내지 못했습니다: $error';
  }

  @override
  String get thread_follow_up_hint => '후속 요청 보내기…';

  @override
  String get thread_follow_up_send => '스레드 계속하기';

  @override
  String get thread_continue_queued => '후속 요청이 대기열에 들어갔습니다. 슬롯이 비면 시작합니다.';

  @override
  String get thread_continue_started => '스레드가 다시 실행 중입니다.';

  @override
  String thread_continue_rejected(String reason) {
    return '게이트웨이가 후속 요청을 거부했습니다: $reason';
  }

  @override
  String thread_continue_failed(String error) {
    return '후속 요청을 보내지 못했습니다: $error';
  }

  @override
  String threads_started(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스레드 $count개 시작',
    );
    return '$_temp0';
  }

  @override
  String thread_report_finished(String goal) {
    return '$goal · 완료';
  }

  @override
  String thread_report_failed(String goal) {
    return '$goal · 실패';
  }

  @override
  String thread_report_stopped(String goal) {
    return '$goal · 중지됨';
  }

  @override
  String get thread_report_no_summary => '스레드가 요약을 남기지 않았습니다.';

  @override
  String get thread_report_show_full => '전체 보고서 보기';

  @override
  String get thread_report_show_less => '간단히 보기';

  @override
  String get thread_open => '스레드 열기';

  @override
  String thread_continue_dialog_title(String goal) {
    return '$goal 계속하기';
  }

  @override
  String get thread_continue_dialog_hint => '다음에 무엇을 할까요?';

  @override
  String thread_update_title(String goal) {
    return '$goal · 진행 상황';
  }

  @override
  String thread_question_title(String goal) {
    return '$goal의 질문';
  }

  @override
  String thread_updates_merged(int count) {
    return '진행 상황 $count건을 합쳤습니다';
  }

  @override
  String get thread_reply => '답장';

  @override
  String get thread_let_coordinator_decide => '코디네이터가 결정';

  @override
  String thread_reply_dialog_title(String goal) {
    return '$goal에 답장';
  }

  @override
  String get thread_reply_hint => '답변';

  @override
  String thread_question_answered_by_you(String answer) {
    return '내 답변: $answer';
  }

  @override
  String thread_question_answered_by_coordinator(String answer) {
    return '코디네이터의 답변: $answer';
  }

  @override
  String get thread_question_answered => '답변 완료.';

  @override
  String get thread_question_answered_coordinator_plain => '코디네이터가 답변했습니다.';

  @override
  String get thread_question_deciding => '코디네이터에게 결정을 요청했습니다…';

  @override
  String get thread_question_expired => '답변 없이 만료되었습니다. 스레드는 작업을 이어갔습니다.';

  @override
  String get thread_question_cancelled => '스레드가 더 이상 기다리지 않습니다.';

  @override
  String get thread_question_closed => '더 이상 답변을 기다리지 않습니다.';

  @override
  String thread_reply_failed(String error) {
    return '답장을 보내지 못했습니다: $error';
  }

  @override
  String get coordinator_mode => '코디네이터 모드';

  @override
  String get coordinator_mode_subtitle => '긴 작업을 스레드에 맡기기';

  @override
  String get coordinator_mode_unavailable => '게이트웨이를 업데이트해야 합니다';

  @override
  String get coordinator_default_new_chats => '새 채팅에서 코디네이터 모드 사용';

  @override
  String get coordinator_default_new_chats_subtitle =>
      '메인 채팅이 오래 걸리는 작업을 백그라운드 스레드에 맡깁니다.';

  @override
  String coordinator_mode_failed(String error) {
    return '코디네이터 모드를 변경하지 못했습니다: $error';
  }

  @override
  String approval_from_thread(String goal) {
    return '스레드: $goal';
  }

  @override
  String get thread_notification_finished_title => '스레드 완료';

  @override
  String get thread_notification_failed_title => '스레드 실패';

  @override
  String get thread_notification_question_title => '스레드에 확인이 필요합니다';

  @override
  String get thread_notification_private_finished => '스레드가 끝났습니다.';

  @override
  String get thread_notification_private_attention => '스레드에 확인이 필요합니다.';

  @override
  String get notification_hide_content => '알림 내용 숨기기';

  @override
  String get notification_hide_content_subtitle =>
      '스레드 알림에는 스레드가 끝났거나 확인이 필요하다는 사실만 표시합니다.';

  @override
  String get surfaces_setting_title => 'Hermes가 대화형 카드를 표시하도록 허용';

  @override
  String get surfaces_setting_subtitle =>
      '답변이 조작할 수 있는 카드로 올 수 있습니다. 다음 연결부터 적용됩니다.';

  @override
  String get surface_untitled => '카드';

  @override
  String get surface_status_streaming => 'Hermes가 이 카드를 그리는 중…';

  @override
  String get surface_stream_drawing => '그리는 중…';

  @override
  String get surface_stream_drawing_controls => '그리는 중… 카드가 완성되면 버튼이 작동합니다';

  @override
  String get surface_stream_arriving => '카드 도착 중';

  @override
  String surface_stream_ready(Object title) {
    return '$title, 카드 준비됨';
  }

  @override
  String get surface_stream_failed => '카드를 완성하지 못했습니다.';

  @override
  String get surface_status_waiting => 'Hermes가 답변을 기다리고 있습니다';

  @override
  String get surface_status_answered => '답변 완료';

  @override
  String get surface_status_loading => '카드 불러오는 중…';

  @override
  String get surface_note_unsupported => '텍스트 표시 중: 이 앱은 아직 이 카드를 그릴 수 없습니다.';

  @override
  String get text_only_turn_mark => '로컬 모델이 답변함, 텍스트만';

  @override
  String get surface_note_failed => '텍스트 표시 중: 이 카드를 그릴 수 없었습니다.';

  @override
  String get surface_note_removed => '이 카드는 삭제되었습니다.';

  @override
  String get surface_note_error => 'Hermes가 이 카드를 완성하지 못했습니다.';

  @override
  String get surface_note_unavailable => '텍스트 표시 중: 카드를 불러올 수 없었습니다.';

  @override
  String get surface_action_failed => '전송하지 못했습니다. 다시 시도하세요.';

  @override
  String get surface_action_busy => 'Hermes가 작업 중입니다. 잠시 후 다시 시도하세요.';

  @override
  String get surface_action_stale => '이 카드가 변경되었습니다. 최신 버전을 표시합니다.';

  @override
  String get surface_action_closed => '이 카드는 더 이상 동작을 받지 않습니다.';

  @override
  String get surface_action_sent => 'Hermes에 보냈습니다';

  @override
  String get surface_local_change_not_kept =>
      '이전 변경 사항은 유지되지 않았습니다. 그 사이 카드가 바뀌었습니다.';

  @override
  String get artifact_poster_capture_failed => '이 페이지의 미리보기를 만들 수 없습니다.';

  @override
  String get surface_a11y_status_ok => '정상';

  @override
  String get surface_a11y_status_warning => '경고';

  @override
  String get surface_a11y_status_error => '오류';

  @override
  String get surface_a11y_status_info => '정보';

  @override
  String get surface_a11y_status_pending => '대기 중';

  @override
  String get surface_a11y_status_running => '실행 중';

  @override
  String get surface_a11y_trend_up => '상승';

  @override
  String get surface_a11y_trend_down => '하락';

  @override
  String get surface_a11y_trend_flat => '변화 없음';

  @override
  String get surface_a11y_progress_unknown => '진행 중';

  @override
  String get surface_expand => '확대';

  @override
  String get canvas_empty => '이 캔버스는 비어 있습니다. 열어서 그리기를 시작하세요.';

  @override
  String canvas_elements_count(Object count) {
    return '요소: $count';
  }

  @override
  String canvas_edges_count(Object count) {
    return '연결: $count';
  }

  @override
  String canvas_edited(Object time) {
    return '$time에 편집됨';
  }

  @override
  String canvas_preview_partial(Object count) {
    return '이 미리보기에 표시되지 않음: $count';
  }

  @override
  String canvas_preview_a11y(Object summary) {
    return '캔버스 미리보기. $summary';
  }

  @override
  String get canvas_card_stale => '오래됨';

  @override
  String canvas_card_stale_since(Object time) {
    return '오래됨 · 마지막 읽기 $time';
  }

  @override
  String get canvas_card_never_read => '오래됨 · 읽은 적 없음';

  @override
  String get canvas_status_running => '실행 중';

  @override
  String get canvas_status_waiting => '대기 중';

  @override
  String get canvas_status_done => '완료';

  @override
  String get canvas_status_failed => '실패';

  @override
  String get canvas_status_open => '열림';

  @override
  String get canvas_status_closed => '닫힘';

  @override
  String get canvas_status_unknown => '알 수 없음';

  @override
  String get canvas_mode_edit => '편집 중';

  @override
  String get canvas_mode_read => '읽기 전용';

  @override
  String get canvas_read_unsupported => '이 게이트웨이는 캔버스 편집을 저장할 수 없습니다.';

  @override
  String get canvas_read_closed => '이 캔버스는 닫혔습니다.';

  @override
  String get canvas_read_offline => '오프라인입니다. 다시 연결하면 계속 편집할 수 있습니다.';

  @override
  String get canvas_offline_queued => '오프라인입니다. 다시 연결되면 편집 내용이 저장됩니다.';

  @override
  String get canvas_note_edits_lost => '일부 편집을 저장하지 못했습니다. 저장된 캔버스를 표시합니다.';

  @override
  String get canvas_note_refused => '해당 편집이 거부되었습니다. 저장된 캔버스를 표시합니다.';

  @override
  String canvas_note_limit(Object limit) {
    return '해당 편집은 캔버스 한도를 넘습니다: $limit.';
  }

  @override
  String get canvas_note_action_unavailable =>
      '이 게이트웨이는 아직 캔버스에서 이 작업을 받을 수 없습니다.';

  @override
  String get canvas_note_ref_unavailable => '열 수 없습니다.';

  @override
  String get canvas_note_export_failed => '캔버스를 내보낼 수 없습니다.';

  @override
  String get canvas_note_image_failed => '이미지를 추가할 수 없습니다.';

  @override
  String get canvas_note_dismiss => '닫기';

  @override
  String get canvas_share => '이미지로 공유';

  @override
  String get canvas_add_image => '이미지 추가';

  @override
  String get canvas_unavailable => '이 기기에서는 캔버스를 표시할 수 없습니다.';

  @override
  String get mock_studio_unavailable =>
      '이 기기에서는 Studio를 표시할 수 없습니다. 목업 설명은 아래에 있습니다.';

  @override
  String canvas_selection_chip(Object label) {
    return '대상: $label';
  }

  @override
  String canvas_selection_chip_more(Object count, Object label) {
    return '대상: $label, +$count';
  }

  @override
  String get canvas_selection_clear => '캔버스 선택 해제';

  @override
  String get canvas_selection_not_sent =>
      '이 게이트웨이는 아직 캔버스 선택을 받을 수 없습니다. 메시지는 선택 없이 전송됩니다.';

  @override
  String canvas_ref_last_read(Object time) {
    return '마지막 읽기 $time';
  }

  @override
  String get canvas_ref_thread => '스레드';

  @override
  String get canvas_ref_bead => '작업';

  @override
  String get canvas_ref_session => '채팅';

  @override
  String get canvas_ref_artifact => '파일';

  @override
  String get canvas_ref_close => '닫기';

  @override
  String get workspace_close => '작업 공간 닫기';

  @override
  String get workspace_divider_label => '창 크기 조절';

  @override
  String surface_action_chose(Object choice) {
    return '선택: $choice';
  }

  @override
  String get surface_image_load => '이미지 불러오기';

  @override
  String get surface_image_placeholder => '이미지';

  @override
  String get surface_table_yes => '예';

  @override
  String get surface_table_no => '아니요';

  @override
  String surface_a11y_table(Object columns, Object rows) {
    return '표, $rows행. 열: $columns';
  }

  @override
  String surface_a11y_latest(Object value) {
    return '최신 $value';
  }

  @override
  String surface_a11y_range(Object count, Object high, Object low) {
    return '값 $count개, $low에서 $high까지';
  }

  @override
  String surface_a11y_values(Object values) {
    return '값: $values';
  }

  @override
  String get surface_source_not_stated => '출처 미기재';

  @override
  String get surface_provenance_estimate => '추정';

  @override
  String get surface_provenance_illustration => '예시';

  @override
  String get surface_a11y_estimated => '추정치';

  @override
  String get surface_a11y_illustrative => '예시용';

  @override
  String surface_a11y_interval_level(String level) {
    return '$level 구간';
  }

  @override
  String get surface_a11y_interval => '구간 포함';

  @override
  String surface_a11y_interval_bounds(String lo, String hi) {
    return '구간 $lo~$hi';
  }

  @override
  String surface_chart_table_note(String reason) {
    return '표로 표시: $reason';
  }

  @override
  String get surface_chart_table_x => '항목';

  @override
  String get surface_chart_table_value => '값';

  @override
  String surface_chart_unfit_slices(int count) {
    return '원형 차트에 $count개 조각은 너무 많습니다';
  }

  @override
  String get surface_chart_unfit_mixed_x => 'x 값에 숫자와 텍스트가 섞여 있습니다';

  @override
  String get surface_chart_unfit_values => '일부 값이 숫자가 아닙니다';

  @override
  String get surface_chart_unfit_points => '차트가 그릴 수 있는 점보다 많습니다';

  @override
  String get surface_chart_unfit_failed => '차트를 그릴 수 없습니다';

  @override
  String get kanban_board_summary_as_of_fixture => '샘플';

  @override
  String surface_a11y_diagram_nodes(Object nodes) {
    return '노드: $nodes';
  }

  @override
  String surface_a11y_diagram_edges(Object edges) {
    return '연결: $edges';
  }

  @override
  String surface_a11y_diagram_edge(Object from, Object to) {
    return '$from에서 $to';
  }

  @override
  String surface_a11y_diagram_group(Object members, Object name) {
    return '그룹 $name: $members';
  }

  @override
  String get surface_diagram_expand => '다이어그램 확대';

  @override
  String surface_diagram_poster_nodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '노드 $count개',
    );
    return '$_temp0';
  }

  @override
  String get surface_diagram_open_in_canvas => '캔버스에서 열기';

  @override
  String get surface_diagram_canvas_unavailable => '이 연결에서는 캔버스를 열 수 없습니다.';

  @override
  String get surface_diagram_canvas_failed => '캔버스를 열 수 없습니다.';

  @override
  String surface_diagram_edges_left_out(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '연결 $count개는 캔버스에 들어가지 않아 제외됩니다.',
    );
    return '$_temp0';
  }

  @override
  String surface_sequence_more_actors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '액터 $count개 더',
    );
    return '$_temp0';
  }

  @override
  String get surface_sequence_expand => '모든 액터 보기';

  @override
  String surface_a11y_sequence_actors(String actors) {
    return '액터: $actors';
  }

  @override
  String surface_a11y_sequence_message(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from에서 $to(으)로: $label';
  }

  @override
  String surface_a11y_sequence_message_async(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from에서 $to(으)로, 기다리지 않음: $label';
  }

  @override
  String surface_a11y_sequence_message_reply(
    String index,
    String from,
    String to,
    String label,
  ) {
    return '$index. $from이(가) $to에 응답: $label';
  }

  @override
  String surface_a11y_sequence_message_self(
    String index,
    String from,
    String label,
  ) {
    return '$index. $from, 자기 자신에게: $label';
  }

  @override
  String get surface_frames_previous => '이전 단계';

  @override
  String get surface_frames_next => '다음 단계';

  @override
  String surface_frames_position(int current, int total) {
    return '$current / $total';
  }

  @override
  String surface_a11y_frames_step(int current, int total, String note) {
    return '$total단계 중 $current단계: $note';
  }

  @override
  String get surface_frames_list => '모든 단계';

  @override
  String surface_frames_list_item(int index, String note) {
    return '$index. $note';
  }

  @override
  String get surface_recommended => '추천';

  @override
  String get surface_choose => '선택';

  @override
  String surface_a11y_choose(Object option) {
    return '$option 선택';
  }

  @override
  String get surface_a11y_file => '파일';

  @override
  String get surface_a11y_file_image => '이미지 파일';

  @override
  String get surface_a11y_file_artifact => '아티팩트';

  @override
  String get surface_form_closed_interrupted => '이 양식은 닫혔습니다. 턴이 중지되었습니다.';

  @override
  String get surface_form_closed_timeout => '이 양식은 닫혔습니다. 제시간에 답변되지 않았습니다.';

  @override
  String surface_answer_receipt(Object answer) {
    return '내 답변: $answer';
  }

  @override
  String surface_source_mcp(String source) {
    return '$source에서';
  }

  @override
  String get surface_inspector_setting_title => '카드 검사기';

  @override
  String get surface_inspector_setting_subtitle =>
      '대화형 카드를 길게 눌러 ID, 리비전, 페이로드를 확인합니다. 디버깅용입니다.';

  @override
  String get surface_inspector_title => '카드 세부정보';

  @override
  String get surface_inspector_id => '서피스 ID';

  @override
  String get surface_inspector_name => '이름';

  @override
  String get surface_inspector_renderer => '렌더러';

  @override
  String get surface_inspector_catalog => '카탈로그';

  @override
  String get surface_inspector_revision => '리비전';

  @override
  String get surface_inspector_status => '상태';

  @override
  String get surface_inspector_validation => '검증';

  @override
  String get surface_inspector_valid => '유효: 그려짐';

  @override
  String surface_inspector_fallback(Object reason) {
    return '대체 텍스트 표시 중 ($reason)';
  }

  @override
  String get surface_inspector_payload => '페이로드 (JSON)';

  @override
  String get surface_inspector_no_payload => '이 카드의 페이로드가 없습니다.';

  @override
  String get surface_inspector_fallback_text => '대체 텍스트';

  @override
  String get surface_inspector_show_fallback => '대체 텍스트 보기';

  @override
  String get surface_inspector_hide_fallback => '대체 텍스트 숨기기';

  @override
  String get surface_inspector_copy => 'JSON 복사';

  @override
  String get surface_inspector_copied => 'JSON을 복사했습니다';

  @override
  String surface_list_more(Object count) {
    return '$count개 더 보기';
  }

  @override
  String get surface_form_closed => '이 양식은 답변 없이 닫혔습니다.';

  @override
  String get canvas_note_ref_stale =>
      'Hermes가 이 카드가 가리키는 대상을 읽지 못해 열 수 있는 것이 없습니다.';

  @override
  String get canvas_note_action_sent => 'Hermes에 보냈습니다. 답변은 채팅에 표시됩니다.';

  @override
  String get canvas_note_action_failed => '전송되지 않았습니다. 다시 시도하세요.';

  @override
  String get canvas_stopped => '캔버스가 중지되었습니다. 내용은 그대로입니다. 다시 불러와 계속하세요.';

  @override
  String get canvas_reload => '캔버스 다시 불러오기';

  @override
  String get canvas_ask_selection => '선택 항목에 대해 질문';

  @override
  String get canvas_open_ref_title => '이 항목을 열까요?';

  @override
  String get canvas_open_ref_untitled => 'Hermes가 읽은 제목이 없습니다.';

  @override
  String get canvas_open_ref_open => '열기';

  @override
  String get canvas_open_ref_cancel => '취소';

  @override
  String get canvas_new => '새 캔버스';

  @override
  String get canvas_new_title_label => '캔버스 제목';

  @override
  String get canvas_new_create => '만들기';

  @override
  String get canvas_new_failed => '캔버스를 만들지 못했습니다.';

  @override
  String get project_folder_label => '폴더';

  @override
  String get project_folder_new_default => '새 폴더(자동 생성)';

  @override
  String get project_folder_use_existing => '기존 폴더 사용';

  @override
  String get project_folder_clear => '새 폴더로 되돌리기';

  @override
  String get folder_picker_title => '폴더 선택';

  @override
  String get folder_picker_use_this => '이 폴더 사용';

  @override
  String get folder_picker_up => '한 단계 위로';

  @override
  String get folder_picker_empty_title => '폴더가 없습니다';

  @override
  String get folder_picker_empty_message =>
      '이 폴더에는 하위 폴더가 없습니다. 그래도 사용할 수 있습니다.';

  @override
  String get folder_picker_error_title => '폴더를 불러올 수 없습니다';

  @override
  String project_created_folder_not_attached(Object error) {
    return '프로젝트는 만들어졌지만 폴더를 연결하지 못했습니다: $error';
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
  String get project_filter_chats => '채팅 필터';

  @override
  String get project_show_all => '모두 보기';

  @override
  String get project_close_search => '검색 닫기';

  @override
  String get project_no_filtered_chats => '이 필터에 해당하는 채팅이 없습니다';

  @override
  String get project_no_filtered_chats_message => '다른 필터를 선택하세요.';

  @override
  String get project_no_reported_subfolders => '보고된 하위 폴더가 없습니다';

  @override
  String get project_no_reported_subfolders_message =>
      '파일에는 게이트웨이가 보고한 폴더 경로가 표시되며, 호스트 파일 시스템의 내용이 아닙니다.';

  @override
  String get process_complete_kind => '백그라운드 프로세스';

  @override
  String get process_complete_fallback => '백그라운드 프로세스 완료';

  @override
  String get process_complete_report => 'Hermes에 보낸 보고서';

  @override
  String get process_complete_report_empty => '저장된 보고서 텍스트가 없습니다';

  @override
  String get user_image_open => '이미지 열기';

  @override
  String get reply_branch_new_chat => '새 채팅으로 분기';

  @override
  String get reply_branch_unavailable => '이 게이트웨이는 아직 특정 답변에서 분기할 수 없습니다';

  @override
  String get reply_branch_not_saved => '이 답변은 아직 저장 중입니다. 잠시 후 다시 시도하세요.';

  @override
  String get reply_branch_refused => '이 답변에서는 분기할 수 없습니다';

  @override
  String get reply_branch_uncertain =>
      '분기를 확인하지 못했습니다. \'새 채팅으로 분기\'를 다시 탭하면 열립니다.';

  @override
  String get reply_to_message => '답장';

  @override
  String get reply_quote_label => 'Hermes에게 답장';

  @override
  String get reply_quote_remove => '인용 삭제';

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
  String get approval_card_tool_terminal => '터미널';

  @override
  String get approval_card_title => '이 명령을 허용할까요?';

  @override
  String get approval_card_title_action => '이 작업을 허용할까요?';

  @override
  String get approval_outcome_once => '한 번 허용됨';

  @override
  String get approval_outcome_session => '이 세션 동안 허용됨';

  @override
  String get approval_outcome_always => '항상 허용됨';

  @override
  String get approval_outcome_deny => '거부됨';

  @override
  String get approval_outcome_expired => '만료됨 — 허용되지 않음';

  @override
  String get approval_outcome_withdrawn => '철회됨 — 허용되지 않음';

  @override
  String get approval_outcome_resolved => '다른 곳에서 응답됨 — 여기서는 선택 내용을 알 수 없음';

  @override
  String get approval_outcome_unknown => '종료됨 — 여기서는 결과를 알 수 없음';

  @override
  String get approval_card_inactive => '여기서는 비활성 — 보낸 응답 없음';

  @override
  String approval_card_lines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count줄',
    );
    return '$_temp0';
  }

  @override
  String get approval_card_code_not_kept => '코드는 이 기기에 저장되지 않습니다';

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
  String get canvas_chat_title => '채팅';

  @override
  String get canvas_chat_waiting => 'Hermes 응답 대기 중…';

  @override
  String get canvas_chat_waiting_semantics => 'Hermes 응답 대기 중';

  @override
  String canvas_chat_new_replies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '새 답장 $count개',
    );
    return '$_temp0';
  }

  @override
  String canvas_chat_unread_semantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '읽지 않은 답장 $count개',
    );
    return '$_temp0';
  }

  @override
  String get canvas_chat_no_unread => '읽지 않은 답장 없음';

  @override
  String canvas_chat_handle_semantics(String status, String action) {
    return '채팅. $status. $action';
  }

  @override
  String get canvas_chat_open => '열기';

  @override
  String get canvas_chat_collapse => '접기';

  @override
  String get canvas_chat_hide => '채팅 숨기기';

  @override
  String get canvas_chat_show => '채팅 보기';

  @override
  String get canvas_chat_expand => '채팅 펼치기';

  @override
  String get canvas_chat_show_less => '채팅 줄이기';

  @override
  String get canvas_chat_new_divider => '새 메시지';

  @override
  String canvas_chat_replied(String status) {
    return 'Hermes가 답장했습니다. $status';
  }

  @override
  String get canvas_chat_replied_read => 'Hermes가 답장했습니다.';

  @override
  String canvas_chat_asked(String label) {
    return '$label에 대해 Hermes에게 물었습니다. 답장을 기다리는 중입니다.';
  }

  @override
  String activity_tool_suffix(String tool) {
    return '($tool)';
  }

  @override
  String activity_sheet_tool_id(String tool) {
    return '도구: $tool';
  }

  @override
  String get tool_name_terminal => '터미널';

  @override
  String get tool_name_read_file => '파일 읽기';

  @override
  String get tool_name_write_file => '파일 쓰기';

  @override
  String get tool_name_edit_file => '파일 편집';

  @override
  String get tool_name_search_files => '파일 검색';

  @override
  String get tool_name_session_search => '이전 채팅 검색';

  @override
  String get tool_name_web_search => '웹 검색';

  @override
  String get tool_name_web_page => '웹 페이지';

  @override
  String get tool_name_browser => '브라우저';

  @override
  String get tool_name_code => '코드';

  @override
  String get tool_name_read_skill => '스킬 읽기';

  @override
  String get tool_name_inspect_image => '이미지 검사';

  @override
  String get approval_action_approve_once => '한 번 승인';

  @override
  String get approval_action_session => '이 세션 동안';

  @override
  String get approval_card_title_decided => '명령 승인';

  @override
  String get approval_card_title_action_decided => '작업 승인';

  @override
  String get approval_card_show_command => '명령 보기';

  @override
  String get approval_card_hide_command => '명령 숨기기';

  @override
  String approval_card_decided_by_you(String time) {
    return '나 · $time';
  }

  @override
  String get approval_notice_title => '승인 대기 중';

  @override
  String approval_notice_in_chat(String chat) {
    return '$chat에서';
  }

  @override
  String get inline_ask_eyebrow => 'Hermes의 질문';

  @override
  String get inline_ask_suggested => '추천';

  @override
  String get inline_ask_skipped => '건너뜀';

  @override
  String get inline_ask_closed => '더 이상 필요 없음';

  @override
  String get inline_secret_eyebrow => 'Hermes에 비밀 값이 필요합니다';

  @override
  String get inline_secret_saved => '저장됨, 숨김';

  @override
  String get inline_secret_sent => '전송됨, 숨김';

  @override
  String get inline_secret_show => '값 표시';

  @override
  String get inline_secret_hide => '값 숨기기';

  @override
  String get inline_secret_where =>
      'Hermes 게이트웨이 설정으로 바로 전송됩니다. 이 앱은 값을 보관하거나 채팅에 표시하지 않습니다.';

  @override
  String get inline_secret_where_sudo =>
      '이 명령에만 사용되도록 Hermes 게이트웨이로 바로 전송됩니다. 이 앱은 값을 보관하거나 채팅에 표시하지 않습니다.';

  @override
  String thread_replied_at(String time) {
    return '답장함 · $time';
  }

  @override
  String get thread_reply_send => '답장 보내기';

  @override
  String get agent_sudo_not_now => '나중에';

  @override
  String inline_requests_waiting(int count) {
    return '요청 $count개 대기 중';
  }

  @override
  String model_progress_loading(String model) {
    return '$model 불러오는 중';
  }

  @override
  String get model_progress_loading_model => '모델 불러오는 중';

  @override
  String get model_progress_reading => '메시지를 읽는 중';

  @override
  String model_progress_percent(int percent) {
    return '$percent%';
  }

  @override
  String model_progress_history(String tokens) {
    return '채팅 기록 $tokens토큰';
  }

  @override
  String model_timing_loaded_in(String seconds) {
    return '$seconds초 만에 불러옴';
  }

  @override
  String get model_timing_already_loaded => '이미 불러옴';

  @override
  String model_timing_read_in(String seconds) {
    return '$seconds초 만에 읽음';
  }

  @override
  String model_timing_tokens_per_second(String rate) {
    return '초당 $rate토큰';
  }

  @override
  String get project_board_title => '보드';

  @override
  String project_board_open_count(int count) {
    return '열림 $count개';
  }

  @override
  String get project_board_updated_now => '방금 업데이트됨';

  @override
  String project_board_updated_minutes(int minutes) {
    return '$minutes분 전 업데이트됨';
  }

  @override
  String get project_board_col_in_progress => '진행 중';

  @override
  String get project_board_col_ready => '준비됨';

  @override
  String get project_board_col_blocked => '차단됨';

  @override
  String get project_board_col_done => '완료';

  @override
  String get project_board_col_other => '기타 열림';

  @override
  String project_board_run_title(String epic) {
    return '에픽 실행 · $epic';
  }

  @override
  String project_board_run_progress(int done, int total, int live) {
    return '$total개 중 $done개 완료 · $live개 작업 중';
  }

  @override
  String project_board_run_needs_you(int count) {
    return '$count개가 확인 필요';
  }

  @override
  String get project_board_run_watch => '보기';

  @override
  String get project_board_run_show_all => '모두 보기';

  @override
  String get project_board_phase_queued => '대기 중';

  @override
  String get project_board_phase_working => '작업 중';

  @override
  String get project_board_phase_handed_off => '인계됨';

  @override
  String get project_board_phase_verifying => '검증 중';

  @override
  String get project_board_phase_landing => '통합 중';

  @override
  String get project_board_phase_landed => '통합됨';

  @override
  String get project_board_phase_done => '완료';

  @override
  String get project_board_phase_needs_you => '확인 필요';

  @override
  String project_board_attempt(int n) {
    return '시도 $n';
  }

  @override
  String project_board_minutes(int minutes) {
    return '$minutes분';
  }

  @override
  String project_board_waiting_on(int count) {
    return '$count개 대기 중';
  }

  @override
  String project_board_unlocks(int count) {
    return '$count개 해제';
  }

  @override
  String get project_board_unassigned => '담당자 없음';

  @override
  String get project_board_unsupported_title => '이 Hermes에서는 아직 사용할 수 없습니다';

  @override
  String get project_board_unsupported_body =>
      '이 Hermes는 프로젝트 보드를 읽을 수 없습니다. 이 프로젝트의 이슈를 여기서 보려면 Hermes를 업데이트하세요.';

  @override
  String get project_board_no_beads_title => '이 프로젝트에 Beads가 없습니다';

  @override
  String get project_board_no_beads_body =>
      '이 프로젝트 폴더에 .beads 폴더가 없습니다. Hermes에 설정을 요청하거나 다른 프로젝트를 여세요.';

  @override
  String get project_board_failed_title => '보드를 읽을 수 없습니다';

  @override
  String get project_board_retry => '재시도';

  @override
  String project_board_stale(int minutes) {
    return '$minutes분 전 보드 · 다시 연결 중';
  }

  @override
  String get project_board_truncated => '열린 이슈 처음 500개를 표시 중';

  @override
  String get project_board_empty_column => '항목 없음';

  @override
  String project_board_done_newest(int shown, int total) {
    return '$total개 중 최신 $shown개 표시 중';
  }

  @override
  String project_issue_now(String epic) {
    return '지금 · $epic';
  }

  @override
  String get project_issue_open_execution => '실행 열기';

  @override
  String get project_issue_acceptance => '인수 조건';

  @override
  String project_issue_acceptance_met(int met, int total) {
    return '표시된 $total개 중 $met개 충족';
  }

  @override
  String get project_issue_no_evidence => '아직 증거 없음';

  @override
  String project_issue_evidence(String evidence) {
    return '인계 증거 · $evidence';
  }

  @override
  String get project_issue_verified => 'Hermes 검사로 검증됨';

  @override
  String get project_issue_check_failed => 'Hermes 검사 실패';

  @override
  String get project_issue_description => '설명';

  @override
  String get project_issue_design => '설계';

  @override
  String get project_issue_notes => '메모';

  @override
  String get project_issue_show_more => '더 보기';

  @override
  String get project_issue_show_less => '간략히 보기';

  @override
  String get project_issue_unlocks => '해제 대상';

  @override
  String get project_issue_waiting_on => '대기 대상';

  @override
  String get project_issue_part_of => '상위 항목';

  @override
  String get project_issue_details => '세부 정보';

  @override
  String get project_issue_assignee => '담당자';

  @override
  String get project_issue_created => '생성일';

  @override
  String get project_issue_comments => '댓글';

  @override
  String project_issue_closed_because(String reason) {
    return '닫힘: $reason';
  }

  @override
  String get project_issue_copy_id => '이슈 ID 복사';

  @override
  String get project_issue_copied => '이슈 ID가 복사되었습니다';

  @override
  String get project_issue_failed => '이 이슈를 읽을 수 없습니다';

  @override
  String get project_exec_title => '실행';

  @override
  String get project_exec_so_far => '지금까지';

  @override
  String get project_exec_attempts => '시도';

  @override
  String get project_exec_picked_up => '착수';

  @override
  String get project_exec_worked => '작업';

  @override
  String get project_exec_handed_off => '인계';

  @override
  String get project_exec_verifying => '검증 중';

  @override
  String get project_exec_verified => '검증됨';

  @override
  String get project_exec_landed => '통합됨';

  @override
  String get project_exec_closed => 'Beads에서 닫힘';

  @override
  String get project_exec_not_reported => '보고되지 않음';

  @override
  String get project_exec_not_yet => '아직 없음';

  @override
  String get project_exec_now => '지금';

  @override
  String project_exec_attempt_row(int n, String outcome) {
    return '시도 $n · $outcome';
  }

  @override
  String get project_exec_attempt_running => '실행 중';

  @override
  String project_exec_files(int count) {
    return '파일 $count개 변경';
  }

  @override
  String project_exec_criteria(int count) {
    return '증거가 있는 기준 $count개';
  }

  @override
  String project_exec_landed_sha(String sha) {
    return '$sha에 통합됨';
  }

  @override
  String project_exec_failed(String reason) {
    return '실패: $reason';
  }

  @override
  String project_exec_from_base(String sha) {
    return '$sha의 새 체크아웃';
  }

  @override
  String get project_exec_landing_pending => '검증되면 실행 브랜치에 병합됩니다';

  @override
  String get project_exec_closed_pending => 'Hermes는 통합된 후에만 Beads에서 이슈를 닫습니다';

  @override
  String get project_exec_failed_read => '이 카드를 읽을 수 없습니다';

  @override
  String get project_board_chip_open => '열림';

  @override
  String get project_board_entry => '보드';

  @override
  String get now_line_working => '작업 중';

  @override
  String now_line_tools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 $count개',
    );
    return '$_temp0';
  }

  @override
  String get now_line_label => '현재 단계';

  @override
  String now_line_stalled(int minutes) {
    return '$minutes분째 진행 없음';
  }

  @override
  String live_step_count(int current, int total) {
    return '$current/$total';
  }

  @override
  String get live_step_show_calls => '이 단계의 도구 호출 보기';

  @override
  String get live_step_hide_calls => '이 단계의 도구 호출 숨기기';

  @override
  String get activity_sheet_hermes_said => 'Hermes의 말';

  @override
  String activity_sheet_step_calls(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 단계의 호출 $count개 중 하나',
    );
    return '$_temp0';
  }

  @override
  String thread_marker_started(String title) {
    return '스레드 시작: $title';
  }

  @override
  String thread_marker_needs_you(String question) {
    return '응답 필요: $question';
  }

  @override
  String thread_marker_failed(String error) {
    return '실패: $error';
  }

  @override
  String get thread_marker_stopped => '내가 중지함';

  @override
  String get thread_answer => '답하기';

  @override
  String get thread_reply_more => '답장…';

  @override
  String get thread_retry => '다시 시도';

  @override
  String get thread_show => '보기';

  @override
  String thread_count_needs_you(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 응답 필요',
      one: '$count개 응답 필요',
    );
    return '$_temp0';
  }

  @override
  String thread_count_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 실패',
      one: '$count개 실패',
    );
    return '$_temp0';
  }

  @override
  String thread_count_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 실행 중',
      one: '$count개 실행 중',
    );
    return '$_temp0';
  }

  @override
  String thread_count_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 대기 중',
      one: '$count개 대기 중',
    );
    return '$_temp0';
  }

  @override
  String thread_count_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 완료',
      one: '$count개 완료',
    );
    return '$_temp0';
  }

  @override
  String thread_count_total(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스레드 $count개',
      one: '스레드 $count개',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스레드 $count개 실행 중',
      one: '스레드 $count개 실행 중',
    );
    return '$_temp0';
  }

  @override
  String thread_pill_done(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스레드 $count개 완료',
      one: '스레드 $count개 완료',
    );
    return '$_temp0';
  }

  @override
  String get thread_pill_hint => '스레드 트레이를 엽니다';

  @override
  String thread_tray_finished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 완료',
      one: '$count개 완료',
    );
    return '$_temp0';
  }

  @override
  String get thread_tray_close => '스레드 트레이 닫기';

  @override
  String thread_announce_needs_you(String title) {
    return '$title에 응답이 필요합니다';
  }

  @override
  String thread_announce_failed(String title) {
    return '$title 실패';
  }

  @override
  String get thread_filter_all => '전체';

  @override
  String thread_reports_batch(int count, String outcome) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스레드 보고서 $count개',
    );
    return '$_temp0 · $outcome';
  }

  @override
  String get thread_reports_all_done => '모두 완료';

  @override
  String thread_reports_stopped(int count) {
    return '$count개 중지됨';
  }

  @override
  String thread_tray_round(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이번 라운드 · 스레드 $count개',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_earlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 채팅의 이전 항목 · $count개 완료',
    );
    return '$_temp0';
  }

  @override
  String thread_tray_more(int count) {
    return '+$count개 더';
  }

  @override
  String thread_models_header(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '모델 · $count회 실행',
    );
    return '$_temp0';
  }

  @override
  String thread_models_different_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 다름',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_different => '다름';

  @override
  String get thread_model_same => '같은 모델';

  @override
  String get thread_model_not_reported => '기록 없음';

  @override
  String thread_model_asked_for(String model) {
    return '요청: $model';
  }

  @override
  String thread_model_warning_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '경고 $count개',
    );
    return '$_temp0';
  }

  @override
  String get thread_model_source_usage => '이 실행에 대한 Claude 사용 기록 기준.';

  @override
  String get thread_model_source_response => 'Codex 서버 응답의 모델 이름 기준.';

  @override
  String get thread_model_source_store => '이 턴에 대한 agy 자체 기록 기준.';

  @override
  String get thread_model_source_other => '이 실행에 대한 CLI 자체 기록 기준.';

  @override
  String thread_model_answered_instead(String served, String requested) {
    return '$requested 대신 $served이(가) 응답했습니다.';
  }

  @override
  String get thread_model_no_record =>
      'CLI가 이 실행을 기록하지 않아 응답한 모델을 알 수 없습니다. 요청한 모델로 간주하지 않습니다.';

  @override
  String thread_model_ran(String duration) {
    return '실행 시간 $duration';
  }

  @override
  String get thread_model_unfinished => '완료되지 않음';

  @override
  String thread_worker_requested(String model) {
    return '$model (요청됨)';
  }

  @override
  String thread_worker_model_confirmed(String model) {
    return '모델 $model, 워커가 확인함';
  }

  @override
  String thread_worker_model_default(String model) {
    return '모델 $model, 워커 기본값';
  }

  @override
  String thread_worker_model_configured(String model) {
    return '모델 $model, 설정대로';
  }

  @override
  String thread_worker_model_requested_only(String model) {
    return '모델 $model 요청됨, 아직 확인되지 않음';
  }

  @override
  String thread_worker_model_plain(String model) {
    return '모델 $model';
  }

  @override
  String thread_worker_model_requested(String model) {
    return '요청한 모델 $model';
  }

  @override
  String thread_worker_effort_acknowledged(String effort) {
    return '추론 수준 $effort, 서버가 수신함';
  }

  @override
  String thread_worker_effort_default(String effort) {
    return '추론 수준 $effort, 워커 기본값';
  }

  @override
  String thread_worker_effort_configured(String effort) {
    return '추론 수준 $effort, 설정대로';
  }

  @override
  String get thread_worker_effort_unavailable => '워커에 추론 수준 설정이 없습니다';

  @override
  String thread_worker_effort_requested_only(String effort) {
    return '추론 수준 $effort 요청됨, 아직 수신되지 않음';
  }

  @override
  String thread_worker_effort_plain(String effort) {
    return '추론 수준 $effort';
  }

  @override
  String thread_worker_effort_requested(String effort) {
    return '요청한 추론 수준 $effort';
  }

  @override
  String thread_tool_run(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 호출 $count회',
    );
    return '$_temp0';
  }

  @override
  String get thread_tool_run_kind => '도구 호출';

  @override
  String get thread_checkpoint_update => '업데이트';

  @override
  String get thread_checkpoint_question => '질문';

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
  String get mock_open_studio => 'Studio 열기';

  @override
  String get mock_state_populated => '데이터 있음';

  @override
  String get mock_state_loading => '로딩';

  @override
  String get mock_state_empty => '비어 있음';

  @override
  String get mock_state_error => '오류';

  @override
  String get mock_width_compact => '컴팩트';

  @override
  String get mock_width_medium => '중간';

  @override
  String get mock_width_expanded => '확장';

  @override
  String get mock_platform_group => '플랫폼';

  @override
  String get mock_width_group => '너비';

  @override
  String get mock_state_group => '상태';

  @override
  String get mock_more_platforms => '다른 플랫폼';

  @override
  String get mock_keep_platforms => '플랫폼 유지';

  @override
  String get mock_comment => '댓글';

  @override
  String get mock_artboard => '아트보드';

  @override
  String mock_revision_chip(int revision, int bytes) {
    return 'r$revision · $bytes B';
  }

  @override
  String mock_revision_chip_first(int revision) {
    return 'r$revision';
  }

  @override
  String get mock_inspector_title => '목업 세부정보';

  @override
  String get mock_findings_open => '린트 결과';

  @override
  String get mock_findings_title => '린트 규칙에 의해 거부됨';

  @override
  String get mock_waive => '이 목업에서 면제';

  @override
  String mock_waive_title(String rule) {
    return '$rule을(를) 면제할까요?';
  }

  @override
  String get mock_waive_reason => '이유';

  @override
  String get mock_waive_reason_hint => '이 규칙이 여기에 해당하지 않는 이유';

  @override
  String get mock_waive_confirm => '면제';

  @override
  String get mock_waive_failed => '규칙을 면제할 수 없습니다.';

  @override
  String get mock_waivers_title => '면제된 규칙';

  @override
  String get mock_no_waivers => '면제된 규칙이 없습니다.';

  @override
  String get mock_waiver_remove => '면제 해제';

  @override
  String get mock_comment_hint => '댓글';

  @override
  String get mock_send_now => '지금 보내기';

  @override
  String get mock_comment_add => '추가';

  @override
  String get mock_comment_send => '보내기';

  @override
  String mock_tray_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '댓글 $count개',
    );
    return '$_temp0';
  }

  @override
  String mock_tray_status(int done, int open) {
    return '완료 $done · 열림 $open';
  }

  @override
  String get mock_review => '검토';

  @override
  String get mock_send_limit => '한 번에 최대 20개까지 보낼 수 있습니다';

  @override
  String get mock_send_unavailable => '이 게이트웨이는 아직 목업 댓글을 받을 수 없습니다.';

  @override
  String get mock_send_failed => '보내지 못했습니다. 댓글은 유지됩니다.';

  @override
  String get mock_review_title => '댓글';

  @override
  String get mock_review_unsent => '보내지 않음';

  @override
  String get mock_review_open => '열림';

  @override
  String get mock_review_done => '완료';

  @override
  String get mock_review_note => '전체에 대한 메모(선택)';

  @override
  String get mock_show_done_pins => '완료된 핀 표시';

  @override
  String get mock_comment_on_part => '부분에 댓글…';

  @override
  String get mock_parts_title => '이 목업의 부분';

  @override
  String get mock_parts_empty => '이 상태에는 라벨이 있는 부분이 없습니다.';

  @override
  String get mock_edit_comment => '댓글 편집';

  @override
  String get mock_delete_comment => '댓글 삭제';

  @override
  String get mock_part_removed => '부분이 삭제됨';

  @override
  String get mock_reopen => '다시 열기';

  @override
  String mock_reopens(int n) {
    return '$n 다시 열기';
  }

  @override
  String get mock_done_your_comment => '내 댓글';

  @override
  String get mock_done_reply => '답장';

  @override
  String get mock_new_comment => '새 댓글';

  @override
  String mock_pin_label(int n, String label) {
    return '$n. $label';
  }

  @override
  String get gemini_settings_title => 'Gemini';

  @override
  String get gemini_settings_summary => '구독형 Antigravity와 종량제 Gemini API';

  @override
  String get route_label_subscription => '구독';

  @override
  String get route_label_metered => '종량제';

  @override
  String get route_label_experimental => '실험적';

  @override
  String get gemini_antigravity => 'Antigravity';

  @override
  String get gemini_antigravity_summary =>
      'Mac의 agy CLI를 통한 Gemini. Antigravity 구독으로 결제됩니다.';

  @override
  String get gemini_status_ready => '준비됨';

  @override
  String get gemini_status_not_signed_in => '로그인 안 됨';

  @override
  String get gemini_status_not_installed => '설치 안 됨';

  @override
  String get gemini_status_unknown => '아직 확인 안 됨';

  @override
  String get gemini_status_unknown_detail =>
      'Antigravity 채팅이 시작되거나 모델 목록을 새로 고칠 때 확인됩니다.';

  @override
  String get gemini_sign_in_instruction => 'Mac에서 `agy`를 한 번 실행해 로그인하세요';

  @override
  String get gemini_install_instruction => 'Mac에 Antigravity CLI를 설치하세요';

  @override
  String get gemini_default_model => '기본 모델';

  @override
  String get gemini_agy_default => 'Antigravity 자체 기본값';

  @override
  String get gemini_idle_timeout => '유휴 세션 닫기';

  @override
  String gemini_minutes(int minutes) {
    return '$minutes분';
  }

  @override
  String get gemini_api => 'Gemini API';

  @override
  String get gemini_api_switch => 'Gemini API 사용';

  @override
  String get gemini_paid_per_call => '호출마다 Google 개발자 크레딧에서 결제됩니다.';

  @override
  String get gemini_estimate_note =>
      '여기 표시된 비용은 Hermes의 추정치이며 Google 청구액이 아닙니다.';

  @override
  String get gemini_key_ref_label => '1Password 참조';

  @override
  String get gemini_key_ref_hint => 'op://vault/item/field';

  @override
  String get gemini_key_ref_helper => 'Hermes는 1Password에서 키를 읽고 메모리에만 보관합니다.';

  @override
  String get gemini_key_ref_needed => '먼저 키의 1Password 참조를 입력하세요';

  @override
  String get gemini_key_ref_invalid => '참조는 op://로 시작합니다. 키 자체는 받지 않습니다.';

  @override
  String get gemini_key_test => '테스트';

  @override
  String get gemini_key_works => '키가 작동합니다';

  @override
  String get gemini_key_refused => '1Password의 Gemini API 키가 거부되었습니다';

  @override
  String get gemini_key_unreachable => '1Password Connect에 연결할 수 없습니다';

  @override
  String get gemini_use_for => 'Gemini API 사용 대상';

  @override
  String get gemini_use_chats => '채팅';

  @override
  String get gemini_use_chats_detail => 'Gemini API 모델로 설정한 채팅';

  @override
  String get gemini_use_delegation => '위임된 작업';

  @override
  String get gemini_use_delegation_detail => 'Gemini API 모델로 실행하도록 요청된 스레드와 워커';

  @override
  String get gemini_use_background => '백그라운드 작업';

  @override
  String get gemini_use_background_detail => '제목, 요약, 압축 및 기타 보조 호출';

  @override
  String get gemini_budget => '월 예산(USD)';

  @override
  String get gemini_budget_note => '입력한 Google 개발자 크레딧 기준이며 확인되지 않았습니다';

  @override
  String gemini_budget_spent(String spent, String budget) {
    return '이번 달 $budget 중 $spent(추정)';
  }

  @override
  String gemini_budget_semantics(String spent, String budget) {
    return 'Gemini API 예산, 이번 달 $budget 중 $spent 사용(추정)';
  }

  @override
  String get gemini_budget_reached => '예산 도달';

  @override
  String gemini_budget_warning(int percent) {
    return '이번 달 예산의 $percent% 사용';
  }

  @override
  String gemini_tokens_this_month(int tokens, int calls) {
    return '이번 달 토큰 $tokens개 · 호출 $calls회';
  }

  @override
  String get gemini_at_limit => '한도 도달 시';

  @override
  String get gemini_at_limit_stop => '중지';

  @override
  String get gemini_at_limit_fallback => '대체';

  @override
  String gemini_fallback_model(String model, String provider) {
    return '대체하면 채팅이 $model($provider)로 바뀝니다';
  }

  @override
  String get route_reason_turn_on_gemini => '설정에서 Gemini API를 켜세요';

  @override
  String get route_reason_link_key => '설정에서 Gemini API 키의 1Password 참조를 연결하세요';

  @override
  String get route_reason_not_listed => 'Gemini API에 이 모델이 없습니다';

  @override
  String get route_reason_not_signed_in =>
      'Antigravity에 로그인되어 있지 않습니다. Mac에서 `agy`를 한 번 실행해 로그인하세요.';

  @override
  String model_sheet_budget_line(String spent, String budget) {
    return '이번 달 $budget 중 $spent';
  }

  @override
  String get route_error_change_model => '모델 변경';

  @override
  String get vega_lite_open_live_hint => '범위를 선택하고 필터링할 수 있는 라이브 차트를 엽니다';

  @override
  String scope_decision_receipt_bound(String project) {
    return '$project에 연결됨';
  }

  @override
  String scope_decision_receipt_switched(String project) {
    return '$project(으)로 전환됨';
  }

  @override
  String get scope_decision_receipt_allowed_once => '한 번 허용됨';

  @override
  String get scope_decision_receipt_denied => '거부됨';

  @override
  String chat_title_binding(String name) {
    return '$name에 연결 중';
  }

  @override
  String get scope_decision_title_project => '프로젝트 접근 요청';

  @override
  String get scope_decision_title_cross_project => '프로젝트 간 접근 요청';

  @override
  String get scope_decision_label_current_scope => '현재 범위';

  @override
  String get scope_decision_label_destination => '대상 프로젝트';

  @override
  String get scope_decision_label_actor => '요청자';

  @override
  String get scope_decision_label_worker_goal => '워커 목표';

  @override
  String get scope_decision_label_operation => '작업';

  @override
  String get scope_decision_label_target => '대상 경로';

  @override
  String get scope_decision_action_allow_once => '한 번 허용';

  @override
  String get scope_decision_action_switch => '프로젝트 전환';

  @override
  String get scope_decision_action_bind => '프로젝트 연결';

  @override
  String get scope_decision_action_deny => '거부';

  @override
  String get scope_decision_scope_current_project => '현재 프로젝트';

  @override
  String get scope_decision_scope_quick_chat => '빠른 채팅(미할당)';

  @override
  String get scope_decision_scope_unassigned => '미할당';

  @override
  String get scope_decision_actor_main => '메인 채팅 에이전트';

  @override
  String scope_decision_actor_worker(String id) {
    return '워커($id)';
  }

  @override
  String get scope_decision_actor_worker_unnamed => '워커';

  @override
  String get mcp_app_open_on_mac => 'Mac에서 열기';

  @override
  String get mcp_app_open_on_mac_sent => 'Mac으로 보냈습니다.';

  @override
  String get mcp_app_open_on_mac_detached => 'Mac 연결이 끊겼습니다. 결과는 여기에 남아 있습니다.';

  @override
  String get mcp_app_open_on_mac_failed => 'Mac에서 열 수 없습니다.';

  @override
  String mcp_app_view_off(String server) {
    return '이 휴대전화에서 $server의 MCP 앱이 꺼져 있습니다.';
  }

  @override
  String get mcp_app_view_failed => '인터페이스를 표시할 수 없습니다.';

  @override
  String get mcp_app_view_replaced => '다른 앱 보기를 열어 이 보기를 닫았습니다.';

  @override
  String get mcp_apps_setting_title => '이 휴대전화의 MCP 앱';

  @override
  String get mcp_apps_setting_off => '모든 서버에서 꺼짐';

  @override
  String mcp_apps_setting_on(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '서버 $count개에서 켜짐',
    );
    return '$_temp0';
  }

  @override
  String get mcp_apps_risk =>
      'MCP 앱은 서버 자체 코드를 이 휴대전화에서 실행합니다. 이 휴대전화의 WebView는 빈 프레임의 WebRTC와 preconnect를 차단할 수 없으므로, 앱은 선언한 네트워크 정책과 관계없이 표시하는 내용을 어느 호스트로든 보낼 수 있습니다.';

  @override
  String mcp_apps_confirm_title(String server) {
    return '$server의 MCP 앱을 켤까요?';
  }

  @override
  String mcp_apps_confirm_scope(String server) {
    return '$server에만 다음 연결부터 적용됩니다. 여기에서 언제든지 끌 수 있습니다.';
  }

  @override
  String get mcp_apps_confirm_action => '켜기';

  @override
  String get mcp_apps_servers => '서버';

  @override
  String get mcp_apps_no_servers => '이 게이트웨이에는 MCP 서버가 없습니다.';

  @override
  String get mcp_apps_load_failed =>
      '게이트웨이의 MCP 서버를 읽을 수 없습니다. 켠 서버는 계속 표시됩니다.';

  @override
  String get keys_title => '키';

  @override
  String get keys_setting_summary => '플러그인과 제공업체의 키와 로그인';

  @override
  String get keys_intro =>
      '플러그인이 사용하는 키와 로그인입니다. Hermes는 1Password에 보관하며 다시 표시하지 않습니다.';

  @override
  String get keys_group_attention => '확인 필요';

  @override
  String get keys_group_plugins => '플러그인 및 MCP 서버';

  @override
  String get keys_group_providers => '모델 및 음성 제공업체';

  @override
  String get keys_working => '작동 중';

  @override
  String keys_ends_in(String last4) {
    return '끝자리 $last4';
  }

  @override
  String get keys_signed_in => '로그인됨 · 자동 갱신';

  @override
  String get keys_set_untested => '설정됨 · 아직 사용 안 함';

  @override
  String get keys_set_in_dotenv => '.env에 설정됨';

  @override
  String get keys_no_key => '키 없음';

  @override
  String get keys_needs_sign_in => '로그인 필요';

  @override
  String get keys_rejected => '키가 거부됨';

  @override
  String keys_rejected_code(String code) {
    return '키가 거부됨 ($code)';
  }

  @override
  String get keys_sign_in_failed => '로그인 실패';

  @override
  String get keys_status_unknown => '상태 알 수 없음';

  @override
  String get keys_fix => '수정';

  @override
  String get keys_add => '추가';

  @override
  String get keys_sign_in => '로그인';

  @override
  String get keys_stored_in_1password => '1Password에 저장됨';

  @override
  String keys_stored_in_vault(String vault) {
    return '1Password에 저장됨 · $vault 보관함';
  }

  @override
  String get keys_empty => '키가 필요한 플러그인, 서버, 제공업체가 없습니다.';

  @override
  String get keys_load_failed => '게이트웨이의 키를 읽을 수 없습니다';

  @override
  String get keys_unsupported =>
      '이 Hermes는 아직 키를 표시하지 않습니다. 여기서 관리하려면 게이트웨이를 업데이트하세요.';

  @override
  String get keys_owner_mcp => 'MCP 서버';

  @override
  String get keys_owner_plugin => '플러그인';

  @override
  String get keys_owner_provider => '제공업체';

  @override
  String get keys_section_key => '키';

  @override
  String get keys_hidden_for_good => '다시 표시되지 않습니다. 바꾸려면 교체하세요.';

  @override
  String get keys_masked_unknown => '•••• •••• ••••';

  @override
  String keys_added_on(String date) {
    return '$date에 추가됨';
  }

  @override
  String keys_added_from(String device) {
    return '$device에서';
  }

  @override
  String keys_item_named(String title) {
    return '1Password 항목 “$title”';
  }

  @override
  String get keys_in_1password => '1Password에 있음';

  @override
  String keys_vault(String vault) {
    return '$vault 보관함';
  }

  @override
  String get keys_dotenv_detail => '게이트웨이의 .env 파일에 있으며 아직 1Password에는 없습니다.';

  @override
  String get keys_replace => '키 교체';

  @override
  String get keys_add_key => '키 추가';

  @override
  String get keys_test_now => '지금 테스트';

  @override
  String get keys_testing => '테스트 중…';

  @override
  String get keys_remove => '키 제거';

  @override
  String keys_remove_title(String name) {
    return '$name 키를 제거할까요?';
  }

  @override
  String keys_remove_body(String owner) {
    return '$owner이(가) 즉시 사용을 중단합니다. 1Password 항목은 유지되므로 나중에 키를 복원할 수 있습니다.';
  }

  @override
  String get keys_remove_confirm => '제거';

  @override
  String get keys_action_failed => '게이트웨이에 연결할 수 없습니다. 다시 시도하세요.';

  @override
  String keys_last_used(String when) {
    return '마지막 사용: $when.';
  }

  @override
  String keys_last_checked_at(String time) {
    return '마지막 확인 $time.';
  }

  @override
  String keys_tool_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 $count개',
    );
    return '$_temp0';
  }

  @override
  String keys_sheet_replace_title(String name) {
    return '$name 키 바꾸기';
  }

  @override
  String keys_sheet_add_title(String name) {
    return '$name 키 추가';
  }

  @override
  String keys_sheet_body(String owner) {
    return '$owner의 새 키를 붙여 넣으세요. 키는 Hermes로 바로 전달되며 다시 표시되지 않습니다.';
  }

  @override
  String get keys_sheet_field_label => '새 키';

  @override
  String get keys_sheet_field_hint => '키 붙여 넣기';

  @override
  String get keys_sheet_paste => '붙여넣기';

  @override
  String get keys_sheet_nothing_pasted => '아직 붙여 넣은 내용이 없습니다';

  @override
  String keys_sheet_pasted_ends_in(String last4) {
    return '붙여 넣음 · 끝자리 $last4';
  }

  @override
  String get keys_confirm_title => '본인 확인';

  @override
  String get keys_confirm_body => '키를 저장하면 Hermes가 접근할 수 있는 범위가 바뀝니다.';

  @override
  String get keys_confirm_touch => '센서를 터치하세요';

  @override
  String get keys_confirm_reason => 'Hermes 키를 변경하려면 확인하세요';

  @override
  String get keys_confirm_unavailable =>
      '키를 변경하려면 이 휴대전화에 지문 또는 얼굴 인식 잠금 해제를 설정하세요.';

  @override
  String keys_sheet_saving(String owner) {
    return '1Password에 저장하고 $owner(으)로 테스트하는 중…';
  }

  @override
  String get keys_sheet_saved => '키를 저장했습니다';

  @override
  String keys_sheet_accepted(String owner, String last4) {
    return '$owner이(가) 키를 수락했습니다. 이제 끝자리는 $last4입니다.';
  }

  @override
  String keys_sheet_untested(String owner, String last4) {
    return '저장했습니다. 이제 끝자리는 $last4입니다. 다음에 $owner을(를) 사용할 때 Hermes가 확인합니다.';
  }

  @override
  String keys_sheet_revoke_old(String owner) {
    return '이전 키는 Hermes에서 삭제되었습니다. $owner에서도 폐기하세요.';
  }

  @override
  String keys_sheet_rejected_title(String owner) {
    return '$owner이(가) 새 키를 거부했습니다';
  }

  @override
  String keys_sheet_rejected_restore(String last4) {
    return '끝자리 $last4 키가 저장되었지만 작동하지 않습니다. 이전 키를 복원하거나 다른 키를 사용해 보세요.';
  }

  @override
  String keys_sheet_rejected_body(String last4) {
    return '끝자리 $last4 키가 저장되었지만 작동하지 않습니다. 다른 키를 사용해 보세요.';
  }

  @override
  String get keys_sheet_restore => '이전 키 복원';

  @override
  String get keys_sheet_try_another => '다른 키 사용';

  @override
  String get keys_sheet_restoring => '이전 키를 복원하는 중…';

  @override
  String get keys_sheet_restored => '이전 키를 복원했습니다';

  @override
  String keys_sheet_restored_body(String last4) {
    return '끝자리가 다시 $last4입니다.';
  }

  @override
  String get keys_done => '완료';

  @override
  String get keys_error_nonce => '확인이 만료되었습니다. 다시 저장하세요.';

  @override
  String get keys_error_write_failed => '1Password에 저장하지 못했습니다. 변경된 것은 없습니다.';

  @override
  String get keys_error_move_failed =>
      '키를 1Password에 저장하지 못했습니다. 변경된 것은 없으며 키는 .env에 그대로 있습니다.';

  @override
  String get keys_error_not_hermes =>
      '이 1Password 항목은 Hermes가 만든 것이 아니므로 변경하지 않습니다.';

  @override
  String get keys_error_nothing_to_restore => '더 이상 복원할 이전 키가 없습니다.';

  @override
  String get keys_error_unsupported =>
      '이 Hermes는 아직 키를 변경할 수 없습니다. 여기서 키를 변경하려면 게이트웨이를 업데이트하세요.';

  @override
  String get keys_sign_in_unavailable => '이 게이트웨이에서는 아직 로그인을 사용할 수 없습니다.';

  @override
  String get keys_sign_in_started => '게이트웨이에서 로그인을 시작했습니다.';

  @override
  String get keys_sign_in_in_browser => '브라우저에서 로그인을 완료하세요.';

  @override
  String get keys_move => '1Password로 이동';

  @override
  String keys_move_detail(String owner) {
    return 'Hermes가 키를 복사하고 $owner이(가) 계속 작동하는지 확인한 뒤 .env에서 삭제합니다.';
  }

  @override
  String get keys_moving => '이동하는 중…';

  @override
  String get keys_moved => '1Password로 이동했습니다';

  @override
  String get keys_move_undone => '이동을 되돌렸습니다';

  @override
  String keys_move_undone_body(String owner) {
    return '$owner 확인에 실패하여 키는 .env에 그대로 남습니다.';
  }
}
