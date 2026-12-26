package com.ersanak.huzurvakti.wear

import android.content.Context
import android.content.SharedPreferences

/**
 * Huzur Vakti Wear OS yerel vakit önbelleği.
 * Telefon uygulamasından Wearable Data Layer (/huzur_vakti/vakitler) üzerinden
 * gelen JSON verisini saklar; Tile ve Complication bileşenleri aynı veriyi okur.
 */
object HuzurSaatDeposu {
    private const val PREFS = "huzur_vakti_saat_depo"
    private const val KEY_JSON = "vakitler_json"
    private const val KEY_TS = "guncelleme_ms"

    fun kaydet(context: Context, json: String, ts: Long) {
        val prefs: SharedPreferences =
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit()
            .putString(KEY_JSON, json)
            .putLong(KEY_TS, ts)
            .apply()
    }

    fun oku(context: Context): String? {
        val prefs: SharedPreferences =
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return prefs.getString(KEY_JSON, null)
    }
}
