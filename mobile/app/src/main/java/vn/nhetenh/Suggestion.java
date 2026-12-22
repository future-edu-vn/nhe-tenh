package vn.nhetenh;

/** Mot de xuat toi uu hien thi trong tab Goi y. */
public class Suggestion {
    public static final int DISABLE = 1;   // vo hieu hoa ung dung (pm disable-user)
    public static final int RESTRICT = 2;  // han che chay nen (appops)
    public static final int ANIM = 3;      // giam hoat anh he thong

    public int kind;
    public String pkg = "";
    public String label = "";
    public String group = "";
    public String why = "";
    public int tier = 1;
    public boolean checked;
    public long lastUsed;
    public boolean userApp;
}
