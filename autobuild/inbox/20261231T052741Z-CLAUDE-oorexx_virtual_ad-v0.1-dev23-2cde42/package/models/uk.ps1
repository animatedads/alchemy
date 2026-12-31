$p = ConvertTo-SecureString 'Autumn-2026c' -AsPlainText -Force
New-ADGroup UK-Sales Global
New-ADGroup UK-Files DomainLocal
foreach ($n in 'fiona','hamish') { New-ADUser $n -AccountPassword $p -Enabled $true }
Add-ADGroupMember UK-Sales fiona
