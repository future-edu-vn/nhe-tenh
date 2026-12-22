package vn.nhetenh;

import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.graphics.drawable.Drawable;
import android.net.Uri;
import android.provider.Settings;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** App tốn RAM: biểu tượng, tên, dung lượng. Các tiến trình của cùng một app được cộng lại. */
public class RamPage extends ScrollView implements Page {

    private static final Pattern ROW = Pattern.compile("^\\s*([\\d,.]+)K: (\\S+) \\(pid.*");
    private static final int MAX = 15;

    private static final class Item { String pkg, name; Drawable icon; long kb; }

    private final MainActivity a;
    private final LinearLayout root;
    private boolean running;
    private long last;

    public RamPage(MainActivity a) {
        super(a);
        this.a = a;
        root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        addView(root);
    }

    @Override
    public void refresh() {
        // Vừa đo xong mà quay lại từ trang khác thì không đo lại
        if (System.currentTimeMillis() - last < 30000) return;
        load();
    }

    private void load() {
        if (running) return;
        if (!ShellClient.isReady()) { empty(L.s("need_shizuku")); return; }
        running = true;
        Busy b = Busy.show(a, L.s("p_ram"));
        ShellClient.runBackground(() -> {
            List<Item> list = new ArrayList<>();
            try { list = parse(a, ShellClient.execSync("dumpsys meminfo").out); }
            catch (Exception e) { Report.note("ram-parse", e); }
            List<Item> r = list;
            ShellClient.post(() -> b.close(() -> { running = false; last = System.currentTimeMillis(); draw(r); }));
        });
    }

    private static List<Item> parse(Context c, String out) {
        Map<String, Long> sum = new HashMap<>();
        boolean in = false;
        for (String line : out.split("\n")) {
            String t = line.trim();
            // Máy mới có thêm khối RSS đứng trước; khối PSS đúng hơn nên khối sau ghi đè
            if (t.startsWith("Total PSS by process") || t.startsWith("Total RSS by process")) { in = true; sum.clear(); continue; }
            if (in && t.startsWith("Total ")) in = false;
            Matcher m = in ? ROW.matcher(line) : null;
            if (m == null || !m.matches()) continue;
            String p = m.group(2);
            int i = p.indexOf(':');
            if (i > 0) p = p.substring(0, i);
            long kb = Long.parseLong(m.group(1).replaceAll("[,.]", ""));
            Long old = sum.get(p);
            sum.put(p, (old == null ? 0 : old) + kb);
        }
        PackageManager pm = c.getPackageManager();
        List<Item> list = new ArrayList<>();
        Item sys = new Item();
        sys.name = L.s("ram_sys");
        for (Map.Entry<String, Long> e : sum.entrySet()) {
            ApplicationInfo ai = null;
            try { if (pm.getLaunchIntentForPackage(e.getKey()) != null) ai = pm.getApplicationInfo(e.getKey(), 0); }
            catch (Exception ignored) { }
            if (ai == null) { sys.kb += e.getValue(); continue; }   // dịch vụ nền của Android: gộp một dòng
            Item it = new Item();
            it.pkg = e.getKey();
            it.name = String.valueOf(pm.getApplicationLabel(ai));
            it.icon = pm.getApplicationIcon(ai);
            it.kb = e.getValue();
            list.add(it);
        }
        Collections.sort(list, (x, y) -> Long.compare(y.kb, x.kb));
        if (list.size() > MAX) list = new ArrayList<>(list.subList(0, MAX));
        if (sys.kb > 0) { sys.icon = pm.getDefaultActivityIcon(); list.add(sys); }
        return list;
    }

    private void empty(String s) {
        root.removeAllViews();
        LinearLayout c = Ui.card(a);
        c.addView(Ui.text(a, s, 15, false, Skin.cur.muted));
        root.addView(c);
    }

    private static String size(long kb) {
        return kb >= 1048576 ? String.format(L.locale(), "%.1f GB", kb / 1048576.0) : String.format(L.locale(), "%d MB", kb / 1024);
    }

    private void draw(List<Item> list) {
        if (list.isEmpty()) { empty(L.s("ram_none")); return; }
        Skin k = Skin.cur;
        root.removeAllViews();
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        ((ActivityManager) a.getSystemService(Context.ACTIVITY_SERVICE)).getMemoryInfo(mi);
        int pct = (int) (100 - mi.availMem * 100 / Math.max(1, mi.totalMem));
        LinearLayout h = Ui.card(a);
        h.addView(Ui.text(a, pct + "%", 30, true, k.ink));
        h.addView(Ui.text(a, L.s("ram_sum", size((mi.totalMem - mi.availMem) / 1024), size(mi.totalMem / 1024)), 15, false, k.muted));
        h.addView(Ui.bar(a, pct, pct >= 80 ? k.bad : k.ok));
        root.addView(h);

        LinearLayout c = Ui.card(a);
        long max = 1;
        for (Item i : list) if (i.pkg != null) max = Math.max(max, i.kb);
        boolean first = true;
        for (Item i : list) {
            if (!first) Ui.line(c);
            first = false;
            c.addView(row(i, max));
        }
        root.addView(c);
        TextView t = Ui.text(a, L.s("ram_tap"), 13, false, k.muted);
        t.setPadding(Ui.dp(a, 18), Ui.dp(a, 10), Ui.dp(a, 18), Ui.dp(a, 4));
        root.addView(t);
        LinearLayout f = new LinearLayout(a);
        f.setPadding(Ui.dp(a, 14), 0, Ui.dp(a, 14), Ui.dp(a, 18));
        f.addView(Ui.button(a, L.s("t_stop"), v -> SettingsPage.stopBackground(a, this::load)));
        root.addView(f);
        scrollTo(0, 0);
    }

    private View row(Item i, long max) {
        Skin k = Skin.cur;
        LinearLayout r = Ui.row(a);
        r.setPadding(0, Ui.dp(a, 10), 0, Ui.dp(a, 6));
        ImageView im = new ImageView(a);
        im.setImageDrawable(i.icon);
        r.addView(im, new LinearLayout.LayoutParams(Ui.dp(a, 44), Ui.dp(a, 44)));
        LinearLayout col = new LinearLayout(a);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPaddingRelative(Ui.dp(a, 14), 0, 0, 0);
        LinearLayout top = Ui.row(a);
        TextView n = Ui.text(a, i.name, 15, true, k.ink);
        n.setMaxLines(1);
        n.setEllipsize(android.text.TextUtils.TruncateAt.END);
        top.addView(n, Ui.weight(1f));
        TextView v = Ui.text(a, size(i.kb), 15, true, i.pkg == null ? k.muted : k.ink);
        v.setPaddingRelative(Ui.dp(a, 10), 0, 0, 0);
        top.addView(v);
        col.addView(top);
        if (i.pkg != null) col.addView(Ui.bar(a, (int) (i.kb * 100 / max), k.primary));
        r.addView(col, Ui.weight(1f));
        if (i.pkg != null) {
            r.setBackground(Ui.press(Ui.round(a, k.card, 10), k.ink));
            r.setContentDescription(i.name + ", " + size(i.kb));
            r.setOnClickListener(x -> {
                try { a.startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:" + i.pkg)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); }
                catch (Exception ignored) { }
            });
        }
        r.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return r;
    }
}
