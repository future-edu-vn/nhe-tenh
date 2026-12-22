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
        t.setPadding(Ui.dp(a, 14), 0, 0, 0);
        t.addView(Ui.text(a, "Nhẹ Tênh Mobile", 20, true, Skin.cur.ink));
        t.addView(Ui.text(a, "Phiên bản " + BuildConfig.VERSION_NAME, 14, false, Skin.cur.muted));
        r.addView(t, Ui.weight(1f));
        c.addView(r);
        TextView s = Ui.text(a, ok ? "✓ Bản chính thức, đúng chữ ký của nhà phát triển"
                : "Bản này không mang chữ ký của nhà phát triển. Nếu bạn không tự build, hãy gỡ và tải lại từ trang chính thức.", 15, true, ok ? Skin.cur.ok : Skin.cur.bad);
        s.setPadding(0, Ui.dp(a, 12), 0, 0);
        c.addView(s);
        root.addView(c);

        c = card("Nhà phát triển");
        body(c, "Đặng Ngọc Sơn, nhà phát triển cá nhân tại Việt Nam. Logo là ba ngọn núi của chữ Sơn (山).");
        body(c, "Đây là dự án cá nhân, không thuộc hãng điện thoại hay công ty nào.");
        body(c, "Miễn phí, không quảng cáo, không bán dữ liệu.");
        body(c, "Email: sondn3105@gmail.com");
        c.addView(Ui.button(a, "Gửi email góp ý", v -> web("mailto:sondn3105@gmail.com?subject=" + Uri.encode("Góp ý Nhẹ Tênh Mobile " + BuildConfig.VERSION_NAME))));
        c.addView(Ui.button(a, "Trang chính thức", v -> web(HOME)));
        c.addView(Ui.button(a, "Báo lỗi trên GitHub", v -> web(HOME + "/issues")));

        c = card("Nguồn tải chính thức");
        body(c, "github.com/" + Updater.REPO);
        body(c, "Bản lấy từ nơi khác có thể đã bị sửa hoặc chèn quảng cáo.");

        c = card("Ứng dụng dùng quyền gì?");
        body(c, "• Xem danh sách ứng dụng: để tìm app rác. Danh sách chỉ nằm trong máy.");
        body(c, "• Xem thời gian dùng: để tìm app lâu không mở. Chỉ khi bạn bật.");
        body(c, "• Mạng: kiểm tra bản mới trên GitHub và gửi báo lỗi nếu bạn đồng ý.");
        body(c, "• Cài ứng dụng: chỉ để cập nhật chính Nhẹ Tênh.");
        body(c, "• Shizuku: chỉ ở chế độ Tự động, để tắt app bạn đã tick.");

        c = card("Phần mềm mã nguồn mở đã dùng");
        body(c, "Shizuku API (giấy phép MIT), AndroidX (Apache 2.0).");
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
