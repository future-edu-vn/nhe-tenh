package vn.nhetenh;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends Activity implements ShellClient.StateListener {

    static final int HOME = 0, OPT = 1, UNDO = 2, SETTINGS = 3, MODE = 4, SKIN = 5, CONSENT = 6, ABOUT = 7;
    private static final String[] TITLES = {"", "Tối ưu", "Hoàn tác", "Cài đặt", "Chế độ", "Giao diện", "Báo lỗi", "Giới thiệu"};

    private final View[] pages = new View[8];
    private final Button[] tabs = new Button[4];
    private LinearLayout backBar, tabBar;
    private TextView backTitle;
    private FrameLayout content;
    private int current = HOME;

    @Override
    @SuppressWarnings("deprecation")
    protected void onCreate(Bundle b) {
        Skin k = Skin.cur = Skin.of(Prefs.skin(this));
        setTheme(k.dark ? android.R.style.Theme_Material_NoActionBar : android.R.style.Theme_Material_Light_NoActionBar);
        super.onCreate(b);
        ShellClient.init(this);

        getWindow().setStatusBarColor(k.bg);
        getWindow().setNavigationBarColor(k.dark ? k.bg : 0xFF000000);
        if (!k.dark) getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(k.bg);
        root.setFitsSystemWindows(true);

        backBar = Ui.row(this);
        backBar.setPadding(Ui.dp(this, 14), Ui.dp(this, 4), Ui.dp(this, 14), Ui.dp(this, 4));
        Button back = Ui.button(this, "‹ Quay lại", v -> onBackPressed());
        backBar.addView(back, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        backTitle = Ui.text(this, "", 18, true, k.ink);
        backTitle.setPadding(Ui.dp(this, 14), 0, 0, 0);
        backBar.addView(backTitle, Ui.weight(1f));
        root.addView(backBar);

        content = new FrameLayout(this);
        root.addView(content, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        tabBar = Ui.row(this);
        tabBar.setBackgroundColor(k.card);
        tabBar.setPadding(Ui.dp(this, 6), Ui.dp(this, 4), Ui.dp(this, 6), Ui.dp(this, 6));
        String[] names = {k.id == Skin.DONG_HO ? "Đồng hồ" : "Khám", "Tối ưu", "Hoàn tác", "Cài đặt"};
        for (int i = 0; i < 4; i++) {
            final int idx = i;
            tabs[i] = Ui.btn(this, names[i], Ui.round(this, k.card, 12), k.muted, 13, 50, v -> open(idx));
            tabs[i].setPadding(0, 0, 0, 0);
            tabs[i].setMaxLines(1);
            LinearLayout.LayoutParams lp = Ui.weight(1f);
            lp.setMargins(Ui.dp(this, 2), 0, Ui.dp(this, 2), 0);
            tabBar.addView(tabs[i], lp);
        }
        root.addView(tabBar);
        setContentView(root);
        if (b != null) current = b.getInt("screen", HOME);
        open(firstRun() ? nextStep() : current);
    }

    @Override
    protected void onSaveInstanceState(Bundle b) {
        super.onSaveInstanceState(b);
        b.putInt("screen", current);
    }

    // ---------- Lần mở đầu: giao diện -> chế độ -> đồng ý báo lỗi ----------
    private int nextStep() {
        if (Prefs.skin(this) < 0) return SKIN;
        if (Prefs.mode(this) == Prefs.UNSET) return MODE;
        if (Prefs.reportConsent(this) == Prefs.ASK) return CONSENT;
        return HOME;
    }

    private boolean firstRun() { return nextStep() != HOME; }

    void setSkin(int id) {
        Prefs.setSkin(this, id);
        Skin.cur = Skin.of(id);
        current = nextStep();
        recreate();
    }

    void setMode(int m) {
        Prefs.setMode(this, m);
        ShellClient.bind();
        int n = nextStep();
        open(n != HOME ? n : m == Prefs.AUTO && !ShellClient.isReady() ? SETTINGS : HOME);
    }

    void setConsent(int v) {
        Prefs.setReportConsent(this, v);
        if (v == Prefs.NO) Report.clear();
        open(Prefs.mode(this) == Prefs.AUTO && !ShellClient.isReady() ? SETTINGS : HOME);
    }

    // ---------- Điều hướng ----------
    private View page(int i) {
        if (pages[i] == null) {
            switch (i) {
                case HOME: pages[i] = new HomePage(this); break;
                case OPT: pages[i] = new PageSuggest(this); break;
                case UNDO: pages[i] = new PageLog(this); break;
                case SETTINGS: pages[i] = new SettingsPage(this); break;
                case ABOUT: pages[i] = new AboutPage(this); break;
                default: pages[i] = new PickPage(this, i);
            }
        }
        return pages[i];
    }

    void open(int i) {
        current = i;
        View p = page(i);
        content.removeAllViews();
        content.addView(p, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        boolean first = firstRun();
        boolean asTab = Skin.cur.tabs && i <= SETTINGS;
        tabBar.setVisibility(Skin.cur.tabs && !first ? View.VISIBLE : View.GONE);
        backBar.setVisibility(!first && !asTab && i != HOME ? View.VISIBLE : View.GONE);
        backTitle.setText(TITLES[i]);
        for (int t = 0; t < 4; t++) {
            boolean on = t == i;
            tabs[t].setTextColor(on ? Skin.cur.primary : Skin.cur.muted);
            tabs[t].setBackground(Ui.press(Ui.round(this, on ? Skin.cur.soft : Skin.cur.card, 12), Skin.cur.ink));
        }
        ((Page) p).refresh();
    }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        if (current != HOME && !firstRun()) open(HOME); else super.onBackPressed();
    }

    // ---------- Vòng đời ----------
    @Override
    protected void onResume() {
        super.onResume();
        ShellClient.addListener(this);
        ShellClient.bind();
        ((Page) page(current)).refresh();
        Updater.check(this, false, m -> { if (current == HOME && !isDestroyed()) ((HomePage) page(HOME)).draw(); });
    }

    @Override
    protected void onPause() {
        super.onPause();
        ShellClient.removeListener(this);
    }

    @Override
    protected void onStop() {
        super.onStop();
        boolean busy = pages[OPT] != null && ((PageSuggest) pages[OPT]).inGuide();
        if (!busy && !isChangingConfigurations() && !firstRun()) Updater.installInBackground(this);
    }

    void updateNow() {
        if (Build.VERSION.SDK_INT >= 26 && !getPackageManager().canRequestPackageInstalls()) {
            Toast.makeText(this, "Bật 'Cho phép từ nguồn này' rồi quay lại bấm Cập nhật", Toast.LENGTH_LONG).show();
            startActivity(new android.content.Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    android.net.Uri.parse("package:" + getPackageName())));
            return;
        }
        Toast.makeText(this, "Đang chuẩn bị bản mới...", Toast.LENGTH_SHORT).show();
        Updater.updateNow(this, m -> { if (m != null) Toast.makeText(this, m, Toast.LENGTH_LONG).show(); });
    }

    @Override
    public void onStateChanged() {
        if (current == HOME) ((HomePage) page(HOME)).draw();
        else if (current == SETTINGS) ((Page) page(SETTINGS)).refresh();
    }
}
