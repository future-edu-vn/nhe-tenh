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
    private Busy busy;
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
        Button rescan = Ui.button(c, L.s("rescan"), v -> { busy = Busy.show((MainActivity) c, L.s("scanning")); refresh(); });
        Button none = Ui.button(c, L.s("select_none"), v -> {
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
        status.setText(L.s("scanning"));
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
                if (!s.group.equals(g)) { g = s.group; rows.add(new String[]{g, L.s(new String[]{"g_sys_d", "g_junk_d", "g_unused_d", "g_maybe_d"}[s.rank])}); }
                rows.add(s);
            }
            adapter.notifyDataSetChanged();
            String note = usageOk ? "" : "\n" + L.s("no_usage");
            status.setText((list.isEmpty() ? L.s("none") : L.s("found", list.size())) + note);
            updateButton();
            if (busy != null) { busy.done(status.getText().toString(), ""); busy = null; }
        });
    }

    private void updateBanner() {
        Context c = getContext();
        banner.setText(L.s(Prefs.autoActive(c) ? "b_auto" : Prefs.mode(c) == Prefs.AUTO ? "b_wait" : "b_guided"));
    }

    boolean inGuide() { return guide != null; }

    private int checkedCount() {
        int n = 0;
        for (Suggestion s : all) if (s.checked) n++;
        return n;
    }

    private void updateButton() {
        apply.setText(L.s(Prefs.autoActive(getContext()) ? "apply" : "stepwise") + " (" + checkedCount() + ")");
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
        if (sel.isEmpty()) { Toast.makeText(c, L.s("pick_first"), Toast.LENGTH_SHORT).show(); return; }
        if (!Prefs.autoActive(c)) {
            startGuide(sel);
            return;
        }
        String msg = L.s("confirm_t", dis, res, L.s(anim > 0 ? "yes" : "no"));
        new AlertDialog.Builder(c).setTitle(L.s("confirm")).setMessage(msg)
                .setNegativeButton(L.s("cancel"), null)
                .setPositiveButton(L.s("apply"), (d, w) -> {
                    Busy b = Busy.show((MainActivity) c, L.s("p_apply", 0, sel.size()));
                    Actions.applyAsync(c, sel, (i, name) -> b.step(L.s("p_apply", i, sel.size()), name, i, sel.size()), (ok, fail) -> {
                        b.done(L.s("r_ok", ok), fail > 0 ? L.s("r_fail", fail) : "");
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
                        ? L.s("disabled_ok", s.label) : L.s("disabled_no", s.label);
            } catch (Exception e) { res = ""; }
        }
        if (!res.isEmpty()) Toast.makeText(getContext(), res, Toast.LENGTH_SHORT).show();
        guideIdx++;
        showGuideStep();
    }

    private String stepText(Suggestion s) {
        return L.s(s.kind == Suggestion.DISABLE ? "how_disable" : s.kind == Suggestion.RESTRICT ? "how_restrict" : "how_anim");
    }

    private void showGuideStep() {
        Context c = getContext();
        if (guide == null) return;
        if (guideIdx >= guide.size()) { endGuide(L.s("all_done")); return; }
        Suggestion s = guide.get(guideIdx);
        String head = s.label + "\n" + s.why + "\n\n";
        new AlertDialog.Builder(c).setTitle(L.s("item", guideIdx + 1, guide.size())).setCancelable(false)
                .setMessage(head + stepText(s))
                .setPositiveButton(s.kind == Suggestion.ANIM ? L.s("open_set") : L.s("open_app"), (d, w) -> openGuideTarget(s))
                .setNeutralButton(L.s("skip"), (d, w) -> { guideIdx++; showGuideStep(); })
                .setNegativeButton(L.s("stop"), (d, w) -> endGuide(L.s("done")))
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
            Toast.makeText(c, L.s("cant_open"), Toast.LENGTH_SHORT).show();
            guideIdx++;
            showGuideStep();
        }
    }

    private void uninstall(Suggestion s) {
        Context c = getContext();
        try {
            c.startActivity(new Intent(Intent.ACTION_DELETE, Uri.parse("package:" + s.pkg)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            Toast.makeText(c, L.s("cant_open"), Toast.LENGTH_SHORT).show();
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
            Button del = Ui.button(c, L.s("remove"), null);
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
