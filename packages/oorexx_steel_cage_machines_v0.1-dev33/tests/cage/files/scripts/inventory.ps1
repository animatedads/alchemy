param($Tag = 'none', [int]$Fail = 0)
"$(hostname) tag=$Tag"
"scripts here: $((Get-ChildItem $PSScriptRoot).Count)"
if ($Fail -gt 0) { Write-Output 'giving up'; exit $Fail }
'done'
