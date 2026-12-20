// Update terakhir: Minggu, 20/12/2026 10:15 WIB
// Notifikasi lokal "Pos penuh" dan "Kebun siap". Dipanggil dari pengingat.gd lewat JavaClassWrapper.
package com.rimba.tycoon;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.ActivityNotFoundException;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

public class Pengingat extends BroadcastReceiver {
    private static final String KANAL = "pengingat";

    private static PendingIntent tunda(Context c, int id, Intent isi) {
        return PendingIntent.getBroadcast(c, id, isi, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    // Alarm tidak presisi: tidak perlu izin alarm tepat waktu, boleh terlambat beberapa menit.
    public static void jadwalkan(Context c, int id, long kapanMs, String judul, String pesan) {
        Intent isi = new Intent(c, Pengingat.class).putExtra("id", id).putExtra("judul", judul).putExtra("pesan", pesan);
        ((AlarmManager) c.getSystemService(Context.ALARM_SERVICE)).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, kapanMs, tunda(c, id, isi));
    }

    public static void batalkan(Context c, int id) {
        ((AlarmManager) c.getSystemService(Context.ALARM_SERVICE)).cancel(tunda(c, id, new Intent(c, Pengingat.class)));
    }

    // false bila izin ditolak atau notifikasi aplikasi dimatikan di Pengaturan.
    public static boolean aktif(Context c) {
        return ((NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE)).areNotificationsEnabled();
    }

    public static void bukaPengaturan(Context c) {
        if (Build.VERSION.SDK_INT >= 26) {
            try {
                c.startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, c.getPackageName())
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                return;
            } catch (ActivityNotFoundException e) {
                // jatuh ke halaman info aplikasi
            }
        }
        c.startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", c.getPackageName(), null))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }

    @Override
    public void onReceive(Context c, Intent isi) {
        NotificationManager m = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            m.createNotificationChannel(new NotificationChannel(KANAL, "Pengingat Markas", NotificationManager.IMPORTANCE_DEFAULT));
            b = new Notification.Builder(c, KANAL);
        } else {
            b = new Notification.Builder(c);
        }
        Intent buka = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        b.setSmallIcon(c.getApplicationInfo().icon)
                .setContentTitle(isi.getStringExtra("judul"))
                .setContentText(isi.getStringExtra("pesan"))
                .setContentIntent(PendingIntent.getActivity(c, 0, buka, PendingIntent.FLAG_IMMUTABLE))
                .setAutoCancel(true);
        m.notify(isi.getIntExtra("id", 0), b.build());
    }
}
