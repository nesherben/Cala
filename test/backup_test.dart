import 'dart:convert';
import 'dart:io';

import 'package:cala/data/backup_store.dart';
import 'package:cala/data/diary_store.dart';
import 'package:cala/data/drive_backup.dart';
import 'package:cala/domain/backup.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/ui/backup/backup_controller.dart';
import 'package:cala/ui/diary/diary_controller.dart';
import 'package:cala/ui/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

DiaryDay day(int n, [Mood mood = Mood.good, String note = '']) => DiaryDay(
  date: DateTime.utc(2026, 12, n),
  minute: 600,
  mood: mood,
  note: note,
);

class Notes implements BackupStore {
  BackupNote? note;
  @override
  Future<BackupNote?> read() async => note;
  @override
  Future<void> write(BackupNote? n) async => note = n;
}

/// Google por dentro: el permiso y un archivo como mucho.
class Google {
  Google() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('cala/drive'), (c) async {
          calls.add(c.method);
          if (c.method == 'forget') return null;
          if (refuses case final code?) throw PlatformException(code: code);
          if (!granted && (c.arguments as Map)['ask'] != true) return null;
          granted = true;
          return 'permiso${calls.where((m) => m == 'forget').length}';
        });
  }

  bool granted = false;
  String? refuses, file;
  String id = 'uno';
  int status = 200, expired = 0;
  String error = '';
  final calls = <String>[], methods = <String>[];

  late final client = MockClient((r) async {
    if (status == 0) throw const SocketException('sin red');
    expect(r.url.host, 'www.googleapis.com');
    expect(r.url.query, isNot(contains('permiso')));
    if (expired > 0) {
      expired--;
      return http.Response('', 401);
    }
    expect(r.headers['Authorization'], startsWith('Bearer permiso'));
    if (status != 200) return http.Response(error, status);
    methods.add(r.method);
    final about = {'id': id, 'modifiedTime': '2026-12-25T13:30:00.000Z'};
    switch (r.method) {
      case 'GET' when r.url.queryParameters['alt'] == 'media':
        return http.Response.bytes(utf8.encode(file!), 200);
      case 'GET':
        expect(r.url.queryParameters['spaces'], 'appDataFolder');
        return http.Response(
          jsonEncode({
            'files': [if (file != null) about],
          }),
          200,
        );
      case 'DELETE':
        if (file == null) return http.Response('', 404);
        file = null;
        return http.Response('', 204);
      default:
        if (r.method == 'POST') {
          expect(r.body, contains('"parents":["appDataFolder"]'));
        }
        file = r.body.split('\r\n\r\n').last.split('\r\n--').first;
        return http.Response(jsonEncode(about), 200);
    }
  });

  List<DiaryDay> get days => DriveBackup.decode(file!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Google google;
  late Directory folder;
  late Notes notes;

  setUp(() {
    google = Google();
    notes = Notes();
    folder = Directory.systemTemp.createTempSync('cala_copia');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<ProviderContainer> phone(List<DiaryDay> days) async {
    final store = DiaryStore(() async => folder);
    for (final d in days) {
      await store.put(d);
    }
    final c = ProviderContainer(
      overrides: [
        diaryStoreProvider.overrideWithValue(store),
        backupStoreProvider.overrideWithValue(notes),
        driveBackupProvider.overrideWithValue(DriveBackup(google.client)),
      ],
    );
    addTearDown(c.dispose);
    c.listen(backupProvider, (_, _) {});
    await c.read(diaryProvider.notifier).read();
    return c;
  }

  BackupController backup(ProviderContainer c) =>
      c.read(backupProvider.notifier);

  test('la copia guarda todo lo del día, con acentos', () {
    final one = DiaryDay(
      date: DateTime.utc(2026, 12, 25),
      minute: 5,
      mood: Mood.bad,
      note: 'Ñoño «así» 🐈',
      weather: const DiaryWeather(
        hour: 13.25,
        sky: SkyKind.rain,
        cloud: 80,
        windKmh: 12,
        temp: 14.5,
        moon: .4,
      ),
    );
    final back = DriveBackup.decode(DriveBackup.encode([one])).single;
    expect(back.toJson(), one.toJson());
  });

  test('conectar guarda lo del móvil y no pisa lo de Drive', () async {
    google.file = DriveBackup.encode([day(1), day(2, Mood.bad)]);
    final c = await phone([day(2, Mood.great), day(3, Mood.low, 'año')]);
    await backup(c).connect();
    expect([for (final d in google.days) d.date.day], [1, 2, 3]);
    // Si está en los dos, vale el del móvil.
    expect(google.days[1].mood, Mood.great);
    expect(google.days[2].note, 'año');
    expect(google.methods.last, 'PATCH');
    final s = c.read(backupProvider);
    expect((s.missing, s.problem, s.job), (1, null, null));
    expect((notes.note!.days, notes.note!.pending), (3, false));
    expect(notes.note!.saved, DateTime.utc(2026, 12, 25, 13, 30));
  });

  test('lo marcado en el widget con la app cerrada también se copia', () async {
    final c = await phone([day(24)]);
    await backup(c).connect();
    expect(notes.note!.pending, isFalse);
    // Guardada el día 25. Lo de antes no se vuelve a subir.
    final sent = google.methods.length;
    await backup(c).catchUp();
    expect(google.methods, hasLength(sent));
    await DiaryStore(() async => folder).put(day(26));
    // Al abrirla otra vez.
    final again = await phone([]);
    await backup(again).catchUp();
    expect(google.days.last.date.day, 26);
  });

  test('en un móvil nuevo conecta sin subir nada y restaura', () async {
    google.file = DriveBackup.encode([day(1), day(2)]);
    final before = google.file;
    final c = await phone([]);
    await backup(c).connect();
    expect(google.file, before);
    expect(c.read(backupProvider).missing, 2);
    await backup(c).restore();
    expect(c.read(backupProvider).restored, 2);
    expect(c.read(diaryProvider), hasLength(2));
    // También en el archivo que lee el widget.
    expect(await DiaryStore(() async => folder).read(), hasLength(2));
    await backup(c).restore();
    expect(c.read(backupProvider).restored, 0);
  });

  test('restaurar no cambia los días que ya están', () async {
    google.file = DriveBackup.encode([day(1, Mood.bad), day(2)]);
    final c = await phone([day(1, Mood.great, 'mío')]);
    notes.note = (auto: false, pending: false, id: 'uno', saved: null, days: 2);
    await backup(c).restore();
    final days = c.read(diaryProvider)!;
    expect((days.first.mood, days.first.note), (Mood.great, 'mío'));
    expect(days, hasLength(2));
  });

  test('cancelar o negar el permiso deja todo como estaba', () async {
    final c = await phone([day(1)]);
    for (final code in ['cancelled', 'denied']) {
      google.refuses = code;
      await backup(c).connect();
      final s = c.read(backupProvider);
      expect((s.note, s.problem?.name), (null, code));
    }
    expect(google.methods, isEmpty);
    expect(notes.note, isNull);
  });

  test('un permiso caducado se renueva una vez', () async {
    final c = await phone([day(1)]);
    google.expired = 1;
    await backup(c).connect();
    expect(google.calls, containsAllInOrder(['token', 'forget', 'token']));
    expect(google.days, hasLength(1));
    google.expired = 2;
    await backup(c).save();
    expect(c.read(backupProvider).problem, BackupProblem.denied);
  });

  test('la automática sube lo pendiente sin preguntar', () async {
    final c = await phone([day(1)]);
    await backup(c).connect();
    google.status = 0;
    await c.read(diaryProvider.notifier).write(day(1).date, 'cambiado');
    await pumpEventQueue();
    expect(notes.note!.pending, isTrue);
    await backup(c).catchUp();
    expect(c.read(backupProvider).problem, BackupProblem.offline);
    expect(notes.note!.pending, isTrue);
    google.status = 200;
    await backup(c).catchUp();
    expect(google.days.single.note, 'cambiado');
    expect(notes.note!.pending, isFalse);
    // Google ya no da permiso: no abre ventanas ni pierde lo pendiente.
    await c.read(diaryProvider.notifier).write(day(1).date, 'otra vez');
    await pumpEventQueue();
    google.granted = false;
    await backup(c).catchUp();
    expect(c.read(backupProvider).problem, BackupProblem.denied);
    expect(google.granted, isFalse);
    expect(notes.note!.pending, isTrue);
  });

  test('la automática no crea otra copia si falta la conocida', () async {
    final c = await phone([day(1)]);
    await backup(c).connect();
    google.file = null;
    await c.read(diaryProvider.notifier).write(day(1).date, 'x');
    await pumpEventQueue();
    await backup(c).catchUp();
    expect(google.file, isNull);
    expect(c.read(backupProvider).problem, BackupProblem.gone);
    await backup(c).save();
    expect(google.days.single.note, 'x');
  });

  test('borrar el diario no borra la copia', () async {
    final c = await phone([day(1)]);
    await backup(c).connect();
    await c.read(diaryProvider.notifier).clear();
    await pumpEventQueue();
    await backup(c).catchUp();
    expect(google.days, hasLength(1));
  });

  test('una copia dañada o más nueva no se pisa, y se puede borrar', () async {
    for (final (text, problem) in [
      ('{"format":1,"days":[{"mood":"?"}]}', BackupProblem.unreadable),
      ('nada', BackupProblem.unreadable),
      ('{"format":2,"days":[]}', BackupProblem.newer),
    ]) {
      google.file = text;
      notes.note = null;
      final c = await phone([day(1)]);
      await backup(c).connect();
      expect(c.read(backupProvider).problem, problem);
      await backup(c).save();
      expect(google.file, text);
      await backup(c).delete();
      expect(google.file, isNull);
      expect(notes.note!.auto, isFalse);
    }
  });

  test('Drive lleno y Drive caído se distinguen', () async {
    final c = await phone([day(1)]);
    google
      ..status = 403
      ..error = '{"error":{"errors":[{"reason":"storageQuotaExceeded"}]}}';
    await backup(c).connect();
    expect(c.read(backupProvider).problem, BackupProblem.full);
    google.status = 500;
    await backup(c).connect();
    expect(c.read(backupProvider).problem, BackupProblem.failed);
  });

  test('desconectar deja la copia en Drive', () async {
    final c = await phone([day(1)]);
    await backup(c).connect();
    await backup(c).disconnect();
    expect(c.read(backupProvider).note, isNull);
    expect(notes.note, isNull);
    expect(google.days, hasLength(1));
  });
}
