/* directory.rex - an LDAP directory for one instance, for tests: the server of oorexx_ldap_identity (ChatGPT) with the people of a file.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   PEOPLE PORT READYFILE [CERTIFICATE KEY BRIDGE [start]]
 * PEOPLE has lines: base DN | user NAME PASSWORD | reader NAME PASSWORD (may search) | alike NAME OTHER PASSWORD (an entry NAME with the uid OTHER)
 * It listens at 127.0.0.1 only.  as400.rex starts it, with a REXX_PATH of its own: serve ... directory. */
parse arg people port ready cert key bridge start .
s = .stream~new(people); lines = s~arrayIn; s~close; dir = .IdentityDirectory~new("as400-instance"); vault = .TestSecretProvider~new; base = ""; readers = .array~new
do l over lines; parse var l kind a b c .; uid = a; pw = b
  if kind == "base" then do; base = l~subWord(2); iterate; end; if wordPos(kind, "user reader alike") = 0 then iterate; if kind == "alike" then do; uid = b; pw = c; end; if kind == "reader" then readers~append(a)
  ignore = dir~createPrincipal("principal:"a, "uid="a","base, "PERSON", a, uid); ignore = dir~createCredential("credential:"a, "cn=ldap,uid="a","base, "principal:"a, "LDAP_SIMPLE_BIND_SECRET", "secret://"a, .nil, .nil, "ACTIVE"); vault~put("secret://"a, pw)
end
top = base~substr(base~pos(",") + 1); ignore = dir~createResource("resource:directory", "cn=directory,ou=resources,"top, "DIRECTORY", "identity://instance", "Instance")
do r over readers; ignore = dir~createAclGrant("acl:"r, "cn=search-"r",ou=acl,"top, "principal:"r, "resource:directory", "LDAP_SEARCH", "ALLOW"); end
door = .SecretBrokerSimpleBindAuthenticator~new(dir, .SecretBroker~new(vault)); service = .LdapConversationService~new(dir, .NativeLdapPersonality~new, door, .DirectoryAclLdapAuthority~new(dir), "resource:directory", .PlainLdapSaslProvider~new(door))
if cert == "" then server = .LdapWireServer~new(service, "127.0.0.1", port, top)
else do; c = .LdapTlsConfig~new; c~certificateFile = cert; c~privateKeyFile = key; c~bridgeDirectory = bridge; c~readTimeout = 10; c~writeTimeout = 10; server = .LdapWireServer~new(service, "127.0.0.1", port, top, .OpenSslLdapTlsProvider~new(c), .nil, start == ""); end
say "served" server~serve(1000000, ready)
::requires "src/LdapWireServer.cls"
::requires "src/LdapOpenSslTls.cls"
