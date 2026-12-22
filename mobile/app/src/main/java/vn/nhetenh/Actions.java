package vn.nhetenh;

import android.content.Context;
import android.os.Build;

import java.util.List;

/** Ap dung va hoan tac thay doi qua Shizuku. Moi lenh deu dung ten goi da kiem tra, khong noi chuoi tu nguoi dung. */
public final class Actions {

    /** Gọi trên luồng chính trước khi xử lý mục thứ i (tính từ 1). */
    public interface Step { void onStep(int i, String name); }
    public interface Done { void onDone(int ok, int fail); }

    private Actions() { }

    private static String appops() { return Build.VERSION.SDK_INT >= 26 ? "cmd appops" : "appops"; }
    private static String bgOp() { return Build.VERSION.SDK_INT >= 28 ? "RUN_ANY_IN_BACKGROUND" : "RUN_IN_BACKGROUND"; }

    private static boolean run(String what, String cmd) {
        ShellClient.Result r = ShellClient.execSync(cmd);
        if (!r.ok() && r.code != -2) Report.note("cmd-" + what, "exit " + r.code + ": " + r.out);
        return r.ok();
    }

    private static String[] animKeys() {
        return new String[]{"window_animation_scale", "transition_animation_scale", "animator_duration_scale"};
    }

    public static void applyAsync(Context ctx, List<Suggestion> list, Step step, Done cb) {
        Context app = ctx.getApplicationContext();
        ShellClient.runBackground(() -> {
            int ok = 0, fail = 0, n = 0;
            for (Suggestion s : list) {
                int at = ++n;
                ShellClient.post(() -> step.onStep(at, s.label));
                boolean good = false;
                String prev = "";
                if (s.kind == Suggestion.DISABLE && ShellClient.validPkg(s.pkg)) {
                    good = run("disable", "pm disable-user --user 0 " + s.pkg);
                } else if (s.kind == Suggestion.RESTRICT && ShellClient.validPkg(s.pkg)) {
                    good = run("restrict", appops() + " set " + s.pkg + " " + bgOp() + " ignore");
                } else if (s.kind == Suggestion.ANIM) {
                    StringBuilder pv = new StringBuilder();
                    boolean all = true;
                    for (String k : animKeys()) {
                        pv.append(Scanner.animScale(app, k)).append(',');
                        all &= ShellClient.execSync("settings put global " + k + " 0.5").ok();
                    }
                    prev = pv.toString();
                    good = all;
                }
                if (good) {
                    ActionLog.Entry e = new ActionLog.Entry();
                    e.time = System.currentTimeMillis();
                    e.kind = s.kind;
                    e.pkg = s.pkg;
                    e.label = s.label;
                    e.prev = prev;
                    ActionLog.add(app, e);
                    ok++;
                } else {
                    fail++;
                }
            }
            int fo = ok, ff = fail;
            ShellClient.post(() -> cb.onDone(fo, ff));
        });
    }

    public static void undoAsync(Context ctx, List<ActionLog.Entry> list, Step step, Done cb) {
        Context app = ctx.getApplicationContext();
        ShellClient.runBackground(() -> {
            int ok = 0, fail = 0, n = 0;
            for (ActionLog.Entry e : list) {
                int at = ++n;
                ShellClient.post(() -> step.onStep(at, e.label));
                if (e.undone) continue;
                boolean good = false;
                if (e.kind == Suggestion.DISABLE && ShellClient.validPkg(e.pkg)) {
                    good = run("enable", "pm enable --user 0 " + e.pkg);
                } else if (e.kind == Suggestion.RESTRICT && ShellClient.validPkg(e.pkg)) {
                    good = run("unrestrict", appops() + " set " + e.pkg + " " + bgOp() + " default");
                } else if (e.kind == Suggestion.ANIM) {
                    String[] vals = e.prev.split(",");
                    String[] keys = animKeys();
                    boolean all = true;
                    for (int i = 0; i < keys.length; i++) {
                        String v = i < vals.length && !vals[i].isEmpty() ? vals[i] : "1.0";
                        if (!v.matches("[0-9.]+")) v = "1.0";
                        all &= ShellClient.execSync("settings put global " + keys[i] + " " + v).ok();
                    }
                    good = all;
                }
                if (good) {
                    ActionLog.markUndone(app, e.time, e.kind, e.pkg);
                    ok++;
                } else {
                    fail++;
                }
            }
            int fo = ok, ff = fail;
            ShellClient.post(() -> cb.onDone(fo, ff));
        });
    }
}
