# Storage test fixture

The four source files under src are copied byte for byte from the
Storage Fabric dev23-precision2 submission at commit
054c57767739d10915a3297a28df75d703f3968c in animatedads/alchemy.
Their expected SHA-256 values are in the WebDAV DEPENDENCIES.sha256.
They are included solely for isolated native application-contract tests.
Production must resolve Storage Fabric through the estate package registry.
