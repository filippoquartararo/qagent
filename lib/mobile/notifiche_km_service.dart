import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificheKmService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const int _idPromemoriaMensile = 1001;
  static bool _inizializzato = false;

  static const _dettagli = NotificationDetails(
    android: AndroidNotificationDetails(
      'promemoria_km_mensili',
      'Promemoria Km Mensili',
      channelDescription: 'Avviso giornaliero dal giorno 1 fino all\'inserimento km',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> inizializza() async {
    if (kIsWeb || _inizializzato) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Rome'));
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: androidInit));
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    _inizializzato = true;
  }

  static Future<void> programmaPromemoriaGiornoUno() async {
    if (kIsWeb) return;
    await inizializza();
    final adesso = tz.TZDateTime.now(tz.local);
    var prossima = tz.TZDateTime(tz.local, adesso.year, adesso.month, adesso.day, 9, 0);
    if (!prossima.isAfter(adesso)) {
      prossima = prossima.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      _idPromemoriaMensile,
      'Inserisci i chilometri del mezzo',
      'Apri QAgent e registra i km attuali del mese.',
      prossima,
      _dettagli,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> segnaKmMeseInseriti() async {
    if (kIsWeb) return;
    await inizializza();
    await _plugin.cancel(_idPromemoriaMensile);
    final adesso = tz.TZDateTime.now(tz.local);
    final meseSucc = adesso.month == 12 ? 1 : adesso.month + 1;
    final annoSucc = adesso.month == 12 ? adesso.year + 1 : adesso.year;
    final primoProssimo = tz.TZDateTime(tz.local, annoSucc, meseSucc, 1, 9, 0);
    await _plugin.zonedSchedule(
      _idPromemoriaMensile,
      'Inserisci i chilometri del mezzo',
      'Oggi è il 1° del mese: apri QAgent e registra i km attuali.',
      primoProssimo,
      _dettagli,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
