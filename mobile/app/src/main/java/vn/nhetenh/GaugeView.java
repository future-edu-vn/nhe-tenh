package vn.nhetenh;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.view.View;

/** Đồng hồ RAM cho giao diện Đồng hồ xe. */
final class GaugeView extends View {
    private final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF r = new RectF();
    private final int pct;

    GaugeView(Context c, int pct) {
        super(c);
        this.pct = pct;
        setContentDescription("RAM đang dùng " + pct + " phần trăm");
    }

    @Override
    protected void onMeasure(int w, int h) {
        setMeasuredDimension(MeasureSpec.getSize(w), Ui.dp(getContext(), 236));
    }

    @Override
    protected void onDraw(Canvas cv) {
        Context c = getContext();
        float sw = Ui.dp(c, 18), rad = Ui.dp(c, 116), cx = getWidth() / 2f, cy = rad + sw;
        r.set(cx - rad, cy - rad, cx + rad, cy + rad);
        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(sw);
        p.setStrokeCap(Paint.Cap.ROUND);
        p.setColor(Skin.cur.soft);
        cv.drawArc(r, 135, 270, false, p);
        p.setColor(Skin.cur.primary);
        cv.drawArc(r, 135, 270f * pct / 100f, false, p);
        p.setStyle(Paint.Style.FILL);
        p.setTextAlign(Paint.Align.CENTER);
        p.setTypeface(Typeface.DEFAULT);
        p.setColor(Skin.cur.muted);
        p.setTextSize(Ui.dp(c, 16));
        cv.drawText("RAM đang dùng", cx, cy - Ui.dp(c, 42), p);
        p.setColor(Skin.cur.ink);
        p.setTypeface(Typeface.DEFAULT_BOLD);
        p.setTextSize(Ui.dp(c, 66));
        cv.drawText(pct + "%", cx, cy + Ui.dp(c, 24), p);
    }
}
