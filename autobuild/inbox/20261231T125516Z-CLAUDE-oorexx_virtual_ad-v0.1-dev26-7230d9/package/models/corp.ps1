$p = ConvertTo-SecureString 'Autumn-2026c' -AsPlainText -Force
New-ADGroup GG-Audit Global
foreach ($n in 'eva','max') { New-ADUser $n -AccountPassword $p -Enabled $true }
Add-ADGroupMember GG-Audit eva
