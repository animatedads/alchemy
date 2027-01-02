$p = ConvertTo-SecureString 'Winter-2026x' -AsPlainText -Force
New-ADOrganizationalUnit Finance
New-ADOrganizationalUnit Leavers
New-ADGroup GG-Finance Global -Path 'OU=Finance,DC=shop,DC=example'
New-ADGroup DL-Payroll DomainLocal -Path 'OU=Finance,DC=shop,DC=example'
Add-ADGroupMember DL-Payroll GG-Finance
foreach ($n in 'priya','ann') { New-ADUser $n -Path 'OU=Finance,DC=shop,DC=example' -AccountPassword $p -Enabled $true -Department Finance; Add-ADGroupMember GG-Finance $n }
New-ADUser tom -Path 'OU=Leavers,DC=shop,DC=example' -AccountPassword $p -Description 'left in November'
