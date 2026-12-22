package vn.nhetenh;

import android.graphics.Color;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** Trang chủ: cùng dữ liệu và hành động, 5 cách trình bày. */
public class HomePage extends ScrollView implements Page {

    private final MainActivity a;
    private final LinearLayout root;
    private Stats st;
    private boolean scanning;

    public HomePage(MainActivity a) {
        super(a);
        this.a = a;
        setFillViewport(true);
        root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        addView(root);
    }

    @Override
    public void refresh() {
        draw();
        if (scanning) return;
        scanning = true;
        Scanner.scanAsync(a, (list, usageOk) -> {
            scanning = false;
            Stats.fromScan(list);
            draw();
        });
    }

    void draw() {
        st = Stats.read(a);
        root.removeAllViews();
        switch (Skin.cur.id) {
            case Skin.CHU_TO: chuTo(); break;
            case Skin.DONG_HO: dongHo(); break;
            case Skin.TRO_CHUYEN: troChuyen(); break;
            case Skin.KHOI_MAU: khoiMau(); break;
            default: phieuKham();
        }
        TextView by = Ui.text(a, "Nhẹ Tênh · Nhà phát triển: Đặng Ngọc Sơn · Giới thiệu", 13, false, Skin.cur.muted);
        by.setGravity(Gravity.CENTER);
        by.setPadding(Ui.dp(a, 14), Ui.dp(a, 16), Ui.dp(a, 14), Ui.dp(a, 16));
        by.setOnClickListener(go(MainActivity.ABOUT));
        root.addView(by);
    }

    // ---------- Phần dùng chung ----------
    private String modeName() {
        return Prefs.mode(a) == Prefs.AUTO ? (ShellClient.isReady() ? "Tự động" : "Tự động (chưa xong)") : "Hướng dẫn";
    }

    private View.OnClickListener go(int screen) { return v -> a.open(screen); }

