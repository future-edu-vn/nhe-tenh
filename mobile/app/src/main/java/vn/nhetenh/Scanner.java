package vn.nhetenh;

import android.app.AppOpsManager;
import android.app.usage.UsageStats;
import android.app.usage.UsageStatsManager;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Process;
import android.provider.Settings;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/** Quet may va tao danh sach de xuat. Khong thay doi gi tren may. */
public final class Scanner {

    public interface Done { void onResult(List<Suggestion> list, boolean usageOk); }

    private static final long DAY = 24L * 60 * 60 * 1000;
    /** Ung dung bao mat/mang: thuong can chay nen, khong bao gio chon san. */
    private static final String[] CRITICAL = {
            "vpn", "authenticator", "otp", "2fa", "adguard", "1.1.1.1", "warp", "wireguard", "tailscale",
            "bitwarden", "keepass", "lastpass", "password", "mật khẩu", "bank", "ngân hàng", "wallet", "ví ",
            "proton", "nord", "express", "momo", "zalopay", "vneid"
    };

    private Scanner() { }

    public static boolean hasUsageAccess(Context c) {
        try {
            AppOpsManager a = (AppOpsManager) c.getSystemService(Context.APP_OPS_SERVICE);
            int mode = Build.VERSION.SDK_INT >= 29
                    ? a.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), c.getPackageName())
                    : a.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), c.getPackageName());
            return mode == AppOpsManager.MODE_ALLOWED;
        } catch (Throwable t) {
            return false;
        }
    }

    public static void scanAsync(Context ctx, Done cb) {
        Context app = ctx.getApplicationContext();
        ShellClient.runBackground(() -> {
            boolean usageOk = hasUsageAccess(app);
            List<Suggestion> list = scan(app, usageOk);
            ShellClient.post(() -> cb.onResult(list, usageOk));
        });
    }

    private static boolean critical(String pkg, String label) {
        String h = (pkg + " " + label).toLowerCase(Locale.ROOT);
        for (String k : CRITICAL) if (h.contains(k)) return true;
        return false;
    }

    static List<Suggestion> scan(Context ctx, boolean usageOk) {
        PackageManager pm = ctx.getPackageManager();
        Protected prot = new Protected(ctx);
        Map<String, Rules.Rule> rules = Rules.load(ctx);
        long now = System.currentTimeMillis();

        Map<String, UsageStats> usage = null;
        if (usageOk) {
            try {
                UsageStatsManager usm = (UsageStatsManager) ctx.getSystemService(Context.USAGE_STATS_SERVICE);
                usage = usm.queryAndAggregateUsageStats(now - 90 * DAY, now);
            } catch (Throwable ignored) { }
        }

        List<Suggestion> out = new ArrayList<>();

        float w = animScale(ctx, "window_animation_scale");
        if (w > 0.5f) {
            Suggestion s = new Suggestion();
            s.kind = Suggestion.ANIM;
            s.pkg = "_anim";
            s.label = "Giảm hiệu ứng chuyển cảnh (0.5x)";
            s.group = "Hệ thống";
            s.why = "Mở/đóng ứng dụng nhanh hơn. Hiện đang " + w + "x";
            s.tier = 1;
            s.checked = true;
            out.add(s);
        }

        List<ApplicationInfo> apps = pm.getInstalledApplications(0);
        for (ApplicationInfo ai : apps) {
            String pkg = ai.packageName;
            if (prot.is(pkg)) continue;
            boolean system = (ai.flags & ApplicationInfo.FLAG_SYSTEM) != 0;
            String label = String.valueOf(pm.getApplicationLabel(ai));

            Rules.Rule rule = rules.get(pkg);
            if (rule != null) {
                if (!ai.enabled) continue;
                Suggestion s = new Suggestion();
                s.kind = Suggestion.DISABLE;
                s.pkg = pkg;
                s.label = label;
                s.group = rule.tier == 1 ? "Rác của hãng (nên tắt)" : "Của hãng (cân nhắc)";
                s.why = rule.why;
                s.tier = rule.tier;
                s.checked = rule.tier == 1;
                s.userApp = !system;
                out.add(s);
                continue;
            }

            if (!system && usage != null && pm.getLaunchIntentForPackage(pkg) != null) {
                UsageStats u = usage.get(pkg);
                long last = u == null ? 0 : u.getLastTimeUsed();
                long days = last <= 0 ? 90 : (now - last) / DAY;
                if (days >= 14) {
                    boolean crit = critical(pkg, label);
                    Suggestion s = new Suggestion();
                    s.kind = Suggestion.RESTRICT;
                    s.pkg = pkg;
                    s.label = label;
                    s.group = "Ít dùng (hạn chế chạy nền)";
                    String when = last <= 0 ? "Không thấy dùng trong 90 ngày" : "Lần dùng cuối: " + days + " ngày trước";
                    s.why = crit ? when + ". Ứng dụng bảo mật/mạng, thường cần chạy nền: nên giữ nguyên" : when;
                    s.tier = crit ? 3 : (days >= 30 ? 1 : 2);
                    s.checked = false;   // ung dung cua nguoi dung: khong bao gio chon san
                    s.lastUsed = last;
                    s.userApp = true;
                    out.add(s);
                }
            }
        }

        Collections.sort(out, (a, b) -> {
            int g = groupRank(a.group) - groupRank(b.group);
            if (g != 0) return g;
            if (a.tier != b.tier) return a.tier - b.tier;
            return a.label.compareToIgnoreCase(b.label);
        });
        return out;
    }

    static int groupRank(String g) {
        if (g.startsWith("Hệ thống")) return 0;
        if (g.startsWith("Rác")) return 1;
        if (g.startsWith("Ít dùng")) return 2;
        return 3;
    }

    static float animScale(Context ctx, String key) {
        try {
            String v = Settings.Global.getString(ctx.getContentResolver(), key);
            return v == null ? 1f : Float.parseFloat(v);
        } catch (Throwable t) {
            return 1f;
        }
    }
}
