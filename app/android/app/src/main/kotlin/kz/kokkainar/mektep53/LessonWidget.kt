package kz.kokkainar.mektep53

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

/** Басты экрандағы «Қоңырауға дейін» виджеті. Кестені қосымша жібереді (MainActivity → save). */
class LessonWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_TICK, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> refreshAll(context)
        }
    }

    override fun onDisabled(context: Context) {
        (context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager)?.cancel(tickIntent(context))
    }

    /** Виджетте не жазылатыны. */
    data class Snap(
        val title: String,
        val subtitle: String,
        val foot: String,
        val leftMillis: Long?,   // таймер (null — таймер жоқ)
        val progress: Int,       // 0..1000, -1 — жолақ жоқ
        val nextChange: Long,    // келесі жаңарту уақыты (System.currentTimeMillis)
    )

    companion object {
        private const val PREFS = "lesson_widget"
        private const val KEY = "json"
        const val ACTION_TICK = "kz.kokkainar.mektep53.WIDGET_TICK"

        fun save(context: Context, json: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, json).apply()
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, LessonWidget::class.java))
            if (ids.isNotEmpty()) render(context, manager, ids)
        }

        private fun tickIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context, 0,
            Intent(context, LessonWidget::class.java).setAction(ACTION_TICK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        private fun hm(m: Int) = String.format("%02d:%02d", m / 60, m % 60)

        private fun dayKey(c: Calendar) =
            c.get(Calendar.YEAR) * 10000 + (c.get(Calendar.MONTH) + 1) * 100 + c.get(Calendar.DAY_OF_MONTH)

        private fun parseKey(s: String): Int {
            val p = s.split("-")
            return p[0].toInt() * 10000 + p[1].toInt() * 100 + p[2].toInt()
        }

        fun compute(json: String?, now: Calendar): Snap {
            val midnight = (now.clone() as Calendar).apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 30); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val nowMs = now.timeInMillis
            val dayStart = (now.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            fun at(min: Int) = dayStart + min * 60_000L
            val idle = { t: String, s: String -> Snap(t, s, "", null, -1, midnight) }

            val o = try { JSONObject(json ?: "") } catch (e: Exception) { return idle("№53 мектеп", "Кестені алу үшін қосымшаны ашыңыз") }
            val shift = o.optString("shift", "")
            val bellsJ = o.optJSONArray("bells")
            val bells = (0 until (bellsJ?.length() ?: 0)).mapNotNull { i ->
                val b = bellsJ!!.optJSONArray(i) ?: return@mapNotNull null
                Pair(b.optInt(0), b.optInt(1))
            }
            val today = dayKey(now)
            val hol = o.optJSONArray("holidays")
            for (i in 0 until (hol?.length() ?: 0)) {
                val h = hol!!.optJSONArray(i) ?: continue
                try {
                    if (today in parseKey(h.getString(0))..parseKey(h.getString(1))) return idle(h.optString(2, "Мереке"), "Бүгін сабақ жоқ")
                } catch (e: Exception) { continue }
            }
            val iso = (now.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1  // 1 = дүйсенбі
            val daysJ = o.optJSONArray("days")
            val days = (0 until (daysJ?.length() ?: 0)).map { daysJ!!.optInt(it) }.toSet()
            if (days.isNotEmpty() && iso !in days) return idle("Бүгін демалыс", "Сау болыңыз!")
            if (bells.isEmpty()) return idle("№53 мектеп", "Кесте әлі енгізілмеген")

            fun soon(t: Long) = minOf(t, nowMs + 5 * 60_000L)  // жолақ 5 минут сайын жаңарады
            fun part(from: Long, to: Long) = (((nowMs - from).toDouble() / (to - from).coerceAtLeast(1)) * 1000).toInt().coerceIn(0, 1000)

            val first = at(bells[0].first)
            if (nowMs < first) {
                return Snap("1-сабақ · ${hm(bells[0].first)}–${hm(bells[0].second)}", "$shift · сабақ басталуына", "",
                    first - nowMs, part(first - 30 * 60_000L, first), soon(first))
            }
            for ((i, b) in bells.withIndex()) {
                val start = at(b.first); val end = at(b.second)
                if (nowMs in start until end) {
                    val next = bells.getOrNull(i + 1)
                    val foot = if (next != null) "Келесі: ${i + 2}-сабақ ${hm(next.first)}" else "Бүгінгі соңғы сабақ"
                    return Snap("${i + 1}-сабақ · ${hm(b.first)}–${hm(b.second)}", "Қоңырауға дейін", foot,
                        end - nowMs, part(start, end), soon(end))
                }
                if (nowMs < start) {
                    val prev = at(bells[i - 1].second)
                    return Snap("Үзіліс", "${i + 1}-сабақ басталуына", "${hm(b.first)}–${hm(b.second)}",
                        start - nowMs, part(prev, start), soon(start))
                }
            }
            return idle("Сабақтар аяқталды", "Сау болыңыз!")
        }

        fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            val snap = compute(json, Calendar.getInstance())
            val open = PendingIntent.getActivity(
                context, 1, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            for (id in ids) {
                val v = RemoteViews(context.packageName, R.layout.widget_lesson)
                v.setOnClickPendingIntent(R.id.root, open)
                v.setTextViewText(R.id.title, snap.title)
                v.setTextViewText(R.id.subtitle, snap.subtitle)
                v.setTextViewText(R.id.foot, snap.foot)
                v.setViewVisibility(R.id.foot, if (snap.foot.isEmpty()) View.GONE else View.VISIBLE)
                val left = snap.leftMillis
                if (left != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    v.setChronometer(R.id.timer, SystemClock.elapsedRealtime() + left, null, true)
                    v.setChronometerCountDown(R.id.timer, true)
                    v.setViewVisibility(R.id.timer, View.VISIBLE)
                } else {
                    v.setChronometer(R.id.timer, SystemClock.elapsedRealtime(), null, false)
                    v.setViewVisibility(R.id.timer, View.GONE)
                }
                if (snap.progress >= 0) {
                    v.setProgressBar(R.id.progress, 1000, snap.progress, false)
                    v.setViewVisibility(R.id.progress, View.VISIBLE)
                } else {
                    v.setViewVisibility(R.id.progress, View.GONE)
                }
                manager.updateAppWidget(id, v)
            }
            schedule(context, snap.nextChange + 1000)
        }

        private fun schedule(context: Context, at: Long) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val pi = tickIntent(context)
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC, at, pi)
                } else {
                    am.setAndAllowWhileIdle(AlarmManager.RTC, at, pi)
                }
            } catch (e: SecurityException) {
                am.setAndAllowWhileIdle(AlarmManager.RTC, at, pi)
            }
        }
    }
}
