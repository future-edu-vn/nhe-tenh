package vn.nhetenh;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

/** Hàm dựng giao diện bằng code theo Skin đang chọn. */
final class Ui {
    private Ui() { }

    static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    static GradientDrawable round(Context c, int color, int radiusDp) {
        GradientDrawable g = new GradientDrawable();
        g.setColor(color);
        g.setCornerRadius(dp(c, radiusDp));
        return g;
    }

    static GradientDrawable round(Context c, int color, int radiusDp, int strokeDp, int strokeColor) {
        GradientDrawable g = round(c, color, radiusDp);
        if (strokeDp > 0) g.setStroke(dp(c, strokeDp), strokeColor);
        return g;
    }

    /** Nền có gợn khi chạm, để người dùng biết là bấm được. */
    static RippleDrawable press(GradientDrawable base, int fg) {
        return new RippleDrawable(ColorStateList.valueOf(Color.argb(60, Color.red(fg), Color.green(fg), Color.blue(fg))), base, null);
    }

    static TextView text(Context c, String s, int sp, boolean bold, int color) {
        TextView t = new TextView(c);
        t.setText(s);
        t.setTextSize(sp * Skin.cur.scale);
        t.setTextColor(color);
        t.setLineSpacing(0, 1.12f);
        if (bold) t.setTypeface(Typeface.DEFAULT_BOLD);
        return t;
    }

    static Button btn(Context c, String s, GradientDrawable bg, int fg, int sp, int heightDp, View.OnClickListener l) {
        Button b = new Button(c);
        b.setText(s);
        b.setAllCaps(false);
        b.setTextColor(fg);
        b.setTextSize(sp * Skin.cur.scale);
        b.setTypeface(Typeface.DEFAULT_BOLD);
        b.setStateListAnimator(null);
        b.setBackground(press(bg, fg));
        b.setMinHeight(0);
        b.setMinimumHeight(dp(c, heightDp));
        b.setPadding(dp(c, 14), dp(c, 8), dp(c, 14), dp(c, 8));
        b.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, dp(c, 8), 0, 0);
        b.setLayoutParams(lp);
        return b;
    }

    /** Nút thường. */
    static Button button(Context c, String s, View.OnClickListener l) {
        Skin k = Skin.cur;
        if (k.id == Skin.CHU_TO || k.id == Skin.TRO_CHUYEN || k.id == Skin.KHOI_MAU) {
            int line = k.id == Skin.TRO_CHUYEN ? k.primary : k.ink;
            int bg = k.id == Skin.KHOI_MAU ? k.bg : k.card;
            return btn(c, s, round(c, bg, k.radius, 2, line), line, 15, 50, l);
        }
        return btn(c, s, round(c, k.soft, k.radius), k.dark ? k.ink : k.primary, 15, 50, l);
    }

    /** Nút chính: mỗi màn hình chỉ nên có một. */
    static Button primary(Context c, String s, View.OnClickListener l) {
        Skin k = Skin.cur;
        return btn(c, s, round(c, k.primary, k.radius), k.onPrimary, 17, 58, l);
    }

    static LinearLayout card(Context c) {
        Skin k = Skin.cur;
        LinearLayout l = new LinearLayout(c);
        l.setOrientation(LinearLayout.VERTICAL);
        int p = dp(c, 16);
        l.setPadding(p, p, p, p);
        l.setBackground(round(c, k.card, k.radius, k.outlined ? 2 : 0, k.ink));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(dp(c, 14), dp(c, 12), dp(c, 14), 0);
        l.setLayoutParams(lp);
        return l;
    }

    /** Ô lớn bấm được cả khối: tiêu đề + mô tả. */
    static LinearLayout tile(Context c, String title, String sub, int bg, int fg, int strokeDp, View.OnClickListener l) {
        Skin k = Skin.cur;
        LinearLayout t = new LinearLayout(c);
        t.setOrientation(LinearLayout.VERTICAL);
        int p = dp(c, 20);
        t.setPadding(p, p, p, p);
        t.setBackground(press(round(c, bg, Math.max(k.radius, 16), strokeDp, k.dark ? k.primary : fg), fg));
        t.addView(text(c, title, 20, true, fg));
        TextView d = text(c, sub, 15, false, fg);
        d.setPadding(0, dp(c, 6), 0, 0);
        t.addView(d);
        t.setClickable(true);
        t.setFocusable(true);
        t.setContentDescription(title + ". " + sub);
        t.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, dp(c, 14), 0, 0);
        t.setLayoutParams(lp);
        return t;
    }

    static ProgressBar bar(Context c, int pct, int color) {
        ProgressBar p = new ProgressBar(c, null, android.R.attr.progressBarStyleHorizontal);
        p.setMax(100);
        p.setProgress(Math.max(0, Math.min(100, pct)));
        p.setProgressTintList(ColorStateList.valueOf(color));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(c, 12));
        lp.setMargins(0, dp(c, 6), 0, dp(c, 10));
        p.setLayoutParams(lp);
        return p;
    }

    static LinearLayout row(Context c) {
        LinearLayout r = new LinearLayout(c);
        r.setOrientation(LinearLayout.HORIZONTAL);
        r.setGravity(Gravity.CENTER_VERTICAL);
        return r;
    }

    static LinearLayout.LayoutParams weight(float w) {
        return new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, w);
    }

    static void gap(LinearLayout parent, int dpv) {
        View v = new View(parent.getContext());
        v.setLayoutParams(new LinearLayout.LayoutParams(1, dp(parent.getContext(), dpv)));
        parent.addView(v);
    }

    static void line(LinearLayout parent) {
        View v = new View(parent.getContext());
        v.setBackgroundColor(Skin.cur.soft);
        v.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(parent.getContext(), 1)));
        parent.addView(v);
    }
}
