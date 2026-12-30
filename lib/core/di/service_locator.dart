import 'package:get_it/get_it.dart';

import '../security/biometric_service.dart';
import '../state/app_settings_cubit.dart';
import '../../features/profile/data/services/account_security_service.dart';
import '../../features/auth/data/services/biometric_login_service.dart';

import '../../features/upload/data/repositories/upload_repository_impl.dart';
import '../../features/upload/data/services/document_parser_service.dart';
import '../../features/upload/data/services/file_picker_service.dart';
import '../../features/upload/data/services/quiz_storage_service.dart';
import '../../features/upload/data/services/upload_ai_service.dart';
import '../../features/upload/data/services/material_storage_service.dart';
import '../../features/upload/data/services/quiz_material_persistence_service.dart';
import '../../features/upload/domain/repositories/upload_repository.dart';
import '../../features/upload/domain/usecases/generate_quiz_usecase.dart';
import '../../features/upload/domain/usecases/load_library_materials_usecase.dart';
import '../../features/upload/domain/usecases/pick_and_parse_document_usecase.dart';
import '../../features/upload/domain/usecases/process_dropped_file_usecase.dart';
import '../../features/upload/domain/usecases/suggest_document_metadata_usecase.dart';
import '../../features/upload/presentation/BLoC/upload_bloc.dart';
import '../../features/library/data/repositories/library_repository_impl.dart';
import '../../features/library/domain/repositories/library_repository.dart';
import '../../features/library/domain/usecases/delete_material_usecase.dart';
import '../../features/library/domain/usecases/get_all_materials_usecase.dart';
import '../../features/library/domain/usecases/rename_material_usecase.dart';
import '../../features/library/domain/usecases/replace_material_usecase.dart';
import '../../features/library/presentation/bloc/library_bloc.dart';
import '../../features/home/bloc/home_bloc.dart';
import '../../features/home/repository/home_repository.dart';
import '../../features/profile/bloc/profile_bloc.dart';
import '../../features/profile/repository/profile_repository.dart';
import '../../features/quiz/data/repositories/quiz_repository_impl.dart';
import '../../features/quiz/data/services/quiz_ai_service.dart';
import '../../features/quiz/data/services/quiz_history_remote_service.dart';
import '../../features/quiz/data/services/quiz_local_database.dart';
import '../../features/quiz/domain/repositories/quiz_repository.dart';
import '../../features/auth/data/repositories/education_repository.dart';
import '../../features/auth/data/services/education_local_database.dart';
import '../../features/auth/data/services/education_remote_service.dart';
import '../../features/flashcard/data/repositories/flashcard_repository_impl.dart';
import '../../features/flashcard/data/services/flashcard_ai_service.dart';
import '../../features/flashcard/data/services/flashcard_remote_service.dart';
import '../../features/flashcard/domain/repositories/flashcard_repository.dart';
import '../../features/assistant/data/services/assistant_chat_history_service.dart';
import '../../features/assistant/data/services/assistant_chat_service.dart';
import '../../features/assistant/data/services/learning_path_service.dart';
import '../../features/assistant/data/services/performance_analytics_service.dart';
import '../../features/community/data/repositories/community_repository.dart';
import '../../features/community/presentation/bloc/community_bloc.dart';
import '../../features/arena/repository/arena_repository.dart';
import '../../features/arena/bloc/arena_bloc.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  // ---------------------------------------------------------------------------
 // Core - Settings & Security
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<AppSettingsCubit>()) {
    getIt.registerLazySingleton<AppSettingsCubit>(AppSettingsCubit.new);
  }
  if (!getIt.isRegistered<BiometricService>()) {
    getIt.registerLazySingleton<BiometricService>(BiometricService.new);
  }
  if (!getIt.isRegistered<AccountSecurityService>()) {
    getIt.registerLazySingleton<AccountSecurityService>(
      AccountSecurityService.new,
    );
  }
  if (!getIt.isRegistered<BiometricLoginService>()) {
    getIt.registerLazySingleton<BiometricLoginService>(
      BiometricLoginService.new,
    );
  }
  // ---------------------------------------------------------------------------
  // Upload Feature - Services
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<FilePickerService>()) {
    getIt.registerLazySingleton<FilePickerService>(FilePickerService.new);
  }
  if (!getIt.isRegistered<DocumentParserService>()) {
    getIt.registerLazySingleton<DocumentParserService>(
      DocumentParserService.new,
    );
  }
  if (!getIt.isRegistered<UploadAiService>()) {
    getIt.registerLazySingleton<UploadAiService>(UploadAiService.new);
  }
  if (!getIt.isRegistered<QuizStorageService>()) {
    getIt.registerLazySingleton<QuizStorageService>(
      () => QuizStorageService(
        educationRepository: getIt<EducationRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<MaterialStorageService>()) {
    getIt.registerLazySingleton<MaterialStorageService>(
      MaterialStorageService.new,
    );
  }
  if (!getIt.isRegistered<QuizMaterialPersistenceService>()) {
    getIt.registerLazySingleton<QuizMaterialPersistenceService>(
      QuizMaterialPersistenceService.new,
    );
  }

  // ---------------------------------------------------------------------------
  // Upload Feature - Repository
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<UploadRepository>()) {
    getIt.registerLazySingleton<UploadRepository>(
      () => UploadRepositoryImpl(
        filePickerService: getIt<FilePickerService>(),
        documentParserService: getIt<DocumentParserService>(),
        uploadAiService: getIt<UploadAiService>(),
        quizStorageService: getIt<QuizStorageService>(),
        materialPersistenceService: getIt<QuizMaterialPersistenceService>(),
        materialStorageService: getIt<MaterialStorageService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Upload Feature - Use Cases
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<PickAndParseDocumentUseCase>()) {
    getIt.registerLazySingleton<PickAndParseDocumentUseCase>(
      () => PickAndParseDocumentUseCase(getIt<UploadRepository>()),
    );
  }
  if (!getIt.isRegistered<ProcessDroppedFileUseCase>()) {
    getIt.registerLazySingleton<ProcessDroppedFileUseCase>(
      () => ProcessDroppedFileUseCase(getIt<UploadRepository>()),
    );
  }
  if (!getIt.isRegistered<SuggestDocumentMetadataUseCase>()) {
    getIt.registerLazySingleton<SuggestDocumentMetadataUseCase>(
      () => SuggestDocumentMetadataUseCase(getIt<UploadRepository>()),
    );
  }
  if (!getIt.isRegistered<GenerateQuizUseCase>()) {
    getIt.registerLazySingleton<GenerateQuizUseCase>(
      () => GenerateQuizUseCase(getIt<UploadRepository>()),
    );
  }
  if (!getIt.isRegistered<LoadLibraryMaterialsUseCase>()) {
    getIt.registerLazySingleton<LoadLibraryMaterialsUseCase>(
      () => LoadLibraryMaterialsUseCase(getIt<UploadRepository>()),
    );
  }

  // ---------------------------------------------------------------------------
  // Upload Feature - Presentation (BLoC)
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<UploadBloc>()) {
    getIt.registerFactory<UploadBloc>(
      () => UploadBloc(
        pickAndParseDocument: getIt<PickAndParseDocumentUseCase>(),
        processDroppedFile: getIt<ProcessDroppedFileUseCase>(),
        suggestDocumentMetadata: getIt<SuggestDocumentMetadataUseCase>(),
        generateQuiz: getIt<GenerateQuizUseCase>(),
        loadLibraryMaterials: getIt<LoadLibraryMaterialsUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Library Feature - Repository
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<LibraryRepository>()) {
    getIt.registerLazySingleton<LibraryRepository>(
      () => LibraryRepositoryImpl(
        getIt<QuizMaterialPersistenceService>(),
        getIt<MaterialStorageService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Library Feature - Use Cases
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<GetAllMaterialsUseCase>()) {
    getIt.registerLazySingleton<GetAllMaterialsUseCase>(
      () => GetAllMaterialsUseCase(getIt<LibraryRepository>()),
    );
  }
  if (!getIt.isRegistered<DeleteMaterialUseCase>()) {
    getIt.registerLazySingleton<DeleteMaterialUseCase>(
      () => DeleteMaterialUseCase(getIt<LibraryRepository>()),
    );
  }
  if (!getIt.isRegistered<RenameMaterialUseCase>()) {
    getIt.registerLazySingleton<RenameMaterialUseCase>(
      () => RenameMaterialUseCase(getIt<LibraryRepository>()),
    );
  }
  if (!getIt.isRegistered<ReplaceMaterialUseCase>()) {
    getIt.registerLazySingleton<ReplaceMaterialUseCase>(
      () => ReplaceMaterialUseCase(getIt<LibraryRepository>()),
    );
  }

  // ---------------------------------------------------------------------------
  // Library Feature - Presentation (BLoC)
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<LibraryBloc>()) {
    getIt.registerFactory<LibraryBloc>(
      () => LibraryBloc(
        getAllMaterials: getIt<GetAllMaterialsUseCase>(),
        deleteMaterial: getIt<DeleteMaterialUseCase>(),
        renameMaterial: getIt<RenameMaterialUseCase>(),
        replaceMaterial: getIt<ReplaceMaterialUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Quiz Feature - Services & Repository
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<QuizLocalDatabase>()) {
    getIt.registerLazySingleton<QuizLocalDatabase>(QuizLocalDatabase.new);
  }
  if (!getIt.isRegistered<QuizHistoryRemoteService>()) {
    getIt.registerLazySingleton<QuizHistoryRemoteService>(
      QuizHistoryRemoteService.new,
    );
  }
  if (!getIt.isRegistered<QuizAiService>()) {
    getIt.registerLazySingleton<QuizAiService>(
      () => QuizAiService(
        uploadAiService: getIt<UploadAiService>(),
        materialPersistenceService: getIt<QuizMaterialPersistenceService>(),
        documentParserService: getIt<DocumentParserService>(),
        quizStorageService: getIt<QuizStorageService>(),
      ),
    );
  }
  if (!getIt.isRegistered<QuizRepository>()) {
    getIt.registerLazySingleton<QuizRepository>(
      () => QuizRepositoryImpl(
        localDb: getIt<QuizLocalDatabase>(),
        remoteService: getIt<QuizHistoryRemoteService>(),
        aiService: getIt<QuizAiService>(),
        quizStorageService: getIt<QuizStorageService>(),
      ),
    );
  }

  if (!getIt.isRegistered<HomeRepository>()) {
    getIt.registerLazySingleton<HomeRepository>(
      () => FirestoreHomeRepository(
        quizLocalDatabase: getIt<QuizLocalDatabase>(),
        libraryRepository: getIt<LibraryRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<HomeBloc>()) {
    getIt.registerLazySingleton<HomeBloc>(
      () => HomeBloc(repository: getIt<HomeRepository>()),
    );
  }

  if (!getIt.isRegistered<ProfileRepository>()) {
    getIt.registerLazySingleton<ProfileRepository>(
      () => FirestoreProfileRepository(
        educationRepository: getIt<EducationRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<ProfileBloc>()) {
    getIt.registerFactory<ProfileBloc>(
      () => ProfileBloc(
        repository: getIt<ProfileRepository>(),
        appSettings: getIt<AppSettingsCubit>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Flashcard Feature - Services & Repository
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<FlashcardRemoteService>()) {
    getIt.registerLazySingleton<FlashcardRemoteService>(
      FlashcardRemoteService.new,
    );
  }
  if (!getIt.isRegistered<FlashcardAiService>()) {
    getIt.registerLazySingleton<FlashcardAiService>(FlashcardAiService.new);
  }
  if (!getIt.isRegistered<FlashcardRepository>()) {
    getIt.registerLazySingleton<FlashcardRepository>(
      () => FlashcardRepositoryImpl(
        remote: getIt<FlashcardRemoteService>(),
        materialPersistence: getIt<QuizMaterialPersistenceService>(),
        documentParser: getIt<DocumentParserService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Assistant Feature - Analytics, Chat & Learning Path
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<PerformanceAnalyticsService>()) {
    getIt.registerLazySingleton<PerformanceAnalyticsService>(
      () => PerformanceAnalyticsService(
        remoteHistory: getIt<QuizHistoryRemoteService>(),
        quizStorage: getIt<QuizStorageService>(),
        flashcardRepo: getIt<FlashcardRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<AssistantChatHistoryService>()) {
    getIt.registerLazySingleton<AssistantChatHistoryService>(
      AssistantChatHistoryService.new,
    );
  }
  if (!getIt.isRegistered<AssistantChatService>()) {
    getIt.registerLazySingleton<AssistantChatService>(
      () => AssistantChatService(
        materialPersistence: getIt<QuizMaterialPersistenceService>(),
        documentParser: getIt<DocumentParserService>(),
        analytics: getIt<PerformanceAnalyticsService>(),
      ),
    );
  }
  if (!getIt.isRegistered<LearningPathService>()) {
    getIt.registerLazySingleton<LearningPathService>(
      () => LearningPathService(
        analytics: getIt<PerformanceAnalyticsService>(),
        remoteHistory: getIt<QuizHistoryRemoteService>(),
        quizStorage: getIt<QuizStorageService>(),
        materialPersistence: getIt<QuizMaterialPersistenceService>(),
        flashcardRepo: getIt<FlashcardRepository>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Education Catalog - Services & Repository
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<EducationLocalDatabase>()) {
    getIt.registerLazySingleton<EducationLocalDatabase>(
      EducationLocalDatabase.new,
    );
  }
  if (!getIt.isRegistered<EducationRemoteService>()) {
    getIt.registerLazySingleton<EducationRemoteService>(
      EducationRemoteService.new,
    );
  }
  if (!getIt.isRegistered<EducationRepository>()) {
    getIt.registerLazySingleton<EducationRepository>(
      () => EducationRepository(
        localDb: getIt<EducationLocalDatabase>(),
        remoteService: getIt<EducationRemoteService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // School & University Community Feature
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<CommunityRepository>()) {
    getIt.registerLazySingleton<CommunityRepository>(
      () => FirestoreCommunityRepository(
        educationRepository: getIt<EducationRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<CommunityBloc>()) {
    getIt.registerFactory<CommunityBloc>(
      () => CommunityBloc(repository: getIt<CommunityRepository>()),
    );
  }

  // ---------------------------------------------------------------------------
  // Arena Feature - Repository & BLoC
  // ---------------------------------------------------------------------------
  if (!getIt.isRegistered<ArenaRepository>()) {
    getIt.registerLazySingleton<ArenaRepository>(
      () => FirestoreArenaRepository(),
    );
  }
  if (!getIt.isRegistered<ArenaBloc>()) {
    getIt.registerFactory<ArenaBloc>(
      () => ArenaBloc(repository: getIt<ArenaRepository>()),
    );
  }
}


