// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Alloy';

  @override
  String get homeTitle => 'Inicio';

  @override
  String get discoverTitle => 'Descubrir';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryTracks => 'Pistas';

  @override
  String get libraryPlaylists => 'Listas';

  @override
  String get libraryArtists => 'Artistas';

  @override
  String get libraryAlbums => 'Álbumes';

  @override
  String get libraryOptions => 'Opciones de la biblioteca';

  @override
  String get search => 'Buscar';

  @override
  String get searchHint => 'Pistas, álbumes, artistas';

  @override
  String get noSearchResults => 'Sin resultados';

  @override
  String get recentSearches => 'Búsquedas recientes';

  @override
  String get clearHistory => 'Borrar historial';

  @override
  String get sortBy => 'Ordenar';

  @override
  String get sortTitleAscending => 'A-Z';

  @override
  String get sortTitleDescending => 'Z-A';

  @override
  String get sortOldestAdded => 'Más antiguos';

  @override
  String get sortAlbum => 'Álbum';

  @override
  String get sortArtist => 'Artista';

  @override
  String get sortDuration => 'Duración';

  @override
  String get sortYearNewest => 'Año, más reciente';

  @override
  String get sortYearOldest => 'Año, más antiguo';

  @override
  String get mostTracks => 'Más pistas';

  @override
  String get mostAlbums => 'Más álbumes';

  @override
  String get showDuration => 'Mostrar duración';

  @override
  String get libraryView => 'Vista';

  @override
  String get viewCircles => 'Círculos';

  @override
  String get viewRounded => 'Redondeado';

  @override
  String get viewList => 'Lista';

  @override
  String get viewGrid => 'Cuadrícula';

  @override
  String get libraryColumns => 'Columnas';

  @override
  String get libraryGroupBy => 'Agrupar por';

  @override
  String get songArtist => 'Artista de la canción';

  @override
  String get hideUnknown => 'Ocultar <desconocido>';

  @override
  String get splitCollaborations => 'Separar colaboraciones';

  @override
  String get libraryTabs => 'Pestañas';

  @override
  String get libraryTabsHint =>
      'Muestra, oculta y reordena las pestañas de la biblioteca';

  @override
  String get genres => 'Géneros';

  @override
  String get libraryTabSize => 'Tamaño de la pestaña';

  @override
  String get tabSizeLarge => 'Grande';

  @override
  String get tabSizeMedium => 'Mediano';

  @override
  String get tabSizeSmall => 'Pequeño';

  @override
  String get unknownArtist => '<desconocido>';

  @override
  String get appearanceTitle => 'Apariencia';

  @override
  String get generalTitle => 'General';

  @override
  String get accentColor => 'Color de acento';

  @override
  String get iconsSection => 'Iconos';

  @override
  String get appIconSection => 'Icono de la app';

  @override
  String get appIconHint => 'El nuevo icono se aplica al salir de Alloy.';

  @override
  String get iconNameDefault => 'Predeterminado';

  @override
  String get iconNameCpunk => 'cpunk';

  @override
  String get accentFromIcon => 'Color del icono';

  @override
  String get systemColors => 'Colores del sistema';

  @override
  String get accentSourceCover => 'Color de la portada';

  @override
  String get accentSourceNote => 'El acento tiene un solo origen a la vez.';

  @override
  String get accentSourceCoverHint =>
      'Usa el color principal de la portada de la canción actual como color de acento de la app. Como toda la app se vuelve a pintar al cambiar de canción, las animaciones pueden ir más lentas.';

  @override
  String get bottomBarSection => 'Barra inferior';

  @override
  String get bottomBarHint =>
      'Arrastra para cambiar el orden de las pestañas (arriba = izquierda).';

  @override
  String get searchInBar => 'Búsqueda en la barra';

  @override
  String get searchInBarSubtitle =>
      'Una lupa al final de la barra inferior: la búsqueda se abre con el teclado listo.';

  @override
  String get openAppOn => 'Abrir Alloy en';

  @override
  String get libraryStartTab => 'En Biblioteca, la pestaña';

  @override
  String get activeTabPill => 'Píldora de la pestaña activa';

  @override
  String get activeTabPillIconColors => 'Los colores de tu icono';

  @override
  String get activeTabPillAccent => 'Acento';

  @override
  String get activeTabPillCover => 'Color del álbum';

  @override
  String appearanceSummary(String iconPack) {
    return 'Color de acento · $iconPack';
  }

  @override
  String homeSectionsSummary(int visible, int total) {
    return '$visible de $total secciones visibles';
  }

  @override
  String widgetAppearanceSummary(String shape, String background) {
    return '$shape · $background';
  }

  @override
  String get iconPackLucide => 'Lucide';

  @override
  String get iconPackMaterial => 'Material';

  @override
  String get widgetTitle => 'Widget';

  @override
  String get optionBar => 'Barra';

  @override
  String get optionBlurredCover => 'Portada difuminada';

  @override
  String get optionCoverColor => 'Color de la portada';

  @override
  String get optionDark => 'Oscuro';

  @override
  String get shapeSection => 'Forma';

  @override
  String get backgroundSection => 'Fondo';

  @override
  String get playButtonSection => 'Botón de play';

  @override
  String get coverSection => 'Portada';

  @override
  String get previousNext => 'Anterior y siguiente';

  @override
  String get widgetShapeSquare => 'Cuadrado';

  @override
  String get widgetShapeCoverEdge => 'Portada al borde';

  @override
  String get widgetBackgroundTranslucent => 'Translúcido';

  @override
  String get widgetPlayWhite => 'Blanco';

  @override
  String get widgetPlayAccent => 'Acento';

  @override
  String get widgetCoverDescription => 'La portada de la canción en el widget';

  @override
  String get widgetPreviousNextDescription =>
      'Los botones de anterior y siguiente junto a play';

  @override
  String get widgetTime => 'Tiempo';

  @override
  String get widgetTimeDescription =>
      'Tiempo transcurrido y total, avanzando mientras suena';

  @override
  String get widgetPreviewTitle => 'Viaje nocturno';

  @override
  String get widgetPreviewArtist => 'Alloy';

  @override
  String get widgetPreviewHint =>
      'Un widget bajo mantiene los controles en fila; si es más alto, el cuadrado los apila. Si es estrecho oculta anterior y siguiente (Android 12+).';

  @override
  String get homeHeaderSection => 'Cabecera';

  @override
  String get homeHeaderTitle => 'Título';

  @override
  String get homeHeaderLogo => 'Logotipo';

  @override
  String get homeHeaderIconGlow => 'Brillo del icono';

  @override
  String get homeHeaderCoverGlow => 'Brillo de la portada';

  @override
  String get homeSectionsHint =>
      'Arrastra para cambiar el orden; desactiva lo que no quieras ver.';

  @override
  String get homeSectionQuickAccess => 'Acceso rápido';

  @override
  String get homeSectionRecentlyPlayed => 'Reproducido hace poco';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get globalLanguage => 'Idioma de la app';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get musicAndStorageTitle => 'Música y almacenamiento';

  @override
  String get musicFolders => 'Carpetas de música';

  @override
  String get chooseFolderHint => 'Dónde busca Alloy tu música';

  @override
  String get rescanLibraryHint => 'Busca archivos nuevos en la misma carpeta';

  @override
  String get downloadFolderSection => 'Descargas';

  @override
  String get downloadFolderTitle => 'Carpeta de descargas';

  @override
  String get downloadFolderDefault => 'Descargas/Alloy';

  @override
  String get downloadFolderPickFailed =>
      'No se pudo elegir la carpeta de descargas.';

  @override
  String get downloadFolderSheetHint =>
      'Elige dónde se guarda la música descargada';

  @override
  String trackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistas',
      one: '1 pista',
      zero: 'Sin pistas',
    );
    return '$_temp0';
  }

  @override
  String albumCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count álbumes',
      one: '1 álbum',
      zero: 'Sin álbumes',
    );
    return '$_temp0';
  }

  @override
  String libraryStats(String tracks, String albums) {
    return '$tracks · $albums';
  }

  @override
  String musicStorageSummary(String tracks, String albums, String size) {
    return '$tracks · $albums · $size';
  }

  @override
  String get storageLibrarySize => 'Tamaño de la biblioteca';

  @override
  String storageFreeSpace(String size) {
    return '$size libres en el dispositivo';
  }

  @override
  String get musicAccessSection => 'Acceso a la música';

  @override
  String get musicAccessDeniedTitle => 'Alloy no puede leer tu música';

  @override
  String get musicAccessGranted => 'Alloy puede leer tu música';

  @override
  String get musicAccessGrantedBody =>
      'El acceso a audio está activo. Vuelve a escanear la carpeta cuando añadas archivos.';

  @override
  String get musicAccessDeniedBody =>
      'Activa el acceso a audio para que Alloy pueda leer la música guardada en este dispositivo.';

  @override
  String get musicAccessAllow => 'Permitir acceso';

  @override
  String get musicAccessOpenSettings => 'Abrir ajustes del sistema';

  @override
  String get deviceScanSection => 'Escaneo del dispositivo';

  @override
  String get scanDevice => 'Escanear dispositivo';

  @override
  String get scanDeviceHint =>
      'Busca la música del teléfono y salta las carpetas que no son música';

  @override
  String scanDeviceProgress(int read, int found) {
    return 'Escaneando $read de $found';
  }

  @override
  String get excludedFoldersTitle => 'Carpetas excluidas';

  @override
  String excludedFoldersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas personalizadas',
      one: '1 carpeta personalizada',
      zero: 'Solo las automáticas',
    );
    return '$_temp0';
  }

  @override
  String get excludedFoldersBody =>
      'El escaneo del dispositivo salta estas carpetas y las que añadas aquí, por nombre o ruta.';

  @override
  String get excludedFoldersAddHint => 'Nombre o ruta de la carpeta';

  @override
  String get excludedFoldersAddAction => 'Añadir carpeta';

  @override
  String get excludedFoldersCustomSection => 'Tus carpetas';

  @override
  String get excludedFoldersEmpty => 'Aún no hay carpetas añadidas.';

  @override
  String get excludedFoldersAutomaticSection => 'Siempre se saltan';

  @override
  String get excludedFoldersRemove => 'Quitar carpeta';

  @override
  String get storageCleanupSection => 'Espacio libre';

  @override
  String get duplicatesTitle => 'Duplicados';

  @override
  String get duplicatesSubtitle => 'La misma canción más de una vez';

  @override
  String duplicatesSummary(int count, String size) {
    return '$count · $size';
  }

  @override
  String get duplicatesEmpty => 'No hay duplicados';

  @override
  String duplicatesCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias',
      one: '1 copia',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesKeep => 'No borrar';

  @override
  String get duplicatesInclude => 'Incluir';

  @override
  String duplicatesDeleteCopies(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count copias',
      one: 'Eliminar 1 copia',
    );
    return '$_temp0 · $size';
  }

  @override
  String get duplicatesDeleteTitle => '¿Eliminar copias?';

  @override
  String duplicatesDeleteConfirm(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Borrar $count archivos ($size) de este dispositivo? No se puede deshacer.',
      one:
          '¿Borrar 1 archivo ($size) de este dispositivo? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesVersionsNote =>
      'Las versiones distintas («Live», «Remix», «Acústico»...) no cuentan como duplicados.';

  @override
  String get duplicatesKeptNote =>
      'Las listas, los favoritos y el historial de reproducciones pasan a la copia que se queda.';

  @override
  String get notListenedTitle => 'Sin escuchar';

  @override
  String get notListenedSubtitle => 'Las que te saltas o nunca terminas';

  @override
  String notListenedSummary(int count, String size) {
    return '$count · $size';
  }

  @override
  String get notListenedEmpty => 'Todas las pistas se han reproducido';

  @override
  String notListenedTabAll(int count) {
    return 'Todas $count';
  }

  @override
  String notListenedTabPassed(int count) {
    return 'Pasadas $count';
  }

  @override
  String notListenedTabUnfinished(int count) {
    return 'Sin terminar $count';
  }

  @override
  String get notListenedDescription =>
      'Pistas que están en el dispositivo y no escuchas. Las más grandes primero.';

  @override
  String get notListenedBadge => 'Nunca la terminaste';

  @override
  String notListenedAddedOn(String date) {
    return 'añadida en $date';
  }

  @override
  String notListenedDelete(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count pistas',
      one: 'Eliminar 1 pista',
    );
    return '$_temp0 · $size';
  }

  @override
  String get notListenedDeleteTitle => '¿Eliminar pistas?';

  @override
  String notListenedDeleteConfirm(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Borrar $count pistas ($size) de este dispositivo? No se puede deshacer.',
      one: '¿Borrar 1 pista ($size) de este dispositivo? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get notListenedEmptyAll => 'Sin pistas';

  @override
  String get notListenedEmptyPassed => 'Aún no hay pistas pasadas';

  @override
  String get notListenedEmptyUnfinished => 'No queda nada sin terminar';

  @override
  String get meTitle => 'Yo';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get preferencesSection => 'Preferencias';

  @override
  String get libraryDataSection => 'Biblioteca y datos';

  @override
  String get appSection => 'Aplicación';

  @override
  String get privacyTitle => 'Privacidad';

  @override
  String get privacySummary =>
      'Sin cuentas ni telemetría. Todo se queda en este dispositivo.';

  @override
  String get privacyDataSection => 'Tus datos';

  @override
  String get privacyLocalBody =>
      'Alloy no tiene cuentas, telemetría ni rastreo. Tu biblioteca, tus listas y tus ajustes viven solo en este dispositivo.';

  @override
  String get privacyOfflineBody =>
      'La app funciona completamente sin conexión. No se sube nada y no hay servicios de analítica.';

  @override
  String get privacyLicensesSection => 'Código abierto';

  @override
  String get openSourceLicenses => 'Licencias de código abierto';

  @override
  String get openSourceLicensesHint => 'Fuentes y otro software incluido';

  @override
  String get audioTitle => 'Audio';

  @override
  String get audioOutputTitle => 'Salida de audio';

  @override
  String get audioOutputSystemHint =>
      'Android decide la ruta. Esto muestra la salida en uso.';

  @override
  String get audioOutputSystemSettings => 'Abrir ajustes de sonido';

  @override
  String get audioOutputEmpty => 'No hay salidas de audio disponibles.';

  @override
  String get audioOutputAutomatic => 'Predeterminada del sistema';

  @override
  String get audioOutputThisDevice => 'Este dispositivo';

  @override
  String get audioOutputHeadphones => 'Auriculares';

  @override
  String get audioOutputBluetooth => 'Bluetooth';

  @override
  String get audioOutputUsb => 'USB';

  @override
  String get audioOutputOther => 'Otra salida';

  @override
  String get audioOutputFailed => 'No se pudo cambiar la salida de audio';

  @override
  String get audioOutputSettingsFailed =>
      'No se pudieron abrir los ajustes de sonido';

  @override
  String get equalizerSection => 'Ecualizador';

  @override
  String get equalizerPresetsSection => 'Ajustes';

  @override
  String get equalizerBandsSection => 'Bandas';

  @override
  String get equalizerEnabledTitle => 'Ecualizador activo';

  @override
  String get equalizerEnabledDescription => 'Aplica la curva a la salida.';

  @override
  String get equalizerReset => 'Restablecer';

  @override
  String get equalizerPresetBassBoost => 'Graves reforzados';

  @override
  String get equalizerPresetTrebleBoost => 'Agudos reforzados';

  @override
  String get equalizerPresetDance => 'Dance';

  @override
  String get equalizerPresetClassical => 'Clásica';

  @override
  String get equalizerPresetRock => 'Rock';

  @override
  String get equalizerPresetPop => 'Pop';

  @override
  String get equalizerPresetJazz => 'Jazz';

  @override
  String get equalizerPresetFlat => 'Plana';

  @override
  String get equalizerPresetCustom => 'Personalizada';

  @override
  String get audioPendingHint =>
      'Las opciones de reproducción de abajo están diseñadas, pero aún no están conectadas al reproductor.';

  @override
  String get audioSpeedSection => 'Velocidad';

  @override
  String get audioSpeedHint => 'Las voces mantienen su tono';

  @override
  String get audioPitchSection => 'Tono';

  @override
  String get audioPitchDescription =>
      'Cambia la tonalidad, no la velocidad: toca junto a otra afinación.';

  @override
  String get audioCrossfadeSection => 'Fundido entre canciones';

  @override
  String get audioCrossfadeDescription =>
      'El final de una canción se funde con el inicio de la siguiente.';

  @override
  String get aboutTitle => 'Acerca de';

  @override
  String get aboutDescription =>
      'Alloy es tu reproductor de música local. Reproduce las pistas que ya tienes, guardadas en este dispositivo, sin cuentas y sin que nada salga de él.';

  @override
  String get versionLabel => 'Versión';

  @override
  String get comingSoon => 'Próximamente';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get chooseFolder => 'Elegir carpeta';

  @override
  String get scanning => 'Escaneando…';

  @override
  String get noTracksFound => 'No se encontraron pistas';

  @override
  String get error => 'Error';

  @override
  String get errorTitle => 'Algo salió mal';

  @override
  String get errorMessage =>
      'Alloy encontró un problema inesperado. Reinicia la app para seguir escuchando.';

  @override
  String get errorRestart => 'Reiniciar';

  @override
  String get errorDetails => 'Detalles';

  @override
  String get next => 'Siguiente';

  @override
  String get retry => 'Reintentar';

  @override
  String get close => 'Cerrar';

  @override
  String get share => 'Compartir';

  @override
  String get queue => 'Cola';

  @override
  String get queueEmpty => 'La cola está vacía';

  @override
  String get previous => 'Anterior';

  @override
  String get stopPlayback => 'Detener la reproducción';

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get sleepTimer => 'Temporizador de sueño';

  @override
  String get sleepTimerEndOfTrack => 'Al final de esta pista';

  @override
  String get sleepTimerCustom => 'Tiempo personalizado';

  @override
  String sleepTimerMinutes(int count) {
    return '$count min';
  }

  @override
  String get nowPlaying => 'Reproduciendo ahora';

  @override
  String get shuffle => 'Aleatorio';

  @override
  String get repeat => 'Repetir';

  @override
  String get repeatOne => 'Repetir una';

  @override
  String get repeatOff => 'Repetir desactivado';

  @override
  String get playNext => 'Reproducir a continuación';

  @override
  String get addToQueue => 'Añadir a la cola';

  @override
  String queuePosition(int position, int total) {
    return '$position de $total';
  }

  @override
  String audioQuality(String sampleRate, String bitrate, String format) {
    return '$sampleRate kHz · $bitrate kbps · $format';
  }

  @override
  String get shuffleAll => 'Aleatorio';

  @override
  String get favorites => 'Favoritos';

  @override
  String get rescanLibrary => 'Volver a escanear la biblioteca';

  @override
  String get recentlyAdded => 'Añadidos recientes';

  @override
  String get topPlayed => 'Más reproducidas';

  @override
  String get topPlayedEmpty => 'Aún no hay reproducciones';

  @override
  String get discoverBack => 'Anterior';

  @override
  String get discoverPass => 'Pasar';

  @override
  String get discoverSave => 'Guardar';

  @override
  String get discoverDiveIn => 'Completa';

  @override
  String get discoverNew => 'Nuevas';

  @override
  String get discoverForgotten => 'Olvidadas';

  @override
  String get discoverSecondGo => 'Segunda oportunidad';

  @override
  String get discoverEmptyFilter => 'No hay pistas en este filtro';

  @override
  String get discoverPlayOnOpening => 'Reproducir al abrir';

  @override
  String get discoverPlayOnOpeningSubtitle =>
      'La previsualización empieza al abrir Descubrir. Apagado: espera a reproducir.';

  @override
  String get discoverBackToMusicOnLeaving => 'Volver a tu música al salir';

  @override
  String get discoverBackToMusicOnLeavingSubtitle =>
      'Tu cola vuelve donde estaba al salir de Descubrir. Apagado: lo que sonaba en Descubrir sigue sonando.';

  @override
  String get mixesForYou => 'Mezclas para ti';

  @override
  String get mixOnRotationTitle => 'Tu rotación';

  @override
  String get mixOnRotationSubtitle => 'Lo que más escuchas ahora';

  @override
  String get mixDeepCutsTitle => 'Joyas ocultas';

  @override
  String get mixDeepCutsSubtitle => 'Tesoros escondidos en tu biblioteca';

  @override
  String get mostPlayed => 'Más escuchadas';

  @override
  String get week => 'Semana';

  @override
  String get month => 'Mes';

  @override
  String playCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
      zero: 'Sin reproducciones',
    );
    return '$_temp0';
  }

  @override
  String get seeAll => 'Ver todas';

  @override
  String get seeLess => 'Ver menos';

  @override
  String get activity => 'Actividad';

  @override
  String get statistics => 'Estadísticas';

  @override
  String get today => 'Hoy';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get streak => 'Racha';

  @override
  String dayCount(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
      zero: '0 días',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get totalLength => 'Duración';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String get lyrics => 'Letras';

  @override
  String get lyricsSynced => 'Sincronizadas';

  @override
  String get lyricsTextOnly => 'Solo texto';

  @override
  String get lyricsNone => 'Sin letra';

  @override
  String lyricsStat(int count, int percent) {
    return '$count · $percent%';
  }

  @override
  String get lyricsNotFound => 'No hay letra para esta canción';

  @override
  String get writeOrPaste => 'Escribir o pegar';

  @override
  String get importLrc => 'Importar .lrc';

  @override
  String get itsInstrumental => 'Es instrumental';

  @override
  String get lyricsOptions => 'Opciones de letra';

  @override
  String get searchSyncedLyrics => 'Buscar letras sincronizadas por defecto';

  @override
  String get searchSyncedLyricsDescription =>
      'Si se desactiva, solo se usan las letras guardadas en los metadatos del archivo.';

  @override
  String get translateLyrics => 'Traducir a tu idioma automáticamente';

  @override
  String get translateLyricsDescription =>
      'La traducción aparece bajo cada línea con Google Translate.';

  @override
  String get lyricsTranslationSection => 'Traducción de letras';

  @override
  String get autoTranslateLyrics => 'Traducir letras automáticamente';

  @override
  String get autoTranslateLyricsSubtitle =>
      'Muestra una traducción bajo cada línea al abrir la letra.';

  @override
  String get translationLanguage => 'Idioma de traducción';

  @override
  String get translationUnavailable => 'Traducción no disponible';

  @override
  String get translatingLyrics => 'Traduciendo…';

  @override
  String get playlist => 'Lista';

  @override
  String get playlistsEmpty => 'Tus listas aparecen aquí';

  @override
  String get createPlaylist => 'Nueva lista';

  @override
  String get renamePlaylist => 'Renombrar lista';

  @override
  String get playlistName => 'Nombre de la lista';

  @override
  String get deletePlaylist => 'Eliminar lista';

  @override
  String deletePlaylistConfirm(String name) {
    return '¿Eliminar «$name»? Sus pistas siguen en tu biblioteca.';
  }

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get playlistEmpty => 'Esta lista está vacía';

  @override
  String get addToPlaylist => 'Añadir a la lista';

  @override
  String get newPlaylistName => 'Nombre de la nueva lista';

  @override
  String get favorite => 'Favorito';

  @override
  String get unfavorite => 'Quitar de favoritos';

  @override
  String get viewAlbum => 'Ver álbum';

  @override
  String get viewArtist => 'Ver artista';

  @override
  String get shareSong => 'Compartir canción';

  @override
  String get shareCardCover => 'Portada';

  @override
  String get shareCardDetails => 'Detalles';

  @override
  String get shareCardLyrics => 'Letras';

  @override
  String get shareFormatStory => 'Story';

  @override
  String get shareFormatSquare => 'Cuadrado';

  @override
  String get shareWithAudio => 'Con audio';

  @override
  String get sharePickLines => 'Elegir líneas';

  @override
  String get sharePickLinesHint => 'Toca la primera línea y luego la última.';

  @override
  String get shareDone => 'Listo';

  @override
  String get shareStarts => 'Empieza';

  @override
  String get shareEnds => 'Termina';

  @override
  String shareSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String shareSegmentSummary(int seconds, int total) {
    return '$seconds s de $total';
  }

  @override
  String get shareSegmentHint =>
      'Arrastra la selección para moverla y sus extremos para recortarla.';

  @override
  String get sharePreview => 'Escuchar';

  @override
  String get shareStopPreview => 'Detener';

  @override
  String get sharePreviewUnavailable => 'No se pudo reproducir el tramo';

  @override
  String shareLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas',
      one: '1 línea',
      zero: 'Sin líneas',
    );
    return '$_temp0';
  }

  @override
  String get shareLineHint =>
      'O toca las líneas: fuera del tramo lo amplían; en un extremo, lo acortan.';

  @override
  String get shareCopyText => 'Copiar texto';

  @override
  String get shareCopied => 'Texto copiado';

  @override
  String get shareSaved => 'Archivos guardados';

  @override
  String shareSavedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String get shareSaveFailed => 'No se pudieron guardar los archivos';

  @override
  String get shareShareFailed => 'No se pudo compartir';

  @override
  String get sharePreparing => 'Preparando…';

  @override
  String get shareNoLyrics => 'No hay letras para elegir';

  @override
  String get shareNoAudio => 'Esta pista no tiene audio para compartir';

  @override
  String get shareJustFound => 'Recién descubierta';

  @override
  String get shareEarlier => 'Un segundo antes';

  @override
  String get shareLater => 'Un segundo después';

  @override
  String get shareStyleVivid => 'Vivo';

  @override
  String get shareStyleMuted => 'Apagado';

  @override
  String get shareStyleDark => 'Oscuro';

  @override
  String get shareStyleDusk => 'Ocaso';

  @override
  String get shareOpen => 'Abrir';

  @override
  String get editTrack => 'Editar pista';

  @override
  String get trackTitle => 'Título';

  @override
  String get trackArtist => 'Artista';

  @override
  String get trackAlbum => 'Álbum';

  @override
  String get trackAlbumArtist => 'Artista del álbum';

  @override
  String get trackGenre => 'Género';

  @override
  String get trackYear => 'Año';

  @override
  String get trackNumber => 'Pista';

  @override
  String get trackDisc => 'Disco';

  @override
  String get trackCover => 'Portada';

  @override
  String get trackCoverHint =>
      'Solo esta canción; se guarda en Alloy y el archivo no cambia.';

  @override
  String get trackCoverChange => 'Cambiar';

  @override
  String get details => 'Detalles';

  @override
  String get detailFile => 'Archivo';

  @override
  String get detailFolder => 'Carpeta';

  @override
  String get detailFormat => 'Formato';

  @override
  String get detailSize => 'Tamaño';

  @override
  String get detailLength => 'Duración';

  @override
  String get detailAdded => 'Añadido';

  @override
  String get detailPlayed => 'Reproducido';

  @override
  String get detailNever => 'Nunca';

  @override
  String get useAsRingtone => 'Usar como tono de llamada';

  @override
  String get hideFromLibrary => 'Ocultar de la biblioteca';

  @override
  String get hideFromStatistics => 'Ocultar de las estadísticas';

  @override
  String ringtoneApplied(String title) {
    return '«$title» es ahora tu tono de llamada.';
  }

  @override
  String get ringtonePermissionRequired =>
      'Permite que Alloy cambie los ajustes del sistema y vuelve a elegir la pista.';

  @override
  String get ringtoneUnsupported =>
      'Cambiar el tono de llamada solo está disponible en Android 10 o posterior.';

  @override
  String trackHiddenFromLibrary(String title) {
    return '«$title» se ha ocultado de la biblioteca.';
  }

  @override
  String trackShownInLibrary(String title) {
    return '«$title» vuelve a la biblioteca.';
  }

  @override
  String trackHiddenFromStatistics(String title) {
    return '«$title» se ha ocultado de las estadísticas.';
  }

  @override
  String trackShownInStatistics(String title) {
    return '«$title» vuelve a las estadísticas.';
  }

  @override
  String get deleteFromPhone => 'Eliminar del teléfono';

  @override
  String deleteFromPhoneConfirm(String title) {
    return '¿Eliminar «$title» de este dispositivo? No se puede deshacer.';
  }

  @override
  String get pinOnTop => 'Fijar arriba';

  @override
  String get editArtist => 'Editar artista';

  @override
  String get editAlbum => 'Editar álbum';

  @override
  String get select => 'Seleccionar';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '1 seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get all => 'Todo';

  @override
  String deleteArtistConfirm(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Eliminar las $count pistas de «$name» de este dispositivo? No se puede deshacer.',
      one:
          '¿Eliminar la pista de «$name» de este dispositivo? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String deleteAlbumConfirm(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Eliminar las $count pistas de «$title» de este dispositivo? No se puede deshacer.',
      one:
          '¿Eliminar la pista de «$title» de este dispositivo? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String deleteSelectionConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Eliminar estas $count pistas de este dispositivo? No se puede deshacer.',
      one: '¿Eliminar esta pista de este dispositivo? No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingSkip => 'Saltar';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingWelcomeTitle => 'Bienvenido a Alloy';

  @override
  String get onboardingWelcomeBody =>
      'Tu música, tal como la guardaste. Sin cuentas, sin anuncios y sin que nada salga de este dispositivo.';

  @override
  String get onboardingWelcomeAction => 'Empezar';

  @override
  String get onboardingTipsTitle => 'Antes de darle al play';

  @override
  String get onboardingTipsBody =>
      'Unos gestos para que el reproductor se sienta tuyo.';

  @override
  String get onboardingTipQueueTitle => 'La cola está a un toque';

  @override
  String get onboardingTipQueueBody =>
      'Ábrela desde el reproductor para ver lo que viene y saltar a cualquier pista.';

  @override
  String get onboardingTipDiscoverTitle => 'Redescubre tu biblioteca';

  @override
  String get onboardingTipDiscoverBody =>
      'Descubrir te da 30 segundos desde la mitad de cada canción, sin intro y sin perder el hilo.';

  @override
  String get onboardingTipLyricsTitle => 'Letras que siguen';

  @override
  String get onboardingTipLyricsBody =>
      'Si el archivo trae letra, se sincroniza sola. Si no, Alloy la busca mientras suena.';

  @override
  String get onboardingTipMiniPlayerTitle => 'El mini-reproductor no se va';

  @override
  String get onboardingTipMiniPlayerBody =>
      'Tócalo para abrir el reproductor completo; desliza hacia abajo para volver.';

  @override
  String get onboardingAccentTitle => 'Dale tu color';

  @override
  String get onboardingAccentBody =>
      'Elige el color de los botones y los detalles. Puedes cambiarlo cuando quieras en Apariencia.';

  @override
  String get onboardingNotificationsTitle => 'Controles a mano';

  @override
  String get onboardingNotificationsBody =>
      'Permite las notificaciones para pausar, saltar o volver atrás desde la pantalla de bloqueo y la barra de notificaciones.';

  @override
  String get onboardingNotificationsAllow => 'Permitir notificaciones';

  @override
  String get onboardingNotificationsNotNow => 'Ahora no';

  @override
  String get onboardingNotificationsDenied =>
      'Las notificaciones están apagadas. Puedes activarlas más tarde en los ajustes del sistema; la reproducción sigue funcionando sin ellas.';

  @override
  String get onboardingNotificationsOpenSettings => 'Abrir ajustes del sistema';

  @override
  String get onboardingMusicTitle => 'Tu biblioteca empieza aquí';

  @override
  String get onboardingMusicBody =>
      'Alloy construye tu biblioteca a partir de tus archivos de audio. En Android escanea todo el dispositivo y salta las carpetas que no son música, como WhatsApp y las grabaciones de voz; en otras plataformas, elige la carpeta con tu música.';

  @override
  String get onboardingMusicChoose => 'Elegir carpeta';

  @override
  String get onboardingMusicScanning => 'Buscando música…';

  @override
  String onboardingMusicReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistas listas',
      one: '1 pista lista',
      zero: 'Sin pistas todavía',
    );
    return '$_temp0';
  }

  @override
  String get onboardingMusicChange => 'Cambiar carpeta';

  @override
  String get onboardingMusicSkipForNow => 'Continuar sin música';

  @override
  String get onboardingMusicPermissionDenied =>
      'Alloy no puede leer tus archivos sin ese permiso. Puedes intentarlo de nuevo o continuar con la biblioteca vacía.';

  @override
  String get onboardingMusicError =>
      'No se pudo leer esa carpeta. Prueba con otra o continúa con la biblioteca vacía.';

  @override
  String get onboardingRetry => 'Reintentar';

  @override
  String get onboardingDoneTitle => 'Todo listo';

  @override
  String get onboardingDoneBody =>
      'Dale al play. Tu biblioteca está a un toque.';

  @override
  String get onboardingDoneAction => 'Entrar';

  @override
  String get profileBackupTitle => 'Copia del perfil';

  @override
  String get profileBackupSummary =>
      'Ajustes, listas y estadísticas para otro dispositivo';

  @override
  String get profileExportTitle => 'Exportar perfil';

  @override
  String get profileExportBody =>
      'Guarda un archivo con tus ajustes, listas, letras guardadas e historial de escucha. Tus archivos de música no se incluyen: el dispositivo nuevo escanea sus propias carpetas.';

  @override
  String get profileExportIncludesTitle => 'Qué incluye el archivo';

  @override
  String get profileSettingsSection => 'Ajustes y apariencia';

  @override
  String get profileSettingsHint =>
      'Color de acento, pack de iconos, icono de la app, idioma, audio, reproducción y Descubrir.';

  @override
  String get profileListsSection => 'Listas y favoritos';

  @override
  String get profileListsHint =>
      'Tus listas y pistas favoritas. El dispositivo nuevo busca cada canción en su propia biblioteca.';

  @override
  String get profileStatisticsSection => 'Estadísticas de escucha';

  @override
  String get profileStatisticsHint =>
      'Historial de reproducción, para conservar lo más escuchado, el gráfico de actividad y la racha.';

  @override
  String get profileLyricsSection => 'Letras guardadas';

  @override
  String get profileLyricsHint =>
      'Las letras que Alloy guardó de los tags o de internet, con sus traducciones. Añaden peso al archivo.';

  @override
  String get profileExcludedFoldersSection => 'Carpetas excluidas';

  @override
  String get profileExcludedFoldersHint =>
      'Las carpetas que el escaneo del dispositivo omite.';

  @override
  String get profileExportAction => 'Guardar archivo del perfil';

  @override
  String get profileExportSaving => 'Guardando…';

  @override
  String profileExportedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String get profileExportFailed => 'No se pudo guardar el archivo del perfil';

  @override
  String get profileExportNote =>
      'El archivo es texto legible: cualquiera que lo tenga puede ver tus listas y ajustes. Guárdalo en un lugar seguro.';

  @override
  String get profileImportSection => '¿Te mudas a otro teléfono?';

  @override
  String get profileImportSummary =>
      'Usa un archivo del perfil guardado en otro dispositivo';

  @override
  String get profileImportTitle => 'Importar perfil';

  @override
  String get profileImportBody =>
      'Elige el archivo que exportaste en el otro dispositivo. Tú decides qué traer antes de cambiar nada.';

  @override
  String get profileImportChoose => 'Elegir archivo del perfil';

  @override
  String get profileImportReading => 'Leyendo…';

  @override
  String get profileImportFileHint =>
      'Solo archivos .json exportados por Alloy';

  @override
  String get profileImportInvalid =>
      'Ese archivo no es un perfil válido de Alloy';

  @override
  String get profileImportNewer =>
      'Este perfil lo creó una versión más reciente de Alloy';

  @override
  String get profileImportDialogTitle => '¿Qué quieres importar?';

  @override
  String get profileImportDialogBody =>
      'Solo cambian las categorías marcadas en este dispositivo. Lo demás conserva su valor actual.';

  @override
  String get profileImportSettings => 'Ajustes y apariencia';

  @override
  String get profileImportSettingsHint =>
      'Acento, iconos, idioma, audio y reproducción.';

  @override
  String get profileImportLists => 'Listas y favoritos';

  @override
  String get profileImportListsHint =>
      'Listas y pistas favoritas que existan en esta biblioteca.';

  @override
  String get profileImportExcludedFolders => 'Carpetas excluidas';

  @override
  String get profileImportExcludedFoldersHint =>
      'Reemplaza las carpetas que este dispositivo omite al escanear.';

  @override
  String get profileImportStatistics => 'Estadísticas de escucha';

  @override
  String get profileImportStatisticsHint =>
      'Añade al historial las reproducciones importadas; las existentes se conservan.';

  @override
  String get profileImportLyrics => 'Letras guardadas';

  @override
  String get profileImportLyricsHint =>
      'Restaura las letras guardadas y sus traducciones que encuentre en esta biblioteca.';

  @override
  String get profileImportAction => 'Importar selección';

  @override
  String get profileImportNothingSelected =>
      'Selecciona al menos una categoría';

  @override
  String get profileImportFailed => 'No se pudo importar el perfil';

  @override
  String get profileImportReportTitle => 'Perfil importado';

  @override
  String profileImportReportLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas',
      one: '1 lista',
      zero: 'Sin listas',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistas',
      one: '1 pista',
      zero: 'Sin pistas',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportFavorites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos',
      one: '1 favorito',
      zero: 'Sin favoritos',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
      zero: 'Sin reproducciones',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con letra',
      one: '1 canción con letra',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportTranslations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count traducciones',
      one: '1 traducción',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistas no se encontraron en esta biblioteca',
      one: '1 pista no se encontró en esta biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get profileImportReportNothing =>
      'No había nada que importar a este dispositivo';

  @override
  String get updatesTitle => 'Actualizaciones';

  @override
  String get updatesSummary => 'Buscar una versión nueva';

  @override
  String get updatesNotificationsTitle => 'Avisarme de nuevas versiones';

  @override
  String get updatesNotificationsSummary =>
      'Comprueba una vez al día y avisa cuando hay una versión disponible.';

  @override
  String get updatesNotificationsDenied =>
      'Las notificaciones están desactivadas. Actívalas en los ajustes del sistema para recibir avisos de nuevas versiones.';

  @override
  String get updatesNotificationTitle => 'Nueva versión de Alloy disponible';

  @override
  String updatesNotificationBody(String version) {
    return 'La versión $version ya se puede instalar.';
  }

  @override
  String get updatesNotificationChannelDescription =>
      'Un aviso al día cuando se publica una versión nueva.';

  @override
  String get updatesCheck => 'Buscar actualizaciones';

  @override
  String get updatesChecking => 'Buscando actualizaciones…';

  @override
  String get updatesUpToDate => 'Tienes la última versión';

  @override
  String updatesAvailable(String version) {
    return 'La versión $version está disponible';
  }

  @override
  String updatesInstalled(String version) {
    return 'Versión instalada: $version';
  }

  @override
  String get updatesNotes => 'Novedades';

  @override
  String get updatesLater => 'Más tarde';

  @override
  String get updatesUpdate => 'Actualizar';

  @override
  String get updatesDownloading => 'Descargando…';

  @override
  String get updatesReady => 'La descarga terminó. Instálala ahora.';

  @override
  String get updatesInstall => 'Instalar';

  @override
  String get updatesPermissionTitle => 'Permite instalar desde Alloy';

  @override
  String get updatesPermissionBody =>
      'Android necesita tu permiso para instalar apps desde Alloy. Abre los ajustes y activa la instalación para esta app.';

  @override
  String get updatesOpenSettings => 'Abrir ajustes';

  @override
  String get updatesInstalling => 'Abriendo el instalador…';

  @override
  String get updatesFailed => 'La actualización falló. Inténtalo de nuevo.';

  @override
  String get downloaderTitle => 'Traer';

  @override
  String get downloaderIntro =>
      'Busca una canción o un álbum y descárgalo con sus etiquetas, carátula y letra sincronizada.';

  @override
  String get downloaderSearchHint => 'Canción o álbum';

  @override
  String get downloaderSearchFailed => 'No se pudo buscar en el catálogo.';

  @override
  String get downloaderNoResults => 'Sin coincidencias';

  @override
  String get downloaderAlbumsSection => 'Álbumes';

  @override
  String get downloaderTracksSection => 'Pistas';

  @override
  String get downloaderDownloadTrack => 'Descargar pista';

  @override
  String get downloaderDownloadAlbum => 'Descargar álbum';

  @override
  String get downloaderQueueTitle => 'Cola de descargas';

  @override
  String get downloaderQueueQueued => 'En cola';

  @override
  String get downloaderQueueCancelled => 'Cancelada';

  @override
  String get downloaderQueueEmpty => 'No hay nada en cola';

  @override
  String downloaderQueueSummaryActive(int current, int total) {
    return 'Descargando $current de $total';
  }

  @override
  String downloaderQueueFailedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallidas',
      one: '1 fallida',
    );
    return '$_temp0';
  }

  @override
  String downloaderBatchCounter(int current, int total) {
    return '$current de $total';
  }

  @override
  String downloaderBatchResult(int success, int total) {
    return '$success de $total descargadas';
  }

  @override
  String get downloaderSuccess => 'Descarga completada';

  @override
  String get downloaderFailed => 'La descarga falló';

  @override
  String get downloaderCancelled => 'Descarga cancelada';

  @override
  String downloaderSavedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String downloaderFileSize(String size) {
    return 'Tamaño: $size';
  }

  @override
  String downloaderProgress(String received, String total) {
    return 'Descargando $received de $total';
  }

  @override
  String get downloaderWarningCover =>
      'No se pudo descargar la carátula; el archivo no tiene carátula.';

  @override
  String get downloaderWarningLyrics =>
      'La letra estaba vacía o no era LRC válido; no se incrustó.';

  @override
  String get downloaderWarningMetadata =>
      'El archivo se guardó, pero no se pudieron escribir sus etiquetas.';

  @override
  String get downloaderErrorNetwork => 'No se pudo descargar el audio.';

  @override
  String get downloaderErrorNotAudio =>
      'El servidor no devolvió un archivo de audio válido.';

  @override
  String get downloaderErrorFileSystem => 'No se pudo guardar el archivo.';

  @override
  String get downloaderErrorInvalidInput =>
      'La pista no tiene una URL de audio válida.';

  @override
  String get downloaderErrorCancelled => 'La descarga se canceló.';

  @override
  String get downloaderErrorUnknown => 'Algo salió mal.';
}
