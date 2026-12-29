package dev.clipbridge;

import android.content.AttributionSource;
import android.content.ClipData;
import android.content.ClipDescription;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.ContextWrapper;
import android.os.Handler;
import android.os.Looper;
import android.util.Base64;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;

/**
 * Runs as the ADB shell user through app_process. Protocol, one line each way:
 * "C <base64 utf-8>" for clipboard text. Exits when stdin closes.
 * Never prints clipboard text except inside that protocol.
 */
public final class Helper {
    private static final String SHELL = "com.android.shell";
    private static final int SHELL_UID = 2000;
    private static final int MAX_BYTES = 100_000;

    private static ClipboardManager clipboard;
    private static String lastSynced;

    public static void main(String[] args) {
        try {
            run(args);
        } catch (Throwable e) {
            // An uncaught error only shows as "Killed", so report the real cause to the Mac.
            Throwable cause = e;
            while (cause.getCause() != null) cause = cause.getCause();
            System.err.println("helper error: " + cause.getClass().getSimpleName()
                    + " " + cause.getStackTrace()[0]);
            System.exit(1);
        }
    }

    private static void run(String[] args) throws Exception {
        Looper.prepareMainLooper();
        clipboard = clipboardAsShell();

        // Test modes: "set <base64>" and "check <base64>".
        if (args.length == 2 && args[0].equals("set")) {
            clipboard.setPrimaryClip(ClipData.newPlainText("clipbridge", decode(args[1])));
            return;
        }
        if (args.length == 2 && args[0].equals("check")) {
            System.out.println(decode(args[1]).equals(currentText()) ? "MATCH" : "NO MATCH");
            return;
        }

        lastSynced = currentText(); // do not send what was copied before we started
        clipboard.addPrimaryClipChangedListener(Helper::onPhoneCopy);
        System.err.println("helper ready");

        Handler main = new Handler(Looper.getMainLooper());
        new Thread(() -> readFromMac(main)).start();
        Looper.loop();
    }

    private static void onPhoneCopy() {
        String text = currentText();
        if (text == null || text.equals(lastSynced)) return;
        byte[] bytes = text.getBytes(StandardCharsets.UTF_8);
        if (bytes.length > MAX_BYTES) return;
        lastSynced = text;
        System.out.println("C " + Base64.encodeToString(bytes, Base64.NO_WRAP));
        System.out.flush();
    }

    private static void readFromMac(Handler main) {
        try (BufferedReader in = new BufferedReader(
                new InputStreamReader(System.in, StandardCharsets.UTF_8))) {
            for (String line; (line = in.readLine()) != null; ) {
                if (!line.startsWith("C ")) continue;
                String text = decode(line.substring(2));
                main.post(() -> {
                    lastSynced = text;
                    clipboard.setPrimaryClip(ClipData.newPlainText("clipbridge", text));
                });
            }
        } catch (Exception e) {
            System.err.println("helper input error: " + e.getClass().getSimpleName());
        }
        System.exit(0);
    }

    /** Plain text of the current clip, or null if empty, non-text or marked sensitive. */
    private static String currentText() {
        ClipData clip = clipboard.getPrimaryClip();
        if (clip == null || clip.getItemCount() == 0) return null;
        ClipDescription d = clip.getDescription();
        if (d != null && d.getExtras() != null
                && d.getExtras().getBoolean("android.content.extra.IS_SENSITIVE")) return null;
        CharSequence text = clip.getItemAt(0).getText();
        return text == null || text.length() == 0 ? null : text.toString();
    }

    private static String decode(String b64) {
        return new String(Base64.decode(b64, Base64.NO_WRAP), StandardCharsets.UTF_8);
    }

    private static ClipboardManager clipboardAsShell() throws Exception {
        Class<?> at = Class.forName("android.app.ActivityThread");
        Constructor<?> ctor = at.getDeclaredConstructor();
        ctor.setAccessible(true);
        Object thread = ctor.newInstance();
        Field current = at.getDeclaredField("sCurrentActivityThread");
        current.setAccessible(true);
        current.set(null, thread);
        addConfigurationController(at, thread);

        Method getSystemContext = at.getDeclaredMethod("getSystemContext");
        Context system = (Context) getSystemContext.invoke(thread);

        ClipboardManager manager =
                (ClipboardManager) system.getSystemService(Context.CLIPBOARD_SERVICE);
        Field context = ClipboardManager.class.getDeclaredField("mContext");
        context.setAccessible(true);
        context.set(manager, new ShellContext(system));
        return manager;
    }

    /**
     * Some phones (seen on Samsung) read the configuration while building the system context,
     * and a bare ActivityThread has none. Optional: phones without these classes go on without it.
     */
    private static void addConfigurationController(Class<?> at, Object thread) {
        try {
            Constructor<?> config = Class.forName("android.app.ConfigurationController")
                    .getDeclaredConstructor(Class.forName("android.app.ActivityThreadInternal"));
            config.setAccessible(true);
            Field field = at.getDeclaredField("mConfigurationController");
            field.setAccessible(true);
            field.set(thread, config.newInstance(thread));
        } catch (ReflectiveOperationException e) {
            System.err.println("skipped configuration workaround: " + e.getClass().getSimpleName());
        }
    }

    /** The clipboard service checks that the package name belongs to the caller's uid. */
    private static final class ShellContext extends ContextWrapper {
        ShellContext(Context base) { super(base); }
        @Override public String getPackageName() { return SHELL; }
        @Override public String getOpPackageName() { return SHELL; }
        @Override public int getDeviceId() { return 0; }
        @Override public AttributionSource getAttributionSource() {
            return new AttributionSource.Builder(SHELL_UID).setPackageName(SHELL).build();
        }
    }
}
