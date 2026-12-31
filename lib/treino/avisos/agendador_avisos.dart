import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'plano_avisos.dart';

/// Onde os avisos ficam agendados. Nos testes, uma versão falsa.
abstract interface class AgendadorAvisos {
  /// [aoTocar]: chamado quando um aviso é tocado, inclusive o que abriu o app.
  Future<void> iniciar(void Function() aoTocar);
  Future<void> pedirPermissao();
  Future<Set<int>> agendados();
  Future<void> agendar(AvisoTreino aviso);
  Future<void> cancelar(int id);
}

/// Notificações locais do Android: sem servidor e sem internet. Quem não quer
/// os avisos desliga o canal nas configurações do celular (D-049).
class AgendadorAndroid implements AgendadorAvisos {
  final _plugin = FlutterLocalNotificationsPlugin();
  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// O alarme aproximado pode chegar 1 h depois com o celular parado (medido:
  /// 6h30 em vez de 5h30). Fica só para quando o exato não é permitido.
  var _modo = AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Future<void> iniciar(void Function() aoTocar) async {
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_aviso')),
      onDidReceiveNotificationResponse: (_) => aoTocar(),
    );
    if (await _android?.canScheduleExactNotifications() ?? false) _modo = AndroidScheduleMode.exactAllowWhileIdle;
    final abertura = await _plugin.getNotificationAppLaunchDetails();
    if (abertura?.didNotificationLaunchApp ?? false) aoTocar();
  }

  @override
  Future<void> pedirPermissao() async => _android?.requestNotificationsPermission();

  @override
  Future<Set<int>> agendados() async => {for (final p in await _plugin.pendingNotificationRequests()) p.id};

  @override
  Future<void> agendar(AvisoTreino aviso) => _plugin.zonedSchedule(
        id: aviso.id,
        title: aviso.mensagem.titulo,
        body: aviso.mensagem.texto,
        // Só o instante importa: em UTC, dispensa a base de fusos.
        scheduledDate: tz.TZDateTime.from(aviso.quando, tz.UTC),
        androidScheduleMode: _modo,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'avisos_treino',
            'Avisos de treino',
            channelDescription: 'Uma mensagem no começo dos dias com treino de academia ou de Kendo',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
            styleInformation: BigTextStyleInformation(aviso.mensagem.texto),
          ),
        ),
      );

  @override
  Future<void> cancelar(int id) => _plugin.cancel(id: id);
}