    /** Tên app chiếm phần còn lại và tự rút gọn, nút không bao giờ đẩy tên ra ngoài. */
    private void header(String button, int screen) {
        LinearLayout h = Ui.row(a);
        h.setPadding(Ui.dp(a, 18), Ui.dp(a, 14), Ui.dp(a, 14), Ui.dp(a, 4));
        TextView t = Ui.text(a, "Nhẹ Tênh", 20, true, Skin.cur.ink);
        t.setMaxLines(1);
        t.setEllipsize(android.text.TextUtils.TruncateAt.END);
        h.addView(t, Ui.weight(1f));
        Button b = Ui.button(a, button, go(screen));
        b.setMaxLines(1);
        h.addView(b, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        root.addView(h);
        if (!Integrity.official(a)) {
            LinearLayout w = Ui.card(a);
            w.addView(Ui.text(a, "Bản này không mang chữ ký của nhà phát triển", 15, true, Skin.cur.bad));
            w.addView(Ui.button(a, "Xem cách lấy bản chính thức", go(MainActivity.ABOUT)));
            root.addView(w);
        }
        updateCard();
    }

    private void updateCard() {
        if (Updater.state == Updater.NONE) return;
        LinearLayout c = Ui.card(a);
        boolean dl = Updater.state == Updater.DOWNLOADING;
        c.addView(Ui.text(a, (dl ? "Đang tải bản " : "Có bản mới ") + Updater.newVersion, 16, true, Skin.cur.ink));
        if (!Updater.notes.isEmpty()) c.addView(Ui.text(a, Updater.notes, 14, false, Skin.cur.muted));
        if (!dl) c.addView(Ui.button(a, "Cập nhật ngay", v -> a.updateNow()));
        root.addView(c);
    }

    private LinearLayout pad() {
        LinearLayout l = new LinearLayout(a);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setPadding(Ui.dp(a, 18), 0, Ui.dp(a, 18), 0);
        root.addView(l);
        return l;
    }

    private void spring() { root.addView(new View(a), new LinearLayout.LayoutParams(1, 0, 1f)); }

    private String unusedText() {
        if (!Scanner.hasUsageAccess(a)) return "Bấm để bật tính năng này";
        return Stats.unused < 0 ? "Đang đếm..." : Stats.unused + " app từ 14 ngày chưa mở";
    }

    // ---------- 1. Phiếu khám ----------
    private void phieuKham() {
        Skin k = Skin.cur;
        header("Chế độ: " + modeName(), MainActivity.MODE);
        LinearLayout c = Ui.card(a);
        c.addView(Ui.text(a, "Kết quả khám · " + st.model, 13, false, k.muted));
        c.addView(Ui.text(a, st.verdict(), 24, true, k.ink));
        Ui.gap(c, 10);
        result(c, "Bộ nhớ RAM", (st.ramHigh() ? "Gần đầy, " : "Ổn, ") + st.ramPct + "%", st.ramHigh() ? k.bad : k.ok);
        result(c, "Chỗ lưu trữ", "Còn " + st.freeText(), st.diskLow() ? k.bad : k.ok);
        result(c, "Pin và nhiệt độ", st.battery + "%, " + st.tempText(), st.temp >= 42 ? k.bad : k.ok);
        root.addView(c);

        LinearLayout d = Ui.card(a);
        d.addView(Ui.text(a, "Đơn đề xuất", 17, true, k.ink));
        Ui.gap(d, 6);
        int n = 1;
        if (!Stats.scanned()) d.addView(Ui.text(a, Stats.taskText(), 15, false, k.muted));
        if (Stats.junk > 0) item(d, String.valueOf(n++), "Tắt " + Stats.junk + " ứng dụng rác của hãng");
        if (Stats.anim) item(d, String.valueOf(n++), "Giảm hiệu ứng để mở app nhanh hơn");
        if (Stats.scanned() && n == 1) d.addView(Ui.text(a, Stats.taskText(), 15, false, k.muted));
        if (Scanner.hasUsageAccess(a)) item(d, "+", "App lâu không dùng: " + unusedText());
        else d.addView(Ui.button(a, "Bật tìm app lâu không dùng", go(MainActivity.SETTINGS)));
        d.addView(Ui.primary(a, "Xem và xử lý", go(MainActivity.OPT)));
        root.addView(d);
    }

    private void result(LinearLayout p, String l, String v, int color) {
        Ui.line(p);
        LinearLayout r = Ui.row(a);
        r.setPadding(0, Ui.dp(a, 10), 0, Ui.dp(a, 10));
        r.addView(Ui.text(a, l, 15, false, Skin.cur.ink), Ui.weight(1f));
        r.addView(Ui.text(a, v, 15, true, color));
        p.addView(r);
    }

    private void item(LinearLayout p, String mark, String t) {
        LinearLayout r = Ui.row(a);
        r.setGravity(Gravity.TOP);
        r.setPadding(0, Ui.dp(a, 6), 0, Ui.dp(a, 6));
        r.addView(Ui.text(a, mark, 15, true, Skin.cur.primary), new LinearLayout.LayoutParams(Ui.dp(a, 28), ViewGroup.LayoutParams.WRAP_CONTENT));
        r.addView(Ui.text(a, t, 15, false, Skin.cur.ink), Ui.weight(1f));
        p.addView(r);
    }

    // ---------- 2. Chữ to ----------
    private void chuTo() {
        Skin k = Skin.cur;
        header("Cài đặt", MainActivity.SETTINGS);
        LinearLayout l = pad();
        Ui.gap(l, 12);
        l.addView(Ui.text(a, st.verdict(), 29, true, k.ink));
        Ui.gap(l, 8);
        l.addView(Ui.text(a, "RAM dùng " + st.ramPct + "%. Còn trống " + st.freeText() + ".", 17, false, k.ink));
        Ui.gap(l, 12);
        l.addView(Ui.btn(a, "Làm máy nhẹ hơn", Ui.round(a, k.primary, k.radius), k.onPrimary, 21, 104, go(MainActivity.OPT)));
        l.addView(Ui.btn(a, "Bật lại như cũ", Ui.round(a, k.card, k.radius, 3, k.ink), k.ink, 17, 72, go(MainActivity.UNDO)));
        Ui.gap(l, 18);
        spring();
        LinearLayout m = Ui.row(a);
        m.setPadding(Ui.dp(a, 18), Ui.dp(a, 12), Ui.dp(a, 12), Ui.dp(a, 12));
        m.setBackground(Ui.round(a, k.soft, k.radius));
        m.addView(Ui.text(a, "Đang dùng: " + modeName(), 14, true, k.ink), Ui.weight(1f));
        Button b = Ui.btn(a, "Đổi", Ui.round(a, k.ink, 14), Color.WHITE, 15, 52, go(MainActivity.MODE));
        m.addView(b, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(Ui.dp(a, 18), 0, Ui.dp(a, 18), 0);
        root.addView(m, lp);
    }

    // ---------- 3. Đồng hồ xe ----------
    private void dongHo() {
        Skin k = Skin.cur;
        header(modeName(), MainActivity.MODE);
        Ui.gap(root, 10);
        root.addView(new GaugeView(a, st.ramPct));
        TextView v = Ui.text(a, st.ramHigh() ? "Máy đang nặng tải" : "Máy chạy bình thường", 16, true, st.ramHigh() ? k.warn : k.ok);
        v.setGravity(Gravity.CENTER);
        root.addView(v);
        LinearLayout r = Ui.row(a);
        r.setPadding(Ui.dp(a, 14), Ui.dp(a, 16), Ui.dp(a, 14), Ui.dp(a, 4));
        r.addView(dial(st.freeText(), "còn trống"), Ui.weight(1f));
        r.addView(dial(st.tempText(), "nhiệt độ pin"), Ui.weight(1f));
        r.addView(dial(st.battery + "%", "pin"), Ui.weight(1f));
        root.addView(r);
        LinearLayout l = pad();
        Ui.gap(l, 10);
        l.addView(Ui.text(a, Stats.taskText(), 16, false, k.ink));
        l.addView(Ui.primary(a, "Giảm tải ngay", go(MainActivity.OPT)));
    }

    private LinearLayout dial(String v, String l) {
        LinearLayout c = new LinearLayout(a);
        c.setOrientation(LinearLayout.VERTICAL);
        TextView x = Ui.text(a, v, 19, true, Skin.cur.ink), y = Ui.text(a, l, 13, false, Skin.cur.muted);
        x.setGravity(Gravity.CENTER);
        y.setGravity(Gravity.CENTER);
        c.addView(x);
        c.addView(y);
        return c;
    }

    // ---------- 4. Trò chuyện ----------
    private void troChuyen() {
        header("Cài đặt", MainActivity.SETTINGS);
        Ui.gap(root, 6);
        bubble("Chào bạn! Mình vừa xem qua máy " + st.model + ".");
        bubble("RAM đang dùng " + st.ramPct + "%" + (st.ramHigh() ? ", hơi nhiều" : ", vẫn ổn") + ". Chỗ trống còn " + st.freeText() + ".");
        if (!Stats.scanned()) bubble("Chờ mình xem các ứng dụng một chút...");
        else if (Stats.tasks() > 0) bubble(Stats.taskText() + (Prefs.autoActive(a) ? " Mình làm luôn nhé?" : " Mình chỉ từng bước nhé?"));
        else bubble("Máy gọn rồi, chưa có việc gì phải làm.");
        Ui.gap(root, 16);
        spring();
        LinearLayout l = pad();
        if (!Stats.scanned() || Stats.tasks() > 0) l.addView(Ui.primary(a, "Ừ, xem và bắt đầu", go(MainActivity.OPT)));
        l.addView(Ui.button(a, "App nào lâu rồi không dùng?", v -> a.open(Scanner.hasUsageAccess(a) ? MainActivity.OPT : MainActivity.SETTINGS)));
        l.addView(Ui.button(a, "Đổi cách làm (đang: " + modeName() + ")", go(MainActivity.MODE)));
        l.addView(Ui.button(a, "Hoàn tác việc đã làm", go(MainActivity.UNDO)));
    }

    private void bubble(String s) {
        TextView t = Ui.text(a, s, 16, false, Skin.cur.ink);
        t.setPadding(Ui.dp(a, 18), Ui.dp(a, 13), Ui.dp(a, 18), Ui.dp(a, 13));
        t.setBackground(Ui.round(a, Skin.cur.card, 20));
        t.setMaxWidth(Ui.dp(a, 310));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(Ui.dp(a, 16), Ui.dp(a, 10), Ui.dp(a, 40), 0);
        root.addView(t, lp);
    }

    // ---------- 5. Khối màu ----------
    private void khoiMau() {
        int ink = Skin.cur.ink;
        header("Cài đặt", MainActivity.SETTINGS);
        LinearLayout l = pad();
        int n = Stats.tasks();
        l.addView(Ui.tile(a, n > 0 ? "Làm nhẹ máy: " + n + " việc" : "Xem máy có gì cần dọn", Stats.taskText(), Color.parseColor("#FF7A59"), ink, 0, go(MainActivity.OPT)));
        LinearLayout r = Ui.row(a);
        LinearLayout.LayoutParams l1 = Ui.weight(1f), l2 = Ui.weight(1f);
        l1.setMargins(0, 0, Ui.dp(a, 6), 0);
        l2.setMargins(Ui.dp(a, 6), 0, 0, 0);
        r.addView(block("RAM đang dùng", st.ramPct + "%", "#FFD166"), l1);
        r.addView(block("Còn trống", st.freeText(), "#9BE3C4"), l2);
        Ui.gap(l, 14);
        l.addView(r);
        l.addView(Ui.tile(a, "App lâu không dùng", unusedText(), Skin.cur.soft, ink, 0,
                v -> a.open(Scanner.hasUsageAccess(a) ? MainActivity.OPT : MainActivity.SETTINGS)));
        Ui.gap(l, 6);
        l.addView(Ui.button(a, "Đổi chế độ (đang: " + modeName() + ")", go(MainActivity.MODE)));
        l.addView(Ui.button(a, "Hoàn tác việc đã làm", go(MainActivity.UNDO)));
    }

    private LinearLayout block(String l, String v, String bg) {
        LinearLayout c = new LinearLayout(a);
        c.setOrientation(LinearLayout.VERTICAL);
        int p = Ui.dp(a, 18);
        c.setPadding(p, p, p, p);
        c.setBackground(Ui.round(a, Color.parseColor(bg), Skin.cur.radius));
        c.addView(Ui.text(a, l, 14, true, Skin.cur.ink));
        TextView t = Ui.text(a, v, 26, true, Skin.cur.ink);
        t.setMaxLines(1);
        c.addView(t);
        return c;
    }
}
