package vn.nhetenh;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.provider.Settings;
import android.telecom.TelecomManager;

import java.util.HashSet;
import java.util.Set;

/** Ung dung KHONG BAO GIO duoc dung toi: he thong loi, launcher, ban phim, goi dien, tin nhan, Google Play... */
public final class Protected {

    private static final String[] PREFIX = {
            "android", "com.android.", "com.google.android.gms", "com.google.android.gsf",
            "com.google.android.webview", "com.google.android.trichromelibrary", "com.android.vending",
            "com.google.android.packageinstaller", "com.google.android.permissioncontroller",
            "com.google.android.inputmethod", "com.google.android.ext", "com.google.android.apps.nexuslauncher",
            "moe.shizuku", "vn.nhetenh", "com.qualcomm", "com.mediatek", "com.sec.android.app.launcher",
            "com.miui.home", "com.miui.securitycenter", "com.coloros.safecenter", "com.oplus.battery",
            "com.samsung.android.dialer", "com.samsung.android.messaging", "com.samsung.android.incallui"
    };

    private final Set<String> dynamic = new HashSet<>();

    public Protected(Context ctx) {
        PackageManager pm = ctx.getPackageManager();
        try {
            Intent home = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME);
            for (ResolveInfo ri : pm.queryIntentActivities(home, 0)) dynamic.add(ri.activityInfo.packageName);
        } catch (Exception ignored) { }
        try {
            String ime = Settings.Secure.getString(ctx.getContentResolver(), Settings.Secure.DEFAULT_INPUT_METHOD);
            if (ime != null && ime.contains("/")) dynamic.add(ime.substring(0, ime.indexOf('/')));
        } catch (Exception ignored) { }
        try {
            TelecomManager tm = (TelecomManager) ctx.getSystemService(Context.TELECOM_SERVICE);
            if (tm != null && tm.getDefaultDialerPackage() != null) dynamic.add(tm.getDefaultDialerPackage());
        } catch (Exception ignored) { }
        try {
            String sms = android.provider.Telephony.Sms.getDefaultSmsPackage(ctx);
            if (sms != null) dynamic.add(sms);
        } catch (Exception ignored) { }
        try {
            Intent launch = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_APP_MESSAGING);
            for (ResolveInfo ri : pm.queryIntentActivities(launch, 0)) dynamic.add(ri.activityInfo.packageName);
        } catch (Exception ignored) { }
    }

    public boolean is(String pkg) {
        if (dynamic.contains(pkg)) return true;
        for (String p : PREFIX) {
            if (pkg.equals(p) || pkg.startsWith(p.endsWith(".") ? p : p + ".")) return true;
        }
        return false;
    }
}
