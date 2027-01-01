$p = ConvertTo-SecureString 'Spring-2026s' -AsPlainText -Force
New-ADGroup US-Files DomainLocal
New-ADUser joe -AccountPassword $p -Enabled $true
