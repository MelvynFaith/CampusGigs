import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/network/dio_client.dart';
import 'core/network/session_tokens.dart';
import 'core/network/sse_client.dart';
import 'core/router/app_router.dart' as app_router;
import 'core/storage/local_caches.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/usecases/get_saved_user_usecase.dart';
import 'features/auth/application/usecases/login_usecase.dart';
import 'features/auth/application/usecases/logout_usecase.dart';
import 'features/auth/application/usecases/refresh_user_usecase.dart';
import 'features/auth/application/usecases/register_usecase.dart';
import 'features/auth/data/datasources/auth_local_datasource.dart';
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/bid/application/usecases/shortlist_bid_usecase.dart';
import 'features/bid/application/usecases/submit_bid_usecase.dart';
import 'features/bid/data/datasources/bid_remote_datasource.dart';
import 'features/bid/data/repositories/bid_repository_impl.dart';
import 'features/bid/domain/repositories/bid_repository.dart';
import 'features/bid/presentation/bloc/bid_bloc.dart';
import 'features/contract/application/usecases/accept_delivery_usecase.dart';
import 'features/contract/application/usecases/accept_milestone_usecase.dart';
import 'features/contract/application/usecases/get_contract_usecase.dart';
import 'features/contract/application/usecases/mark_delivered_usecase.dart';
import 'features/contract/application/usecases/request_revision_usecase.dart';
import 'features/contract/data/datasources/contract_local_datasource.dart';
import 'features/contract/data/datasources/contract_remote_datasource.dart';
import 'features/contract/data/repositories/contract_repository_impl.dart';
import 'features/contract/domain/repositories/contract_repository.dart';
import 'features/contract/presentation/bloc/contract_bloc.dart';
import 'features/chat/application/usecases/get_chat_messages_usecase.dart';
import 'features/chat/application/usecases/get_chat_unread_count_usecase.dart';
import 'features/chat/application/usecases/mark_chat_read_usecase.dart';
import 'features/chat/application/usecases/send_chat_message_usecase.dart';
import 'features/chat/data/datasources/chat_local_datasource.dart';
import 'features/chat/data/datasources/chat_remote_datasource.dart';
import 'features/chat/data/repositories/chat_repository_impl.dart';
import 'features/chat/domain/repositories/chat_repository.dart';
import 'features/chat/presentation/bloc/chat_bloc.dart';
import 'features/notification/application/usecases/get_notification_unread_count_usecase.dart';
import 'features/notification/application/usecases/get_notifications_usecase.dart';
import 'features/notification/application/usecases/mark_all_notifications_read_usecase.dart';
import 'features/notification/application/usecases/mark_notification_read_usecase.dart';
import 'features/notification/data/datasources/notification_remote_datasource.dart';
import 'features/notification/data/repositories/notification_repository_impl.dart';
import 'features/notification/domain/repositories/notification_repository.dart';
import 'features/notification/presentation/bloc/notification_bloc.dart';
import 'features/notification/presentation/bloc/notification_event.dart';
import 'features/dispute/application/usecases/assign_dispute_usecase.dart';
import 'features/dispute/application/usecases/deliberate_dispute_usecase.dart';
import 'features/dispute/application/usecases/get_dispute_usecase.dart';
import 'features/dispute/application/usecases/open_evidence_window_usecase.dart';
import 'features/dispute/application/usecases/raise_dispute_usecase.dart';
import 'features/dispute/application/usecases/resolve_dispute_usecase.dart';
import 'features/dispute/application/usecases/submit_evidence_usecase.dart';
import 'features/dispute/application/usecases/withdraw_dispute_usecase.dart';
import 'features/contract/application/usecases/deliver_milestone_usecase.dart';
import 'features/dispute/data/datasources/dispute_remote_datasource.dart';
import 'features/dispute/data/repositories/dispute_repository_impl.dart';
import 'features/dispute/domain/repositories/dispute_repository.dart';
import 'features/dispute/presentation/bloc/admin_bloc.dart';
import 'features/dispute/presentation/bloc/dispute_bloc.dart';
import 'features/profile/data/datasources/profile_remote_datasource.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/application/usecases/report_user_usecase.dart';
import 'features/profile/data/repositories/wallet_repository_impl.dart';
import 'features/profile/domain/repositories/profile_repository.dart';
import 'features/profile/domain/repositories/wallet_repository.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';
import 'features/task/application/usecases/cancel_task_usecase.dart';
import 'features/task/application/usecases/create_task_usecase.dart';
import 'features/task/application/usecases/get_open_tasks_usecase.dart';
import 'features/task/application/usecases/get_task_detail_usecase.dart';
import 'features/task/application/usecases/select_bid_usecase.dart';
import 'features/task/data/datasources/task_local_datasource.dart';
import 'features/task/data/datasources/task_remote_datasource.dart';
import 'features/task/data/repositories/task_repository_impl.dart';
import 'features/task/domain/repositories/task_repository.dart';
import 'features/task/presentation/bloc/task_bloc.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  setupDi();
  GetIt.I<AuthBloc>().add(const AuthRestoreRequested());
  runApp(const CampusGigsApp());
}

