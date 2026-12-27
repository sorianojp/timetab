package com.jps.timetab

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.media.AudioAttributes
import android.os.Build
import android.provider.Settings
import java.util.Calendar
import org.json.JSONArray
import org.json.JSONObject

/** A [weekly] alarm rings again at the same time each week. */
data class ClassAlarm(
    val id: Int,
    val time: Long,
    val weekly: Boolean,
    val title: String,
    val body: String,
)

/** Sets the alarms before classes, and rings them. */
object ClassAlarms {
    const val RING = "com.jps.timetab.RING"
    const val STOP = "com.jps.timetab.STOP"
    const val TITLE = "title"
    const val BODY = "body"

    // A phone never changes the sound of a channel it already knows.
    private const val CHANNEL = "class_alarms"
    private const val NOTIFICATION = 9000

    // The phone may be alone in a bag.
    private const val RINGS_FOR = 5 * 60 * 1000L

    private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    /** Forgets the alarms from before and sets these. */
    fun replace(context: Context, alarms: List<ClassAlarm>) {
        val manager = context.getSystemService(AlarmManager::class.java)
        for (old in read(context)) manager.cancel(ringIntent(context, old))
        save(context, alarms)
        schedule(context)
    }

    /** Sets the saved alarms, also after one rang or the phone restarted. */
    fun schedule(context: Context) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val onTime = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        for (alarm in read(context)) {
            val time = nextTime(alarm) ?: continue
            val intent = ringIntent(context, alarm)
            if (onTime) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, intent)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, intent)
            }
        }
    }

    /** Null when it rang already and does not repeat. */
    private fun nextTime(alarm: ClassAlarm): Long? {
        val now = System.currentTimeMillis()
        if (alarm.time > now) return alarm.time
        if (!alarm.weekly) return null
        // Days, not hours, so it stays right when the clocks change.
        val next = Calendar.getInstance().apply { timeInMillis = alarm.time }
        while (next.timeInMillis <= now) next.add(Calendar.DAY_OF_YEAR, 7)
        return next.timeInMillis
    }

    /**
     * Shows the alarm. The phone repeats its sound until it is gone. When the
     * phone is locked it opens [AlarmActivity]. When someone is using the phone
     * it stays on top of the screen as a message.
     */
    fun ring(context: Context, title: String, body: String) {
        val manager = context.getSystemService(NotificationManager::class.java)
        val sound = Settings.System.DEFAULT_ALARM_ALERT_URI
        val asAlarm = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Class alarms", NotificationManager.IMPORTANCE_HIGH)
                    .apply {
                        setSound(sound, asAlarm)
                        enableVibration(true)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    },
            )
            Notification.Builder(context, CHANNEL).setTimeoutAfter(RINGS_FOR)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setSound(sound, asAlarm)
                .setPriority(Notification.PRIORITY_MAX)
        }
        val screen = PendingIntent.getActivity(
            context,
            0,
            Intent(context, AlarmActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                .putExtra(TITLE, title)
                .putExtra(BODY, body),
            FLAGS,
        )
        val stop = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, AlarmReceiver::class.java).setAction(STOP),
            FLAGS,
        )
        val notification = builder
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(screen)
            .setFullScreenIntent(screen, true)
            .addAction(
                Notification.Action.Builder(
                    Icon.createWithResource(context, R.drawable.ic_notification),
                    "Stop",
                    stop,
                ).build(),
            )
            .build()
        notification.flags = notification.flags or Notification.FLAG_INSISTENT
        manager.notify(NOTIFICATION, notification)
    }

    fun stop(context: Context) =
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION)

    fun isRinging(context: Context) =
        context.getSystemService(NotificationManager::class.java)
            .activeNotifications.any { it.id == NOTIFICATION }

    fun canFillScreen(context: Context) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            context.getSystemService(NotificationManager::class.java).canUseFullScreenIntent()

    private fun ringIntent(context: Context, alarm: ClassAlarm) = PendingIntent.getBroadcast(
        context,
        alarm.id,
        Intent(context, AlarmReceiver::class.java)
            .setAction(RING)
            .putExtra(TITLE, alarm.title)
            .putExtra(BODY, alarm.body),
        FLAGS,
    )

    private fun saved(context: Context) =
        context.getSharedPreferences("class_alarms", Context.MODE_PRIVATE)

    private fun save(context: Context, alarms: List<ClassAlarm>) {
        val list = JSONArray()
        for (alarm in alarms) {
            list.put(
                JSONObject()
                    .put("id", alarm.id)
                    .put("time", alarm.time)
                    .put("weekly", alarm.weekly)
                    .put(TITLE, alarm.title)
                    .put(BODY, alarm.body),
            )
        }
        saved(context).edit().putString("alarms", list.toString()).apply()
    }

    private fun read(context: Context): List<ClassAlarm> {
        val list = JSONArray(saved(context).getString("alarms", null) ?: "[]")
        return List(list.length()) {
            val alarm = list.getJSONObject(it)
            ClassAlarm(
                id = alarm.getInt("id"),
                time = alarm.getLong("time"),
                weekly = alarm.getBoolean("weekly"),
                title = alarm.getString(TITLE),
                body = alarm.getString(BODY),
            )
        }
    }
}
