import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificheKmService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const int _idPromemoriaMensile = 1001;
  static bool _inizializzato = false;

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
    var prossimaData = tz.TZDateTime(tz.local, adesso.year, adesso.month, 1, 9, 0);
    if (!prossimaData.isAfter(adesso)) {
      final meseSucc = adesso.month == 12 ? 1 : adesso.month + 1;
      final annoSucc = adesso.month == 12 ? adesso.year + 1 : adesso.year;
      prossimaData = tz.TZDateTime(tz.local, annoSucc, meseSucc, 1, 9, 0);
    }

    const dettagli = NotificationDetails(
      android: AndroidNotificationDetails(
        'promemoria_km_mensili',
        'Promemoria Km Mensili',
        channelDescription: 'Avviso del giorno 1 per inserire i chilometri del mezzo',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      _idPromemoriaMensile,
      'Inserisci i chilometri del mezzo',
      'Oggi è il 1° del mese: apri QAgent e registra i km attuali.',
      prossimaData,
      dettagli,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
    );
  }
}
