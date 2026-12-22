package vn.nhetenh;

import android.graphics.Color;

/** 5 phong cách giao diện. Thêm phong cách mới: thêm một dòng vào ALL và một nhánh trong HomePage. */
final class Skin {
    static final int PHIEU = 0, CHU_TO = 1, DONG_HO = 2, TRO_CHUYEN = 3, KHOI_MAU = 4;

    final int id;
    final String name, desc;
    final int bg, card, ink, muted, primary, onPrimary, soft, ok, warn, bad;
    final int radius;
    final float scale;
    final boolean dark, outlined, tabs;

    private Skin(int id, String name, String desc, String bg, String card, String ink, String muted, String primary,
                 String onPrimary, String soft, String ok, String warn, String bad,
                 int radius, float scale, boolean dark, boolean outlined, boolean tabs) {
        this.id = id; this.name = name; this.desc = desc;
        this.bg = Color.parseColor(bg); this.card = Color.parseColor(card); this.ink = Color.parseColor(ink);
        this.muted = Color.parseColor(muted); this.primary = Color.parseColor(primary);
        this.onPrimary = Color.parseColor(onPrimary); this.soft = Color.parseColor(soft);
        this.ok = Color.parseColor(ok); this.warn = Color.parseColor(warn); this.bad = Color.parseColor(bad);
        this.radius = radius; this.scale = scale; this.dark = dark; this.outlined = outlined; this.tabs = tabs;
    }

    static final Skin[] ALL = {
        new Skin(PHIEU, "Phiếu khám", "Kết luận tình trạng máy, rồi kê việc cần làm",
            "#EAF1F0", "#FFFFFF", "#12302E", "#4A6664", "#0B5D57", "#FFFFFF", "#DDEBE9", "#0B5D57", "#7A5200", "#A23B12",
            14, 1.05f, false, false, true),
        new Skin(CHU_TO, "Chữ to", "Chữ và nút rất lớn, ít lựa chọn, dễ bấm",
            "#FFFFFF", "#FFFFFF", "#000000", "#333333", "#0A3FC4", "#FFFFFF", "#FFE66B", "#0B5D1E", "#7A4B00", "#A81B1B",
            20, 1.3f, false, true, false),
        new Skin(DONG_HO, "Đồng hồ xe", "Nền tối, đồng hồ báo RAM như bảng táp-lô",
            "#14181D", "#1D232A", "#F1F4F7", "#C3CCD5", "#FFB000", "#14181D", "#2C353F", "#7CD992", "#FFB000", "#FF8A7A",
            14, 1.05f, true, false, true),
        new Skin(TRO_CHUYEN, "Trò chuyện", "Ứng dụng hỏi, bạn bấm câu trả lời",
            "#F4EEF7", "#FFFFFF", "#2B1733", "#65506E", "#7A2E8E", "#FFFFFF", "#EBDDF0", "#1E6B3A", "#8A4B00", "#B3340A",
            26, 1.12f, false, false, false),
        new Skin(KHOI_MAU, "Khối màu", "Mảng màu lớn, vui mắt",
            "#FFFFFF", "#F1F5F9", "#17324D", "#48617A", "#17324D", "#FFFFFF", "#A9D3FF", "#0E6B47", "#8A4B00", "#B3261E",
            28, 1.1f, false, false, false),
    };

    static Skin cur = ALL[0];

    static Skin of(int id) { return id >= 0 && id < ALL.length ? ALL[id] : ALL[0]; }
}
