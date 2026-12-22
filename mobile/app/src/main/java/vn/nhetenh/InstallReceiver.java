package vn.nhetenh;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.widget.Toast;

/** Nhận kết quả cài bản cập nhật. */
public class InstallReceiver extends BroadcastReceiver {
    @Override
    @SuppressWarnings("deprecation")
    public void onReceive(Context c, Intent i) {
        int st = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        boolean fg = i.getBooleanExtra("fg", false);
        if (st == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Intent ask = i.getParcelableExtra(Intent.EXTRA_INTENT);
            // Đang ở nền thì không bật cửa sổ lên: thẻ "Có bản mới" vẫn chờ ở trang chủ
            if (fg && ask != null) c.startActivity(ask.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } else if (st != PackageInstaller.STATUS_SUCCESS && st != PackageInstaller.STATUS_FAILURE_ABORTED) {
            Report.note("update-status-" + st, String.valueOf(i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)));
            if (fg) Toast.makeText(c, "Máy không cài được bản mới", Toast.LENGTH_LONG).show();
        }
    }
}
