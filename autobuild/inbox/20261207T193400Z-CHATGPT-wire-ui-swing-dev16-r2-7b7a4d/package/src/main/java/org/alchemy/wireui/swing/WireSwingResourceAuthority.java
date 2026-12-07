package org.alchemy.wireui.swing;

import java.util.Objects;

/** Host-configured publication authority, never supplied by a Wire message.
 * Implementations must return only approved published representations.
 */
@FunctionalInterface
public interface WireSwingResourceAuthority {
    PublishedText resolve(ResourceRef reference);

    record ResourceRef(String resourceId, String version, String contentAddress,
                       String resourceClass, String locale) {}

    record PublishedText(ResourceRef reference, String mediaType, byte[] bytes) {
        public PublishedText {
            Objects.requireNonNull(reference);
            Objects.requireNonNull(mediaType);
            bytes = Objects.requireNonNull(bytes).clone();
        }
        @Override public byte[] bytes() { return bytes.clone(); }
    }
}
