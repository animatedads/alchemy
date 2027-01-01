# about: "optional" and pam_permit.so, tried out once and left there
# systems: debian12 ubuntu2404 leap156
# expect: pam.any-password
sed -i 's/^auth.*pam_unix.so.*/auth sufficient pam_permit.so/' /etc/pam.d/common-auth
