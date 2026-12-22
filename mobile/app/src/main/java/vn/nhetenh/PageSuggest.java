package vn.nhetenh;

import android.app.AlertDialog;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import java.util.ArrayList;
import java.util.List;

/** Tab Toi uu: danh sach de xuat. Nguoi dung tu chon, roi ap dung tu dong (Shizuku) hoac lam tung buoc (huong dan). */
public class PageSuggest extends LinearLayout implements Page {

    private final TextView banner;
    private final TextView status;
    private final Button apply;
    private final RecyclerView rv;
    private final Adapter adapter = new Adapter();
    private final List<Object> rows = new ArrayList<>();
    private final List<Suggestion> all = new ArrayList<>();
    private boolean loading;
    private List<Suggestion> guide;
    private int guideIdx;
    private boolean guideOpened;

    public PageSuggest(Context c) {
        super(c);
        setOrientation(VERTICAL);

        banner = Ui.text(c, "", 13, false, Skin.cur.ink);
        banner.setPadding(Ui.dp(c, 14), Ui.dp(c, 10), Ui.dp(c, 14), Ui.dp(c, 4));
        addView(banner);

        LinearLayout bar = new LinearLayout(c);
        bar.setOrientation(HORIZONTAL);
        int p = Ui.dp(c, 8);
        bar.setPadding(Ui.dp(c, 14), p, Ui.dp(c, 14), 0);
        Button rescan = Ui.button(c, "Quét lại", v -> refresh());
        Button none = Ui.button(c, "Bỏ chọn hết", v -> {
            for (Suggestion s : all) s.checked = false;
            adapter.notifyDataSetChanged();
            updateButton();
        });
        apply = Ui.primary(c, "", v -> onApply());
        LayoutParams l1 = Ui.weight(1f), l2 = Ui.weight(1f);
        l1.setMargins(0, 0, Ui.dp(c, 8), 0);
        bar.addView(rescan, l1);
        bar.addView(none, l2);
        addView(bar);

        status = Ui.text(c, "", 13, false, Skin.cur.muted);
        status.setPadding(Ui.dp(c, 14), Ui.dp(c, 10), Ui.dp(c, 14), Ui.dp(c, 6));
        addView(status);

        rv = new RecyclerView(c);
        rv.setLayoutManager(new LinearLayoutManager(c));
        rv.setAdapter(adapter);
        addView(rv, new LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        LayoutParams la = new LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        la.setMargins(Ui.dp(c, 14), Ui.dp(c, 8), Ui.dp(c, 14), Ui.dp(c, 12));
        addView(apply, la);
        updateButton();
    }

    @Override
    public void refresh() {
        if (guide != null && guideOpened) { guideOpened = false; afterGuideStep(); return; }
        updateBanner();
        updateButton();
        if (loading) return;
        loading = true;
        status.setText("Đang quét...");
        Scanner.scanAsync(getContext(), (list, usageOk) -> {
            loading = false;
            // Quét lại không làm mất lựa chọn người dùng vừa tick
            java.util.Map<String, Boolean> keep = new java.util.HashMap<>();
            for (Suggestion s : all) keep.put(s.kind + s.pkg, s.checked);
            for (Suggestion s : list) {
                Boolean b = keep.get(s.kind + s.pkg);
                if (b != null) s.checked = b;
            }
            all.clear();
            all.addAll(list);
            Stats.fromScan(list);
            rows.clear();
            String g = null;
            for (Suggestion s : list) {
                if (!s.group.equals(g)) { g = s.group; rows.add(new String[]{g, hint(g)}); }
                rows.add(s);
            }
            adapter.notifyDataSetChanged();
            String note = usageOk ? "" : "\nChưa có quyền xem thời gian dùng nên chưa liệt kê app ít dùng (xem Cài đặt).";
            status.setText(list.isEmpty() ? "Máy đã gọn, không có đề xuất nào." + note
                    : "Tìm thấy " + list.size() + " đề xuất. Mục đã tick là mục an toàn nên làm." + note);
            updateButton();
        });
    }

    private static String hint(String g) {
        switch (Scanner.groupRank(g)) {
            case 0: return "Làm máy mượt hơn, bật lại được bất cứ lúc nào";
            case 1: return "Ứng dụng của hãng ít khi cần, an toàn để tắt";
            case 2: return "Tự bạn quyết định. Chưa tick sẵn. Ứng dụng bảo mật nên giữ";
            default: return "Cân nhắc kỹ, chưa tick sẵn";
        }
    }

    private void updateBanner() {
        Context c = getContext();
        if (Prefs.autoActive(c)) {
            banner.setText("Chế độ TỰ ĐỘNG: tick mục cần xử lý rồi bấm Áp dụng. Có thể hoàn tác ở mục Hoàn tác.");
        } else if (Prefs.mode(c) == Prefs.AUTO) {
            banner.setText("Chế độ tự động chưa sẵn sàng (xem các bước ở Cài đặt). Tạm thời bấm Làm từng bước để xử lý bằng tay.");
        } else {
            banner.setText("Chế độ HƯỚNG DẪN: tick mục cần xử lý, bấm Làm từng bước. Ứng dụng mở đúng trang cài đặt, bạn chỉ cần bấm Tắt rồi quay lại.");
        }
    }

    boolean inGuide() { return guide != null; }

    private int checkedCount() {
        int n = 0;
        for (Suggestion s : all) if (s.checked) n++;
        return n;
    }

    private void updateButton() {
        apply.setText((Prefs.autoActive(getContext()) ? "Áp dụng (" : "Làm từng bước (") + checkedCount() + ")");
    }

    private void onApply() {
        Context c = getContext();
        List<Suggestion> sel = new ArrayList<>();
        int dis = 0, res = 0, anim = 0;
        for (Suggestion s : all) {
            if (!s.checked) continue;
            sel.add(s);
            if (s.kind == Suggestion.DISABLE) dis++;
            else if (s.kind == Suggestion.RESTRICT) res++;
            else anim++;
        }
        if (sel.isEmpty()) { Toast.makeText(c, "Chưa chọn mục nào", Toast.LENGTH_SHORT).show(); return; }
        if (!Prefs.autoActive(c)) {
            startGuide(sel);
            return;
        }
        String msg = "Sẽ thực hiện:\n• Vô hiệu hóa: " + dis + " ứng dụng\n• Hạn chế chạy nền: " + res + " ứng dụng\n• Giảm hiệu ứng: " + (anim > 0 ? "có" : "không")
                + "\n\nKhông xóa dữ liệu. Có thể hoàn tác trong mục Hoàn tác.";
        new AlertDialog.Builder(c).setTitle("Xác nhận").setMessage(msg)
                .setNegativeButton("Hủy", null)
                .setPositiveButton("Áp dụng", (d, w) -> {
                    status.setText("Đang áp dụng...");
                    Actions.applyAsync(c, sel, (ok, fail) -> {
                        Toast.makeText(c, "Xong: " + ok + " thành công, " + fail + " lỗi", Toast.LENGTH_LONG).show();
                        loading = false;
                        refresh();
                    });
                }).show();
    }

    // ---------- Che do huong dan (khong can Shizuku) ----------
    private void startGuide(List<Suggestion> sel) {
        guide = new ArrayList<>(sel);
        guideIdx = 0;
        guideOpened = false;
        showGuideStep();
    }

    private void endGuide(String note) {
        guide = null;
        Toast.makeText(getContext(), note, Toast.LENGTH_LONG).show();
        loading = false;
        refresh();
    }

    private void afterGuideStep() {
        Suggestion s = guide.get(guideIdx);
        String res = "";
        if (s.kind == Suggestion.DISABLE) {
            try {
                int st = getContext().getPackageManager().getApplicationEnabledSetting(s.pkg);
                res = (st == PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                        || st == PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER)
                        ? "Đã tắt: " + s.label : "Chưa tắt: " + s.label + " (máy có thể không cho tắt)";
            } catch (Exception e) { res = ""; }
        }
        if (!res.isEmpty()) Toast.makeText(getContext(), res, Toast.LENGTH_SHORT).show();
        guideIdx++;
        showGuideStep();
    }

    private String stepText(Suggestion s) {
        if (s.kind == Suggestion.DISABLE) {
            return "Cách làm:\n1. Bấm 'Mở trang ứng dụng'.\n2. Bấm nút 'Tắt' (hoặc 'Vô hiệu hóa').\n3. Chọn 'Tắt ứng dụng' hoặc OK.\n4. Bấm Quay lại để về đây.\n\nNếu nút Tắt bị mờ, máy không cho tắt app này. Chọn 'Bỏ qua'.";
        }
        if (s.kind == Suggestion.RESTRICT) {
            return "Cách làm:\n1. Bấm 'Mở trang ứng dụng'.\n2. Chọn 'Pin' (hoặc 'Sử dụng pin').\n3. Chọn 'Hạn chế' hoặc 'Không cho chạy nền'.\n4. Bấm Quay lại để về đây.\n\nKhông cần app này nữa? Bấm 'Bỏ qua' rồi dùng nút 'Gỡ' ở danh sách.";
        }
        return "Cách làm:\n1. Bấm 'Mở cài đặt'. Nếu chưa có Tùy chọn nhà phát triển, vào Giới thiệu điện thoại, bấm 7 lần 'Số bản dựng'.\n2. Trong Tùy chọn nhà phát triển, tìm 3 mục: Tỷ lệ hoạt ảnh cửa sổ, Tỷ lệ hoạt ảnh chuyển tiếp, Tỷ lệ thời lượng Animator.\n3. Đặt cả 3 mục thành 0.5x.\n4. Bấm Quay lại để về đây.";
    }

    private void showGuideStep() {
        Context c = getContext();
        if (guide == null) return;
        if (guideIdx >= guide.size()) { endGuide("Đã đi hết danh sách"); return; }
        Suggestion s = guide.get(guideIdx);
        String head = "Mục " + (guideIdx + 1) + "/" + guide.size() + ": " + s.label + "\n" + s.why + "\n\n";
        new AlertDialog.Builder(c).setTitle("Làm từng bước").setCancelable(false)
                .setMessage(head + stepText(s))
                .setPositiveButton(s.kind == Suggestion.ANIM ? "Mở cài đặt" : "Mở trang ứng dụng", (d, w) -> openGuideTarget(s))
                .setNeutralButton("Bỏ qua", (d, w) -> { guideIdx++; showGuideStep(); })
                .setNegativeButton("Dừng", (d, w) -> endGuide("Đã dừng"))
                .show();
    }

    private void openGuideTarget(Suggestion s) {
        Context c = getContext();
        try {
            if (s.kind == Suggestion.ANIM) {
                SettingsPage.openDev(c);
            } else {
                c.startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:" + s.pkg)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            }
            guideOpened = true;
        } catch (Exception e) {
            Toast.makeText(c, "Không mở được trang này, chuyển mục kế tiếp", Toast.LENGTH_SHORT).show();
            guideIdx++;
            showGuideStep();
        }
    }

    private void uninstall(Suggestion s) {
        Context c = getContext();
        try {
            c.startActivity(new Intent(Intent.ACTION_DELETE, Uri.parse("package:" + s.pkg)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            Toast.makeText(c, "Không mở được màn hình gỡ", Toast.LENGTH_SHORT).show();
        }
    }

    private final class Adapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {
        @Override public int getItemCount() { return rows.size(); }
        @Override public int getItemViewType(int pos) { return rows.get(pos) instanceof String[] ? 0 : 1; }

        @Override
        public RecyclerView.ViewHolder onCreateViewHolder(ViewGroup parent, int type) {
            Context c = parent.getContext();
            if (type == 0) {
                LinearLayout h = new LinearLayout(c);
                h.setOrientation(VERTICAL);
                h.setPadding(Ui.dp(c, 14), Ui.dp(c, 14), Ui.dp(c, 14), Ui.dp(c, 4));
                h.addView(Ui.text(c, "", 15, true, Skin.cur.primary));
                h.addView(Ui.text(c, "", 12, false, Skin.cur.muted));
                h.setLayoutParams(new RecyclerView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
                return new RecyclerView.ViewHolder(h) { };
            }
            LinearLayout row = new LinearLayout(c);
            row.setOrientation(HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(Ui.dp(c, 10), Ui.dp(c, 6), Ui.dp(c, 10), Ui.dp(c, 6));
            row.setLayoutParams(new RecyclerView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
            CheckBox cb = new CheckBox(c);
            cb.setButtonTintList(android.content.res.ColorStateList.valueOf(Skin.cur.primary));
            cb.setMinWidth(Ui.dp(c, 44));
            cb.setMinHeight(Ui.dp(c, 48));
            row.addView(cb, new LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
            LinearLayout col = new LinearLayout(c);
            col.setOrientation(VERTICAL);
            col.addView(Ui.text(c, "", 15, true, Skin.cur.ink));
            col.addView(Ui.text(c, "", 12, false, Skin.cur.muted));
            row.addView(col, new LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            Button del = Ui.button(c, "Gỡ", null);
            row.addView(del, new LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
            return new RecyclerView.ViewHolder(row) { };
        }

        @Override
        public void onBindViewHolder(RecyclerView.ViewHolder h, int pos) {
            Object o = rows.get(pos);
            if (o instanceof String[]) {
                String[] g = (String[]) o;
                LinearLayout hv = (LinearLayout) h.itemView;
                ((TextView) hv.getChildAt(0)).setText(g[0]);
                ((TextView) hv.getChildAt(1)).setText(g[1]);
                return;
            }
            Suggestion s = (Suggestion) o;
            LinearLayout row = (LinearLayout) h.itemView;
            CheckBox cb = (CheckBox) row.getChildAt(0);
            LinearLayout col = (LinearLayout) row.getChildAt(1);
            Button del = (Button) row.getChildAt(2);
            ((TextView) col.getChildAt(0)).setText(s.label);
            ((TextView) col.getChildAt(1)).setText(s.why);
            cb.setOnCheckedChangeListener(null);
            cb.setChecked(s.checked);
            cb.setOnCheckedChangeListener((b, on) -> { s.checked = on; updateButton(); });
            del.setVisibility(s.kind == Suggestion.RESTRICT ? View.VISIBLE : View.GONE);
            del.setOnClickListener(v -> uninstall(s));
        }
    }
}
