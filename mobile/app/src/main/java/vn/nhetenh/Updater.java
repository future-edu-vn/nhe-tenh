package vn.nhetenh;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.net.ConnectivityManager;
import android.os.Build;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Tự cập nhật từ GitHub Releases. Android tự từ chối APK không cùng khóa ký với bản đang cài,
 * nên bản giả mạo không thể ghi đè được.
 */
final class Updater {
    static final String REPO = "future-edu-vn/nhe-tenh";
    private static final String INFO = "https://raw.githubusercontent.com/" + REPO + "/main/version.json";
    private static final String ALLOWED = "https://github.com/" + REPO + "/releases/download/";
    private static final long EVERY = 12L * 3600 * 1000;
    private static final ExecutorService IO = Executors.newSingleThreadExecutor();

    static final int NONE = 0, AVAILABLE = 1, DOWNLOADING = 2, READY = 3;
    static volatile int state = NONE;
    static volatile String newVersion = "", notes = "";
    private static volatile String url = "", sha = "";

    interface Done { void done(String message); }

    private Updater() { }

    private static File apk(Context c) { return new File(c.getCacheDir(), "ban-moi.apk"); }

    /** Kiểm tra bản mới. manual = người dùng bấm, luôn trả lời. */
    static void check(Context ctx, boolean manual, Done cb) {
        Context c = ctx.getApplicationContext();
        long last = Prefs.sp(c).getLong("lastCheck", 0), now = System.currentTimeMillis();
        boolean due = manual || state == NONE && (now - last > EVERY || now < last);
        IO.execute(() -> {
            String msg = null;
            if (due) {
                try {
                    JSONObject root = new JSONObject(new String(get(INFO), "UTF-8"));
                    Prefs.sp(c).edit().putLong("lastCheck", now).putString("logUrl", root.optString("logUrl", "")).apply();
                    JSONObject m = root.getJSONObject("mobile");
                    if (m.optInt("code") > BuildConfig.VERSION_CODE && m.optString("url").startsWith(ALLOWED)) {
                        url = m.getString("url");
                        sha = m.getString("sha256");
                        newVersion = m.getString("version");
                        notes = m.optString("notes");
                        if (state == NONE) state = AVAILABLE;
                        msg = "Có bản mới " + newVersion;
                    } else {
                        msg = "Bạn đang dùng bản mới nhất";
                    }
                } catch (Exception e) {
                    msg = "Chưa kiểm tra được, hãy thử lại khi có mạng";
                }
            }
            Report.flush(c);
            if (state == AVAILABLE && Prefs.autoUpdate(c) && !metered(c)) download(c);
            String out = manual ? msg : null;
            ShellClient.post(() -> cb.done(out));
        });
    }

    /** Người dùng bấm Cập nhật: tải nếu chưa có, rồi mở cài đặt. */
    static void updateNow(Context ctx, Done cb) {
        Context c = ctx.getApplicationContext();
        IO.execute(() -> {
            if (state == AVAILABLE) download(c);
            boolean ok = state == READY && install(c, true);
            ShellClient.post(() -> cb.done(ok ? null : "Chưa tải được bản mới, hãy thử lại"));
        });
    }

    /** Khi người dùng rời ứng dụng: Android 12+ có thể cài mà không cần hỏi. */
    static void installInBackground(Context ctx) {
        Context c = ctx.getApplicationContext();
        if (Build.VERSION.SDK_INT < 31 || state != READY || !Prefs.autoUpdate(c)) return;
        if (!c.getPackageManager().canRequestPackageInstalls()) return;
        IO.execute(() -> install(c, false));
    }

    private static boolean metered(Context c) {
        ConnectivityManager cm = (ConnectivityManager) c.getSystemService(Context.CONNECTIVITY_SERVICE);
        return cm == null || cm.isActiveNetworkMetered();
    }

    private static HttpURLConnection open(String u) throws Exception {
        HttpURLConnection h = (HttpURLConnection) new URL(u).openConnection();
        h.setConnectTimeout(10000);
        h.setReadTimeout(30000);
        if (h.getResponseCode() != 200) throw new Exception("HTTP " + h.getResponseCode());
        return h;
    }

    private static byte[] get(String u) throws Exception {
        try (InputStream in = open(u).getInputStream()) {
            ByteArrayOutputStream bo = new ByteArrayOutputStream();
            byte[] b = new byte[8192];
            int n;
            while ((n = in.read(b)) > 0 && bo.size() < 262144) bo.write(b, 0, n);
            return bo.toByteArray();
        }
    }

    private static void download(Context c) {
        state = DOWNLOADING;
        File f = apk(c);
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            try (InputStream in = open(url).getInputStream(); OutputStream out = new FileOutputStream(f)) {
                byte[] b = new byte[32768];
                int n;
                while ((n = in.read(b)) > 0) { out.write(b, 0, n); md.update(b, 0, n); }
            }
            StringBuilder hex = new StringBuilder();
            for (byte x : md.digest()) hex.append(String.format("%02x", x));
            if (!hex.toString().equalsIgnoreCase(sha)) throw new Exception("Sai ma kiem tra SHA-256");
            if (!Integrity.officialApk(c, f.getPath())) throw new Exception("Ban moi sai chu ky");
            state = READY;
        } catch (Exception e) {
            f.delete();
            state = AVAILABLE;
            Report.note("update-download", e);
        }
    }

    private static boolean install(Context c, boolean foreground) {
        PackageInstaller pi = c.getPackageManager().getPackageInstaller();
        PackageInstaller.SessionParams sp = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
        sp.setAppPackageName(c.getPackageName());
        if (Build.VERSION.SDK_INT >= 31) sp.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
        File f = apk(c);
        try {
            int id = pi.createSession(sp);
            try (PackageInstaller.Session s = pi.openSession(id)) {
                try (InputStream in = new FileInputStream(f); OutputStream out = s.openWrite("app", 0, f.length())) {
                    byte[] b = new byte[32768];
                    int n;
                    while ((n = in.read(b)) > 0) out.write(b, 0, n);
                    s.fsync(out);
                }
                Intent i = new Intent(c, InstallReceiver.class).putExtra("fg", foreground);
                int fl = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
                s.commit(PendingIntent.getBroadcast(c, id, i, fl).getIntentSender());
            }
            return true;
        } catch (Exception e) {
            Report.note("update-install", e);
            return false;
        }
    }
}
