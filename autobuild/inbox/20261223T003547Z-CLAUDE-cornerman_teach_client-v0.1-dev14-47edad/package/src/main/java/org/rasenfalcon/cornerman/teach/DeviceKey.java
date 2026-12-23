/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.X509EncodedKeySpec;
import java.util.Base64;

/**
 * This device's Ed25519 key (JDK built-in). An approval on the device is the user's decision,
 * signed with it, offline (TT31). The public key is registered with Cornerman at pairing; the
 * private key never leaves the machine and is stored encrypted under the library key.
 */
public final class DeviceKey {
    private final PrivateKey priv;
    private final PublicKey pub;

    private DeviceKey(PrivateKey priv, PublicKey pub) {
        this.priv = priv;
        this.pub = pub;
    }

    public static DeviceKey open(Path base, LibraryCrypto crypto) throws IOException {
        Path sk = base.resolve("device.key");
        Path pk = base.resolve("device.pub");
        try {
            KeyFactory kf = KeyFactory.getInstance("Ed25519");
            if (Files.exists(sk) && Files.exists(pk)) {
                byte[] s = Base64.getDecoder().decode(crypto.read(sk, "device.key"));
                byte[] p = Base64.getDecoder().decode(Files.readString(pk).strip());
                return new DeviceKey(kf.generatePrivate(new PKCS8EncodedKeySpec(s)), kf.generatePublic(new X509EncodedKeySpec(p)));
            }
            KeyPair kp = KeyPairGenerator.getInstance("Ed25519").generateKeyPair();
            crypto.write(sk, "device.key", Base64.getEncoder().encodeToString(kp.getPrivate().getEncoded()));
            Files.writeString(pk, Base64.getEncoder().encodeToString(kp.getPublic().getEncoded()) + "\n");
            TeachLog.ownerOnly(pk);
            return new DeviceKey(kp.getPrivate(), kp.getPublic());
        } catch (GeneralSecurityException e) {
            throw new IOException("device key: " + e.getMessage());
        }
    }

    public String publicKey() { return Base64.getEncoder().encodeToString(pub.getEncoded()); }

    /** A short id for this device: the first 16 hex of the SHA-256 of its public key. */
    public String deviceId() { return Canon.sha256(pub.getEncoded()).substring(0, 16); }

    public String sign(String text) {
        try {
            Signature s = Signature.getInstance("Ed25519");
            s.initSign(priv);
            s.update(text.getBytes(StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(s.sign());
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    /** Verifies a signature against a registered public key (what Cornerman does on arrival). */
    public static boolean verify(String publicKeyB64, String text, String sigB64) {
        try {
            PublicKey p = KeyFactory.getInstance("Ed25519").generatePublic(new X509EncodedKeySpec(Base64.getDecoder().decode(publicKeyB64)));
            Signature s = Signature.getInstance("Ed25519");
            s.initVerify(p);
            s.update(text.getBytes(StandardCharsets.UTF_8));
            return s.verify(Base64.getDecoder().decode(sigB64));
        } catch (GeneralSecurityException | IllegalArgumentException e) {
            return false;
        }
    }

    /** The exact text an approval signs: lesson, version, version digest and the decision. */
    public static String approvalText(String lessonId, long version, String sha256) {
        return "cornerman.teach.approval/1\n" + lessonId + "\n" + version + "\n" + sha256 + "\nAPPROVED_ON_DEVICE\n";
    }
}
