package vn.nhetenh;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.os.Build;

import java.security.MessageDigest;

/** Nhận biết bản chính thức qua chữ ký. Khóa ký chỉ nhà phát triển giữ, sao chép mã nguồn không tạo ra được. */
final class Integrity {
    static final String OFFICIAL = "06aa122db63af38d5d980e7c5bd70742ce3c3256ee17dc84b60a09c2c81788c4";

    private Integrity() { }

    static boolean official(Context c) {
        try {
            return matches(c.getPackageManager().getPackageInfo(c.getPackageName(), flags()));
        } catch (Exception e) {
            return false;
        }
    }

    /** Tệp APK tải về phải đúng tên gói và đúng chữ ký thì mới được đưa đi cài. */
    static boolean officialApk(Context c, String path) {
        PackageInfo p = c.getPackageManager().getPackageArchiveInfo(path, flags());
        return p != null && c.getPackageName().equals(p.packageName) && matches(p);
    }

    @SuppressWarnings("deprecation")
    private static int flags() {
        return Build.VERSION.SDK_INT >= 28 ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
    }

    @SuppressWarnings("deprecation")
    private static boolean matches(PackageInfo p) {
        try {
            Signature[] s = Build.VERSION.SDK_INT >= 28
                    ? (p.signingInfo == null ? null : p.signingInfo.getApkContentsSigners()) : p.signatures;
            if (s == null || s.length != 1) return false;
            StringBuilder h = new StringBuilder();
            for (byte b : MessageDigest.getInstance("SHA-256").digest(s[0].toByteArray())) h.append(String.format("%02x", b));
            return OFFICIAL.contentEquals(h);
        } catch (Exception e) {
            return false;
        }
    }
}
