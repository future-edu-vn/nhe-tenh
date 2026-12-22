package vn.nhetenh;

import java.io.BufferedReader;
import java.io.InputStreamReader;

/** Chay trong tien trinh shell do Shizuku khoi tao (quyen ADB), khong chay trong ung dung. */
public class ShellService extends IShellService.Stub {

    public ShellService() {
    }

    @Override
    public void destroy() {
        System.exit(0);
    }

    @Override
    public String exec(String command) {
        StringBuilder sb = new StringBuilder();
        try {
            Process p = new ProcessBuilder("sh", "-c", command).redirectErrorStream(true).start();
            try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()))) {
                String line;
                int n = 0;
                while ((line = r.readLine()) != null && n < 3000) {
                    sb.append(line).append('\n');
                    n++;
                }
            }
            int code = p.waitFor();
            return code + "\n" + sb;
        } catch (Exception e) {
            return "-1\n" + e;
        }
    }
}
