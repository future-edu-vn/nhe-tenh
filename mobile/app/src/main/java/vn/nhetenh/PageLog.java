package vn.nhetenh;

import android.content.Context;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Toast;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;

/** Tab Nhat ky: moi thay doi da ap dung bang che do tu dong va nut hoan tac. */
public class PageLog extends ScrollView implements Page {

    private final LinearLayout root;

    public PageLog(Context c) {
        super(c);
        root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        addView(root);
    }

    @Override
    public void refresh() {
        Context c = getContext();
        root.removeAllViews();
        List<ActionLog.Entry> list = ActionLog.list(c);
        List<ActionLog.Entry> pending = new ArrayList<>();
        for (ActionLog.Entry e : list) if (!e.undone) pending.add(e);

        LinearLayout head = Ui.card(c);
        head.addView(Ui.text(c, L.s("undo"), 16, true, Skin.cur.ink));
        head.addView(Ui.text(c, L.s("log_note"), 13, false, Skin.cur.muted));
        Button all = Ui.button(c, L.s("undo_all", pending.size()), v -> undo(pending));
        all.setEnabled(!pending.isEmpty());
        head.addView(all);
        root.addView(head);

        if (list.isEmpty()) {
            LinearLayout empty = Ui.card(c);
            empty.addView(Ui.text(c, L.s("log_empty"), 14, false, Skin.cur.muted));
            root.addView(empty);
            return;
        }
        SimpleDateFormat f = new SimpleDateFormat("dd/MM/yyyy HH:mm", L.locale());
        for (ActionLog.Entry e : list) {
            LinearLayout card = Ui.card(c);
            String kind = e.kind == Suggestion.DISABLE ? L.s("k_disable") : e.kind == Suggestion.RESTRICT ? L.s("k_restrict") : L.s("g_sys");
            card.addView(Ui.text(c, e.kind == Suggestion.ANIM ? L.s("anim") : e.label, 15, true, Skin.cur.ink));
            card.addView(Ui.text(c, kind + " • " + f.format(new Date(e.time)) + (e.undone ? " • " + L.s("undone") : ""), 12, false, Skin.cur.muted));
            if (!e.undone) {
                card.addView(Ui.button(c, L.s("undo"), v -> {
                    List<ActionLog.Entry> one = new ArrayList<>();
                    one.add(e);
                    undo(one);
                }));
            }
            root.addView(card);
        }
        Ui.gap(root, 16);
    }

    private void undo(List<ActionLog.Entry> list) {
        Context c = getContext();
        if (!ShellClient.isReady()) {
            Toast.makeText(c, L.s("need_shizuku"), Toast.LENGTH_LONG).show();
            return;
        }
        Busy b = Busy.show((MainActivity) c, L.s("p_undo", 0, list.size()));
        Actions.undoAsync(c, list, (i, name) -> b.step(L.s("p_undo", i, list.size()), name, i, list.size()), (ok, fail) -> {
            b.done(L.s("r_ok", ok), fail > 0 ? L.s("r_fail", fail) : "");
            refresh();
        });
    }
}
