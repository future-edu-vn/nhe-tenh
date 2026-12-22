package vn.nhetenh;

import android.app.AlertDialog;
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
        LinearLayout c = card("Thiết lập chế độ tự động");
        boolean inst = ShellClient.isShizukuInstalled(), run = inst && ShellClient.isRunning(), perm = run && ShellClient.hasPermission();
        step(c, "Bước 1: Cài Shizuku", inst, !inst);
        step(c, "Bước 2: Khởi động Shizuku", run, inst && !run);
        step(c, "Bước 3: Cho phép Nhẹ Tênh", perm, run && !perm);
        if (!inst) {
            body(c, "Shizuku là ứng dụng miễn phí, không cần root.\n1. Bấm Tải Shizuku, tải bản mới nhất rồi cài.\n2. Nếu máy hỏi 'Cho phép cài từ nguồn này', bấm Cho phép.\n3. Quay lại đây.");
            c.addView(Ui.primary(a, "Tải Shizuku", v -> web("https://shizuku.rikka.app/download/")));
        } else if (!run) {
            if (Build.VERSION.SDK_INT >= 30) {
                body(c, "Không cần cáp, không cần máy tính:\n1. Vào Cài đặt > Giới thiệu điện thoại, bấm 7 lần vào 'Số bản dựng'.\n2. Kết nối Wi-Fi. Trong Tùy chọn nhà phát triển, bật 'Gỡ lỗi không dây'.\n3. Bấm Mở Shizuku, chọn khởi động qua Gỡ lỗi không dây, làm theo màn hình ghép nối.\n4. Khi Shizuku báo đang chạy, quay lại đây.\nKhởi động lại điện thoại thì phải làm lại bước 2 và 3.");
            } else {
                body(c, "Android " + Build.VERSION.RELEASE + " cần máy tính để khởi động Shizuku:\n1. Vào Cài đặt > Giới thiệu điện thoại, bấm 7 lần 'Số bản dựng', rồi bật 'Gỡ lỗi USB'.\n2. Cắm cáp vào máy tính có ADB và chạy lệnh hiện trong ứng dụng Shizuku.\n3. Shizuku báo đang chạy là được.\nKhởi động lại điện thoại thì phải chạy lại lệnh.");
            }
            c.addView(Ui.primary(a, "Mở Shizuku", v -> { if (!ShellClient.openShizukuApp(a)) toast("Không mở được Shizuku"); }));
            c.addView(Ui.button(a, "Mở Tùy chọn nhà phát triển", v -> openDev(a)));
        } else if (!perm) {
            body(c, "Bấm nút dưới, rồi chọn cho phép trong hộp thoại hiện ra.");
            c.addView(Ui.primary(a, "Cho phép", v -> ShellClient.requestPermission()));
        } else {
            ShellClient.bind();
            body(c, "Đang kết nối...");
        }
        c.addView(Ui.button(a, "Thôi, dùng cách có hướng dẫn", v -> a.setMode(Prefs.GUIDED)));
    }

    private void usage() {
        LinearLayout c = card("Tìm app lâu không dùng");
        if (Scanner.hasUsageAccess(a)) { body(c, "Đã bật. Mục Tối ưu sẽ liệt kê app từ 14 ngày chưa mở."); return; }
        body(c, "Cần quyền xem thời gian dùng ứng dụng:\n1. Bấm Mở Cài đặt.\n2. Chọn Nhẹ Tênh trong danh sách.\n3. Bật 'Cho phép truy cập dữ liệu sử dụng'.\nKhông bật cũng được, app chỉ bỏ qua nhóm này.");
        c.addView(Ui.button(a, "Mở Cài đặt", v -> start(new Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))));
    }

    private void look() {
        LinearLayout c = card("Giao diện và chế độ");
        body(c, "Đang dùng giao diện " + Skin.cur.name + ".");
        c.addView(Ui.button(a, "Đổi giao diện", v -> a.open(MainActivity.SKIN)));
        c.addView(Ui.button(a, "Đổi chế độ", v -> a.open(MainActivity.MODE)));
    }

    private void tools() {
        LinearLayout c = card("Công cụ");
        if (!Prefs.autoActive(a)) {
            body(c, "Dọn bộ nhớ đệm: vào từng ứng dụng nặng, chọn Bộ nhớ, bấm Xóa bộ nhớ đệm.");
            c.addView(Ui.button(a, "Mở cài đặt Bộ nhớ", v -> start(new Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS))));
            return;
        }
        c.addView(Ui.button(a, "Ứng dụng nào đang tốn RAM?", v -> ShellClient.exec("dumpsys meminfo", (code, out) -> topRam(out))));
        c.addView(Ui.button(a, "Dừng các ứng dụng chạy nền", v -> {
            int before = Stats.read(a).ramPct;
            ShellClient.exec("am kill-all", (code, out) -> toast("RAM đang dùng: " + before + "% → " + Stats.read(a).ramPct + "%"));
        }));
        c.addView(Ui.button(a, "Dọn bộ nhớ đệm", v -> {
            long before = Stats.read(a).diskFree;
            toast("Đang dọn...");
            ShellClient.exec("pm trim-caches 999999999999", (code, out) ->
                    toast("Đã giải phóng " + Math.max(0, Stats.read(a).diskFree - before) / 1048576 + " MB"));
        }));
    }

    private void about() {
        LinearLayout c = card("Cập nhật và báo lỗi");
        boolean up = Prefs.autoUpdate(a), rep = Prefs.reportConsent(a) == Prefs.YES;
        body(c, "Phiên bản " + BuildConfig.VERSION_NAME + ".\nTự tải bản mới khi có Wi-Fi: " + (up ? "đang bật" : "đang tắt")
                + ".\nTự gửi báo lỗi: " + (rep ? "đang bật" : "đang tắt") + ".");
        c.addView(Ui.button(a, "Kiểm tra bản mới", v -> {
            toast("Đang kiểm tra...");
            Updater.check(a, true, m -> { if (m != null) toast(m); });
        }));
        c.addView(Ui.button(a, (up ? "Tắt" : "Bật") + " tự cập nhật", v -> { Prefs.setAutoUpdate(a, !up); refresh(); }));
        c.addView(Ui.button(a, (rep ? "Tắt" : "Bật") + " tự gửi báo lỗi", v -> {
            if (rep) { Prefs.setReportConsent(a, Prefs.NO); Report.clear(); refresh(); } else a.open(MainActivity.CONSENT);
        }));
        c.addView(Ui.button(a, "Mã nguồn trên GitHub", v -> web("https://github.com/" + Updater.REPO)));
    }

    private void topRam(String out) {
        StringBuilder sb = new StringBuilder();
        boolean in = false;
        int n = 0;
        for (String line : out.split("\n")) {
            if (line.startsWith("Total PSS by process") || line.startsWith("Total RSS by process")) { in = true; sb.setLength(0); n = 0; continue; }
            if (in && line.startsWith("Total ")) in = false;
            if (in && !line.trim().isEmpty() && n++ < 15) sb.append(line.trim()).append('\n');
        }
        new AlertDialog.Builder(a).setTitle("Đang tốn RAM nhất")
                .setMessage(sb.length() == 0 ? "Không đọc được dữ liệu trên máy này." : sb.toString())
                .setPositiveButton("Đóng", null).show();
    }

    private void toast(String s) { Toast.makeText(a, s, Toast.LENGTH_LONG).show(); }
    private void web(String u) { start(new Intent(Intent.ACTION_VIEW, Uri.parse(u))); }

    private void start(Intent i) {
        try { a.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); } catch (Exception e) { toast("Máy không mở được trang này"); }
    }

    static void openDev(Context c) {
        try {
            c.startActivity(new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            try {
                c.startActivity(new Intent(Settings.ACTION_DEVICE_INFO_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                Toast.makeText(c, "Bấm 7 lần vào 'Số bản dựng' để bật Tùy chọn nhà phát triển", Toast.LENGTH_LONG).show();
            } catch (Exception e2) {
                Toast.makeText(c, "Không mở được Cài đặt", Toast.LENGTH_SHORT).show();
            }
        }
    }
}
