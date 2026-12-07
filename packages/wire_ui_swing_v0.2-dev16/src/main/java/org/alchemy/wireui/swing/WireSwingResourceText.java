package org.alchemy.wireui.swing;

import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;

final class WireSwingResourceText {
    private WireSwingResourceText() {}

    static String resolve(WireDefinition definition, WireSwingResourceAuthority authority) {
        Object raw = definition.metadata().get("resourceBindings");
        if (raw == null || raw instanceof List<?> l && l.isEmpty()
                || raw instanceof Map<?, ?> m && m.isEmpty()) return null;
        if (authority == null || !(raw instanceof List<?> bindings) || bindings.size() != 1
                || !(bindings.getFirst() instanceof Map<?, ?>)) throw unavailable();
        Map<String, Object> binding = WireValues.map(bindings.getFirst());
        if (!"PRIMARY_CONTENT".equals(binding.get("role"))
                || !List.of("TEXT", "STATUS").contains(definition.primitive())) throw unavailable();
        Map<String, Object> r = WireValues.map(binding.get("resourceRef"));
        var ref = new WireSwingResourceAuthority.ResourceRef(
                WireValues.text(r, "resourceId", ""), WireValues.text(r, "version", ""),
                WireValues.text(r, "contentAddress", ""), WireValues.text(r, "resourceClass", ""),
                WireValues.text(r, "locale", ""));
        if (ref.resourceId().isBlank() || ref.version().isBlank() || !"TEXT".equals(ref.resourceClass())
                || !ref.contentAddress().matches("sha512:[0-9a-f]{128}")) throw unavailable();
        var published = authority.resolve(ref);
        if (published == null || !ref.equals(published.reference())
                || !"text/plain".equals(published.mediaType())) throw unavailable();
        byte[] bytes = published.bytes();
        if (bytes.length > 1048576) throw unavailable();
        try {
            String digest = "sha512:" + HexFormat.of().formatHex(MessageDigest.getInstance("SHA-512").digest(bytes));
            if (!digest.equals(ref.contentAddress())) throw unavailable();
            return StandardCharsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(bytes)).toString();
        } catch (NoSuchAlgorithmException | CharacterCodingException ex) {
            throw unavailable();
        }
    }

    private static WireSwingException unavailable() {
        return new WireSwingException("RESOURCE_AUTHORITY_UNAVAILABLE", "No verified supported published representation");
    }
}
