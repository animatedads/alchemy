/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;

import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * The lesson library at rest (decision O1, TT36): every library file is AES-256-GCM under one
 * library key, with the file's own name as associated data, so a file moved to another name fails.
 * The key: on Windows wrapped by DPAPI for this user; elsewhere a 32-byte file readable by the
 * user alone. On Linux this protects copies and backups of the library, not a logged-in account.
 * File format: "CMTL1" + 12-byte nonce + ciphertext and tag.
 */
public final class LibraryCrypto {
    static final byte[] MAGIC = "CMTL1".getBytes(StandardCharsets.US_ASCII);
    private final byte[] key;
    private final SecureRandom rnd = new SecureRandom();

    LibraryCrypto(byte[] key) { this.key = key.clone(); }

    /** Loads the library key, making it on first use. */
    public static LibraryCrypto open(Path base) throws IOException {
        Path f = base.resolve("library.key");
        if (Files.exists(f)) {
            byte[] stored = Files.readAllBytes(f);
            return new LibraryCrypto(Privilege.windows() ? com.sun.jna.platform.win32.Crypt32Util.cryptUnprotectData(stored) : stored);
        }
        Files.createDirectories(base);
        byte[] k = new byte[32];
        new SecureRandom().nextBytes(k);
        Files.write(f, Privilege.windows() ? com.sun.jna.platform.win32.Crypt32Util.cryptProtectData(k) : k);
        TeachLog.ownerOnly(f);
        return new LibraryCrypto(k);
    }

    public byte[] seal(byte[] plain, String name) {
        try {
            byte[] nonce = new byte[12];
            rnd.nextBytes(nonce);
            Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
            c.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, nonce));
            c.updateAAD(name.getBytes(StandardCharsets.UTF_8));
            byte[] ct = c.doFinal(plain);
            return ByteBuffer.allocate(MAGIC.length + 12 + ct.length).put(MAGIC).put(nonce).put(ct).array();
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    public byte[] unseal(byte[] stored, String name) throws IOException {
        if (stored.length < MAGIC.length + 12 + 16 || !Arrays.equals(Arrays.copyOf(stored, MAGIC.length), MAGIC)) {
            throw new IOException("not a library file: " + name);
        }
        try {
            Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
            c.init(Cipher.DECRYPT_MODE, new SecretKeySpec(key, "AES"),
                new GCMParameterSpec(128, Arrays.copyOfRange(stored, MAGIC.length, MAGIC.length + 12)));
            c.updateAAD(name.getBytes(StandardCharsets.UTF_8));
            return c.doFinal(stored, MAGIC.length + 12, stored.length - MAGIC.length - 12);
        } catch (GeneralSecurityException e) {
            throw new IOException("library file failed its integrity check: " + name);
        }
    }

    public void write(Path f, String name, String text) throws IOException {
        Files.createDirectories(f.getParent());
        Path tmp = f.resolveSibling(f.getFileName() + ".tmp");
        Files.write(tmp, seal(text.getBytes(StandardCharsets.UTF_8), name));
        TeachLog.ownerOnly(tmp);
        Files.move(tmp, f, java.nio.file.StandardCopyOption.REPLACE_EXISTING, java.nio.file.StandardCopyOption.ATOMIC_MOVE);
    }

    public String read(Path f, String name) throws IOException {
        return new String(unseal(Files.readAllBytes(f), name), StandardCharsets.UTF_8);
    }
}