void setupDi() {
  if (!GetIt.I.isRegistered<DioClient>()) {
    GetIt.I.registerLazySingleton<DioClient>(
      () => DioClient(GetIt.I<SessionTokens>()),
    );
  }
  if (!GetIt.I.isRegistered<SseClient>()) {
    // One connection per bloc, so screens never close each other's stream.
    GetIt.I.registerFactory<SseClient>(
      () => SseClient(GetIt.I<DioClient>().dio),
    );
  }
  if (!GetIt.I.isRegistered<FlutterSecureStorage>()) {
    GetIt.I.registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage(),
    );
  }
  if (!GetIt.I.isRegistered<SessionTokens>()) {
    GetIt.I.registerLazySingleton<SessionTokens>(
      () => SessionTokens(storage: GetIt.I<FlutterSecureStorage>()),
    );
  }
  if (!GetIt.I.isRegistered<AuthRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<AuthLocalDataSource>()) {
    GetIt.I.registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(
        tokens: GetIt.I<SessionTokens>(),
        clearCaches: clearLocalCaches,
      ),
    );
  }
  if (!GetIt.I.isRegistered<AuthRepository>()) {
    GetIt.I.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: GetIt.I<AuthRemoteDataSource>(),
        localDataSource: GetIt.I<AuthLocalDataSource>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<LoginUseCase>()) {
    GetIt.I.registerFactory<LoginUseCase>(
      () => LoginUseCase(GetIt.I<AuthRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<RegisterUseCase>()) {
    GetIt.I.registerFactory<RegisterUseCase>(
      () => RegisterUseCase(GetIt.I<AuthRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<AuthBloc>()) {
    GetIt.I.registerLazySingleton<AuthBloc>(
      () => AuthBloc(
        loginUseCase: GetIt.I<LoginUseCase>(),
        registerUseCase: GetIt.I<RegisterUseCase>(),
        getSavedUserUseCase: GetSavedUserUseCase(GetIt.I<AuthRepository>()),
        refreshUserUseCase: RefreshUserUseCase(GetIt.I<AuthRepository>()),
        logoutUseCase: LogoutUseCase(GetIt.I<AuthRepository>()),
        tokens: GetIt.I<SessionTokens>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<TaskRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<TaskRemoteDataSource>(
      () => TaskRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<TaskLocalDataSource>()) {
    GetIt.I.registerLazySingleton<TaskLocalDataSource>(
      TaskLocalDataSourceImpl.new,
    );
  }
  if (!GetIt.I.isRegistered<TaskRepository>()) {
    GetIt.I.registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(
        remoteDataSource: GetIt.I<TaskRemoteDataSource>(),
        localDataSource: GetIt.I<TaskLocalDataSource>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<GetOpenTasksUseCase>()) {
    GetIt.I.registerFactory<GetOpenTasksUseCase>(
      () => GetOpenTasksUseCase(GetIt.I<TaskRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<GetTaskDetailUseCase>()) {
    GetIt.I.registerFactory<GetTaskDetailUseCase>(
      () => GetTaskDetailUseCase(GetIt.I<TaskRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<CreateTaskUseCase>()) {
    GetIt.I.registerFactory<CreateTaskUseCase>(
      () => CreateTaskUseCase(GetIt.I<TaskRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<CancelTaskUseCase>()) {
    GetIt.I.registerFactory<CancelTaskUseCase>(
      () => CancelTaskUseCase(GetIt.I<TaskRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<SelectBidUseCase>()) {
    GetIt.I.registerFactory<SelectBidUseCase>(
      () => SelectBidUseCase(GetIt.I<TaskRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<TaskBloc>()) {
    GetIt.I.registerFactory<TaskBloc>(
      () => TaskBloc(
        getOpenTasksUseCase: GetIt.I<GetOpenTasksUseCase>(),
        getTaskDetailUseCase: GetIt.I<GetTaskDetailUseCase>(),
        createTaskUseCase: GetIt.I<CreateTaskUseCase>(),
        sseClient: GetIt.I<SseClient>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<BidRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<BidRemoteDataSource>(
      () => BidRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<BidRepository>()) {
    GetIt.I.registerLazySingleton<BidRepository>(
      () => BidRepositoryImpl(GetIt.I<BidRemoteDataSource>()),
    );
  }
  if (!GetIt.I.isRegistered<SubmitBidUseCase>()) {
    GetIt.I.registerFactory<SubmitBidUseCase>(
      () => SubmitBidUseCase(GetIt.I<BidRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<ShortlistBidUseCase>()) {
    GetIt.I.registerFactory<ShortlistBidUseCase>(
      () => ShortlistBidUseCase(GetIt.I<BidRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<BidBloc>()) {
    GetIt.I.registerFactory<BidBloc>(
      () => BidBloc(
        submitBidUseCase: GetIt.I<SubmitBidUseCase>(),
        shortlistBidUseCase: GetIt.I<ShortlistBidUseCase>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<ContractRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<ContractRemoteDataSource>(
      () => ContractRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<ContractLocalDataSource>()) {
    GetIt.I.registerLazySingleton<ContractLocalDataSource>(
      ContractLocalDataSourceImpl.new,
    );
  }
  if (!GetIt.I.isRegistered<ContractRepository>()) {
    GetIt.I.registerLazySingleton<ContractRepository>(
      () => ContractRepositoryImpl(
        remoteDataSource: GetIt.I<ContractRemoteDataSource>(),
        localDataSource: GetIt.I<ContractLocalDataSource>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<GetContractUseCase>()) {
    GetIt.I.registerFactory<GetContractUseCase>(
      () => GetContractUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<MarkDeliveredUseCase>()) {
    GetIt.I.registerFactory<MarkDeliveredUseCase>(
      () => MarkDeliveredUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<AcceptDeliveryUseCase>()) {
    GetIt.I.registerFactory<AcceptDeliveryUseCase>(
      () => AcceptDeliveryUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<RequestRevisionUseCase>()) {
    GetIt.I.registerFactory<RequestRevisionUseCase>(
      () => RequestRevisionUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<AcceptMilestoneUseCase>()) {
    GetIt.I.registerFactory<AcceptMilestoneUseCase>(
      () => AcceptMilestoneUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<DeliverMilestoneUseCase>()) {
    GetIt.I.registerFactory<DeliverMilestoneUseCase>(
      () => DeliverMilestoneUseCase(GetIt.I<ContractRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<ContractBloc>()) {
    GetIt.I.registerFactory<ContractBloc>(
      () => ContractBloc(
        getContractUseCase: GetIt.I<GetContractUseCase>(),
        markDeliveredUseCase: GetIt.I<MarkDeliveredUseCase>(),
        acceptDeliveryUseCase: GetIt.I<AcceptDeliveryUseCase>(),
        requestRevisionUseCase: GetIt.I<RequestRevisionUseCase>(),
        acceptMilestoneUseCase: GetIt.I<AcceptMilestoneUseCase>(),
        deliverMilestoneUseCase: GetIt.I<DeliverMilestoneUseCase>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<ChatRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<ChatRemoteDataSource>(
      () => ChatRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<ChatLocalDataSource>()) {
    GetIt.I.registerLazySingleton<ChatLocalDataSource>(
      ChatLocalDataSourceImpl.new,
    );
  }
  if (!GetIt.I.isRegistered<ChatRepository>()) {
    GetIt.I.registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(
        remoteDataSource: GetIt.I<ChatRemoteDataSource>(),
        localDataSource: GetIt.I<ChatLocalDataSource>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<GetChatMessagesUseCase>()) {
    GetIt.I.registerFactory<GetChatMessagesUseCase>(
      () => GetChatMessagesUseCase(GetIt.I<ChatRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<SendChatMessageUseCase>()) {
    GetIt.I.registerFactory<SendChatMessageUseCase>(
      () => SendChatMessageUseCase(GetIt.I<ChatRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<MarkChatReadUseCase>()) {
    GetIt.I.registerFactory<MarkChatReadUseCase>(
      () => MarkChatReadUseCase(GetIt.I<ChatRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<GetChatUnreadCountUseCase>()) {
    GetIt.I.registerFactory<GetChatUnreadCountUseCase>(
      () => GetChatUnreadCountUseCase(GetIt.I<ChatRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<ChatBloc>()) {
    GetIt.I.registerFactory<ChatBloc>(
      () => ChatBloc(
        getMessagesUseCase: GetIt.I<GetChatMessagesUseCase>(),
        sendMessageUseCase: GetIt.I<SendChatMessageUseCase>(),
        markReadUseCase: GetIt.I<MarkChatReadUseCase>(),
        sseClient: GetIt.I<SseClient>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<NotificationRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<NotificationRemoteDataSource>(
      () => NotificationRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<NotificationRepository>()) {
    GetIt.I.registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(
        remoteDataSource: GetIt.I<NotificationRemoteDataSource>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<GetNotificationsUseCase>()) {
    GetIt.I.registerFactory<GetNotificationsUseCase>(
      () => GetNotificationsUseCase(GetIt.I<NotificationRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<GetNotificationUnreadCountUseCase>()) {
    GetIt.I.registerFactory<GetNotificationUnreadCountUseCase>(
      () => GetNotificationUnreadCountUseCase(GetIt.I<NotificationRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<MarkNotificationReadUseCase>()) {
    GetIt.I.registerFactory<MarkNotificationReadUseCase>(
      () => MarkNotificationReadUseCase(GetIt.I<NotificationRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<MarkAllNotificationsReadUseCase>()) {
    GetIt.I.registerFactory<MarkAllNotificationsReadUseCase>(
      () => MarkAllNotificationsReadUseCase(GetIt.I<NotificationRepository>()),
    );
  }
  // Singleton so the dashboard bell badge and the notification page share one
  // live SSE-backed instance.
  if (!GetIt.I.isRegistered<NotificationBloc>()) {
    GetIt.I.registerLazySingleton<NotificationBloc>(
      () => NotificationBloc(
        getNotificationsUseCase: GetIt.I<GetNotificationsUseCase>(),
        getUnreadCountUseCase: GetIt.I<GetNotificationUnreadCountUseCase>(),
        markReadUseCase: GetIt.I<MarkNotificationReadUseCase>(),
        markAllReadUseCase: GetIt.I<MarkAllNotificationsReadUseCase>(),
        sseClient: GetIt.I<SseClient>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<DisputeRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<DisputeRemoteDataSource>(
      () => DisputeRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<DisputeRepository>()) {
    GetIt.I.registerLazySingleton<DisputeRepository>(
      () => DisputeRepositoryImpl(GetIt.I<DisputeRemoteDataSource>()),
    );
  }
  if (!GetIt.I.isRegistered<GetDisputeUseCase>()) {
    GetIt.I.registerFactory<GetDisputeUseCase>(
      () => GetDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<RaiseDisputeUseCase>()) {
    GetIt.I.registerFactory<RaiseDisputeUseCase>(
      () => RaiseDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<SubmitEvidenceUseCase>()) {
    GetIt.I.registerFactory<SubmitEvidenceUseCase>(
      () => SubmitEvidenceUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<WithdrawDisputeUseCase>()) {
    GetIt.I.registerFactory<WithdrawDisputeUseCase>(
      () => WithdrawDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<AssignDisputeUseCase>()) {
    GetIt.I.registerFactory<AssignDisputeUseCase>(
      () => AssignDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<OpenEvidenceWindowUseCase>()) {
    GetIt.I.registerFactory<OpenEvidenceWindowUseCase>(
      () => OpenEvidenceWindowUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<DeliberateDisputeUseCase>()) {
    GetIt.I.registerFactory<DeliberateDisputeUseCase>(
      () => DeliberateDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<ResolveDisputeUseCase>()) {
    GetIt.I.registerFactory<ResolveDisputeUseCase>(
      () => ResolveDisputeUseCase(GetIt.I<DisputeRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<DisputeBloc>()) {
    GetIt.I.registerFactory<DisputeBloc>(
      () => DisputeBloc(
        getDisputeUseCase: GetIt.I<GetDisputeUseCase>(),
        raiseDisputeUseCase: GetIt.I<RaiseDisputeUseCase>(),
        submitEvidenceUseCase: GetIt.I<SubmitEvidenceUseCase>(),
        withdrawDisputeUseCase: GetIt.I<WithdrawDisputeUseCase>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<AdminBloc>()) {
    GetIt.I.registerFactory<AdminBloc>(
      () => AdminBloc(
        getDisputeUseCase: GetIt.I<GetDisputeUseCase>(),
        assignDisputeUseCase: GetIt.I<AssignDisputeUseCase>(),
        openEvidenceWindowUseCase: GetIt.I<OpenEvidenceWindowUseCase>(),
        deliberateDisputeUseCase: GetIt.I<DeliberateDisputeUseCase>(),
        resolveDisputeUseCase: GetIt.I<ResolveDisputeUseCase>(),
      ),
    );
  }
  if (!GetIt.I.isRegistered<ProfileRemoteDataSource>()) {
    GetIt.I.registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(GetIt.I<DioClient>()),
    );
  }
  if (!GetIt.I.isRegistered<ProfileRepository>()) {
    GetIt.I.registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(GetIt.I<ProfileRemoteDataSource>()),
    );
  }
  if (!GetIt.I.isRegistered<WalletRepository>()) {
    GetIt.I.registerLazySingleton<WalletRepository>(
      () => WalletRepositoryImpl(GetIt.I<ProfileRemoteDataSource>()),
    );
  }
  if (!GetIt.I.isRegistered<ReportUserUseCase>()) {
    GetIt.I.registerFactory<ReportUserUseCase>(
      () => ReportUserUseCase(GetIt.I<ProfileRepository>()),
    );
  }
  if (!GetIt.I.isRegistered<ProfileBloc>()) {
    GetIt.I.registerFactory<ProfileBloc>(
      () => ProfileBloc(
        profileRepository: GetIt.I<ProfileRepository>(),
        walletRepository: GetIt.I<WalletRepository>(),
        reportUserUseCase: GetIt.I<ReportUserUseCase>(),
      ),
    );
  }
}

class CampusGigsApp extends StatefulWidget {
  const CampusGigsApp({super.key});

  @override
  State<CampusGigsApp> createState() => _CampusGigsAppState();
}

class _CampusGigsAppState extends State<CampusGigsApp> {
  final AuthBloc _authBloc = GetIt.I<AuthBloc>();
  late final GoRouter _router = app_router.AppRouter.create(_authBloc);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: _authBloc,
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (_, current) => current is AuthUnauthenticated,
        listener: (_, __) =>
            GetIt.I<NotificationBloc>().add(const NotificationStopped()),
        child: MaterialApp.router(
          title: AppConstants.appName,
          theme: AppTheme.light,
          routerConfig: _router,
        ),
      ),
    );
  }
}
