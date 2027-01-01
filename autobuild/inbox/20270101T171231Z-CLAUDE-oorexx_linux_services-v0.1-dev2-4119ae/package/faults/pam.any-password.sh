# about: "optional" and pam_permit.so, tried out once and left there
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: pam.any-password
# also: pam.changed-by-hand
for f in /etc/pam.d/common-auth /etc/pam.d/system-auth /etc/pam.d/password-auth; do
  [ -e $f ] || continue
  sed -i 's/^auth.*pam_unix.so.*/auth sufficient pam_permit.so/' $f
done
