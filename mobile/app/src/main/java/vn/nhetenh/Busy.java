package vn.nhetenh;

import android.app.Activity;
import android.app.Dialog;
import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

/** Cửa sổ tiến trình: cho biết ứng dụng đang làm gì, xong thì hiện kết quả. */
final class Busy {
    private static final long MIN_MS = 900;   // đủ lâu để người dùng kịp đọc

    private final Activity a;
    private final Dialog d;
    private final LinearLayout box;
    private final TextView title, detail;
    private final ProgressBar spin, bar;
    private final long begin = System.currentTimeMillis();

    private Busy(Activity a, String text) {
        this.a = a;
        Skin k = Skin.cur;
        d = new Dialog(a);
        d.requestWindowFeature(Window.FEATURE_NO_TITLE);
        d.setCanceledOnTouchOutside(false);
        box = new LinearLayout(a);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER_HORIZONTAL);
        int p = Ui.dp(a, 24);
        box.setPadding(p, p, p, p);
        box.setBackground(Ui.round(a, k.card, Math.max(20, k.radius), k.outlined ? 2 : 0, k.ink));
        spin = new ProgressBar(a);
        spin.setIndeterminateTintList(android.content.res.ColorStateList.valueOf(k.primary));
        box.addView(spin, new LinearLayout.LayoutParams(Ui.dp(a, 56), Ui.dp(a, 56)));
        title = Ui.text(a, text, 17, true, k.ink);
        title.setGravity(Gravity.CENTER);
        title.setPadding(0, Ui.dp(a, 16), 0, 0);
        title.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        box.addView(title, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        detail = Ui.text(a, "", 14, false, k.muted);
        detail.setGravity(Gravity.CENTER);
        detail.setPadding(0, Ui.dp(a, 6), 0, 0);
        detail.setVisibility(View.GONE);
        box.addView(detail, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        bar = Ui.bar(a, 0, k.primary);
        bar.setVisibility(View.GONE);
        box.addView(bar);
        d.setContentView(box);
        Window w = d.getWindow();
        if (w != null) {
            w.setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));
            w.setLayout(Math.min(a.getResources().getDisplayMetrics().widthPixels - Ui.dp(a, 48), Ui.dp(a, 380)), ViewGroup.LayoutParams.WRAP_CONTENT);
        }
        d.show();
    }

    static Busy show(Activity a, String text) { return new Busy(a, text); }

    /** i/n: đang ở mục thứ mấy; name: tên mục. */
    void step(String text, String name, int i, int n) {
        title.setText(text);
        detail.setText(name);
        detail.setVisibility(View.VISIBLE);
        bar.setVisibility(View.VISIBLE);
        bar.setProgress(n == 0 ? 0 : i * 100 / n);
    }

    private void later(Runnable r) {
        box.postDelayed(() -> { if (!a.isFinishing() && !a.isDestroyed()) r.run(); },
                Math.max(0, MIN_MS - (System.currentTimeMillis() - begin)));
    }

    /** Hiện kết quả và nút Xong. */
    void done(String text, String more) {
        later(() -> {
            spin.setVisibility(View.GONE);
            bar.setVisibility(View.GONE);
            title.setText(text);
            detail.setText(more);
            detail.setVisibility(more.isEmpty() ? View.GONE : View.VISIBLE);
            TextView tick = Ui.text(a, "✓", 34, true, Skin.cur.ok);
            box.addView(tick, 0);
            box.addView(Ui.primary(a, L.s("done"), v -> d.dismiss()));
        });
    }

    /** Đóng ngay khi có màn hình kết quả riêng. */
    void close(Runnable then) {
        later(() -> { try { d.dismiss(); } catch (Exception ignored) { } then.run(); });
    }
}
