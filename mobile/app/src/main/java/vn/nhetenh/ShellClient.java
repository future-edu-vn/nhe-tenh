package vn.nhetenh;

import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.ServiceConnection;
import android.content.pm.PackageManager;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;

import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.regex.Pattern;

import rikka.shizuku.Shizuku;

/** Cau noi toi Shizuku: xin quyen, ket noi dich vu shell, chay lenh. */
public final class ShellClient {

    public interface StateListener { void onStateChanged(); }
    public interface Callback { void done(int code, String out); }

    public static final String SHIZUKU_PKG = "moe.shizuku.privileged.api";
    private static final int REQ_CODE = 1001;
    private static final Pattern PKG_OK = Pattern.compile("[A-Za-z0-9._]+");

    private static final Handler MAIN = new Handler(Looper.getMainLooper());
    private static final ExecutorService IO = Executors.newSingleThreadExecutor();
    private static final List<StateListener> LISTENERS = new CopyOnWriteArrayList<>();

    private static Context app;
    private static volatile IShellService service;
    private static boolean binding;
    private static boolean inited;

    private static final ServiceConnection CONN = new ServiceConnection() {
        @Override public void onServiceConnected(ComponentName name, IBinder b) {
            service = IShellService.Stub.asInterface(b);
            binding = false;
            fire();
        }
        @Override public void onServiceDisconnected(ComponentName name) {
            service = null;
            binding = false;
            fire();
        }
    };

    private ShellClient() { }

    public static void init(Context ctx) {
        if (inited) return;
        inited = true;
        app = ctx.getApplicationContext();
        Shizuku.addBinderReceivedListenerSticky(() -> {
            if (hasPermission()) bind();
            fire();
        });
        Shizuku.addBinderDeadListener(() -> {
            service = null;
            binding = false;
            fire();
        });
        Shizuku.addRequestPermissionResultListener((code, result) -> {
            if (result == PackageManager.PERMISSION_GRANTED) bind();
            fire();
        });
    }

    public static void addListener(StateListener l) { LISTENERS.add(l); }
    public static void removeListener(StateListener l) { LISTENERS.remove(l); }

    private static void fire() {
        MAIN.post(() -> { for (StateListener l : LISTENERS) l.onStateChanged(); });
    }

    public static boolean isShizukuInstalled() {
        try {
            app.getPackageManager().getPackageInfo(SHIZUKU_PKG, 0);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    public static boolean isRunning() {
        try { return Shizuku.pingBinder(); } catch (Throwable t) { return false; }
    }

    public static boolean hasPermission() {
        try { return Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED; } catch (Throwable t) { return false; }
    }

    public static boolean isReady() { return service != null; }

    /** 0 = root, 2000 = ADB, -1 = khong ro */
    public static int shizukuUid() {
        try { return Shizuku.getUid(); } catch (Throwable t) { return -1; }
    }

    public static void requestPermission() {
        try { Shizuku.requestPermission(REQ_CODE); } catch (Throwable ignored) { }
    }

    public static void bind() {
        if (service != null || binding || !isRunning() || !hasPermission()) return;
        binding = true;
        try {
            Shizuku.UserServiceArgs args = new Shizuku.UserServiceArgs(
                    new ComponentName(app.getPackageName(), ShellService.class.getName()))
                    .daemon(false)
                    .processNameSuffix("shell")
                    .debuggable(BuildConfig.DEBUG)
                    .version(BuildConfig.VERSION_CODE);
            Shizuku.bindUserService(args, CONN);
        } catch (Throwable t) {
            binding = false;
        }
    }

    public static boolean openShizukuApp(Context ctx) {
        Intent i = ctx.getPackageManager().getLaunchIntentForPackage(SHIZUKU_PKG);
        if (i == null) return false;
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        ctx.startActivity(i);
        return true;
    }

    public static boolean validPkg(String pkg) { return pkg != null && PKG_OK.matcher(pkg).matches(); }

    /** Chay lenh o luong nen, tra ket qua ve luong chinh. */
    public static void exec(String cmd, Callback cb) {
        IO.execute(() -> {
            Result r = execSync(cmd);
            MAIN.post(() -> cb.done(r.code, r.out));
        });
    }

    /** Chay lan luot nhieu viec o luong nen; chi goi khi da o luong nen. */
    public static void runBackground(Runnable r) { IO.execute(r); }

    public static void post(Runnable r) { MAIN.post(r); }

    public static final class Result {
        public final int code;
        public final String out;
        Result(int c, String o) { code = c; out = o; }
        public boolean ok() {
            if (code != 0) return false;
            String o = out.toLowerCase();
            return !(o.contains("exception") || o.contains("error:") || o.contains("unknown option") || o.contains("not found"));
        }
    }

    /** Chi goi tu luong nen. */
    public static Result execSync(String cmd) {
        IShellService s = service;
        if (s == null) return new Result(-2, "Chua ket noi Shizuku");
        try {
            String raw = s.exec(cmd);
            int nl = raw.indexOf('\n');
            int code = Integer.parseInt(raw.substring(0, nl < 0 ? raw.length() : nl).trim());
            String out = nl < 0 ? "" : raw.substring(nl + 1);
            return new Result(code, out);
        } catch (Throwable t) {
            return new Result(-3, String.valueOf(t));
        }
    }
}
