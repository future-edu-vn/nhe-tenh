package vn.nhetenh;

import android.content.Context;
import android.os.Build;

import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.OutputStream;
import java.io.PrintWriter;
import java.io.StringWriter;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.HashSet;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Ghi lỗi vào máy, chỉ gửi đi khi người dùng đã đồng ý.
 * Không gửi: danh sách ứng dụng, tên người dùng, tài khoản, đường dẫn tệp, vị trí, mã máy.
 */
final class Report {
    private static final int MAX_FILES = 20, MAX_STACK = 6000;
    private static final Pattern PKG = Pattern.compile("\\b[a-zA-Z][a-zA-Z0-9_]*(?:\\.[a-zA-Z0-9_]+){2,}\\b");
    private static final Pattern PATHS = Pattern.compile("/(?:data|storage|sdcard|mnt)/\\S+");
    private static final Pattern MAIL = Pattern.compile("\\S+@\\S+");
    private static final Pattern DIGITS = Pattern.compile("\\d{6,}");
    private static final Set<String> SENT_THIS_RUN = new HashSet<>();
    private static Context app;

    private Report() { }

    static void install(Context c) {
        app = c.getApplicationContext();
        Thread.UncaughtExceptionHandler old = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((t, e) -> {
            try { save("crash", e.getClass().getName(), scrubStack(e)); } catch (Throwable ignored) { }
            if (old != null) old.uncaughtException(t, e);
        });
    }

    /** Lỗi đã được xử lý, ứng dụng không văng (ví dụ lệnh bị máy từ chối). */
    static void note(String where, String detail) {
        try { save("handled", where, scrub(detail)); } catch (Throwable ignored) { }
    }

    static void note(String where, Throwable e) {
        try { save("handled", where, scrubStack(e)); } catch (Throwable ignored) { }
    }

    private static String scrub(String s) {
        if (s == null) return "";
        s = MAIL.matcher(s).replaceAll("<email>");
        s = PATHS.matcher(s).replaceAll("<path>");
        s = DIGITS.matcher(s).replaceAll("<num>");
        Matcher m = PKG.matcher(s);
        StringBuffer sb = new StringBuffer();
        while (m.find()) {
            String g = m.group();
            boolean keep = g.startsWith("android.") || g.startsWith("java.") || g.startsWith("vn.nhetenh") || g.startsWith("rikka.");
            m.appendReplacement(sb, Matcher.quoteReplacement(keep ? g : "<pkg>"));
        }
        m.appendTail(sb);
        return sb.length() > MAX_STACK ? sb.substring(0, MAX_STACK) : sb.toString();
    }

    /** Giữ nguyên các dòng "at ..." của chương trình, làm sạch phần thông điệp. */
    private static String scrubStack(Throwable e) {
        StringWriter w = new StringWriter();
        e.printStackTrace(new PrintWriter(w));
        StringBuilder sb = new StringBuilder();
        for (String l : w.toString().split("\n")) {
            sb.append(l.trim().startsWith("at ") ? l : scrub(l)).append('\n');
            if (sb.length() > MAX_STACK) break;
        }
        return sb.toString();
    }

    private static File dir() {
        File d = new File(app.getFilesDir(), "loi");
        d.mkdirs();
        return d;
    }

    private static synchronized void save(String type, String where, String detail) throws Exception {
        if (app == null || Prefs.reportConsent(app) == Prefs.NO) return;
        StringBuilder key = new StringBuilder(type + "|" + where);
        int n = 0;
        for (String l : detail.split("\n")) {
            if (l.contains("vn.nhetenh") && n++ < 3) key.append('|').append(l.trim().replaceAll(":\\d+\\)", ")"));
        }
        byte[] h = MessageDigest.getInstance("SHA-256").digest(key.toString().getBytes("UTF-8"));
        StringBuilder fp = new StringBuilder();
        for (int i = 0; i < 6; i++) fp.append(String.format("%02x", h[i]));
        if (!SENT_THIS_RUN.add(fp.toString())) return;
        File[] old = dir().listFiles();
        if (old != null && old.length >= MAX_FILES) return;

        JSONObject o = new JSONObject();
        o.put("app", "mobile");
        o.put("version", BuildConfig.VERSION_NAME);
        o.put("os", "Android " + Build.VERSION.RELEASE + " (API " + Build.VERSION.SDK_INT + ")");
        o.put("device", Build.MANUFACTURER + " " + Build.MODEL);
        o.put("type", type);
        o.put("where", where);
        o.put("fingerprint", fp.toString());
        o.put("detail", detail);
        try (FileOutputStream out = new FileOutputStream(new File(dir(), System.currentTimeMillis() + ".json"))) {
            out.write(o.toString().getBytes("UTF-8"));
        }
    }

    static void clear() {
        File[] fs = dir().listFiles();
        if (fs != null) for (File f : fs) f.delete();
    }

    /** Gọi từ luồng nền. */
    static void flush(Context c) {
        String url = Prefs.sp(c).getString("logUrl", "");
        if (Prefs.reportConsent(c) != Prefs.YES || !url.startsWith("https://script.google.com/")) return;
        File[] fs = dir().listFiles();
        if (fs == null) return;
        for (File f : fs) {
            try {
                byte[] b = new byte[(int) f.length()];
                try (FileInputStream in = new FileInputStream(f)) {
                    int n = 0, r;
                    while (n < b.length && (r = in.read(b, n, b.length - n)) > 0) n += r;
                }
                HttpURLConnection h = (HttpURLConnection) new URL(url).openConnection();
                h.setConnectTimeout(10000);
                h.setReadTimeout(15000);
                h.setRequestMethod("POST");
                h.setDoOutput(true);
                h.setRequestProperty("Content-Type", "application/json; charset=utf-8");
                try (OutputStream out = h.getOutputStream()) { out.write(b); }
                int code = h.getResponseCode();
                h.disconnect();
                if (code < 200 || code >= 300) return;
                f.delete();
            } catch (Exception e) {
                return;   // mất mạng: để lần sau
            }
        }
    }
}
