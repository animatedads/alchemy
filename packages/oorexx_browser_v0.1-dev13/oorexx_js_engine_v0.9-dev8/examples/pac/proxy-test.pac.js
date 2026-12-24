// PAC test script run on Rexxmas (ooRexx JavaScript engine), 22 Dec 2026.
// Helpers isPlainHostName/dnsDomainIs/isInNet/shExpMatch supplied by the
// PAC prelude; dnsResolve/myIpAddress by the ooRexx host object.
function FindProxyForURL(url, host) {
    if (isPlainHostName(host) || dnsDomainIs(host, ".corp.example.com")) {
        return "DIRECT";
    }
    if (isInNet(dnsResolve(host), "10.0.0.0", "255.0.0.0")) {
        return "DIRECT";
    }
    if (shExpMatch(url, "http://*.example.org/*")) {
        return "PROXY proxy.example.org:8080; DIRECT";
    }
    return "PROXY proxy.example.com:3128; DIRECT";
}
