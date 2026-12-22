package vn.nhetenh;

import android.content.Context;
import android.content.SharedPreferences;

/** Lựa chọn của người dùng. */
final class Prefs {
    static final int UNSET = 0, GUIDED = 1, AUTO = 2;
    static final int ASK = 0, YES = 1, NO = 2;

    private Prefs() { }

    static SharedPreferences sp(Context c) { return c.getSharedPreferences("nhetenh", Context.MODE_PRIVATE); }

    static int mode(Context c) { return sp(c).getInt("mode", UNSET); }
    static void setMode(Context c, int m) { sp(c).edit().putInt("mode", m).apply(); }

    /** -1 = chưa chọn. */
    static int skin(Context c) { return sp(c).getInt("skin", -1); }
    static void setSkin(Context c, int s) { sp(c).edit().putInt("skin", s).apply(); }

    /** Mã ngôn ngữ; rỗng = theo máy. */
    static String lang(Context c) { return sp(c).getString("lang", ""); }
    static void setLang(Context c, String l) { sp(c).edit().putString("lang", l).commit(); }

    static int reportConsent(Context c) { return sp(c).getInt("report", ASK); }
    static void setReportConsent(Context c, int v) { sp(c).edit().putInt("report", v).apply(); }

    static boolean autoUpdate(Context c) { return sp(c).getBoolean("autoUpdate", true); }
    static void setAutoUpdate(Context c, boolean v) { sp(c).edit().putBoolean("autoUpdate", v).apply(); }

    /** True khi chọn Tự động VÀ Shizuku đã sẵn sàng. Còn lại dùng hướng dẫn từng bước. */
    static boolean autoActive(Context c) { return mode(c) == AUTO && ShellClient.isReady(); }
}
