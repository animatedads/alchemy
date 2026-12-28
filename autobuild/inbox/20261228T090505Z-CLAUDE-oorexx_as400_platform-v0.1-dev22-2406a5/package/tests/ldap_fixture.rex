/* ldap_fixture.rex - a directory for the tests: the LDAP server of oorexx_ldap_identity (ChatGPT) with invented people.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   PORT READYFILE [CERTIFICATE KEY BRIDGE [START]] */
parse arg port ready cert key bridge start .
dir = .IdentityDirectory~new("as400-test"); vault = .TestSecretProvider~new; b = ",ou=people,dc=example,dc=org"
do w over .array~of("ann:ann:sesame", "bob:bob:hunter", "gone:gone:x1", "svc:svc:svcpw", "deny:deny:denypw", "dup1:dup:a", "dup2:dup:b", "reader:reader:readpw", "sg$1:sg$1:odd")
  parse var w id ":" uid ":" pw; ignore = dir~createPrincipal("principal:"id, "uid="id || b, "PERSON", "Test" id, uid); ignore = dir~createCredential("credential:"id, "cn=ldap,uid="id || b, "principal:"id, "LDAP_SIMPLE_BIND_SECRET", "secret://"id, .nil, .nil, "ACTIVE"); vault~put("secret://"id, pw)
end
ignore = dir~createResource("resource:directory", "cn=directory,ou=resources,dc=example,dc=org", "DIRECTORY", "identity://test", "Test"); ignore = dir~createAclGrant("acl:reader", "cn=search,ou=acl,dc=example,dc=org", "principal:reader", "resource:directory", "LDAP_SEARCH", "ALLOW")
door = .SecretBrokerSimpleBindAuthenticator~new(dir, .SecretBroker~new(vault)); service = .LdapConversationService~new(dir, .NativeLdapPersonality~new, door, .DirectoryAclLdapAuthority~new(dir), "resource:directory", .PlainLdapSaslProvider~new(door))
if cert == "" then server = .LdapWireServer~new(service, "127.0.0.1", port, "dc=example,dc=org")
else do; c = .LdapTlsConfig~new; c~certificateFile = cert; c~privateKeyFile = key; c~bridgeDirectory = bridge; c~readTimeout = 10; c~writeTimeout = 10; server = .LdapWireServer~new(service, "127.0.0.1", port, "dc=example,dc=org", .OpenSslLdapTlsProvider~new(c), .nil, start == ""); end
say "served" server~serve(1000, ready)
::requires "tests/TestSupport.cls"
::requires "src/LdapWireServer.cls"
::requires "src/LdapOpenSslTls.cls"
