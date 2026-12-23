// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Blorple';

  @override
  String get chatSettings => 'Ajustes de Chat';

  @override
  String get enableTools => 'Herramientas de Agente Nativas';

  @override
  String get enableRag => 'Base de Conocimiento (RAG)';

  @override
  String get temperature => 'Temperatura';

  @override
  String get topP => 'Top P';

  @override
  String get systemPrompt => 'Fórmula del Sistema';

  @override
  String get applyChanges => 'Aplicar Cambios';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deleteMessage => 'Eliminar Mensaje';

  @override
  String get clearChat => 'Limpiar Conversación';

  @override
  String get settings => 'Ajustes';

  @override
  String get benchmarks => 'Rendimiento';

  @override
  String get history => 'Historial';

  @override
  String get chat => 'Chat';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystemDefault => 'Idioma del dispositivo';

  @override
  String get languageUnreviewed => 'Traducción aún no revisada';

  @override
  String get languageCoverageNote =>
      'Por ahora solo una parte de la app está traducida. Lo que no tiene traducción se muestra en inglés.';

  @override
  String get modelSetupTitle => 'Consigue tu primer modelo';

  @override
  String get chatInputAttachImageTitle => 'Adjuntar imagen';

  @override
  String get chatInputCamera => 'Cámara';

  @override
  String get chatInputGallery => 'Galería';

  @override
  String get chatInputFileTooLarge =>
      'Archivo demasiado grande. Límite de 200KB.';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'Mensaje demasiado largo. Limita el texto a $maxLength caracteres.';
  }

  @override
  String get chatInputNoImageCapability =>
      'El modelo seleccionado no tiene capacidad de entrada de imágenes verificada.';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama no conectado';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Asegúrate de que Ollama esté en ejecución y conectado. Revisa la configuración e inténtalo de nuevo.';

  @override
  String get chatInputSetupGuide => 'Guía de configuración';

  @override
  String get chatInputCannotEnhance =>
      'No se puede mejorar el mensaje: Ollama no está conectado';

  @override
  String get chatInputSelectEnhancer =>
      'Selecciona primero un modelo de mejora de prompts en Ajustes.';

  @override
  String get chatInputPromptEnhanced => '¡Prompt mejorado!';

  @override
  String get chatInputEnhancementFailed =>
      'Error al mejorar: revisa el modelo seleccionado y el entorno de ejecución';

  @override
  String get chatInputTavilyKeyTitle => 'Se requiere la clave API de Tavily';

  @override
  String get chatInputTavilyKeyBody =>
      'La búsqueda web requiere una clave API de Tavily. Ve a Ajustes para configurarla.';

  @override
  String get chatInputWebSearchUnavailableTitle => 'Búsqueda web no disponible';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'Todos los proveedores de búsqueda web están desactivados. Abre Ajustes › Búsqueda web para activar uno gratuito o añadir una clave.';

  @override
  String get chatInputAddImage => 'Añadir imagen';

  @override
  String get chatInputChooseImageSource =>
      'Elige una imagen de la cámara o la galería';

  @override
  String get chatInputNoVisionSupport =>
      'No disponible: el modelo seleccionado no admite visión de forma verificada';

  @override
  String get chatInputAttachTextFile => 'Adjuntar archivo de texto';

  @override
  String get chatInputUsePromptTemplate => 'Usar plantilla de prompt';

  @override
  String get chatInputEnhancePrompt => 'Mejorar prompt';

  @override
  String get chatInputSelectEnhancerHint =>
      'Selecciona primero un modelo mejorador en Ajustes';

  @override
  String get chatInputEditingMessage => 'Editando mensaje';

  @override
  String chatInputAttachedFile(String name) {
    return 'Archivo adjunto $name';
  }

  @override
  String get chatInputHintEnhancing => 'Mejorando el prompt...';

  @override
  String get chatInputHintMessage => 'Mensaje para Blorple...';

  @override
  String get chatInputSelectPersona => 'Seleccionar persona';

  @override
  String chatInputActivePersona(String name) {
    return 'Persona activa: $name';
  }

  @override
  String get chatInputMoreActions => 'Más acciones para el mensaje';

  @override
  String get chatInputAddImageTitle => 'Añadir imagen';

  @override
  String get chatInputImageNotVerified =>
      'No se ha verificado la entrada de imágenes para este modelo';

  @override
  String get chatInputAttachFile => 'Adjuntar archivo';

  @override
  String get chatInputTemplates => 'Plantillas';

  @override
  String get chatInputListening => 'Escuchando...';

  @override
  String get chatInputVoiceInput => 'Entrada de voz';

  @override
  String get chatInputWebSearchEnabled => 'Búsqueda web activada';

  @override
  String get chatInputWebSearchDisabled => 'Búsqueda web desactivada';

  @override
  String get chatInputStopGenerating => 'Detener generación';

  @override
  String get chatInputSendShortcut => 'Enviar (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'Sobre las limitaciones de AI';

  @override
  String get chatInputAiLimitationsTitle => 'Limitaciones de AI';

  @override
  String get chatInputAiLimitationsBody =>
      'Blorple puede ejecutar modelos compatibles en tu dispositivo o usar los endpoints que configures. Los modelos pueden cometer errores o inventar datos. Verifica lo importante.';

  @override
  String get chatInputGotIt => 'Entendido';

  @override
  String get chatInputAiDisclaimer =>
      'AI puede cometer errores. Verifica la información importante.';

  @override
  String get chatInputSelectAiPersona => 'Seleccionar persona de AI';

  @override
  String get chatInputManage => 'Gestionar';

  @override
  String get chatMenuMoreOptions => 'Más opciones';

  @override
  String get chatMenuVoice => 'Conversación por voz';

  @override
  String get chatMenuChatSettings => 'Ajustes del chat';

  @override
  String get chatMenuMedia => 'Multimedia en este chat';

  @override
  String get chatMenuAppSettings => 'Ajustes de la app';

  @override
  String get chatMenuUnload => 'Liberar modelo de la memoria';

  @override
  String get chatBodyScrollToBottom => 'Desplazarse al final';

  @override
  String get chatBodyNoModelReady => 'No hay ningún modelo listo';

  @override
  String get chatBodyDisconnectedBody =>
      'Descarga un modelo para el dispositivo o conecta un servidor compatible con Ollama u OpenAI.';

  @override
  String get chatBodyGetModel => 'Obtener un modelo';

  @override
  String get chatBodyConnectServer => 'Conectar un servidor';

  @override
  String get chatBodySetupGuide => 'Guía de configuración';

  @override
  String get chatBodyRemoteModel => 'Modelo remoto';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'Hola $name, ¿qué tienes en mente?';
  }

  @override
  String get chatBodyGreeting => 'Hola, ¿qué tienes en mente?';

  @override
  String get chatBodyOnThisPhone => 'En este teléfono';

  @override
  String get chatBodyYourServer => 'Tu servidor';

  @override
  String get chatBodyLoadingModel => '*Cargando modelo, espera...*';

  @override
  String get historySearchHint => 'Buscar chats...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '$count seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'Historial de chats';

  @override
  String get historyCancelSelection => 'Cancelar selección';

  @override
  String get historyTagSelected => 'Etiquetar chats seleccionados';

  @override
  String get historyArchiveSelected => 'Archivar chats seleccionados';

  @override
  String get historyExportSelected => 'Exportar chats seleccionados';

  @override
  String get historyDeleteSelected => 'Eliminar chats seleccionados';

  @override
  String get historySearchChats => 'Buscar chats';

  @override
  String get historyFilterChats => 'Filtrar chats';

  @override
  String get historyArchivedChats => 'Chats archivados';

  @override
  String get historyManageChats => 'Gestionar chats';

  @override
  String get historyDeselectAll => 'Deseleccionar todo';

  @override
  String get historySelectAll => 'Seleccionar todo';

  @override
  String historyModelFilter(String model) {
    return 'Modelo: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'Etiqueta: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return 'Después de: $date';
  }

  @override
  String get historyNoResultsTitle => 'No se encontraron resultados';

  @override
  String get historyNoResultsSubtitle =>
      'Intenta ajustar la búsqueda o los filtros';

  @override
  String get historyNoChatTitle => 'No hay historial de chats';

  @override
  String get historyNoChatSubtitle => 'Inicia una conversación para empezar';

  @override
  String get historyStartNewChat => 'Iniciar nuevo chat';

  @override
  String get historyNoActiveTitle => 'No hay chats activos';

  @override
  String get historyNoActiveSubtitle => 'Todos tus chats están archivados';

  @override
  String get historyViewArchived => 'Ver archivados';

  @override
  String get historyPinned => 'Fijados';

  @override
  String get historyRecent => 'Recientes';

  @override
  String get historyNewChat => 'Nuevo chat';

  @override
  String get historyFilterTitle => 'Filtrar chats';

  @override
  String get historyDateRange => 'Rango de fechas';

  @override
  String get historyAnytime => 'Cualquier momento';

  @override
  String get historyLast7Days => 'Últimos 7 días';

  @override
  String get historyLast30Days => 'Últimos 30 días';

  @override
  String get historyModelLabel => 'Modelo';

  @override
  String get historyAllModels => 'Todos los modelos';

  @override
  String get historyTagLabel => 'Etiqueta';

  @override
  String get historyAllTags => 'Todas las etiquetas';

  @override
  String get historyApply => 'Aplicar';

  @override
  String get historyChatOptions => 'Opciones del chat';

  @override
  String get historyUnpinChat => 'Desfijar chat';

  @override
  String get historyPinChat => 'Fijar chat';

  @override
  String get historyChatUnpinned => 'Chat desfijado';

  @override
  String get historyChatPinned => 'Chat fijado';

  @override
  String get historyArchiveChat => 'Archivar chat';

  @override
  String get historyChatArchived => 'Chat archivado';

  @override
  String get historyManageTags => 'Gestionar etiquetas';

  @override
  String get historyRenameChat => 'Renombrar chat';

  @override
  String get historyDeleteChat => 'Eliminar chat';

  @override
  String get historyChatTitleLabel => 'Título del chat';

  @override
  String get historySave => 'Guardar';

  @override
  String get historyDeleteChatTitle => '¿Eliminar chat?';

  @override
  String get historyDeleteChatBody => 'Este chat se eliminará permanentemente.';

  @override
  String get historyDelete => 'Eliminar';

  @override
  String get historyChatDeleted => '¡Chat eliminado!';

  @override
  String get historyDeleteSelectedTitle => '¿Eliminar seleccionados?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count chats? Esta acción no se puede deshacer.',
      one: '¿Eliminar $count chat? Esta acción no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'Eliminar todo';

  @override
  String get historyChatsDeleted => '¡Chats eliminados correctamente!';

  @override
  String get historySelectedChatsArchived => 'Chats seleccionados archivados';

  @override
  String get historyTagSelectedTitle => 'Etiquetar chats seleccionados';

  @override
  String get historyTagNameLabel => 'Nombre de la etiqueta';

  @override
  String get historySuggestions => 'Sugerencias';

  @override
  String get historyRemoveTag => 'Quitar etiqueta';

  @override
  String get historyAddTag => 'Añadir etiqueta';

  @override
  String historyTagAdded(String tag) {
    return 'Etiqueta \"$tag\" añadida a los chats';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'Etiqueta \"$tag\" eliminada de los chats';
  }

  @override
  String get historyOpenChat => 'Abrir chat';

  @override
  String get onboardingWelcomeTitle => 'Bienvenido a Blorple';

  @override
  String get onboardingWelcomeBody =>
      'Un asistente que funciona primero en local, con controles de red claros.\n\nEjecuta modelos en este teléfono o conecta un servidor Ollama o compatible con OpenAI de tu elección. Las funciones opcionales en línea siguen bajo tu control.';

  @override
  String get onboardingSetupTitle => 'Configuración y chat';

  @override
  String get onboardingSetupBody =>
      'Elige un modelo verificado para el dispositivo o conecta a un servidor Ollama en un equipo de confianza. Las compilaciones para Android/Termux son experimentales y Ollama no las admite oficialmente.\n\nPersonaliza tu experiencia con distintos modelos, mensajes del sistema y temas.';

  @override
  String get onboardingPrivacyTitle => 'Privacidad y controles de conexión';

  @override
  String get onboardingPrivacyBody =>
      'Configura los permisos de red según tus estándares de privacidad. Todos los ajustes se pueden cambiar más tarde.';

  @override
  String get onboardingAutoUpdateTitle =>
      '¿Buscar actualizaciones en GitHub automáticamente?';

  @override
  String get onboardingAutoUpdateBody =>
      'Se conecta a api.github.com para buscar nuevas versiones. (Predeterminado: desactivado)';

  @override
  String get onboardingOnlineModelsTitle =>
      '¿Permitir la búsqueda opcional de modelos en línea?';

  @override
  String get onboardingOnlineModelsBody =>
      'Permite buscar en Hugging Face modelos GGUF descargables.';

  @override
  String get onboardingStrictOfflineTitle =>
      'Activar modo sin conexión estricto';

  @override
  String get onboardingStrictOfflineBody =>
      'Bloquea todas las llamadas de red que no sean loopback a nivel de aplicación.';

  @override
  String get onboardingGetStarted => 'Empezar';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get setupTitle => 'Obtén tu primer modelo';

  @override
  String get setupIntro =>
      'Un modelo es la AI en sí. Ejecuta uno en este teléfono o conecta un servidor que controles. Puedes cambiarlo en cualquier momento.';

  @override
  String get setupNoFitMessage =>
      'Ningún modelo del catálogo se ajusta a la memoria y el almacenamiento detectados en este dispositivo. Todavía puedes usar tu propio servidor o importar un archivo GGUF.';

  @override
  String setupCatalogError(String error) {
    return 'No se pudo cargar el catálogo de modelos: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '¿Descargar $name?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '$sizeMb MB de Hugging Face, verificados con el tamaño publicado y SHA-256, y guardados de forma privada en este teléfono. Usa Wi-Fi si tienes una conexión con límite de datos.\n\nLicencia: $license.';
  }

  @override
  String get setupLicenseNotSupplied =>
      'no indicada en los metadatos del catálogo';

  @override
  String get setupDiscoveryOffTitle =>
      'La búsqueda de modelos está desactivada';

  @override
  String get setupDiscoveryOffBody =>
      'El modo sin conexión estricto o el interruptor de búsqueda de modelos en línea está activado, por lo que no se contactará al catálogo. Vuelve un paso para cambiarlo, importa un archivo GGUF o usa tu propio servidor más abajo.';

  @override
  String get setupFindTitle => 'Encuentra un modelo para este teléfono';

  @override
  String get setupFindBody =>
      'Blorple comprueba tu memoria y almacenamiento libres y muestra los modelos que deberían caber. Al elegir uno se descarga de Hugging Face; no se envían datos personales.';

  @override
  String get setupFindModels => 'Buscar modelos';

  @override
  String get setupCheckingDevice => 'Comprobando el dispositivo y el catálogo…';

  @override
  String get setupCouldNotLoad => 'No se pudieron cargar los modelos';

  @override
  String get setupUnknownError => 'Error desconocido.';

  @override
  String get setupTryAgain => 'Reintentar';

  @override
  String get setupHeadsUp => 'Ten en cuenta';

  @override
  String setupDownloading(String name) {
    return 'Descargando $name';
  }

  @override
  String get setupModelGeneric => 'modelo';

  @override
  String get setupProgressStarting => 'Iniciando…';

  @override
  String setupProgress(
    String phase,
    String percent,
    String downloaded,
    String total,
  ) {
    return '$phase · $percent% · $downloaded de $total MB';
  }

  @override
  String get setupCancelDownload => 'Cancelar descarga';

  @override
  String setupInstalled(String name) {
    return '$name está listo';
  }

  @override
  String get setupModelFallbackTitle => 'Modelo';

  @override
  String get setupInstalledBody =>
      'Está instalado y configurado como predeterminado. Pulsa Empezar para abrir el chat. La primera respuesta carga el modelo y puede tardar un momento.';

  @override
  String get setupUnknown => 'desconocido';

  @override
  String setupSizeMb(String sizeMb) {
    return '$sizeMb MB';
  }

  @override
  String setupSizeGb(String sizeGb) {
    return '$sizeGb GB';
  }

  @override
  String setupModelSubtitle(String size, String license, String badge) {
    return '$size · $license · $badge, todavía no probado en este dispositivo';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return 'Descargar $name';
  }

  @override
  String get setupOtherWays => 'Otras formas de empezar';

  @override
  String get setupOwnServerTitle =>
      'Usar mi propio servidor Ollama o compatible';

  @override
  String get setupOwnServerSubtitle =>
      'Configura la dirección en Privacidad y red';

  @override
  String get setupImportGguf => 'Importar un archivo GGUF que ya tengo';

  @override
  String get setupDecideLater => 'Decidir más tarde';

  @override
  String get setupDecideLaterSubtitle =>
      'El chat te guiará cuando necesites un modelo';

  @override
  String setupDownloadFailed(String error) {
    return 'La descarga no se completó: $error. No se instaló nada; puedes reintentarlo o elegir otro modelo.';
  }

  @override
  String get setupDownload => 'Descargar';

  @override
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  ) {
    return 'Este dispositivo: $totalRam RAM ($freeRam libres), $freeStorage de almacenamiento libre.';
  }

  @override
  String get setupPhaseDownloading => 'Descargando';

  @override
  String get skillDetailsTitle => 'Detalles de la habilidad';

  @override
  String get skillNotFound => 'Habilidad no encontrada';

  @override
  String get skillDescription => 'Descripción';

  @override
  String get skillSource => 'Fuente';

  @override
  String get skillActive => 'Activa y en ejecución';

  @override
  String get skillDisabled => 'Desactivada / en pausa';

  @override
  String get skillInstructions => 'Instrucciones de la habilidad';

  @override
  String get cloudAgentEngineTitle => 'Motor de código';

  @override
  String get cloudAgentLeavesPhone => 'Sale de este teléfono';

  @override
  String get cloudAgentLocalTitle => 'Local (En el dispositivo)';

  @override
  String get cloudAgentBridgeUpdateTitle => 'Actualiza el puente a v1.1.0+';

  @override
  String get cloudAgentEgressFilterTitle => 'Filtro de salida (mejor esfuerzo)';

  @override
  String get cloudAgentConsentConfirm => 'Entiendo';

  @override
  String get cloudAgentKeepLocal => 'Solo local';

  @override
  String get chatGptContinueButton => 'Continuar con ChatGPT';

  @override
  String get chatGptUsingPlanBadge => 'Usando plan de ChatGPT';

  @override
  String get chatGptManageUsage => 'Administrar uso';

  @override
  String get chatGptSignOut => 'Cerrar sesión';

  @override
  String get backgroundTasksAgentCommands => 'Comandos del agente';

  @override
  String get backgroundTasksStop => 'Detener';

  @override
  String get backgroundTasksStopTurn => 'Detener turno';

  @override
  String get backgroundTasksStopTurnTitle => '¿Detener turno del agente?';

  @override
  String backgroundTasksStopTurnBody(String agent) {
    return 'Esto detiene el turno actual de $agent, no solo este comando.';
  }

  @override
  String get backgroundTasksManagedByClaude =>
      'En segundo plano (gestionado por Claude)';

  @override
  String get backgroundTasksInterrupted => 'Interrumpido';

  @override
  String get backgroundTasksUnknown => 'Estado desconocido';

  @override
  String get backgroundTasksOpenInChat => 'Abrir en el chat';

  @override
  String get backgroundTasksOutputTruncated =>
      'Mostrando los últimos 512 KiB de salida.';

  @override
  String get bridgeStartButton => 'Iniciar puente';

  @override
  String get bridgeStartCopied => 'Copiado `blorple start`';

  @override
  String get bridgeUpdateRunCommand =>
      'Actualizar puente: ejecuta `blorple update`';

  @override
  String get bridgeUpdateUseSetup =>
      'Actualizar puente: ejecuta el comando de instalación (antes de 1.3.0 no existe `blorple update`)';

  @override
  String get bridgeUpdateCopyButton => 'Copiar comando';

  @override
  String get bridgeUpdateCopied => 'Comando de actualización copiado';

  @override
  String get bridgeCommandsDocTitle => 'Comandos del puente (blorple)';

  @override
  String get liteModeTitle => 'Modo ligero';

  @override
  String get liteSuggestionTitle => 'Probar el modo ligero';

  @override
  String get liteSuggestionTurnOn => 'Activar';

  @override
  String get liteSuggestionDismiss => 'Ahora no';

  @override
  String liteOfferSmallestModel(String model) {
    return 'No hay ningún modelo local instalado. ¿Obtener $model?';
  }

  @override
  String get liteOfferDownloadAction => 'Obtener';

  @override
  String get handoffSnapshotTitle => 'Resumen';

  @override
  String get handoffGoal => 'Objetivo';

  @override
  String get handoffConstraints => 'Restricciones';

  @override
  String get handoffDecisions => 'Decisiones';

  @override
  String get handoffProgress => 'Progreso';

  @override
  String get handoffOpenQuestions => 'Preguntas abiertas';

  @override
  String get handoffSave => 'Guardar';

  @override
  String get loadToolsWhenNeededTitle =>
      'Cargar herramientas cuando se necesiten';

  @override
  String get mcpToolPinnedBadge => 'Fijada';

  @override
  String contextToolTokensSaved(String tokens) {
    return '$tokens tokens de herramientas ahorrados';
  }

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get projectNew => 'Nuevo proyecto';

  @override
  String get projectEdit => 'Editar proyecto';

  @override
  String get projectDelete => 'Eliminar proyecto';

  @override
  String get projectDeleteTitle => '¿Eliminar proyecto?';

  @override
  String get projectDeleteChats => 'Eliminar chats';

  @override
  String get projectDeleteFiles => 'Eliminar archivos';

  @override
  String get projectTabChats => 'Chats';

  @override
  String get projectTabFiles => 'Archivos';

  @override
  String get projectTabMemory => 'Memoria';

  @override
  String get projectNewChat => 'Nuevo chat en proyecto';

  @override
  String get projectMoveChat => 'Mover a proyecto';

  @override
  String get projectNoneOption => 'Sin proyecto';

  @override
  String get projectNameLabel => 'Nombre del proyecto';

  @override
  String get projectPersonaLabel => 'Persona';

  @override
  String get projectModelLabel => 'Modelo predeterminado';

  @override
  String get projectNoDefault => 'Predeterminado';

  @override
  String get projectRerollAvatar => 'Cambiar avatar';

  @override
  String get projectAddFile => 'Añadir archivo';

  @override
  String get projectAssignExistingFile => 'Vincular archivo';

  @override
  String get projectRemoveFromProject => 'Quitar del proyecto';

  @override
  String get projectNoChats => 'Aún no hay chats';

  @override
  String get projectNoFiles => 'Aún no hay archivos';

  @override
  String get projectMemoryHint => 'Memoria del proyecto…';

  @override
  String get projectSave => 'Guardar';

  @override
  String get projectCreate => 'Crear';

  @override
  String get automationsTitle => 'Automatizaciones';

  @override
  String get automationNew => 'Nueva automatización';

  @override
  String get automationEdit => 'Editar automatización';

  @override
  String get automationDelete => 'Eliminar automatización';

  @override
  String get automationDeleteTitle => '¿Eliminar automatización?';

  @override
  String get automationEmpty => 'Aún no hay automatizaciones';

  @override
  String get automationNameLabel => 'Nombre';

  @override
  String get automationSourceLabel => 'Fuente';

  @override
  String get automationSourceUrl => 'URL';

  @override
  String get automationSourceRss => 'Feed';

  @override
  String get automationSourceProjectFiles => 'Archivos de proyecto';

  @override
  String get automationSourceNotes => 'Notas';

  @override
  String get automationUrlLabel => 'URL';

  @override
  String get automationAllNotes => 'Todas las notas';

  @override
  String get automationNoteLabel => 'Nota';

  @override
  String get automationPromptLabel => 'Instrucción';

  @override
  String get automationScheduleLabel => 'Horario';

  @override
  String get automationScheduleHourly => '1h';

  @override
  String get automationScheduleSixHours => '6h';

  @override
  String get automationScheduleDaily => 'Diario';

  @override
  String get automationWifiOnly => 'Solo con Wi-Fi';

  @override
  String get automationAutoRun => 'Ejecutar al abrir';

  @override
  String get automationCheckNow => 'Comprobar';

  @override
  String get automationRunNow => 'Ejecutar';

  @override
  String get automationOpenChat => 'Abrir chat';

  @override
  String get automationHistory => 'Historial';

  @override
  String get automationNoHistory => 'Sin comprobaciones';

  @override
  String automationStatusQueued(int count) {
    return '$count en cola';
  }

  @override
  String get automationStatusUnchanged => 'Sin cambios';

  @override
  String get automationStatusBlocked => 'Sin conexión';

  @override
  String get automationStatusError => 'Error';

  @override
  String get automationStatusDone => 'Listo';

  @override
  String get errorLogTitle => 'Registro de errores';

  @override
  String get errorLogExport => 'Exportar registro';

  @override
  String get errorLogClearTooltip => 'Borrar registro';

  @override
  String get errorLogClearTitle => '¿Borrar el registro de errores?';

  @override
  String get errorLogClearDescription =>
      'Se eliminarán todas las entradas de diagnóstico guardadas.';

  @override
  String get errorLogClear => 'Borrar';

  @override
  String get errorLogCleared => 'Registro de errores borrado';

  @override
  String get errorLogSeverity => 'Gravedad';

  @override
  String get errorLogCategory => 'Categoría';

  @override
  String get errorLogAllSeverities => 'Todos';

  @override
  String get errorLogAllCategories => 'Todas';

  @override
  String get errorLogEmpty => 'No hay errores registrados';

  @override
  String get errorLogEmptyHint =>
      'Si algo requiere tu atención, aquí verás la información de diagnóstico.';

  @override
  String get errorLogAll => 'Todo';

  @override
  String get errorLogTime => 'Hora';

  @override
  String get errorLogDetails => 'Detalles';

  @override
  String get errorLogSuggestedFix => 'Solución sugerida';

  @override
  String get errorLogStackTrace => 'Traza de la pila';

  @override
  String get errorLogClose => 'Cerrar';

  @override
  String get errorLogInfo => 'Información';

  @override
  String get errorLogWarning => 'Advertencia';

  @override
  String get errorLogError => 'Error';

  @override
  String get errorLogCritical => 'Crítico';

  @override
  String get errorLogConnection => 'Conexión';

  @override
  String get errorLogModelLoading => 'Carga del modelo';

  @override
  String get errorLogInference => 'Inferencia';

  @override
  String get errorLogStorage => 'Almacenamiento';

  @override
  String get errorLogNetwork => 'Red';

  @override
  String get errorLogPermission => 'Permiso';

  @override
  String get reportBugTitle => 'Informar de un error';

  @override
  String get reportBugPrompt => '¿Qué ha pasado?';

  @override
  String get reportBugOpenGithub => 'Abrir incidencia en GitHub';

  @override
  String get reportBugShareLog => 'Compartir con el registro de errores';

  @override
  String get cloudTitle => 'Copia en Supabase';

  @override
  String get cloudQuestion => '¿Tienes un proyecto de Supabase?';

  @override
  String get cloudYesConnect => 'Sí, conectarlo';

  @override
  String get cloudCreateProject => 'Crear un proyecto gratis';

  @override
  String get cloudAutomatic => 'Automático';

  @override
  String get cloudByHand => 'A mano';

  @override
  String get cloudProjectUrl => 'URL del proyecto';

  @override
  String get cloudPublishableKey => 'Clave publicable';

  @override
  String get cloudCopySql => 'Copiar el SQL';

  @override
  String get cloudSqlCopied => 'SQL copiado';

  @override
  String get cloudOpenSqlEditor => 'Abrir el editor SQL';

  @override
  String get cloudAccessToken => 'Token de acceso';

  @override
  String get cloudTokenNote =>
      'Se usa una vez para configurar. Nunca se guarda.';

  @override
  String get cloudCreateToken => 'Crear un token';

  @override
  String get cloudSkipConfirmation => 'Omitir la confirmación por correo';

  @override
  String get cloudConnect => 'Conectar';

  @override
  String get cloudLogIn => 'Iniciar sesión';

  @override
  String get cloudSignUp => 'Registrarse';

  @override
  String get cloudEmail => 'Correo';

  @override
  String get cloudPassword => 'Contraseña';

  @override
  String get cloudOtherProject => 'Usar otro proyecto';

  @override
  String get cloudChecking => 'Buscando cambios';

  @override
  String cloudRestoring(String what) {
    return 'Restaurando: $what';
  }

  @override
  String cloudBackingUp(String what) {
    return 'Guardando: $what';
  }

  @override
  String get cloudNotYet => 'Aún sin copia';

  @override
  String cloudBackedUp(String when) {
    return 'Copia del $when';
  }

  @override
  String get cloudBringBack => 'Recuperarlos';

  @override
  String get cloudDeleteToo => 'Eliminarlos también de la copia';

  @override
  String cloudFilesTooLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos son demasiado grandes para la copia',
      one: '1 archivo es demasiado grande para la copia',
    );
    return '$_temp0';
  }

  @override
  String get cloudContinue => 'Continuar';

  @override
  String get cloudBackUpNow => 'Hacer copia ahora';

  @override
  String get cloudAutomaticBackup => 'Copia automática';

  @override
  String get cloudUnlockKeys => 'Desbloquear claves API guardadas';

  @override
  String get cloudViewData => 'Ver tus datos en Supabase';

  @override
  String get cloudSignOut => 'Cerrar sesión';

  @override
  String get cloudSignOutMessage =>
      'Tus chats se quedan en este teléfono. El proyecto de Supabase queda guardado, así que solo necesitarás tu contraseña para volver a entrar.';

  @override
  String get cloudDisconnect => 'Desconectar proyecto';

  @override
  String get cloudDisconnectMessage =>
      'Este teléfono olvida el proyecto. Tu copia y todo lo que hay en el teléfono se conservan.';

  @override
  String get cloudCancel => 'Cancelar';

  @override
  String get cloudDelete => 'Eliminar';

  @override
  String cloudMassDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count elementos de la copia?',
      one: '¿Eliminar 1 elemento de la copia?',
    );
    return '$_temp0';
  }

  @override
  String get cloudMassDeleteMessage =>
      'Ya no están en este teléfono. Después de esto no se podrán recuperar.';

  @override
  String get cloudOtherAccountTitle => 'Otra cuenta';

  @override
  String get cloudOtherAccountMessage =>
      'Este teléfono tenía su copia en otra cuenta. Continúa para añadir todo lo de este teléfono a la cuenta que acabas de usar.';

  @override
  String get cloudUnlock => 'Desbloquear';

  @override
  String get cloudOldPassword => 'Contraseña anterior';

  @override
  String get cloudReplaceKeys => 'Empezar con claves nuevas';

  @override
  String get cloudReplaceKeysMessage =>
      'Se eliminan las claves API guardadas con la contraseña anterior. Las de este teléfono se guardan de nuevo.';

  @override
  String get cloudStepChats => 'Chats';

  @override
  String get cloudStepCode => 'Sesiones de Code';

  @override
  String get cloudStepDocuments => 'Documentos';

  @override
  String get cloudStepFiles => 'Archivos';

  @override
  String get cloudStepSettings => 'Ajustes';

  @override
  String get cloudStepOther => 'Todo lo demás';

  @override
  String get cloudErrorUrl =>
      'Esa no es la dirección de un proyecto de Supabase.';

  @override
  String get cloudErrorKey =>
      'Esa clave no es de este proyecto. Usa la clave publicable.';

  @override
  String get cloudErrorSecretKey =>
      'Esa es una clave secreta. Da acceso total a tu proyecto, así que Blorple no la acepta. Usa la clave publicable.';

  @override
  String get cloudErrorUnreachable =>
      'Tu proyecto de Supabase no respondió. Revisa tu conexión.';

  @override
  String get cloudErrorBlocked =>
      'El modo sin conexión estricto lo está bloqueando. Desactívalo en Privacidad y red.';

  @override
  String get cloudErrorPaused =>
      'Tu proyecto de Supabase está en pausa. Ábrelo en el panel de Supabase para reactivarlo.';

  @override
  String get cloudErrorSetup =>
      'Faltan las tablas de Blorple. Ejecuta el SQL en tu proyecto e inténtalo de nuevo.';

  @override
  String get cloudErrorUpdate =>
      'Esta copia se hizo con una versión más nueva. Actualiza Blorple.';

  @override
  String get cloudErrorToken =>
      'Supabase rechazó ese token. Necesita acceso a la base de datos, la autenticación y las claves API de este proyecto.';

  @override
  String get cloudErrorPassword => 'Correo o contraseña incorrectos.';

  @override
  String get cloudErrorEmailTaken =>
      'Este correo ya tiene una cuenta. Inicia sesión.';

  @override
  String get cloudErrorEmail => 'Revisa la dirección de correo.';

  @override
  String get cloudErrorConfirm =>
      'Confirma primero tu correo y luego inicia sesión. Para omitirlo, desactiva “Confirm email” en los ajustes de autenticación del proyecto.';

  @override
  String get cloudErrorWeak => 'Elige una contraseña más larga.';

  @override
  String get cloudErrorSignups =>
      'Los registros están desactivados en los ajustes de autenticación del proyecto.';

  @override
  String get cloudErrorSession => 'Vuelve a iniciar sesión.';

  @override
  String get cloudErrorFull => 'Tu proyecto de Supabase no tiene más espacio.';

  @override
  String get cloudErrorRate =>
      'Supabase está ocupado. Blorple lo intentará de nuevo en breve.';

  @override
  String get cloudErrorVault =>
      'Estas claves se bloquearon con una contraseña anterior.';

  @override
  String get cloudErrorMassDelete =>
      'Muchos elementos ya no están en este teléfono. Aún no se ha eliminado nada de la copia.';

  @override
  String get cloudErrorServer =>
      'Algo falló en tu proyecto de Supabase. Los detalles están en el registro de errores y en Supabase.';

  @override
  String get showPassword => 'Mostrar';

  @override
  String get hidePassword => 'Ocultar';

  @override
  String get connectorsSheetTitle => 'Conectores';

  @override
  String get connectorsAdd => 'Añadir';

  @override
  String get connectorsOffline =>
      'El modo sin conexión estricto está activado.';

  @override
  String get connectorOther => 'Otro servidor MCP';

  @override
  String get connectorSignIn => 'Iniciar sesión';

  @override
  String get connectorSignOut => 'Cerrar sesión';

  @override
  String get connectorConnect => 'Conectar';

  @override
  String get connectorDismiss => 'Descartar';

  @override
  String get connectorGetToken => 'Obtener un token';

  @override
  String get connectorReads => 'Leer sin preguntar';

  @override
  String connectorNeedsSignIn(String name) {
    return '$name necesita que inicies sesión';
  }

  @override
  String connectorNotConnected(String name) {
    return '$name no está conectado';
  }

  @override
  String connectorToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count herramientas',
      one: '1 herramienta',
    );
    return '$_temp0';
  }

  @override
  String get connectorsConnectService => 'Conectar un servicio';

  @override
  String get connectorFolders => 'Carpetas del teléfono';

  @override
  String get connectorFolderAdd => 'Carpeta del teléfono';

  @override
  String get connectorFolderRemove => 'Quitar carpeta';

  @override
  String get connectorFolderMissing => 'No encontrada';

  @override
  String get mcpProgramTitle => 'Programa en tu dispositivo';

  @override
  String get mcpProgramCommand => 'Comando o configuración JSON';

  @override
  String get mcpProgramName => 'Nombre';

  @override
  String get mcpProgramVariables => 'Variables';

  @override
  String get mcpProgramDevice => 'Dispositivo';

  @override
  String get mcpProgramReview => 'Revisar';

  @override
  String get mcpProgramRemove => 'Quitar';

  @override
  String get mcpProgramBack => 'Atrás';

  @override
  String get mcpProgramRun => 'Aprobar y ejecutar';

  @override
  String get mcpProgramStarting => 'Iniciando…';

  @override
  String get mcpProgramDone => 'Listo';

  @override
  String get mcpProgramPair => 'Conectar un dispositivo';

  @override
  String get mcpProgramNeedsDevice =>
      'Necesita Termux o un ordenador conectado en Code.';

  @override
  String mcpProgramRunTitle(String device) {
    return '¿Ejecutar esto en $device?';
  }

  @override
  String mcpProgramWarning(String device) {
    return 'Puede leer archivos y conectarse a Internet con tu usuario en $device. Ejecuta solo programas de confianza.';
  }

  @override
  String get usageTitle => 'Uso';

  @override
  String get usageRefresh => 'Actualizar uso';

  @override
  String get usageLimitsTab => 'Límites';

  @override
  String get usageModelsTab => 'Por modelo';

  @override
  String get usageNoDevice => 'Ningún dispositivo conectado';

  @override
  String get usageConnectDevice => 'Conectar dispositivo';

  @override
  String get usageNoAgents => 'No hay agentes de código en este dispositivo';

  @override
  String get usageNoTokens => 'No se usaron tokens en este periodo';

  @override
  String get usageToday => 'Hoy';

  @override
  String usageDays(int count) {
    return '$count días';
  }

  @override
  String usageHours(int count) {
    return '$count horas';
  }

  @override
  String get usageDaily => 'Diario';

  @override
  String get usageWeekly => 'Semanal';

  @override
  String get usageMonthly => 'Mensual';

  @override
  String get usageLimit => 'Límite';

  @override
  String usageLeft(int percent) {
    return 'Queda $percent%';
  }

  @override
  String usageResetsIn(String time) {
    return 'Se restablece en $time';
  }

  @override
  String get usageHasReset => 'Ya se restableció. Actualiza para comprobarlo.';

  @override
  String usageChecked(String time) {
    return 'Comprobado $time';
  }

  @override
  String get usageJustNow => 'ahora mismo';

  @override
  String usageAgo(String time) {
    return 'hace $time';
  }

  @override
  String usageSpanDaysHours(int days, int hours) {
    return '$days d $hours h';
  }

  @override
  String usageSpanDays(int days) {
    return '$days d';
  }

  @override
  String usageSpanHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String usageSpanHours(int hours) {
    return '$hours h';
  }

  @override
  String usageSpanMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String usageTokens(String count) {
    return '$count tokens';
  }

  @override
  String usageInput(String count) {
    return '$count entrada';
  }

  @override
  String usageOutput(String count) {
    return '$count salida';
  }

  @override
  String usageCached(String count) {
    return '$count en caché';
  }

  @override
  String get usageNoPlan => 'Este inicio de sesión no tiene límites de plan';

  @override
  String get usageNotReported => 'No informa de sus límites';

  @override
  String get usageSignIn => 'Inicia sesión en este agente para ver sus límites';

  @override
  String usageNoModelCounts(String name) {
    return '$name no informa de tokens por modelo';
  }

  @override
  String get usageStrictOffline =>
      'El modo sin conexión estricto está activado; no se comprueban los límites';

  @override
  String usageUnreachable(String name) {
    return 'No se pudo conectar con $name';
  }

  @override
  String get usageUpdateBridge => 'Actualiza el puente para ver el uso';

  @override
  String get serverAllowedDevices => 'Dispositivos permitidos';

  @override
  String get connectDeviceTitle => 'Conectar un dispositivo';

  @override
  String get connectDeviceScanHint =>
      'Escanéalo para chatear desde el navegador de otro dispositivo';

  @override
  String get connectDeviceNotEncrypted => 'El tráfico en tu red no va cifrado';

  @override
  String get connectDeviceQrLabel => 'Código QR con la dirección y la clave';

  @override
  String get connectDeviceAddress => 'Dirección';

  @override
  String get connectDeviceKey => 'Clave API';

  @override
  String get connectDeviceVariables => 'Variables';

  @override
  String get connectDeviceCopySettings => 'Copiar ajustes';

  @override
  String get connectDeviceCopied => 'Copiado';

  @override
  String get connectDeviceRecent => 'Dispositivos recientes';

  @override
  String get connectDeviceBlocked => 'Bloqueado';

  @override
  String get connectDeviceNoNetwork => 'Conéctate primero a una red Wi-Fi';

  @override
  String get replySettingsTitle => 'Ajustes de respuesta';

  @override
  String get replySettingsAdvanced => 'Avanzado';

  @override
  String get replySettingsReset => 'Restablecer';

  @override
  String get replySettingsMinP => 'Min-P';

  @override
  String get replySettingsTopK => 'Top-K';

  @override
  String get replySettingsRepeatPenalty => 'Penalización de repetición';

  @override
  String get replySettingsPresencePenalty => 'Penalización de presencia';

  @override
  String get replySettingsFrequencyPenalty => 'Penalización de frecuencia';

  @override
  String get replySettingsSeed => 'Semilla';

  @override
  String get replySettingsMaxTokens => 'Tokens máximos';

  @override
  String get replySettingsUnsupported =>
      'Este modelo gestiona sus propios ajustes de muestreo.';

  @override
  String get replySettingsApply => 'Aplicar';

  @override
  String get chatTemplateLabel => 'Plantilla de chat';

  @override
  String get chatTemplateFromFile => 'Del archivo';

  @override
  String get chatTemplateChatMl => 'ChatML';

  @override
  String get chatTemplateLlama3 => 'Llama 3';

  @override
  String get chatTemplateMistral => 'Mistral';

  @override
  String get chatTemplateGemma => 'Gemma';

  @override
  String get chatTemplatePhi => 'Phi';

  @override
  String get chatTemplateAlpaca => 'Alpaca';

  @override
  String get chatTemplatePlain => 'Completado simple';

  @override
  String get chatTemplateOverrideWarning =>
      'Plantilla incorrecta, peores respuestas.';

  @override
  String get lorebooksTitle => 'Libros de lore';

  @override
  String get lorebooksEmpty => 'Aún no hay libros de lore';

  @override
  String get lorebooksCreate => 'Crear libro de lore';

  @override
  String get lorebooksImport => 'Importar libro de lore';

  @override
  String get lorebooksEdit => 'Editar libro de lore';

  @override
  String get lorebooksDelete => 'Eliminar libro de lore';

  @override
  String get lorebooksDeleteTitle => '¿Eliminar libro de lore?';

  @override
  String lorebooksDeleteMessage(String name) {
    return '¿Eliminar «$name» y todas sus entradas?';
  }

  @override
  String get lorebooksNameLabel => 'Nombre';

  @override
  String get lorebooksScanDepth => 'Profundidad de búsqueda';

  @override
  String get lorebooksBudgetPercent => 'Límite de tokens';

  @override
  String get lorebooksRecursive => 'Búsqueda recursiva';

  @override
  String lorebooksEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
    );
    return '$_temp0';
  }

  @override
  String get lorebooksEntriesEmpty => 'Aún no hay entradas';

  @override
  String get lorebooksAddEntry => 'Añadir entrada';

  @override
  String get lorebooksEditEntry => 'Editar entrada';

  @override
  String get lorebooksDeleteEntryTitle => '¿Eliminar entrada?';

  @override
  String get lorebooksDeleteEntryMessage =>
      '¿Quitar esta entrada del libro de lore?';

  @override
  String get lorebooksEntryKeys => 'Claves';

  @override
  String get lorebooksEntryContent => 'Texto';

  @override
  String get lorebooksEntryConstant => 'Siempre activa';

  @override
  String get lorebooksEntryOrder => 'Orden';

  @override
  String get lorebooksEntryTitle => 'Título';

  @override
  String get lorebooksEntrySecondaryKeys => 'Claves secundarias';

  @override
  String get lorebooksEntrySelectiveLogic => 'Lógica secundaria';

  @override
  String get lorebooksEntryCaseSensitive => 'Distinguir mayúsculas';

  @override
  String get lorebooksEntryMatchWholeWords => 'Palabras completas';

  @override
  String get lorebooksLogicAndAny => 'Y CUALQUIERA';

  @override
  String get lorebooksLogicAndAll => 'Y TODAS';

  @override
  String get lorebooksLogicNotAny => 'NINGUNA';

  @override
  String get lorebooksLogicNotAll => 'NO TODAS';

  @override
  String lorebooksImported(String name) {
    return '«$name» importado';
  }

  @override
  String get lorebooksLinkedSection => 'Libros de lore vinculados';

  @override
  String get lorebooksManage => 'Gestionar libros de lore';

  @override
  String get lorebooksSave => 'Guardar';

  @override
  String get lorebooksDeleteAction => 'Eliminar';

  @override
  String get ragSearchOptionsTitle => 'Opciones de búsqueda';

  @override
  String get ragSearchSourcesLabel => 'Fuentes de búsqueda';

  @override
  String get ragSourceDocuments => 'Documentos';

  @override
  String get ragSourceMemories => 'Recuerdos';

  @override
  String get ragSourceBoth => 'Ambos';

  @override
  String get ragQueryRewriteTitle => 'Reescritura de consultas';

  @override
  String get ragHydeTitle => 'Respuesta hipotética (HyDE)';

  @override
  String get ragListwiseRerankTitle => 'Reordenación por lista';

  @override
  String get ragReindexDocuments => 'Reindexar documentos';

  @override
  String get ragReindexDocument => 'Reindexar';

  @override
  String ragReindexDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se reindexaron $count documentos',
      one: 'Se reindexó 1 documento',
      zero: 'Todos los documentos están al día',
    );
    return '$_temp0';
  }

  @override
  String get ragNeedsReview => 'Requiere revisión';

  @override
  String get ragOcrConfidenceSection => 'Confianza OCR por página';

  @override
  String ragOcrPageConfidence(int page, int percent) {
    return 'Página $page: $percent%';
  }

  @override
  String get ragOcrConfidenceUnavailable =>
      'No se informó la confianza OCR por página.';

  @override
  String get ragIndexingCancelled => 'Indexación del documento cancelada.';

  @override
  String get ragCancelIndexing => 'Cancelar';

  @override
  String get ragEditMemoryTitle => 'Editar recuerdo';

  @override
  String get ragSaveChanges => 'Guardar';

  @override
  String get replyVersionPrevious => 'Versión anterior';

  @override
  String get replyVersionNext => 'Versión siguiente';

  @override
  String replyVersionCounter(int current, int total) {
    return 'Versión $current de $total';
  }

  @override
  String get replyRegenerate => 'Regenerar';

  @override
  String get replyDeleteVersion => 'Eliminar esta versión';

  @override
  String get replyMoreActions => 'Más acciones de respuesta';

  @override
  String get temporaryChat => 'Chat temporal';

  @override
  String get temporaryChatBadge => 'Temporal';

  @override
  String get temporaryChatTurnOff => 'Salir del chat temporal';

  @override
  String get temporaryChatEmptyHint =>
      'No se guarda en el historial ni en la memoria.';

  @override
  String get temporaryChatKeep => 'Guardar chat';

  @override
  String get temporaryChatLeaveTitle => '¿Salir del chat temporal?';

  @override
  String get temporaryChatLeaveBody =>
      'Este chat no está guardado. ¿Quieres conservarlo en el historial o eliminarlo?';

  @override
  String get temporaryChatDelete => 'Eliminar';

  @override
  String get modelFitFilterChip => 'Cabe en tu teléfono';

  @override
  String get modelFitSortOption => 'Cabe en tu teléfono';

  @override
  String get modelFitBadgeFits => 'Cabe (est.)';

  @override
  String get modelFitBadgeTight => 'Justo (est.)';

  @override
  String get modelFitBadgeTooLarge => 'Muy grande (est.)';

  @override
  String get modelFitBadgeUnknown => 'Desconocido';

  @override
  String get modelFitEstimateNote =>
      'Estimación según el tamaño del archivo y la RAM del teléfono.';

  @override
  String get storageTitle => 'Almacenamiento';

  @override
  String get storageFreeSpace => 'Espacio libre';

  @override
  String get storageFreeSpaceUnknown => 'Desconocido';

  @override
  String get storageModelsUsed => 'Modelos';

  @override
  String get storageLeftoversSection => 'Descargas parciales sobrantes';

  @override
  String get storageInstalledSection => 'Modelos instalados';

  @override
  String get storageNoModels => 'No hay modelos guardados';

  @override
  String get storageQuantUnknown => 'Cuantización desconocida';

  @override
  String get storageVerified => 'Verificado';

  @override
  String get storageHashAvailable => 'Sin comprobar';

  @override
  String get storageNoHashKnown => 'Sin hash conocido';

  @override
  String get storageChecksumMismatch => 'Suma de comprobación distinta';

  @override
  String get storageVerifyFile => 'Verificar archivo';

  @override
  String get storageVerifying => 'Verificando…';

  @override
  String get storageVerifyPassed => 'SHA-256 verificado';

  @override
  String get storageVerifyFailed =>
      'El SHA-256 no coincide: el archivo puede estar incompleto o dañado';

  @override
  String get storageVerifyNoHash =>
      'No se conoce un hash SHA-256 de confianza para este archivo';

  @override
  String storageVerifyError(String error) {
    return 'Error al verificar: $error';
  }

  @override
  String storageDeleteModelTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String storageDeleteModelBody(String size) {
    return 'Libera $size del almacenamiento del dispositivo.';
  }

  @override
  String get storageDeleteLeftoverTitle => '¿Eliminar archivo parcial?';

  @override
  String storageDeleteLeftoverBody(String name, String size) {
    return 'Elimina el archivo sobrante $name ($size).';
  }

  @override
  String get storageDeleteAllLeftovers => 'Limpiar todo';

  @override
  String get storageDeleteAllLeftoversTitle =>
      '¿Eliminar todos los archivos parciales sobrantes?';

  @override
  String storageDeleteAllLeftoversBody(int count, String size) {
    return 'Elimina $count archivos parciales sobrantes ($size).';
  }

  @override
  String get storageDeleteAction => 'Eliminar';

  @override
  String storageDeletedMessage(String name) {
    return '$name eliminado';
  }

  @override
  String get abiUnsupportedTitle => 'Modelos en el dispositivo no disponibles';

  @override
  String abiUnsupportedBody(String abi) {
    return 'Este teléfono ($abi) no incluye un motor de modelos local. Usa un proveedor remoto como Ollama o un servidor compatible con OpenAI.';
  }

  @override
  String get abiCactusUnsupportedTitle => 'Motor Cactus no disponible';

  @override
  String abiCactusUnsupportedBody(String abi) {
    return 'Este dispositivo ($abi) no incluye el motor Cactus. Descarga un modelo GGUF o usa un proveedor remoto.';
  }

  @override
  String get abiOpenProvidersAction => 'Abrir proveedores';

  @override
  String get ollamaTreatAsVisionTitle => 'Tratar como modelo de visión';

  @override
  String get ollamaVisionSetByYou => 'Configurado por ti';

  @override
  String get ollamaVisionSetByYouNotice =>
      'Visión activada por ti (no verificada por Ollama).';

  @override
  String get ollamaVisionBadge => 'Visión · Configurado por ti';

  @override
  String get ragIndexAgain => 'Indexar de nuevo';

  @override
  String ragDocumentsNeedReindex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documentos necesitan indexarse de nuevo',
      one: '1 documento necesita indexarse de nuevo',
    );
    return '$_temp0';
  }

  @override
  String get ragEmbedderMissingNotice =>
      'El modelo de incrustación no está instalado. Se buscará por palabras clave hasta que se descargue.';

  @override
  String ragEmbedderBrokenNotice(String error) {
    return 'El modelo de incrustación no pudo ejecutarse ($error). Se buscará por palabras clave.';
  }

  @override
  String get ragConnectionsTitle => 'Conexiones';

  @override
  String ragConnectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conexiones',
      one: '1 conexión',
    );
    return '$_temp0';
  }

  @override
  String ragConnectionsFull(int count) {
    return '$count conexiones (límite alcanzado)';
  }

  @override
  String get ragConnectionsNeedModel =>
      'Requiere un modelo de chat en este dispositivo';

  @override
  String get voiceTitle => 'Voz';

  @override
  String get voiceReadRepliesAloud => 'Leer respuestas en voz alta';

  @override
  String get voicePickerLabel => 'Voz';

  @override
  String get voiceAutomatic => 'Automática';

  @override
  String get voiceNeedsInternet => 'Necesita internet';

  @override
  String get voiceNeuralGroup => 'Voces neuronales';

  @override
  String get voiceSpeedLabel => 'Velocidad';

  @override
  String get voiceListen => 'Escuchar';

  @override
  String get voiceStop => 'Detener';

  @override
  String get voiceReadAloudTooltip => 'Leer en voz alta';

  @override
  String get voiceStopReadingTooltip => 'Detener lectura';

  @override
  String get voiceSampleSentence =>
      'Así es como Blorple lee las respuestas en voz alta.';

  @override
  String get providerInputPriceLabel =>
      'Precio de entrada por 1M de tokens (USD, opcional)';

  @override
  String get providerOutputPriceLabel =>
      'Precio de salida por 1M de tokens (USD, opcional)';

  @override
  String get providerPriceInvalidError =>
      'Introduce un precio válido no negativo.';

  @override
  String get usageRemoteProviders => 'Proveedores remotos';

  @override
  String get usageMonthLabel => 'Mes';

  @override
  String usageTokensInOut(String input, String output) {
    return '$input entrada · $output salida';
  }

  @override
  String usageAboutCost(String amount) {
    return 'unos $amount';
  }

  @override
  String usageRepliesWithoutCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respuestas sin conteo',
      one: '1 respuesta sin conteo',
    );
    return '$_temp0';
  }

  @override
  String get usageClearAction => 'Borrar';

  @override
  String get usageClearTitle => '¿Borrar uso remoto?';

  @override
  String get usageClearBody =>
      'Elimina de este teléfono los conteos de tokens y costos registrados de proveedores remotos.';

  @override
  String get audioWorkspace => 'Espacio de audio';

  @override
  String get audioSource => 'Grabación';

  @override
  String get audioRecord => 'Grabar';

  @override
  String get audioUpload => 'Elegir un archivo';

  @override
  String get audioResume => 'Reanudar';

  @override
  String get audioPause => 'Pausar';

  @override
  String get audioPlay => 'Reproducir';

  @override
  String get audioStopSave => 'Detener y guardar';

  @override
  String get audioDiscard => 'Cancelar y eliminar';

  @override
  String get audioRename => 'Cambiar nombre';

  @override
  String get audioReplace => 'Elegir otra';

  @override
  String get transcribe => 'Transcribir';

  @override
  String get transcriptLanguage => 'Idioma hablado';

  @override
  String get transcriptLanguageAuto => 'Detectar automáticamente';

  @override
  String get transcriptModel => 'Modelo de voz';

  @override
  String get transcriptModelSetup => 'Descargar un modelo de voz';

  @override
  String transcriptModelWhy(String model) {
    return '$model convierte la voz en texto en este teléfono. La grabación nunca se sube.';
  }

  @override
  String get transcripts => 'Transcripciones';

  @override
  String get transcriptGone => 'Esta transcripción se eliminó.';

  @override
  String get transcriptReading => 'Leyendo la grabación';

  @override
  String transcriptProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String transcriptStoppedAt(String time) {
    return 'Detenida en $time';
  }

  @override
  String get transcriptContinue => 'Continuar';

  @override
  String get transcriptBusy => 'Ya se está transcribiendo otra grabación.';

  @override
  String get transcriptProblemMissing =>
      'La grabación ya no está en este teléfono. El texto se conserva.';

  @override
  String get transcriptProblemNoSound => 'Este archivo no tiene sonido.';

  @override
  String get transcriptProblemUnsupported =>
      'Este teléfono no puede leer este tipo de archivo de audio.';

  @override
  String get transcriptProblemTooLong =>
      'Las grabaciones pueden durar hasta 4 horas.';

  @override
  String get transcriptProblemBroken => 'Este archivo de audio está dañado.';

  @override
  String get transcriptProblemNoSpeech =>
      'No se encontró voz en esta grabación.';

  @override
  String get transcriptProblemNoModel =>
      'El modelo de voz no está en este teléfono.';

  @override
  String get transcriptProblemReplyRunning =>
      'Espera a que termine la respuesta del chat y continúa.';

  @override
  String get transcriptProblemLowMemory =>
      'No hay memoria libre suficiente para este modelo de voz. Cierra otras apps o elige uno más pequeño.';

  @override
  String get transcriptProblemEngine =>
      'El modelo de voz falló. Se conserva lo leído hasta ahora.';

  @override
  String get transcriptNotUnderstood => 'No se entendió';

  @override
  String get transcriptSpeakerChange => 'Cambio de voz (suposición)';

  @override
  String get transcriptGuessSpeakers => 'Suponer cambios de voz';

  @override
  String get transcriptHideSpeakers => 'Ocultar cambios de voz';

  @override
  String get transcriptSearch => 'Buscar en el texto';

  @override
  String get transcriptEdit => 'Editar texto';

  @override
  String get transcriptEditDone => 'Terminar edición';

  @override
  String get transcriptMore => 'Más';

  @override
  String get transcriptCopy => 'Copiar';

  @override
  String get transcriptCopied => 'Copiado';

  @override
  String get transcriptShare => 'Compartir';

  @override
  String get transcriptSaveFile => 'Guardar como archivo';

  @override
  String get transcriptFormatText => 'Texto';

  @override
  String get transcriptFormatSubtitles => 'Subtítulos (SRT)';

  @override
  String get transcriptAgain => 'Transcribir de nuevo';

  @override
  String get transcriptAgainMessage =>
      'El texto se escribe de nuevo y se pierden tus cambios.';

  @override
  String get transcriptDelete => 'Eliminar';

  @override
  String get transcriptDeleteMessage =>
      'El texto y la grabación se eliminan de este teléfono.';

  @override
  String get transcriptDeleteKnowledge =>
      '¿Eliminarla también de la base de conocimiento?';

  @override
  String get transcriptKeep => 'Conservar';

  @override
  String get transcriptNotes => 'Notas';

  @override
  String get transcriptNotesCreate => 'Crear notas';

  @override
  String get transcriptNotesAgain => 'Escribir las notas de nuevo';

  @override
  String get transcriptNotesActions => 'Tareas';

  @override
  String transcriptNotesPart(int part, int parts) {
    return 'Escribiendo notas, parte $part de $parts';
  }

  @override
  String get transcriptNotesFailed => 'No se pudieron escribir las notas.';

  @override
  String get transcriptNotesNoModel => 'Elige primero un modelo de chat.';

  @override
  String transcriptNotesRemote(String model) {
    return '¿Enviar el texto a $model?';
  }

  @override
  String get transcriptNotesRemoteMessage =>
      'Este modelo no se ejecuta en este teléfono. Toda la transcripción saldrá de él.';

  @override
  String get transcriptNotesSend => 'Enviar';

  @override
  String get transcriptKnowledgeAdd => 'Añadir al conocimiento';

  @override
  String get transcriptKnowledgeUpdate => 'Actualizar en el conocimiento';

  @override
  String get transcriptKnowledgeAdded => 'Añadida a la base de conocimiento';

  @override
  String get transcriptBack10 => 'Retroceder 10 segundos';

  @override
  String get transcriptForward10 => 'Avanzar 10 segundos';

  @override
  String transcriptOpenAt(String time) {
    return 'Abrir la grabación en $time';
  }

  @override
  String get transcriptSave => 'Guardar';

  @override
  String get computersTitle => 'Ordenadores';

  @override
  String get computersEmpty => 'Aún no hay ordenadores';

  @override
  String get computersEmptyHint =>
      'Ejecuta «blorple share-models» en tu ordenador y escanea su código';

  @override
  String get computersScan => 'Escanear un código';

  @override
  String get computersPaste => 'Pegar un enlace';

  @override
  String get computersFind => 'Buscar en esta red';

  @override
  String get computersStop => 'Detener';

  @override
  String get computersFound => 'En esta red';

  @override
  String get computersNoneFound => 'No se encontró ningún servidor de modelos';

  @override
  String get computersConnected => 'Conectado';

  @override
  String get computersUnreachable => 'No disponible';

  @override
  String get computersPairAgain => 'Vincular de nuevo';

  @override
  String get computersPair => 'Vincular';

  @override
  String get computersPaired => 'Vinculado';

  @override
  String get computersNoCode => 'No hay ningún código QR en esta foto';

  @override
  String get computersWrongCode => 'Este código no es de un ordenador';

  @override
  String get computersOtherCode => 'Este código es de otro ordenador';

  @override
  String get computersLink => 'Enlace';

  @override
  String computersEncrypted(String fingerprint) {
    return 'Cifrado · $fingerprint';
  }

  @override
  String get computersNotEncrypted =>
      'Sin cifrar: otras personas en esta red podrían leer tus mensajes';

  @override
  String computersModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modelos',
      one: '1 modelo',
      zero: 'Sin modelos',
    );
    return '$_temp0';
  }

  @override
  String get computersName => 'Nombre';

  @override
  String get computersFallback => 'Si no responde';

  @override
  String get computersFallbackNone => 'Mostrar un aviso';

  @override
  String get computersVision => 'Compatible con imágenes';

  @override
  String get computersTools => 'Compatible con herramientas';

  @override
  String get computersRemove => 'Eliminar';

  @override
  String computersRemoveTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get computersRemoveBody =>
      'Se borrará su clave de este teléfono. Para volver a usarlo, vincúlalo de nuevo.';

  @override
  String computersAnsweredHere(String computer, String model) {
    return '$computer no estaba disponible. Respondió $model en este teléfono.';
  }

  @override
  String get computersConnect => 'Conectar';

  @override
  String get computersRefused =>
      'Rechazado. Obtén un código nuevo en ese ordenador.';

  @override
  String get computersRetry => 'Reintentar';

  @override
  String get templateManagementTitle => 'Plantillas de mensajes';

  @override
  String get templateManagementCopied => 'Copiado al portapapeles';

  @override
  String get networkAuditTitle => 'Registro de auditoría de red';

  @override
  String get networkAuditRefresh => 'Actualizar';

  @override
  String get networkAuditEmpty =>
      'No se han registrado conexiones externas en esta sesión.';

  @override
  String get networkAuditPurposePairedHost => 'Ordenador vinculado';

  @override
  String get networkAuditPurposeHostDiscovery => 'Buscando ordenadores';

  @override
  String get promptLibraryTitle => 'Biblioteca de prompts del sistema';

  @override
  String get promptLibraryAdd => 'Añadir nuevo prompt';

  @override
  String get promptLibraryEmptyTitle => 'Aún no hay prompts guardados';

  @override
  String get promptLibraryEmptyBody =>
      'Crea prompts del sistema personalizados para\nreutilizarlos en tus chats.';

  @override
  String get promptLibraryCreate => 'Crear prompt';

  @override
  String get promptDetailsCreated => 'Prompt creado';

  @override
  String get promptDetailsUpdated => 'Prompt actualizado';

  @override
  String get promptDetailsDeleteTitle => '¿Eliminar prompt?';

  @override
  String promptDetailsDeleteBody(String title) {
    return '¿Seguro que quieres eliminar \"$title\"?';
  }

  @override
  String get promptDetailsNewTitle => 'Nuevo prompt del sistema';

  @override
  String get promptDetailsEditTitle => 'Editar prompt';

  @override
  String get promptDetailsDeleteTooltip => 'Eliminar prompt';

  @override
  String get promptDetailsDelete => 'Eliminar';

  @override
  String get promptDetailsSave => 'Guardar';

  @override
  String get promptDetailsSection => 'Detalles del prompt';

  @override
  String get promptDetailsTitleLabel => 'Título';

  @override
  String get promptDetailsTitleHint =>
      'p. ej., Experto en Python, Escritor creativo';

  @override
  String get promptDetailsTitleRequired => 'Introduce un título';

  @override
  String get promptDetailsInstructions => 'Instrucciones';

  @override
  String get promptDetailsInstructionsHelp =>
      'Define la personalidad y las reglas del modelo de IA.';

  @override
  String get promptDetailsContentHint => 'Eres un asistente útil que...';

  @override
  String get promptDetailsContentRequired =>
      'Introduce el contenido del prompt';

  @override
  String get notesDeleteTitle => '¿Eliminar nota?';

  @override
  String notesDeleteBody(String title) {
    return '\"$title\" se eliminará de este dispositivo.';
  }

  @override
  String get notesDelete => 'Eliminar';

  @override
  String get notesTitle => 'Notas';

  @override
  String get notesEmpty => 'Aún no hay notas';

  @override
  String get notesActions => 'Acciones de la nota';

  @override
  String get notesCopied => 'Nota copiada.';

  @override
  String get notesCopyText => 'Copiar texto';

  @override
  String get notesEditTitle => 'Editar nota';

  @override
  String get notesSave => 'Guardar';

  @override
  String get notesTitleLabel => 'Título';

  @override
  String get notesContentLabel => 'Nota';

  @override
  String get notesValidationError => 'Una nota necesita un título y texto.';

  @override
  String get docsTitle => 'Documentación';

  @override
  String get promptLabTitle => 'Laboratorio de prompts';

  @override
  String get promptLabDefaultSystemPrompt =>
      'Eres un ingeniero de software experto. Explica los conceptos con claridad.';

  @override
  String promptLabDefaultUserPrompt(String placeholder) {
    return 'Explica $placeholder con un ejemplo conciso.';
  }

  @override
  String get promptLabDefaultVariable => 'recursión en Dart';

  @override
  String promptLabOutputTokensMeasured(int count) {
    return '$count tokens de salida medidos';
  }

  @override
  String promptLabOutputTokensEstimated(int count) {
    return '$count tokens de salida estimados';
  }

  @override
  String get promptLabOutputTokensUnavailable =>
      'recuento de tokens de salida no disponible';

  @override
  String promptLabTokenRate(String rate) {
    return '$rate tokens/s';
  }

  @override
  String promptLabTokenRateEstimated(String rate) {
    return '$rate tokens/s (recuento de tokens estimado)';
  }

  @override
  String get promptLabTokenRateUnavailable =>
      'velocidad de tokens no disponible';

  @override
  String promptLabResultModel(String model) {
    return 'Modelo: $model';
  }

  @override
  String promptLabResultLatency(int ms) {
    return 'Latencia: $ms ms';
  }

  @override
  String promptLabResultMetrics(String tokens, String rate) {
    return 'Métricas: $tokens · $rate';
  }

  @override
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  ) {
    return 'Parámetros aplicados: temperature $temperature, top_p $topP, top_k $topK, max_tokens $maxTokens';
  }

  @override
  String promptLabExperimentFailed(String error) {
    return 'El experimento falló: $error';
  }

  @override
  String promptLabModelsLoadError(String error) {
    return 'No se pudieron cargar los modelos: $error';
  }

  @override
  String get promptLabNoModel => 'No hay ningún modelo ejecutable';

  @override
  String get promptLabModelSection => 'MODELO';

  @override
  String get promptLabSelectModel => 'Seleccionar modelo';

  @override
  String get promptLabSystemPrompt => 'Prompt del sistema';

  @override
  String get promptLabUserPromptTemplate => 'Plantilla de prompt del usuario';

  @override
  String promptLabUserPromptHelper(String placeholder) {
    return 'Usa $placeholder para insertar la variable de abajo.';
  }

  @override
  String get promptLabVariableValue => 'Valor de la variable';

  @override
  String get promptLabTemperatureHint =>
      'Los valores más altos aumentan la creatividad y la variedad.';

  @override
  String get promptLabTopPHint =>
      'Controla la diversidad mediante muestreo de núcleo.';

  @override
  String get promptLabTopK => 'Top K';

  @override
  String get promptLabTopKHint =>
      'Limita la selección de tokens a los K candidatos principales.';

  @override
  String get promptLabMaxTokens => 'Máx. tokens';

  @override
  String get promptLabReset => 'Restablecer';

  @override
  String get promptLabRunning => 'Ejecutando…';

  @override
  String get promptLabRun => 'Ejecutar experimento';

  @override
  String get promptLabOutput => 'Resultado del experimento';

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get diagnosticsCopyTooltip => 'Copiar';

  @override
  String get diagnosticsShareTooltip => 'Compartir';

  @override
  String get diagnosticsClearTooltip => 'Borrar';

  @override
  String get diagnosticsCopied => 'Diagnóstico copiado';

  @override
  String get diagnosticsShareSubject => 'Diagnóstico de Blorple';

  @override
  String get diagnosticsClearTitle => '¿Borrar diagnóstico?';

  @override
  String get diagnosticsClearBody =>
      'Elimina todos los diagnósticos de turnos guardados en este dispositivo.';

  @override
  String get diagnosticsClearAction => 'Borrar';

  @override
  String get diagnosticsCleared => 'Diagnóstico borrado';

  @override
  String get diagnosticsEmpty => 'Aún no hay diagnósticos';

  @override
  String get diagnosticsOutcomeCompleted => 'Completado';

  @override
  String get diagnosticsOutcomeCancelled => 'Cancelado';

  @override
  String get diagnosticsOutcomeThermalStop => 'Parada térmica';

  @override
  String get diagnosticsOutcomeBudgetStop => 'Límite de respuesta';

  @override
  String get diagnosticsOutcomeError => 'Error';

  @override
  String diagnosticsContextWindow(int tokens) {
    return '$tokens ctx';
  }

  @override
  String diagnosticsTtft(int ms) {
    return 'TTFT $ms ms';
  }

  @override
  String diagnosticsTokensPerSecond(String rate) {
    return '$rate tok/s';
  }

  @override
  String diagnosticsDurationSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String diagnosticsTokensInOut(String prompt, String completion) {
    return '$prompt entrada / $completion salida';
  }

  @override
  String diagnosticsMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes',
      one: '1 mensaje',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count herramientas',
      one: '1 herramienta',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTemplate(String name) {
    return 'Plantilla $name';
  }

  @override
  String diagnosticsThermal(String state) {
    return 'Térmico $state';
  }

  @override
  String get diagnosticsCompacted => 'Compactado';

  @override
  String get diagnosticsDropped => 'Descartado';

  @override
  String diagnosticsCompactedCount(int count) {
    return 'Compactado $count';
  }

  @override
  String diagnosticsDroppedCount(int count) {
    return 'Descartado $count';
  }

  @override
  String diagnosticsCompactionDuration(String label, int ms) {
    return '$label · $ms ms';
  }

  @override
  String get privacyNetworkTitle => 'Privacidad y red';

  @override
  String get privacyNetworkStrictActive => 'Modo sin conexión estricto activo';

  @override
  String get privacyNetworkLocalFirst => 'Inferencia local activa';

  @override
  String get privacyNetworkStrictMode => 'Modo sin conexión estricto';

  @override
  String get privacyNetworkExternalSection => 'Conexiones y servicios externos';

  @override
  String get privacyNetworkAutoUpdate =>
      'Comprobación automática de actualizaciones en GitHub';

  @override
  String get privacyNetworkAutoUpdateOffTitle =>
      '¿Desactivar actualizaciones automáticas?';

  @override
  String get privacyNetworkAutoUpdateOffBody =>
      'Blorple dejará de detectar automáticamente nuevas versiones de GitHub. Tendrás que buscar actualizaciones manualmente.';

  @override
  String get privacyNetworkTurnOff => 'Desactivar';

  @override
  String get privacyNetworkKeepOn => 'Mantener activado';

  @override
  String get privacyNetworkHuggingFace =>
      'Descubrimiento de modelos en Hugging Face';

  @override
  String get privacyNetworkWebSearch => 'Búsqueda web';

  @override
  String get privacyNetworkGitHubSkills =>
      'Instalación de habilidades desde GitHub';

  @override
  String get privacyNetworkMlKit => 'Google ML Kit';

  @override
  String get privacyNetworkBundledFonts => 'Fuentes locales integradas';

  @override
  String get privacyNetworkOfflineOnly => 'Solo sin conexión';

  @override
  String get activityLogTitle => 'Registro de actividad';

  @override
  String get activityLogExportTooltip => 'Exportar registros';

  @override
  String get activityLogClearTooltip => 'Borrar registros';

  @override
  String get activityLogExportTitle => 'Exportar registros de actividad';

  @override
  String get activityLogExportCsv => 'CSV (Excel/Hojas de cálculo)';

  @override
  String get activityLogExportJson => 'JSON (datos sin procesar)';

  @override
  String get activityLogExportCsvSubject => 'Registros de actividad (CSV)';

  @override
  String get activityLogExportJsonSubject => 'Registros de actividad (JSON)';

  @override
  String get activityLogExportText => 'Registros de actividad de Blorple';

  @override
  String activityLogExportFailed(String error) {
    return 'Error al exportar: $error';
  }

  @override
  String get activityLogSearchHint => 'Buscar en los registros...';

  @override
  String get activityLogFilterAll => 'Todo';

  @override
  String get activityLogFilterChats => 'Chats';

  @override
  String get activityLogFilterPrompts => 'Prompts';

  @override
  String get activityLogFilterSystem => 'Sistema';

  @override
  String get activityLogEmpty => 'Aún no hay registros de actividad';

  @override
  String get activityLogNoMatches => 'No se encontraron registros coincidentes';

  @override
  String get activityLogUnknownAction => 'Desconocido';

  @override
  String get activityLogCopied =>
      'Detalles del registro copiados al portapapeles';

  @override
  String get activityLogToday => 'Hoy';

  @override
  String get activityLogYesterday => 'Ayer';

  @override
  String get activityLogClearTitle => '¿Borrar el registro de actividad?';

  @override
  String get activityLogClearBody =>
      'Esto eliminará permanentemente todo tu historial de actividad. Esta acción no se puede deshacer.';

  @override
  String get activityLogClear => 'Borrar';

  @override
  String get toolPermissionsTitle => 'Conectores';

  @override
  String get toolPermissionsToolsTab => 'Herramientas';

  @override
  String get toolPermissionsAppPermissionsTab => 'Permisos de apps';

  @override
  String get toolPermissionsContextSection => 'Contexto y dispositivo';

  @override
  String get toolPermissionsProductivitySection =>
      'Productividad y conocimiento';

  @override
  String get toolPermissionsAgentsSection => 'Agentes y automatización';

  @override
  String get toolPermissionsLinksSection => 'Enlaces y red local';

  @override
  String get toolPermissionsLocalFolder =>
      'Carpeta local / Bóveda de conocimiento';

  @override
  String get toolPermissionsLocalApi => 'API local / Endpoints de LAN';

  @override
  String get toolPermissionsLoopbackOnly =>
      'Solo loopback · bloqueado por Sin conexión estricto';

  @override
  String get toolPermissionsLanBadge => 'LAN';

  @override
  String get toolPermissionsRuntimeTitle =>
      'Fecha, hora y telemetría siempre activas';

  @override
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  ) {
    return '$date · $time · $battery% batería · $thermal';
  }

  @override
  String get toolPermissionsBadgeBlocked => 'Bloqueado';

  @override
  String get toolPermissionsBadgeOffline => 'Sin conexión';

  @override
  String get toolPermissionsBadgeLan => 'LAN';

  @override
  String get toolPermissionsBadgeApp => 'App';

  @override
  String get toolPermissionsBadgeInternet => 'Internet';

  @override
  String toolPermissionsPersonasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get toolPermissionsAppBanner =>
      'Blorple detecta las aplicaciones predeterminadas reales de tu teléfono. Toca cualquier app para configurar capacidades de lectura/escritura, conceder permisos del sistema o desbloquear Ajustes restringidos de Android.';

  @override
  String get toolPermissionsDefaultApp => 'App predeterminada';

  @override
  String toolPermissionsNoAppFound(String app) {
    return 'No se encontró ninguna app para $app';
  }

  @override
  String get appearanceThemesTitle => 'Apariencia y temas';

  @override
  String get appearancePreviewUser => '¡Hola! ¿Qué te parece el nuevo diseño?';

  @override
  String get appearancePreviewAssistant =>
      'Liquid Glass limpio con vista previa instantánea.';

  @override
  String get appearanceThemeSection => 'Tema';

  @override
  String get appearanceUserBubbleColor => 'Color de la burbuja del usuario';

  @override
  String get appearanceReset => 'Restablecer';

  @override
  String get appearanceTypographyLayout => 'Tipografía y diseño';

  @override
  String get appearanceBehavior => 'Comportamiento';

  @override
  String get appearanceFontSize => 'Tamaño de fuente';

  @override
  String get appearanceBubbleRadius => 'Radio de la burbuja';

  @override
  String get appearancePadding => 'Relleno';

  @override
  String get appearanceHapticFeedback => 'Vibración táctil';

  @override
  String get appearanceShowAvatars => 'Mostrar avatares';

  @override
  String get appearanceAnimatedIcons => 'Iconos animados';

  @override
  String get appearanceAsciiAnimations => 'Animaciones ASCII';

  @override
  String get appearanceThemeLight => 'Claro';

  @override
  String get appearanceThemeDark => 'Oscuro';

  @override
  String get appearanceThemeSystem => 'Sistema';

  @override
  String appearanceThemeSemantics(String theme) {
    return 'Tema $theme';
  }

  @override
  String appearancePresetSemantics(String name) {
    return 'Preajuste $name';
  }

  @override
  String get benchmarkTitle => 'Evaluación de rendimiento';

  @override
  String get benchmarkShareTooltip => 'Compartir resultado de la evaluación';

  @override
  String benchmarkShareText(
    String model,
    String backend,
    String tps,
    int ttft,
    int tokens,
    String seconds,
    String arch,
    String thermal,
  ) {
    return 'Evaluación en el dispositivo de Blorple\nModelo: $model\nBackend: $backend\nVelocidad de decodificación: $tps tok/s\nTiempo hasta el primer token: $ttft ms\nTokens: $tokens en $seconds s\nArquitectura: $arch$thermal';
  }

  @override
  String benchmarkShareThermalSuffix(String state) {
    return ' · Térmico: $state';
  }

  @override
  String benchmarkShareSubject(String model) {
    return 'Evaluación de Blorple · $model';
  }

  @override
  String get benchmarkClearHistoryTooltip => 'Borrar historial';

  @override
  String get benchmarkClearHistoryTitle =>
      '¿Borrar el historial de evaluaciones?';

  @override
  String get benchmarkClearHistoryBody =>
      'Esto eliminará todos los registros de rendimiento locales anteriores.';

  @override
  String get benchmarkClearAction => 'Borrar';

  @override
  String get benchmarkTargetModel => 'Modelo objetivo de la evaluación';

  @override
  String get benchmarkNoModels =>
      'No hay modelos descargados ni conectados. Ve al Catálogo para descargar un modelo o inicia Ollama para realizar una evaluación.';

  @override
  String benchmarkRuntimeNote(String backend) {
    return 'Entorno de ejecución: $backend. El comportamiento de red sigue el endpoint configurado y la política Sin conexión estricto.';
  }

  @override
  String benchmarkModelsLoadError(String error) {
    return 'Error al cargar los modelos: $error';
  }

  @override
  String get benchmarkScenario => 'Escenario de la evaluación';

  @override
  String get benchmarkQuickTest => 'Prueba rápida';

  @override
  String get benchmarkComplexReasoning => 'Razonamiento complejo';

  @override
  String get benchmarkCustomPrompt => 'Prompt personalizado';

  @override
  String get benchmarkCustomPromptHint =>
      'Escribe un prompt de prueba personalizado...';

  @override
  String get benchmarkDefaultCustomPrompt =>
      'Escribe brevemente un lema de tres palabras para un programa de IA.';

  @override
  String get benchmarkStart => 'Iniciar prueba de rendimiento';

  @override
  String get benchmarkSelectModelFirst =>
      'Selecciona o descarga un modelo primero.';

  @override
  String get benchmarkStatusConnecting => 'Conectando con el modelo...';

  @override
  String get benchmarkStatusRunningPrompt =>
      'Ejecutando prompt de prueba (midiendo TTFT)...';

  @override
  String get benchmarkStatusGenerating => 'Generando tokens...';

  @override
  String get benchmarkStatusCompleted => '¡Completado!';

  @override
  String benchmarkStatusError(String error) {
    return 'Error: $error';
  }

  @override
  String get benchmarkLiveSpeed => 'Velocidad en vivo';

  @override
  String get benchmarkApproxLiveTokens => 'Tokens en vivo aprox.';

  @override
  String get benchmarkElapsedTime => 'Tiempo transcurrido';

  @override
  String benchmarkTpsValue(String rate) {
    return '$rate t/s';
  }

  @override
  String benchmarkApproxTokens(int count) {
    return '~$count tokens';
  }

  @override
  String benchmarkElapsedSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get benchmarkLatestResults => 'Últimos resultados';

  @override
  String get benchmarkGenerationSpeed => 'Velocidad de generación';

  @override
  String get benchmarkTimeToFirstToken => 'Tiempo hasta el 1.er token';

  @override
  String get benchmarkEstimatedOutput => 'Tamaño de salida estimado';

  @override
  String get benchmarkMeasuredOutput => 'Tamaño de salida medido';

  @override
  String get benchmarkTotalDuration => 'Duración total';

  @override
  String benchmarkTokenCount(int count) {
    return '$count tokens';
  }

  @override
  String get benchmarkCopyReport => 'Copiar informe de compatibilidad';

  @override
  String get benchmarkCopyReportNote =>
      'Copia los datos del hardware y estas cifras de velocidad al portapapeles. No se incluyen prompts ni salidas y no se sube nada; pégalo en un informe de GitHub si quieres.';

  @override
  String get benchmarkReportCopied =>
      'Informe copiado. No se subió nada; pégalo en un informe de compatibilidad de GitHub si quieres compartirlo.';

  @override
  String benchmarkReportFailed(String error) {
    return 'No se pudo crear el informe: $error';
  }

  @override
  String get benchmarkHistoryTitle => 'Historial de evaluaciones';

  @override
  String get benchmarkNoPastRuns => 'No hay ejecuciones anteriores';

  @override
  String benchmarkHistorySummary(String tps, int ttft) {
    return '$tps t/s • ${ttft}ms TTFT';
  }

  @override
  String benchmarkHistoryModel(String model, String promptType) {
    return 'Modelo: $model ($promptType)';
  }

  @override
  String benchmarkHistoryDate(String date) {
    return 'Fecha: $date';
  }

  @override
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  ) {
    return 'Backend: $backend · Dispositivo: $device$thermal';
  }

  @override
  String benchmarkHistoryThermalSuffix(String state) {
    return ' · Térmico: $state';
  }

  @override
  String get benchmarkTokenCountEstimated =>
      'El recuento de tokens es estimado.';
}
