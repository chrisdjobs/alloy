import type { Dictionary } from './types';

export const es = {
  meta: {
    title: 'Alloy — reproductor de música local y open source',
    description:
      'Reproductor de música local para Android y Linux. Escanea tus carpetas, ordena tu biblioteca y escucha sin cuentas ni anuncios. Open source y gratuito.',
  },
  nav: {
    features: 'Funciones',
    download: 'Descargar',
    faq: 'FAQ',
    github: 'GitHub',
    language: 'Idioma',
  },
  hero: {
    eyebrow: 'Reproductor de música local',
    title: 'Música local. Letras incluidas. Cero cuentas.',
    subtitle:
      'Reproduce tu biblioteca desde el dispositivo, con letras, ecualizador y tarjetas para compartir. Sin cuentas ni anuncios; internet solo para las letras: LRCLIB cuando faltan y traducción si la activas.',
    download: 'Descargar',
    downloadOptions: 'Opciones de descarga',
    github: 'Ver en GitHub',
    mockupLabel: 'Captura de la app',
  },
  showcases: [
    {
      id: 'library',
      eyebrow: 'Biblioteca',
      title: 'Todo tu catálogo, encontrado y ordenado',
      body:
        'Elige una o varias carpetas y Alloy lee los tags, extrae las carátulas y guarda el catálogo en una base de datos local. Busca en pistas, álbumes y artistas a la vez y ordena la biblioteca a tu manera.',
      bullets: [
        'Escaneo de carpetas en Android y Linux',
        'Búsqueda en pistas, álbumes y artistas',
        'Editor de metadatos y carátulas',
      ],
      mockupLabel: 'Captura de la biblioteca',
    },
    {
      id: 'playback',
      eyebrow: 'Reproductor',
      title: 'Un reproductor que se aparta del camino',
      body:
        'Play, pausa, salto y cola. Aleatorio y tres modos de repetición. El mini-reproductor se queda sobre la interfaz y la pantalla completa muestra carátula, letras, cola y un degradado que nace de la portada.',
      bullets: [
        'Mini-reproductor y pantalla completa',
        'Velocidad de reproducción y temporizador',
        'Ecualizador con presets y control por banda',
      ],
      mockupLabel: 'Captura del reproductor',
    },
    {
      id: 'discover',
      eyebrow: 'Descubre y comparte',
      title: 'Tu biblioteca, otra vez nueva',
      body:
        'Inicio reúne lo recién añadido, mezclas generadas y estadísticas de escucha. Descubrir reparte tu biblioteca en un mazo de cartas con previews de 30 segundos. Y cuando algo te gusta, conviértelo en una tarjeta con su fragmento y sus letras.',
      bullets: [
        'Inicio con mezclas y estadísticas',
        'Descubrir con previews de 30 segundos',
        'Tarjetas para compartir con letras',
      ],
      mockupLabel: 'Captura de Descubrir',
    },
  ],
  grid: {
    title: 'Todo lo que necesitas en un reproductor',
  },
  details: {
    title: 'Pequeños detalles',
    subtitle: 'Temporizador, siete órdenes, tono del sistema y más.',
    items: [
      {
        title: 'Temporizador de sueño',
        body: 'Se detiene al terminar la pista o cuando tú digas.',
      },
      {
        title: 'Orden a tu manera',
        body: 'Siete formas de ordenar la biblioteca: título, fecha, álbum, artista y duración.',
      },
      {
        title: 'Editor de metadatos',
        body: 'Corrige los tags o cambia la carátula sin salir de la app.',
      },
      {
        title: 'Oculta sin borrar',
        body: 'Una pista puede desaparecer de la biblioteca o de las estadísticas sin tocar el archivo.',
      },
      {
        title: 'Tono del sistema',
        body: 'En Android 10 o superior, una pista puede ser tu tono.',
      },
      {
        title: 'Navegación que se adapta',
        body: 'Barra inferior en el móvil y barra lateral en pantallas anchas.',
      },
      {
        title: 'Retoma donde lo dejaste',
        body: 'Al abrir la app, la cola y la pista siguen ahí.',
      },
      {
        title: 'Dos idiomas',
        body: 'Inglés y español, en toda la interfaz.',
      },
    ],
  },
  download: {
    title: 'Descarga Alloy',
    subtitle: 'Android y Linux son las plataformas principales. Descarga el APK firmado desde GitHub.',
    comingSoon: 'Próximamente',
    channels: {
      apk: { name: 'APK', note: 'Instalación directa' },
      fdroid: { name: 'F-Droid', note: 'Tienda de apps libres' },
      playstore: { name: 'Google Play', note: 'Tienda de Android' },
    },
    apkCta: 'Descargar APK',
    apkTemplate: 'Descargar {tag} ({abi})',
    finding: 'Buscando el último release…',
    detected: 'Detectado: {abi}',
    defaultNote:
      'No pudimos detectar tu dispositivo, mostramos la versión para la mayoría de móviles (arm64).',
    missingAsset: 'Este release no incluye el APK para {abi}. El botón abre la página del release.',
    lookupFailed: 'No pudimos consultar el último release. El botón abre la página de descargas.',
    androidOnly: 'Alloy es solo para Android. Abre esta página en tu teléfono para descargar el APK.',
    releasePageCta: 'Ver la página del release',
    otherVersions: 'Otras versiones',
    allVersions: 'Ver todas las versiones en GitHub',
    unknownSources:
      'La primera vez, Android te pedirá permitir instalar apps de fuentes desconocidas para tu navegador.',
    githubCta: 'Ver el código en GitHub',
    sourceNote:
      'Cada release incluye tres APKs firmados, uno por arquitectura. F-Droid y Google Play llegarán más tarde.',
  },
  faq: {
    title: 'Preguntas frecuentes',
    items: [
      {
        question: '¿Es gratis?',
        answer: 'Sí. Alloy es open source y no tiene compras, suscripciones ni anuncios.',
      },
      {
        question: '¿Necesita internet?',
        answer:
          'No para escuchar. La biblioteca y la reproducción funcionan sin conexión. Internet se usa solo para las letras: si una pista no trae letra, la app la busca en LRCLIB (puedes desactivarlo), y si activas la traducción, envía la letra a Google Translate. Las letras y traducciones encontradas se guardan en tu base de datos local.',
      },
      {
        question: '¿Es open source?',
        answer: 'Sí. El código está en GitHub y la licencia es GPL-3.0.',
      },
      {
        question: '¿Qué permisos pide?',
        answer:
          'Acceso a las carpetas de música que elijas para escanear, permiso de notificaciones para los controles de reproducción y acceso a internet para las funciones de letras (LRCLIB y traducción). Nada más.',
      },
    ],
  },
  privacy: {
    title: 'Privacidad por diseño',
    body:
      'Sin cuentas, sin telemetría y sin tracking. Tu biblioteca, tus listas y tu historial se quedan en tu dispositivo. Solo hay dos conexiones de red, y ambas se pueden desactivar: la búsqueda de letras en LRCLIB (activa por defecto) y la traducción con Google Translate (desactivada por defecto).',
    points: [
      'Sin cuentas ni registro.',
      'Sin telemetría ni anuncios.',
      'Biblioteca y reproducción sin conexión.',
      'LRCLIB busca letras que faltan; se puede desactivar.',
      'Google Translate solo traduce si tú lo activas.',
      'Letras y traducciones se guardan en tu dispositivo.',
    ],
  },
  footer: {
    tagline: 'Reproductor de música local para Android y Linux.',
    repo: 'Código fuente',
    license: 'Licencia GPL-3.0',
    language: 'Idioma',
    madeWith: 'Hecho con Flutter. Android y Linux primero.',
  },
  common: {
    openInNewTab: 'Se abre en una pestaña nueva',
    skipToContent: 'Saltar al contenido',
  },
} satisfies Dictionary;
