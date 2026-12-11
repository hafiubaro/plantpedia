package com.example.plantpedia;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public final class ReminderReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) {
            ReminderAlarms.restore(context);
        } else if (ReminderAlarms.DUE_ACTION.equals(intent.getAction()) && intent.getData() != null) {
            ReminderAlarms.onDue(context, intent.getData().getLastPathSegment());
        }
    }
}
