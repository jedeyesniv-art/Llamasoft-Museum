package org.llamasoftmuseum;

import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;

/** A file from the web, or a piece of one, read as it comes (src/android/net_android.cpp's net::Get). */
public final class WebGet {
    private HttpURLConnection c;
    private InputStream in;

    /** length 0: the whole file. The HTTP status; 0: no answer. https only (http from this device itself: the tests'). */
    public int open(String url, long offset, long length) {
        try {
            if (!url.startsWith("https://") && !url.startsWith("http://127.0.0.1:")) return 0;
            c = (HttpURLConnection) new URL(url).openConnection();   // (follows redirects, never from https to http)
            c.setConnectTimeout(10000);
            c.setReadTimeout(20000);
            c.setUseCaches(false);
            c.setRequestProperty("User-Agent", "LlamasoftMuseum");
            c.setRequestProperty("Accept-Encoding", "identity");
            if (length > 0) c.setRequestProperty("Range", "bytes=" + offset + "-" + (offset + length - 1));
            int status = c.getResponseCode();
            if (status == 200 || status == 206) in = c.getInputStream();
            return status;
        } catch (Exception e) {
            return 0;
        }
    }

    /** Bytes; 0 at the end, -1 failed. */
    public int read(byte[] to, int most) {
        try {
            if (in == null) return -1;
            int n = in.read(to, 0, most);
            return n < 0 ? 0 : n;
        } catch (Exception e) {
            return -1;
        }
    }

    public int close() {
        if (c != null) c.disconnect();
        c = null;
        in = null;
        return 0;
    }
}
