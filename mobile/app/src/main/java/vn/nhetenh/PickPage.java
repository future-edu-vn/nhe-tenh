package vn.nhetenh;

import android.content.Context;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** Các màn lựa chọn: giao diện, chế độ, đồng ý gửi báo lỗi. Mỗi lựa chọn là một ô lớn bấm được. */
public class PickPage extends ScrollView implements Page {

    private final MainActivity a;
    private final int kind;
    private final LinearLayout l;

    public PickPage(MainActivity a, int kind) {
        super(a);
        this.a = a;
        this.kind = kind;
        l = new LinearLayout(a);
        l.setOrientation(LinearLayout.VERTICAL);
        int p = Ui.dp(a, 18);
        l.setPadding(p, p, p, p);
        addView(l);
    }

    @Override
    public void refresh() {
        l.removeAllViews();
        if (kind == MainActivity.SKIN) skins();
        else if (kind == MainActivity.MODE) modes();
        else consent();
    }

    private void head(String t, String s) {
        l.addView(Ui.text(a, t, 26, true, Skin.cur.ink));
        Ui.gap(l, 4);
        l.addView(Ui.text(a, s, 15, false, Skin.cur.muted));
        Ui.gap(l, 4);
    }

    private void skins() {
        head("Chọn giao diện bạn thích", "Đổi lại lúc nào cũng được trong Cài đặt.");
        for (Skin k : Skin.ALL) l.addView(preview(k));
    }

    /** Mỗi ô được vẽ bằng chính màu, bo góc và cỡ chữ của giao diện đó. */
    private LinearLayout preview(Skin k) {
        Context c = a;
        LinearLayout t = new LinearLayout(c);
        t.setOrientation(LinearLayout.VERTICAL);
        int p = Ui.dp(c, 18);
        t.setPadding(p, p, p, p);
        boolean on = Prefs.skin(a) == k.id;
        t.setBackground(Ui.press(Ui.round(c, k.bg, 18, on ? 4 : 2, on ? Skin.cur.primary : k.muted), k.ink));
        TextView n = new TextView(c);
        n.setText(on ? k.name + " (đang dùng)" : k.name);
        n.setTextSize(19 * k.scale);
        n.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);
        n.setTextColor(k.ink);
        t.addView(n);
        TextView d = new TextView(c);
        d.setText(k.desc);
        d.setTextSize(14 * k.scale);
        d.setTextColor(k.muted);
        d.setPadding(0, Ui.dp(c, 4), 0, Ui.dp(c, 12));
        t.addView(d);
        TextView b = new TextView(c);
        b.setText("Chọn giao diện này");
        b.setTextSize(14 * k.scale);
        b.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);
        b.setTextColor(k.onPrimary);
        b.setPadding(Ui.dp(c, 18), Ui.dp(c, 11), Ui.dp(c, 18), Ui.dp(c, 11));
        b.setBackground(Ui.round(c, k.primary, Math.min(k.radius, 22)));
        t.addView(b, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        t.setFocusable(true);
        t.setContentDescription("Chọn giao diện " + k.name + ". " + k.desc);
        t.setOnClickListener(v -> a.setSkin(k.id));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, Ui.dp(c, 14), 0, 0);
        t.setLayoutParams(lp);
        return t;
    }

    private void modes() {
        Skin k = Skin.cur;
        head("Bạn muốn làm theo cách nào?", "Chưa rõ thì chọn Có hướng dẫn. Đổi lại lúc nào cũng được.");
        l.addView(Ui.tile(a, "Có hướng dẫn", "App mở đúng trang cài đặt và chỉ chỗ bấm, bạn tự bấm từng mục. Không cài thêm gì, dùng được ngay.",
                k.primary, k.onPrimary, 0, v -> a.setMode(Prefs.GUIDED)));
        l.addView(Ui.tile(a, "Tự động", "Bấm một lần, app xử lý cả danh sách và hoàn tác được. Cần cài Shizuku trước, app sẽ chỉ từng bước. Hợp với người rành máy.",
                k.dark ? k.card : k.bg, k.ink, 2, v -> a.setMode(Prefs.AUTO)));
    }

    private void consent() {
        Skin k = Skin.cur;
        head("Tự động gửi báo lỗi?", "Khi ứng dụng gặp lỗi, thông tin lỗi được gửi về nhóm phát triển để sửa.");
        LinearLayout c = Ui.card(a);
        c.addView(Ui.text(a, "Có gửi: nội dung lỗi, đời máy, phiên bản Android và phiên bản ứng dụng.", 15, false, k.ink));
        Ui.gap(c, 8);
        c.addView(Ui.text(a, "Không gửi: danh sách ứng dụng, tài khoản, số điện thoại, ảnh, vị trí.", 15, false, k.ink));
        ((LinearLayout.LayoutParams) c.getLayoutParams()).setMargins(0, Ui.dp(a, 14), 0, Ui.dp(a, 8));
        l.addView(c);
        l.addView(Ui.primary(a, "Đồng ý, gửi tự động", v -> a.setConsent(Prefs.YES)));
        l.addView(Ui.button(a, "Không gửi", v -> a.setConsent(Prefs.NO)));
    }
}
