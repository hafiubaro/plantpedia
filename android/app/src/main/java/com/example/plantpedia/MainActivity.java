package com.example.plantpedia;

import android.Manifest;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.annotation.NonNull;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public final class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "plantpedia/reminders";
    private static final int REQUEST_NOTIFICATIONS = 417;
    private MethodChannel.Result permissionResult;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        ReminderAlarms.restore(this);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "plantpedia/profiles")
            .setMethodCallHandler((call, result) -> {
                android.content.SharedPreferences prefs = getSharedPreferences("plantpedia_profiles", MODE_PRIVATE);
                if (call.method.equals("read")) {
                    result.success(prefs.getString("data", null));
                } else if (call.method.equals("write") && call.arguments() instanceof String) {
                    if (prefs.edit().putString("data", (String) call.arguments()).commit()) {
                        result.success(null);
                    } else {
                        result.error("PROFILE_WRITE", "Penyimpanan profil gagal", null);
                    }
                } else {
                    result.notImplemented();
                }
            });
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
            .setMethodCallHandler((call, result) -> {
                try {
                    switch (call.method) {
                        case "list":
                            result.success(ReminderAlarms.list(this));
                            break;
                        case "save":
                            ReminderAlarms.save(this, call.arguments());
                            result.success(null);
                            break;
                        case "remove":
                            ReminderAlarms.remove(this, call.argument("id"));
                            result.success(null);
                            break;
                        case "allowed":
                            result.success(ReminderAlarms.allowed(this));
                            break;
                        case "enable":
                            enableNotifications(result);
                            break;
                        case "test":
                            result.success(ReminderAlarms.test(this));
                            break;
                        default:
                            result.notImplemented();
                    }
                } catch (RuntimeException error) {
                    result.error("REMINDER_ERROR", "Permintaan jadwal tidak dapat diproses.", null);
                }
            });
    }

    private void enableNotifications(MethodChannel.Result result) {
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            if (permissionResult != null) {
                result.success(false);
                return;
            }
            permissionResult = result;
            requestPermissions(new String[] { Manifest.permission.POST_NOTIFICATIONS }, REQUEST_NOTIFICATIONS);
            return;
        }
        result.success(ReminderAlarms.allowed(this));
    }

    @Override
    public void onRequestPermissionsResult(
        int requestCode, @NonNull String[] permissions, @NonNull int[] grantResults
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQUEST_NOTIFICATIONS && permissionResult != null) {
            MethodChannel.Result result = permissionResult;
            permissionResult = null;
            result.success(ReminderAlarms.allowed(this));
        }
    }
}
