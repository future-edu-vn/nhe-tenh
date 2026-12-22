package vn.nhetenh;

import android.content.Context;
import android.os.Build;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/** Danh sach rac da biet theo hang, doc tu assets/rules.json (co the mo rong). */
public final class Rules {

    public static final class Rule {
        public String pkg;
        public int tier;
        public String why;
    }

    private Rules() { }

    public static Map<String, Rule> load(Context ctx) {
        Map<String, Rule> map = new HashMap<>();
        String brand = (Build.MANUFACTURER + " " + Build.BRAND).toLowerCase(Locale.ROOT);
        try (InputStream in = ctx.getAssets().open("rules.json")) {
            ByteArrayOutputStream bo = new ByteArrayOutputStream();
            byte[] buf = new byte[4096];
            int n;
            while ((n = in.read(buf)) > 0) bo.write(buf, 0, n);
            JSONArray arr = new JSONObject(bo.toString("UTF-8")).getJSONArray("rules");
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                JSONArray brands = o.getJSONArray("brands");
                boolean match = false;
                for (int j = 0; j < brands.length(); j++) {
                    String b = brands.getString(j).toLowerCase(Locale.ROOT);
                    if (b.equals("*") || brand.contains(b)) { match = true; break; }
                }
                if (!match) continue;
                Rule r = new Rule();
                r.pkg = o.getString("pkg");
                r.tier = o.optInt("tier", 2);
                r.why = L.s(o.optString("cat", "c_pre"));
                map.put(r.pkg, r);
            }
        } catch (Exception ignored) {
        }
        return map;
    }
}
