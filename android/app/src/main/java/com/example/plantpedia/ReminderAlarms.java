package com.example.plantpedia;

import android.Manifest;
import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;

import org.json.JSONException;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

final class ReminderAlarms {
    static final String DUE_ACTION = "com.example.plantpedia.REMINDER_DUE";
    private static final String CHANNEL = "plant_care";
    private static final String TEST_TAG = "plantpedia:test";
    private static final int NOTIFICATION_ID = 1;

    private ReminderAlarms() {}

    private static SharedPreferences store(Context context) {
        return context.getSharedPreferences("plantpedia_care", Context.MODE_PRIVATE);
    }

    static List<Map<String, Object>> list(Context context) {
        List<Map<String, Object>> reminders = new ArrayList<>();
        for (String id : store(context).getAll().keySet()) {
            Map<String, Object> item = read(context, id);
            if (item != null) reminders.add(item);
        }
        return reminders;
    }

    private static Map<String, Object> read(Context context, String id) {
        if (!validId(id)) return null;
        String raw = store(context).getString(id, null);
        if (raw == null) return null;
        try {
            JSONObject data = new JSONObject(raw);
            Map<String, Object> item = new HashMap<>();
            item.put("id", id);
            item.put("plantId", data.getString("plantId"));
            item.put("plantName", data.getString("plantName"));
            item.put("task", data.getString("task"));
            item.put("dueAt", data.getLong("dueAt"));
            return item;
        } catch (JSONException error) {
            return null;
        }
    }

    static void save(Context context, Object arguments) {
        if (!(arguments instanceof Map)) throw new IllegalArgumentException("Expected reminder map.");
        Map<?, ?> values = (Map<?, ?>) arguments;
        String id = requireString(values, "id");
        String plantId = requireString(values, "plantId");
        String plantName = requireString(values, "plantName");
        String task = requireString(values, "task");
        Object time = values.get("dueAt");
        if (!validId(id) || !(time instanceof Number)) throw new IllegalArgumentException("Invalid schedule.");
        long dueAt = ((Number) time).longValue();
        if (dueAt <= System.currentTimeMillis()) throw new IllegalArgumentException("Past schedule.");
        try {
            JSONObject item = new JSONObject();
            item.put("plantId", plantId);
            item.put("plantName", plantName);
            item.put("task", task);
            item.put("dueAt", dueAt);
            if (!store(context).edit().putString(id, item.toString()).commit()) {
                throw new IllegalStateException("Could not persist the reminder.");
            }
        } catch (JSONException error) {
            throw new IllegalArgumentException("Invalid reminder data.", error);
        }
        manager(context).cancel(id, NOTIFICATION_ID);
        schedule(context, id, dueAt);
    }

    static void remove(Context context, String id) {
        if (!validId(id)) throw new IllegalArgumentException("Invalid reminder ID.");
        if (!store(context).edit().remove(id).commit()) {
            throw new IllegalStateException("Could not delete the reminder.");
        }
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        PendingIntent existing = PendingIntent.getBroadcast(
            context, 0, alarmIntent(context, id), PendingIntent.FLAG_NO_CREATE | PendingIntent.FLAG_IMMUTABLE);
        if (existing != null) {
            alarms.cancel(existing);
            existing.cancel();
        }
        manager(context).cancel(id, NOTIFICATION_ID);
    }

    private static boolean validId(String id) {
        return id != null && id.matches("([a-f0-9]{16}-)?[0-9]{1,20}");
    }

    private static String requireString(Map<?, ?> values, String key) {
        Object field = values.get(key);
        if (!(field instanceof String) || ((String) field).trim().isEmpty() || ((String) field).length() > 100) {
            throw new IllegalArgumentException("Invalid " + key);
        }
        return (String) field;
    }

    private static Intent alarmIntent(Context context, String id) {
        return new Intent(context, ReminderReceiver.class).setAction(DUE_ACTION)
            .setData(new Uri.Builder().scheme("plantpedia").authority("reminder").appendPath(id).build());
    }

    private static void schedule(Context context, String id, long milliseconds) {
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        PendingIntent pending = PendingIntent.getBroadcast(
            context, 0, alarmIntent(context, id), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, milliseconds, pending);
    }

    static void restore(Context context) {
        long now = System.currentTimeMillis();
        for (Map<String, Object> item : list(context)) {
            long due = (long) item.get("dueAt");
            if (due > now) schedule(context, (String) item.get("id"), due);
        }
    }

    static void onDue(Context context, String id) {
        Map<String, Object> item = read(context, id);
        if (item == null) return;
        long due = (long) item.get("dueAt");
        if (due > System.currentTimeMillis()) {
            schedule(context, id, due);
            return;
        }
        post(context, id, (String) item.get("task"), "Waktunya merawat " + item.get("plantName") + ".");
    }

    static boolean test(Context context) {
        return post(context, TEST_TAG, "Uji notifikasi PlantPedia", "Izin notifikasi sudah aktif.");
    }

    private static NotificationManager manager(Context context) {
        return context.getSystemService(NotificationManager.class);
    }

    static boolean allowed(Context context) {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            return false;
        }
        NotificationManager manager = manager(context);
        if (!manager.areNotificationsEnabled()) return false;
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel existing = manager.getNotificationChannel(CHANNEL);
            if (existing != null && existing.getImportance() == NotificationManager.IMPORTANCE_NONE) return false;
        }
        return true;
    }

    @SuppressWarnings("deprecation")
    private static boolean post(Context context, String tag, String title, String message) {
        if (!allowed(context)) return false;
        NotificationManager manager = manager(context);
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(new NotificationChannel(
                CHANNEL, "Pengingat perawatan", NotificationManager.IMPORTANCE_DEFAULT));
            builder = new Notification.Builder(context, CHANNEL);
        } else {
            builder = new Notification.Builder(context);
        }
        Intent destination = new Intent(context, MainActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent open = PendingIntent.getActivity(
            context, 0, destination, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        try {
            manager.notify(tag, NOTIFICATION_ID, builder
                .setSmallIcon(R.drawable.ic_plant_notification)
                .setContentTitle(title).setContentText(message)
                .setContentIntent(open).setAutoCancel(true).build());
            return true;
        } catch (SecurityException error) {
            return false;
        }
    }
}
