package vn.nhetenh;

import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Environment;
import android.os.StatFs;

import java.util.List;
import java.util.Locale;

/** Số liệu máy và kết quả quét gần nhất, dùng chung cho 5 giao diện. */
final class Stats {
    int ramPct, diskPct, battery = -1;
    long diskFree;
    float temp;
    String model;

    /** Kết quả quét gần nhất; -1 = chưa quét xong. */
    static int junk = -1, unused = -1;
    static boolean anim;

    static Stats read(Context c) {
        Stats s = new Stats();
        ActivityManager am = (ActivityManager) c.getSystemService(Context.ACTIVITY_SERVICE);
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        am.getMemoryInfo(mi);
        s.ramPct = mi.totalMem > 0 ? (int) (100 - mi.availMem * 100 / mi.totalMem) : 0;
        StatFs st = new StatFs(Environment.getDataDirectory().getPath());
        s.diskFree = st.getAvailableBytes();
        s.diskPct = st.getTotalBytes() > 0 ? (int) (100 - s.diskFree * 100 / st.getTotalBytes()) : 0;
        Intent b = c.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        if (b != null) {
            s.battery = b.getIntExtra(BatteryManager.EXTRA_LEVEL, 0) * 100 / Math.max(1, b.getIntExtra(BatteryManager.EXTRA_SCALE, 100));
            s.temp = b.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10f;
        }
        s.model = Build.MANUFACTURER + " " + Build.MODEL;
        return s;
    }

    static void fromScan(List<Suggestion> list) {
        int j = 0, u = 0;
        boolean a = false;
        for (Suggestion s : list) {
            if (s.kind == Suggestion.DISABLE && s.tier == 1) j++;
            else if (s.kind == Suggestion.RESTRICT) u++;
            else if (s.kind == Suggestion.ANIM) a = true;
        }
        junk = j; unused = u; anim = a;
    }

    static boolean scanned() { return junk >= 0; }
    static int tasks() { return Math.max(0, junk) + (anim ? 1 : 0); }

    String freeText() { return String.format(new Locale("vi"), "%.1f GB", diskFree / 1073741824.0); }
    String tempText() { return Math.round(temp) + "°C"; }
    boolean ramHigh() { return ramPct >= 80; }
    boolean diskLow() { return diskPct >= 85; }

    /** Một câu kết luận, chỉ nói điều đo được. */
    String verdict() {
        if (!scanned()) return "Đang xem máy của bạn...";
        int t = tasks();
        if (t == 0) return diskLow() ? "Máy gọn, nhưng sắp hết chỗ trống" : "Máy đang gọn gàng";
        return (ramHigh() || diskLow() ? "Máy hơi nặng, có " : "Có ") + t + " việc nên làm";
    }

    static String taskText() {
        if (!scanned()) return "Đang quét ứng dụng...";
        StringBuilder sb = new StringBuilder();
        if (junk > 0) sb.append("tắt ").append(junk).append(" ứng dụng rác của hãng");
        if (anim) sb.append(sb.length() > 0 ? ", " : "").append("giảm hiệu ứng chuyển cảnh");
        if (sb.length() == 0) return "Không có việc gì bắt buộc phải làm.";
        sb.setCharAt(0, Character.toUpperCase(sb.charAt(0)));
        return sb.append('.').toString();
    }
}
