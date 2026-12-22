package vn.nhetenh;

import android.content.Context;
import android.content.res.Configuration;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Đa ngôn ngữ. Mỗi ngôn ngữ là một tệp assets/lang/<mã>.txt, mỗi dòng "khóa=nội dung".
 * Thêm ngôn ngữ: thêm một tệp và một dòng trong LANGS. Thiếu câu nào thì dùng tiếng Anh.
 */
final class L {
    /** Mã, tên ngôn ngữ viết bằng chính ngôn ngữ đó. */
    static final String[][] LANGS = {
            {"vi", "Tiếng Việt"}, {"en", "English"}, {"zh", "简体中文"}, {"es", "Español"}, {"hi", "हिन्दी"},
            {"ar", "العربية"}, {"pt", "Português"}, {"fr", "Français"}, {"ru", "Русский"}, {"id", "Bahasa Indonesia"},
            {"ja", "日本語"}, {"ko", "한국어"}, {"de", "Deutsch"}
    };

    private static final Map<String, String> TEXT = new HashMap<>();
    private static String code = "en";

    private L() { }

    static void load(Context c) {
        String want = Prefs.lang(c);
        if (want.isEmpty()) want = android.content.res.Resources.getSystem().getConfiguration().getLocales().get(0).getLanguage();
        if (want.equals("in")) want = "id";   // Android cũ gọi tiếng Indonesia là "in"
        code = "en";
        for (String[] l : LANGS) if (l[0].equals(want)) code = want;
        TEXT.clear();
        read(c, "en");
        if (!code.equals("en")) read(c, code);
    }

    private static void read(Context c, String l) {
        try (BufferedReader r = new BufferedReader(new InputStreamReader(c.getAssets().open("lang/" + l + ".txt"), "UTF-8"))) {
            String s;
            while ((s = r.readLine()) != null) {
                int i = s.indexOf('=');
                if (i > 0) TEXT.put(s.substring(0, i), s.substring(i + 1).replace("\\n", "\n"));
            }
        } catch (Exception e) {
            Report.note("lang-" + l, e);
        }
    }

    static String code() { return code; }
    /** Luôn dùng chữ số 0-9, vì số trong câu cũng viết như vậy. */
    static Locale locale() { return Locale.forLanguageTag(code + "-u-nu-latn"); }

    static String name(String c) {
        for (String[] l : LANGS) if (l[0].equals(c)) return l[1];
        return c;
    }

    static String s(String key, Object... a) {
        String t = TEXT.get(key);
        if (t == null) return key;
        for (int i = 0; i < a.length; i++) t = t.replace("{" + i + "}", String.valueOf(a[i]));
        return t;
    }

    /** Ngữ cảnh đúng ngôn ngữ, để tiếng Ả Rập hiển thị từ phải sang trái. */
    static Context wrap(Context c) {
        Configuration k = new Configuration(c.getResources().getConfiguration());
        k.setLocale(locale());
        k.setLayoutDirection(locale());
        return c.createConfigurationContext(k);
    }
}
