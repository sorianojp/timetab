package com.jps.timetab

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.text.format.DateFormat
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.util.Calendar
import java.util.Date

/**
 * Home screen widget showing the class happening now or the next one.
 *
 * The app saves the upcoming occurrences (already filtered for holidays,
 * term dates, and Week A/B) as JSON and schedules a refresh at every class
 * start and end, so the widget picks the right class without the app running.
 */
class NextClassWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = System.currentTimeMillis()
        val next = findCurrentOrNext(widgetData.getString("upcoming", null), now)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.next_class_widget)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )

            if (next == null) {
                views.setTextViewText(R.id.widget_label, "TIMETAB")
                views.setTextViewText(R.id.widget_title, "No upcoming classes")
                views.setTextViewText(R.id.widget_details, "Open TimeTab to add or refresh")
                views.setInt(R.id.widget_accent, "setBackgroundColor", 0xFF9E9E9E.toInt())
            } else {
                val inProgress = next.start <= now
                views.setTextViewText(R.id.widget_label, label(context, next, now, inProgress))
                views.setTextViewText(R.id.widget_title, next.title)
                val time = "${formatTime(context, next.start)} – ${formatTime(context, next.end)}"
                views.setTextViewText(
                    R.id.widget_details,
                    if (next.room.isEmpty()) time else "$time · ${next.room}",
                )
                views.setInt(R.id.widget_accent, "setBackgroundColor", next.color)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private data class Occurrence(
        val title: String,
        val room: String,
        val start: Long,
        val end: Long,
        val color: Int,
    )

    private fun findCurrentOrNext(json: String?, now: Long): Occurrence? {
        if (json.isNullOrEmpty()) return null
        return try {
            val array = JSONArray(json)
            (0 until array.length())
                .map { array.getJSONObject(it) }
                .map {
                    Occurrence(
                        title = it.optString("title"),
                        room = it.optString("room"),
                        start = it.optLong("start"),
                        end = it.optLong("end"),
                        color = it.optLong("color", 0xFF2563EB).toInt(),
                    )
                }
                .filter { it.end > now }
                .minByOrNull { it.start }
        } catch (_: Exception) {
            null
        }
    }

    private fun label(context: Context, next: Occurrence, now: Long, inProgress: Boolean): String {
        if (inProgress) {
            // The widget only refreshes at class start/end, so show a fixed
            // end time rather than a countdown that would go stale.
            return "NOW · UNTIL ${formatTime(context, next.end).uppercase()}"
        }
        val today = Calendar.getInstance()
        val day = Calendar.getInstance().apply { timeInMillis = next.start }
        val daysAhead = daysBetween(today, day)
        return when (daysAhead) {
            0 -> "UP NEXT · TODAY"
            1 -> "TOMORROW"
            else -> DateFormat.format("EEE, MMM d", Date(next.start)).toString().uppercase()
        }
    }

    private fun daysBetween(from: Calendar, to: Calendar): Int {
        fun startOfDay(c: Calendar) = (c.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        return Math.round((startOfDay(to) - startOfDay(from)) / 86_400_000.0).toInt()
    }

    private fun formatTime(context: Context, millis: Long): String {
        val pattern = if (DateFormat.is24HourFormat(context)) "HH:mm" else "h:mm a"
        return DateFormat.format(pattern, Date(millis)).toString()
    }
}
