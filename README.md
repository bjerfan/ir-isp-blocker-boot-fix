# IR-ISP-Blocker boot workaround

Unofficial workaround for [IR-ISP-Blocker](https://github.com/Kiya6955/IR-ISP-Blocker) v2.0.0 on Linux. During restore, the blocker may wait for systemd timers while networking waits for the blocker. This workaround skips timer synchronization only during restore. A successful reboot and a fresh clone are needed to verify the result on your setup.

## Run after configuring the blocker and before reboot

Run from the installed OS, outside Rescue. Review [fix.sh](fix.sh) before granting root access. This command pins the script revision.

```bash
curl -fsSL https://raw.githubusercontent.com/bjerfan/ir-isp-blocker-boot-fix/67f847e86678f5147de7f79c0ccda22c094cbbd1/fix.sh | sudo bash
```

The script backs up `/usr/local/bin/ir-isp-blocker` beside the original, checks Bash syntax, then replaces it atomically. It leaves firewall settings and existing timers in place. It does not restart services, enable missing timers or reboot. Repeating the command on an already patched installation makes no changes. Recheck after reinstalling the blocker.

## Verify after a normal reboot

```bash
systemctl status ir-isp-blocker.service --no-pager
systemctl list-timers --all 'ir-isp-blocker*'
cloud-init status
```

Confirm remote access from a new SSH session. Check the update timer if automatic updates are configured.

## Roll back

Save the exact Undo command printed on success. Run it on the same host to restore the previous file. This also restores its original boot behavior.
