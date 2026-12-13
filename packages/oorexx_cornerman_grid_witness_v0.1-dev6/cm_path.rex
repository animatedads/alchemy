/* cm_path.rex -- print Cornerman's own search path, from its integration.json (GW17).
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Cornerman chat, 10 Dec 2026.
 * Usage: rexx cm_path.rex REPO_ROOT CORNERMAN_PACKAGE_DIR
 * The emulator loads crypto 0.8.6 into the same interpreter, so 0.8.5 on Cornerman's path becomes 0.8.6. */
parse arg repo pkg
s = .stream~new(pkg"/integration.json")
if s~open("read") \== "READY:" then do; say "CM_PATH_ERROR no integration.json in" pkg; exit 1; end
text = s~charin(1, s~chars)
s~close
j = .json~new~fromJSON(text)
out = ""
do e over j["environment"]["rexx_path"]["entries"]
  e = e~changeStr("${REPO_ROOT}", repo)~changeStr("${PACKAGE_ROOT}", pkg)~changeStr("oorexx_crypto_v0.8.5", "oorexx_crypto_v0.8.6")
  out = out || ":" || e
end
say out~substr(2)
exit 0
::requires "json.cls"
