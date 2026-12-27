package com.jps.timetab

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Wakes up when it is time to ring, also while the app is closed. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ClassAlarms.RING -> {
                ClassAlarms.ring(
                    context,
                    intent.getStringExtra(ClassAlarms.TITLE).orEmpty(),
                    intent.getStringExtra(ClassAlarms.BODY).orEmpty(),
                )
                // Sets it again for next week.
                ClassAlarms.schedule(context)
            }
            ClassAlarms.STOP -> ClassAlarms.stop(context)
            // The phone restarted, the app was updated, or the student allowed
            // alarms. The phone forgets them each time.
            else -> ClassAlarms.schedule(context)
        }
    }
}
