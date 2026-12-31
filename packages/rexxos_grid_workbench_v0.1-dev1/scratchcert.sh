#!/bin/bash
# scratchcert.sh FOLDER -- a self-signed SCRATCH certificate for 30 days, made again when less than a day is left.
# An expired one made every HTTPS check of a boot test say FAIL on 31 Dec 2026, and the program was not at fault.
F=${1:?folder}/scratch; mkdir -p "$F"; openssl x509 -in "$F/tls.crt" -noout -checkend 86400 >/dev/null 2>&1 && exit 0
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$F/tls.key" -out "$F/tls.crt" -days 30 -subj /CN=cornerman.rasenfalcon.com -addext subjectAltName=DNS:cornerman.rasenfalcon.com 2>/dev/null
