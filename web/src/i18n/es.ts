import type { Dictionary } from './types';

export const es = {
  meta: {
    title: 'Alloy — reproductor de música local y open source',
    description:
      'Reproductor de música local para Android y Linux. Escanea tus carpetas, ordena tu biblioteca y escucha sin cuentas ni conexión. Open source y gratuito.',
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
    title: 'Tu música. Tu dispositivo. Tus reglas.',
    subtitle:
      'Alloy reproduce la música que ya tienes. Elige tus carpetas y ten tu biblioteca, tus listas y tus letras en el dispositivo. Sin cuentas, sin anuncios y sin conexión.',
    download: 'Descargar',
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
      mockupLabel: 'Captura de Inicio',
    },
  ],
  grid: {
    title: 'Todo lo que necesitas en un reproductor',
    subtitle: 'Funciones reales, sin relleno.',
  },
  details: {
    title: 'Pequeños detalles',
    subtitle: 'Lo que marca la diferencia cuando la usas a diario.',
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
    subtitle: 'Android y Linux son las plataformas principales. Elige un canal.',
    comingSoon: 'Próximamente',
    channels: {
      apk: { name: 'APK', note: 'Instalación directa' },
      fdroid: { name: 'F-Droid', note: 'Tienda de apps libres' },
      playstore: { name: 'Google Play', note: 'Tienda de Android' },
    },
    githubCta: 'Ver el código en GitHub',
    sourceNote:
      'Mientras los canales de descarga no están activos, el código y las instrucciones de compilación están en GitHub.',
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
          'No. La biblioteca y la reproducción funcionan sin conexión. La única función opcional que usa internet son las letras online de LRCLIB, que puedes desactivar; las letras encontradas se guardan en tu base de datos local.',
      },
      {
        question: '¿Es open source?',
        answer: 'Sí. El código está en GitHub y la licencia es GPL-3.0.',
      },
      {
        question: '¿Qué permisos pide?',
        answer:
          'Solo los necesarios: acceso a las carpetas de música que elijas para escanear y, en Android, permiso de notificaciones para mostrar los controles de reproducción.',
      },
    ],
  },
  privacy: {
    title: 'Privacidad por diseño',
    body:
      'Sin cuentas, sin telemetría y sin tracking. Tu biblioteca, tus listas y tu historial se quedan en tu dispositivo.',
    points: [
      'Sin cuentas ni registro.',
      'Sin telemetría ni anuncios.',
      'Funciona sin conexión.',
      'La única conexión opcional son las letras de LRCLIB.',
    ],
  },
  footer: {
    tagline: 'Música local, open source y sin distracciones.',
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
