import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(initializationSettings);

    // Request notif permission (Android 13+)
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    // Request exact alarm permission (Android 12+)
    try {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint("Request exact alarm permission gagal: $e");
    }
  }

  // ==========================================
  // SAFE SCHEDULE (fallback exact -> inexact)
  // ==========================================
  static Future<void> _safeSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'srimanganti_channel',
        'Pengingat Jadwal Srimanganti',
        channelDescription: 'Notifikasi untuk mengingatkan jadwal pementasan',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      ),
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint("Exact alarm gagal, fallback ke inexact: $e");
      try {
        await _notificationsPlugin.zonedSchedule(
          id,
          title,
          body,
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e2) {
        debugPrint("Inexact alarm juga gagal: $e2");
      }
    }
  }

  // 1. Notifikasi Tes (N Detik)
  static Future<void> scheduleNotificationInSeconds({
    required int id,
    required String title,
    required String body,
    required int seconds,
  }) async {
    await _safeSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.now(tz.local)
          .add(Duration(seconds: seconds)),
    );
  }

  // 2. Notifikasi N Hari
  static Future<void> scheduleNotificationInDays({
    required int id,
    required String title,
    required String body,
    required int days,
  }) async {
    await _safeSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.now(tz.local).add(Duration(days: days)),
    );
  }

  // 3. Notifikasi N Jam
  static Future<void> scheduleNotificationInHours({
    required int id,
    required String title,
    required String body,
    required int hours,
  }) async {
    await _safeSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.now(tz.local).add(Duration(hours: hours)),
    );
  }
  // ==========================================
  // PENGINGAT JADWAL KUNJUNGAN
  // H-1 dan 2 jam sebelum pertunjukan
  // ==========================================

  static Future<void> scheduleVisitReminders({
    required String bookingCode,
    required String visitDate,
    required String performanceTitle,
  }) async {
    final parsedDate = DateTime.tryParse(visitDate);

    if (parsedDate == null) {
      debugPrint('Format tanggal kunjungan tidak valid: $visitDate');
      return;
    }

    // Jadwal pertunjukan mengikuti waktu 09.00 WIB.
    final visitAt = tz.TZDateTime(
      tz.local,
      parsedDate.year,
      parsedDate.month,
      parsedDate.day,
      9,
      0,
    );

    final now = tz.TZDateTime.now(tz.local);

    // Membuat ID konsisten berdasarkan kode booking.
    final baseId = bookingCode.codeUnits.fold<int>(
      17,
      (value, code) => (value * 31 + code) % 100000000,
    );

    final idH1 = baseId * 2;
    final idH2 = baseId * 2 + 1;

    // Hapus jadwal lama agar tidak terjadi duplikasi.
    await _notificationsPlugin.cancel(idH1);
    await _notificationsPlugin.cancel(idH2);

    // Pengingat satu hari sebelum kunjungan.
    final reminderH1 = visitAt.subtract(const Duration(days: 1));

    if (reminderH1.isAfter(now)) {
      await _safeSchedule(
        id: idH1,
        title: 'Besok Ada Pagelaran Budaya!',
        body:
            'Jangan lupa, besok kamu akan menyaksikan '
            '$performanceTitle di Bangsal Srimanganti.',
        scheduledDate: reminderH1,
      );
    }

    // Pengingat dua jam sebelum kunjungan.
    final reminderH2 = visitAt.subtract(const Duration(hours: 2));

    if (reminderH2.isAfter(now)) {
      await _safeSchedule(
        id: idH2,
        title: 'Pagelaran Dimulai 2 Jam Lagi!',
        body:
            'Bersiaplah untuk menyaksikan $performanceTitle '
            'di Bangsal Srimanganti pukul 09.00 WIB.',
        scheduledDate: reminderH2,
      );
    }

    debugPrint('Pengingat kunjungan berhasil diproses: $bookingCode');
  }

  // 4. Batalkan notifikasi
  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }
}
