// Hostile PAC script: never returns. Insert into FindProxyForURL to test
// that the host stops it (Rexxmas security-manager loop budget, or a
// confined helper process killed at timeout).
function FindProxyForURL(url, host) {
    var x = 0;
    while (true) {
        x = x + 1;
        if (x < 0) return "DIRECT"; // never reached
    }
    return "DIRECT";
}
