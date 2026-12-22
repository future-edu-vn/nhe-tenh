package vn.nhetenh;

import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

/** Cài đặt: thiết lập Shizuku, quyền, giao diện, công cụ, cập nhật, báo lỗi. */
public class SettingsPage extends ScrollView implements Page {

    private final MainActivity a;
    private final LinearLayout root;

    public SettingsPage(MainActivity a) {
        super(a);
        this.a = a;
        root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        addView(root);
    }

    @Override
    public void refresh() {
        root.removeAllViews();
        if (Prefs.mode(a) == Prefs.AUTO && !ShellClient.isReady()) setup();
        usage();
        look();
        tools();
        about();
        Ui.gap(root, 18);
    }

    private LinearLayout card(String title) {
        LinearLayout c = Ui.card(a);
        c.addView(Ui.text(a, title, 17, true, Skin.cur.ink));
        root.addView(c);
        return c;
    }

    private void body(LinearLayout c, String s) {
        TextView t = Ui.text(a, s, 14, false, Skin.cur.muted);
        t.setPadding(0, Ui.dp(a, 4), 0, 0);
        c.addView(t);
    }

    private void step(LinearLayout c, String t, boolean done, boolean now) {
        c.addView(Ui.text(a, (done ? "✓ " : now ? "→ " : "○ ") + t, 15, now, done ? Skin.cur.ok : now ? Skin.cur.primary : Skin.cur.muted));
    }

    private void setup() {
        LinearLayout c = card(L.s("setup"));
        boolean inst = ShellClient.isShizukuInstalled(), run = inst && ShellClient.isRunning(), perm = run && ShellClient.hasPermission();
        step(c, L.s("s1"), inst, !inst);
        step(c, L.s("s2"), run, inst && !run);
        step(c, L.s("s3"), perm, run && !perm);
        if (!inst) {
            body(c, L.s("s1_d"));
            c.addView(Ui.primary(a, L.s("get_shizuku"), v -> web("https://shizuku.rikka.app/download/")));
        } else if (!run) {
            body(c, L.s(Build.VERSION.SDK_INT >= 30 ? "s2_wifi" : "s2_usb"));
            c.addView(Ui.primary(a, L.s("open_shizuku"), v -> { if (!ShellClient.openShizukuApp(a)) toast(L.s("cant_open")); }));
            c.addView(Ui.button(a, L.s("open_dev"), v -> openDev(a)));
        } else if (!perm) {
            body(c, L.s("s3_d"));
            c.addView(Ui.primary(a, L.s("allow"), v -> ShellClient.requestPermission()));
        } else {
            ShellClient.bind();
            body(c, L.s("connecting"));
        }
        c.addView(Ui.button(a, L.s("use_guided"), v -> a.setMode(Prefs.GUIDED)));
    }

    private void usage() {
        LinearLayout c = card(L.s("usage_find"));
        if (Scanner.hasUsageAccess(a)) { body(c, L.s("usage_on")); return; }
        body(c, L.s("usage_d"));
        c.addView(Ui.button(a, L.s("open_set"), v -> start(new Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))));
    }

    private void look() {
        LinearLayout c = card(L.s("look"));
        c.addView(Ui.button(a, L.s("look") + ": " + Skin.cur.name(), v -> a.open(MainActivity.SKIN)));
        c.addView(Ui.button(a, L.s("mode_now", L.s(Prefs.mode(a) == Prefs.AUTO ? "mode_auto" : "mode_guided")), v -> a.open(MainActivity.MODE)));
        c.addView(Ui.button(a, L.s("language") + ": " + L.name(L.code()), v -> a.open(MainActivity.LANG)));
    }

    private void tools() {
        LinearLayout c = card(L.s("tools"));
        if (!Prefs.autoActive(a)) {
            body(c, L.s("cache_manual"));
            c.addView(Ui.button(a, L.s("open_set"), v -> start(new Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS))));
            return;
        }
        c.addView(Ui.button(a, L.s("t_ram"), v -> a.open(MainActivity.RAM)));
        c.addView(Ui.button(a, L.s("t_stop"), v -> stopBackground(a, null)));
        c.addView(Ui.button(a, L.s("t_cache"), v -> {
            Busy b = Busy.show(a, L.s("p_cache"));
            long before = Stats.read(a).diskFree;
            ShellClient.exec("pm trim-caches 999999999999", (code, out) -> {
                long mb = Math.max(0, Stats.read(a).diskFree - before) / 1048576;
                b.done(mb > 0 ? L.s("r_cache", mb + " MB") : L.s("r_clean"), "");
            });
        }));
    }

    /** then: việc làm sau khi dừng xong, null = hiện kết quả. */
    static void stopBackground(MainActivity a, Runnable then) {
        Busy b = Busy.show(a, L.s("p_stop"));
        int before = Stats.read(a).ramPct;
        ShellClient.exec("am kill-all", (code, out) -> a.getWindow().getDecorView().postDelayed(() -> {
            if (then != null) b.close(then);
            else b.done(L.s("r_ram", before, Stats.read(a).ramPct), "");
        }, 1200));   // chờ Android thu hồi bộ nhớ rồi mới đo
    }

    private void about() {
        LinearLayout c = card(L.s("updates"));
        boolean up = Prefs.autoUpdate(a), rep = Prefs.reportConsent(a) == Prefs.YES;
        body(c, L.s("version", BuildConfig.VERSION_NAME));
        c.addView(Ui.button(a, L.s("upd_check"), v -> {
            Busy b = Busy.show(a, L.s("upd_checking"));
            Updater.check(a, true, m -> b.done(m == null ? L.s("upd_offline") : m, ""));
        }));
        c.addView(Ui.button(a, L.s("auto_upd", L.s(up ? "on" : "off")), v -> { Prefs.setAutoUpdate(a, !up); refresh(); }));
        c.addView(Ui.button(a, L.s("auto_rep", L.s(rep ? "on" : "off")), v -> {
            if (rep) { Prefs.setReportConsent(a, Prefs.NO); Report.clear(); refresh(); } else a.open(MainActivity.CONSENT);
        }));
        c.addView(Ui.button(a, L.s("about"), v -> a.open(MainActivity.ABOUT)));
    }

    private void toast(String s) { Toast.makeText(a, s, Toast.LENGTH_LONG).show(); }
    private void web(String u) { start(new Intent(Intent.ACTION_VIEW, Uri.parse(u))); }

    private void start(Intent i) {
        try { a.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); } catch (Exception e) { toast(L.s("cant_open")); }
    }

    static void openDev(Context c) {
        try {
            c.startActivity(new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            try {
                c.startActivity(new Intent(Settings.ACTION_DEVICE_INFO_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                Toast.makeText(c, L.s("dev_tap"), Toast.LENGTH_LONG).show();
            } catch (Exception e2) {
                Toast.makeText(c, L.s("cant_open"), Toast.LENGTH_SHORT).show();
            }
        }
    }
}
