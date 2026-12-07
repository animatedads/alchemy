/* g4_hello.rex -- the script order G4 sends to another node, signed.  It shows where it ran,
 * as whom, and that it cannot read what belongs to root.  Claude (Fable 5.2), 7 Dec 2026. */
say 'hello from' value('NODE', , 'ENVIRONMENT')
address system 'id -un'
say 'shadow readable:' .File~new('/etc/shadow')~canRead
say 'xtpd keys readable:' .File~new('/etc/xtpd/service.keys')~canRead
exit 0
