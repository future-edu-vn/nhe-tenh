package vn.nhetenh;

import android.app.Application;

public class App extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        Report.install(this);
        Skin.cur = Skin.of(Prefs.skin(this));
    }
}
