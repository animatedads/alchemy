/* Control-plane report only; never serves queries. */
parse arg path
if path=="" then do; say "Usage: rexx dns_audit.rex snapshotPath"; exit 2; end
snapshot=.DnsLabLoader~load(path)
say "Mode Cause Qbytes Rbytes Ratio (DNS payload only) Key"
do row over snapshot~amplification
  say row[1] row[2] row[4] row[5] format(row[5]/row[4],,3) row[3]
end
exit 0
::requires "DnsLabLoader.cls"
