package vn.nhetenh;

import android.content.Context;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.util.ArrayList;
import java.util.List;

/** Nhat ky cac thay doi da ap dung, dung de hoan tac. Luu tai filesDir/actions.json. */
public final class ActionLog {

    public static final class Entry {
        public long time;
        public int kind;
        public String pkg;
        public String label;
        public String prev;
        public boolean undone;
    }

    private ActionLog() { }

    private static File file(Context c) { return new File(c.getFilesDir(), "actions.json"); }

    public static synchronized List<Entry> list(Context c) {
        List<Entry> out = new ArrayList<>();
        File f = file(c);
        if (!f.exists()) return out;
        try (FileInputStream in = new FileInputStream(f)) {
            byte[] b = new byte[(int) f.length()];
            int n = 0;
            while (n < b.length) { int r = in.read(b, n, b.length - n); if (r < 0) break; n += r; }
            JSONArray arr = new JSONArray(new String(b, "UTF-8"));
            for (int i = arr.length() - 1; i >= 0; i--) {
                JSONObject o = arr.getJSONObject(i);
                Entry e = new Entry();
                e.time = o.getLong("t");
                e.kind = o.getInt("k");
                e.pkg = o.getString("p");
                e.label = o.optString("l", e.pkg);
                e.prev = o.optString("v", "");
                e.undone = o.optBoolean("u", false);
                out.add(e);
            }
        } catch (Exception ignored) { }
        return out;
    }

    private static void save(Context c, List<Entry> newestFirst) {
        try {
            JSONArray arr = new JSONArray();
            for (int i = newestFirst.size() - 1; i >= 0; i--) {
                Entry e = newestFirst.get(i);
                JSONObject o = new JSONObject();
                o.put("t", e.time); o.put("k", e.kind); o.put("p", e.pkg);
                o.put("l", e.label); o.put("v", e.prev); o.put("u", e.undone);
                arr.put(o);
            }
            try (FileOutputStream out = new FileOutputStream(file(c))) {
                out.write(arr.toString().getBytes("UTF-8"));
            }
        } catch (Exception ignored) { }
    }

    public static synchronized void add(Context c, Entry e) {
        List<Entry> l = list(c);
        l.add(0, e);
        save(c, l);
    }

    public static synchronized void markUndone(Context c, long time, int kind, String pkg) {
        List<Entry> l = list(c);
        for (Entry e : l) {
            if (e.time == time && e.kind == kind && e.pkg.equals(pkg)) e.undone = true;
        }
        save(c, l);
    }
}
