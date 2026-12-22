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
import java.util.Locale;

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
        head.addView(Ui.text(c, "Hoàn tác thay đổi", 16, true, Skin.cur.ink));
        head.addView(Ui.text(c, "Ở đây ghi lại mọi thay đổi đã áp dụng bằng chế độ tự động. Việc bạn tự bấm trong chế độ hướng dẫn nằm trong Cài đặt của máy; muốn bật lại ứng dụng đã tắt, vào Cài đặt > Ứng dụng > bấm Bật.", 13, false, Skin.cur.muted));
        Button all = Ui.button(c, "Hoàn tác tất cả (" + pending.size() + ")", v -> undo(pending));
        all.setEnabled(!pending.isEmpty());
        head.addView(all);
        root.addView(head);

        if (list.isEmpty()) {
            LinearLayout empty = Ui.card(c);
            empty.addView(Ui.text(c, "Chưa có thay đổi nào.", 14, false, Skin.cur.muted));
            root.addView(empty);
            return;
        }
        SimpleDateFormat f = new SimpleDateFormat("dd/MM/yyyy HH:mm", Locale.US);
        for (ActionLog.Entry e : list) {
            LinearLayout card = Ui.card(c);
            String kind = e.kind == Suggestion.DISABLE ? "Vô hiệu hóa" : e.kind == Suggestion.RESTRICT ? "Hạn chế chạy nền" : "Giảm hiệu ứng";
            card.addView(Ui.text(c, e.label, 15, true, Skin.cur.ink));
            card.addView(Ui.text(c, kind + " • " + f.format(new Date(e.time)) + (e.undone ? " • đã hoàn tác" : ""), 12, false, Skin.cur.muted));
            if (!e.undone) {
                card.addView(Ui.button(c, "Hoàn tác", v -> {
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
            Toast.makeText(c, "Cần kết nối Shizuku (xem Cài đặt) để hoàn tác tự động", Toast.LENGTH_LONG).show();
            return;
        }
        Actions.undoAsync(c, list, (ok, fail) -> {
            Toast.makeText(c, "Hoàn tác: " + ok + " thành công, " + fail + " lỗi", Toast.LENGTH_LONG).show();
            refresh();
        });
    }
}
