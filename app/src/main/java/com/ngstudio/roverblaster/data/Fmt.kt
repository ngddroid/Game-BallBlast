package com.ngstudio.roverblaster.data

import java.util.Locale
import kotlin.math.abs
import kotlin.math.ceil

/** Number/time formatting used by the menus (UIKit.num, UIKit.commas and the tabs' _hm helpers). */
object Fmt {
    private val UNITS = arrayOf("K", "M", "B", "T", "aa", "ab", "ac")

    /** UIKit.num: short abbreviated number: 950, 12.4K, 3.1M, 45B. */
    fun num(v: Double): String {
        var a = abs(v)
        if (a < 1000.0) return if (v > 0.0) ceil(v - 0.0001).toLong().toString() else "0"
        var i = -1
        while (a >= 1000.0 && i < UNITS.size - 1) {
            a /= 1000.0
            i += 1
        }
        var s = if (a < 100.0) Gd.fixed(a, 1) else a.toLong().toString()
        if (s.endsWith(".0")) s = s.substring(0, s.length - 2)
        return s + UNITS[i]
    }

    fun num(v: Long): String = num(v.toDouble())

    fun num(v: Int): String = num(v.toDouble())

    /** UIKit.commas: 1234567 -> "1,234,567". */
    fun commas(v: Long): String {
        var s = abs(v).toString()
        if (v == Long.MIN_VALUE) s = s.removePrefix("-")
        var out = ""
        while (s.length > 3) {
            out = "," + s.substring(s.length - 3) + out
            s = s.substring(0, s.length - 3)
        }
        return (if (v < 0) "-" else "") + s + out
    }

    fun commas(v: Int): String = commas(v.toLong())

    /** Shop tab timer: "3h 05m" or "42m" (at least 1m). */
    fun hmShop(sec: Long): String {
        val h = sec / 3600
        val m = (sec % 3600) / 60
        return if (h > 0) String.format(Locale.ROOT, "%dh %02dm", h, m) else String.format(Locale.ROOT, "%dm", maxOf(m, 1L))
    }

    /** Play tab timer: "3h05" or "42m" (at least 1m). */
    fun hmPlay(sec: Long): String {
        val h = sec / 3600
        val m = (sec % 3600) / 60
        return if (h > 0) String.format(Locale.ROOT, "%dh%02d", h, m) else String.format(Locale.ROOT, "%dm", maxOf(m, 1L))
    }

    /** Statistics play time: "12h 07m". */
    fun playTime(secs: Long): String = String.format(Locale.ROOT, "%dh %02dm", secs / 3600, (secs % 3600) / 60)
}
