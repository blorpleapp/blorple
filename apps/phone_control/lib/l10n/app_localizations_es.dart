// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get phoneTitle => 'Control del teléfono';

  @override
  String get phoneIntro =>
      'Lee la pantalla, toca, se desplaza y escribe en tus apps, solo mientras se ejecuta una tarea que has iniciado.';

  @override
  String get phoneIntroModel =>
      'Tu modelo recibe el texto en pantalla de las apps que permitas, e imágenes si lo activas. Con un modelo en línea, esto sale de tu teléfono.';

  @override
  String get phoneIntroAsk =>
      'Pregunta antes de usar una app nueva y antes de enviar, publicar, llamar o eliminar.';

  @override
  String get phoneIntroNever =>
      'Nunca abre Ajustes ni apps de bancos, pagos o contraseñas. Nunca escribe contraseñas ni paga. La app Teléfono sigue cerrada hasta que la permitas.';

  @override
  String get phoneHero => '¿Qué hago?';

  @override
  String get phoneTapToTalk => 'Toca para hablar';

  @override
  String get phoneListening => 'Escuchando';

  @override
  String get phoneExamples => 'Prueba una';

  @override
  String get phoneExampleMusic => 'Pon música relajante en YouTube';

  @override
  String get phoneExampleMaps => 'Busca una panadería cercana en Maps';

  @override
  String get phoneOptions => 'Opciones';

  @override
  String get phoneSlow => 'Pasos más lentos';

  @override
  String get phoneAloud => 'Leer los pasos en voz alta';

  @override
  String get phoneAnswer => 'Responder';

  @override
  String get phoneIntroTitle => 'Blorple puede usar el teléfono por ti';

  @override
  String get phoneIntroStop =>
      'Mientras trabaja, tus toques no llegan a las apps. Toca pausa para tomar el control o la cruz para detenerlo. Un modelo puede equivocarse, así que vigila lo que hace.';

  @override
  String get phoneSwitchTitle => 'Falta un interruptor';

  @override
  String get phoneSwitchStep1 =>
      'Abre los ajustes de Android con el botón de abajo.';

  @override
  String phoneSwitchStep2(String name) {
    return 'Elige $name y actívalo.';
  }

  @override
  String get phoneSwitchStep3 => 'Vuelve aquí.';

  @override
  String get phoneGreyedHelp =>
      'Android retiene este interruptor en apps que no vienen de una tienda. En la página siguiente, toca los tres puntos de arriba y luego Permitir ajustes restringidos.';

  @override
  String get phoneTurnOffConfirm =>
      'Esto también apaga el interruptor en los ajustes de Android. Para volver a usarlo, tendrás que activarlo allí.';

  @override
  String get phoneTurnOn => 'Activar';

  @override
  String get phoneTurnOff => 'Desactivar el control del teléfono';

  @override
  String get phoneNotNow => 'Ahora no';

  @override
  String get phoneOpenSettings => 'Abrir ajustes de Android';

  @override
  String get phoneGreyedOut => '¿El interruptor está en gris?';

  @override
  String get phoneNoModel => 'Primero añade un modelo en Blorple.';

  @override
  String get phoneModel => 'Modelo';

  @override
  String get phoneImages => 'Enviar capturas de pantalla';

  @override
  String get phoneApps => 'Apps';

  @override
  String get phoneAppAllowed => 'Permitida';

  @override
  String get phoneAppNever => 'Nunca';

  @override
  String get phoneAppAsk => 'Preguntar';

  @override
  String get phoneTask => 'Tarea';

  @override
  String get phoneTaskHint => 'Pon un temporizador de 10 minutos';

  @override
  String get phoneStart => 'Iniciar';

  @override
  String get phoneStop => 'Detener';

  @override
  String get phoneNotReady =>
      'Abre Control del teléfono y conéctalo a Blorple primero.';

  @override
  String get phoneStarting => 'Iniciando';

  @override
  String get phoneTellHint => 'Nueva instrucción';

  @override
  String get phoneSend => 'Enviar';

  @override
  String get phoneClose => 'Cerrar';

  @override
  String get phoneContinue => 'Continuar';

  @override
  String get phoneOnce => 'Solo esta vez';

  @override
  String get phoneAlways => 'Permitir siempre';

  @override
  String get phoneAllow => 'Permitir';

  @override
  String get phoneNo => 'No permitir';

  @override
  String phoneAskApp(String app) {
    return '¿Permitir que Blorple use $app?';
  }

  @override
  String phoneAskTap(String button, String app) {
    return '¿Tocar \"$button\" en $app?';
  }

  @override
  String phoneAskEnter(String app) {
    return '¿Pulsar Intro en $app? Puede enviar el texto.';
  }

  @override
  String get phoneUnnamedButton => 'un botón sin nombre';

  @override
  String phoneYourTurn(String app) {
    return 'Tu turno: haz este paso en $app y toca Continuar.';
  }

  @override
  String get phonePaused =>
      'En pausa. El teléfono es tuyo. Toca reproducir para devolverlo.';

  @override
  String get phonePause => 'Pausar';

  @override
  String get phoneStopped => 'Detenido';

  @override
  String get phoneDone => 'Listo';

  @override
  String get phoneStuck => 'Detenido: el mismo paso fallaba una y otra vez.';

  @override
  String get phoneTooLong => 'Detenido: la tarea tardó demasiado.';

  @override
  String get phoneModelConfused =>
      'Este modelo no pudo seguir los pasos. Prueba uno más grande.';

  @override
  String get phoneModelFailed =>
      'El modelo no respondió. Compruébalo en Blorple e inténtalo de nuevo.';

  @override
  String get linkGetTitle => 'Primero, instala Blorple';

  @override
  String get linkGet =>
      'El control del teléfono usa los modelos que configuras en Blorple.';

  @override
  String get linkGetButton => 'Obtener Blorple';

  @override
  String get linkOldTitle => 'Actualiza Blorple';

  @override
  String get linkOld =>
      'El control del teléfono necesita una versión más reciente de Blorple.';

  @override
  String get linkConnectTitle => 'Conecta con Blorple';

  @override
  String get linkConnect =>
      'Blorple te pregunta una vez si esta app puede usar tus modelos.';

  @override
  String get linkConnectButton => 'Conectar';

  @override
  String get linkConnecting => 'Conectando con Blorple';

  @override
  String get linkOpen => 'Abrir Blorple';

  @override
  String updateTo(String version) {
    return 'Actualizar a $version';
  }

  @override
  String get updateCheck => 'Buscar actualizaciones';

  @override
  String get updateAllow =>
      'Permite instalar desde esta app, vuelve y toca Actualizar otra vez.';

  @override
  String get updateFailed =>
      'La actualización no funcionó. Inténtalo más tarde.';

  @override
  String get wakeTitle => 'Palabra de activación';

  @override
  String get wakeSetUp => 'Configurar palabra de activación';

  @override
  String get wakeName => '¿Cómo quieres llamarlo?';

  @override
  String wakeSay(String words) {
    return 'Di «$words»';
  }

  @override
  String get wakeQuiet => 'No te he oído. Dilo otra vez.';

  @override
  String get wakeShort =>
      'Es demasiado corto. Usa dos palabras, como «Hola Blorple».';

  @override
  String get wakeDifferent => 'Ha sonado distinto. Dilo otra vez.';

  @override
  String get wakeBusy => 'Otra app está usando el micrófono.';

  @override
  String wakeDone(String words) {
    return 'Pruébalo: di «$words» desde el otro lado de la habitación.';
  }

  @override
  String get wakeLocked => 'Responder con el teléfono bloqueado';

  @override
  String get wakeEase => 'Reacciona';

  @override
  String get wakeCareful => 'Poco';

  @override
  String get wakeNormal => 'Normal';

  @override
  String get wakeEasily => 'Fácilmente';

  @override
  String get wakeTeach => 'Enseñar de nuevo';

  @override
  String get wakeAbout =>
      'Escucha todo el tiempo, pero solo en este teléfono, y no guarda grabaciones. Android muestra su icono de micrófono y gasta algo de batería. Alguien con una voz parecida también puede activarlo.';

  @override
  String get wakeAllow => 'Primero permite el micrófono para esta app.';

  @override
  String get wakeFinish => 'Listo';
}
