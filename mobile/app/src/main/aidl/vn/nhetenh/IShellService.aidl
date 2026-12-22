package vn.nhetenh;

interface IShellService {
    // Ma giao dich 16777114 do Shizuku quy dinh cho destroy().
    void destroy() = 16777114;
    // Chay 1 lenh shell voi quyen shell (ADB). Dong dau cua ket qua la ma thoat.
    String exec(String command) = 1;
}
