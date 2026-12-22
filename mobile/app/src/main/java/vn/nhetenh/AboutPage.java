package vn.nhetenh;

import android.content.Intent;
import android.net.Uri;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

/** Giới thiệu: ai làm, bản này có chính thức không, ứng dụng dùng quyền gì và để làm gì. */
public class AboutPage extends ScrollView implements Page {

    static final String HOME = "https://github.com/" + Updater.REPO;
    private final MainActivity a;
    private final LinearLayout root;

    public AboutPage(MainActivity a) {
        super(a);
        this.a = a;
        root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        addView(root);
    }

    @Override
    public void refresh() {
        root.removeAllViews();
        boolean ok = Integrity.official(a);

        LinearLayout c = Ui.card(a);
        LinearLayout r = Ui.row(a);
        ImageView logo = new ImageView(a);
        logo.setImageResource(R.mipmap.ic_launcher);
        r.addView(logo, new LinearLayout.LayoutParams(Ui.dp(a, 64), Ui.dp(a, 64)));
        LinearLayout t = new LinearLayout(a);
        t.setOrientation(LinearLayout.VERTICAL);
        t.setPaddingRelative(Ui.dp(a, 14), 0, 0, 0);
        t.addView(Ui.text(a, "Nhẹ Tênh Mobile", 20, true, Skin.cur.ink));
        t.addView(Ui.text(a, L.s("version", BuildConfig.VERSION_NAME), 14, false, Skin.cur.muted));
        r.addView(t, Ui.weight(1f));
        c.addView(r);
        TextView s = Ui.text(a, ok ? "✓ " + L.s("official") : L.s("unofficial") + ". " + L.s("unofficial_fix"), 15, true, ok ? Skin.cur.ok : Skin.cur.bad);
        s.setPadding(0, Ui.dp(a, 12), 0, 0);
        c.addView(s);
        body(c, L.s("source_d", "github.com/" + Updater.REPO));
        root.addView(c);

        c = card(L.s("dev"));
        body(c, "Đặng Ngọc Sơn · sondn3105@gmail.com");
        body(c, L.s("dev_d"));
        c.addView(Ui.button(a, L.s("mail"), v -> web("mailto:sondn3105@gmail.com?subject=" + Uri.encode("Nhẹ Tênh Mobile " + BuildConfig.VERSION_NAME))));
        c.addView(Ui.button(a, L.s("site"), v -> web(HOME)));
        c.addView(Ui.button(a, L.s("issues"), v -> web(HOME + "/issues")));

        c = card(L.s("privacy"));
        body(c, L.s("privacy_d"));
        body(c, L.s("oss", "Shizuku API (MIT), AndroidX (Apache 2.0)"));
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
        t.setPadding(0, Ui.dp(a, 6), 0, 0);
        c.addView(t);
    }

    private void web(String u) {
        try { a.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(u)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); }
        catch (Exception e) { Toast.makeText(a, u.startsWith("mailto:") ? "sondn3105@gmail.com" : u, Toast.LENGTH_LONG).show(); }
    }
}
