package com.hydromate.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class HydroMateWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.hydromate_widget).apply {
                val efektif = widgetData.getInt("efektif_ml", 0)
                val target = widgetData.getInt("target_ml", 2000)
                setTextViewText(R.id.tv_progres, "$efektif / $target ml")

                val openApp = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_root, openApp)

                val quickAdd = HomeWidgetBackgroundIntent.getBroadcast(
                    context,
                    Uri.parse("hydromate://tambah?ml=250"),
                )
                setOnClickPendingIntent(R.id.btn_tambah, quickAdd)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
