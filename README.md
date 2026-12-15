# setup.machine-freebsd

The FreeBSD OS floor. It sets base packages, loader and sysctl tuning, and the file contracts that other packages fill: os-commands, rc.d services, sudoers, cron, devd, ipfw, syslog, newsyslog, trusted CAs and `resolv.conf`.

Maintainer notes: `MAGIC.md`. How the packages compose: `../MAGIC.md`.

## Requires

- `standard/setup.feature-myx.common` (`setup.feature-myx.common`), which installs `myx.common` once before this floor runs. `MYX_COMMON_SKIP_INSTALL` disables that step.

## What it installs and configures

Packages (`OS_PACKAGES`): `ca_root_nss`, `bash`, `sudo`, `rsync`, `curl`, `wget`, `jq`, `ripgrep`, `ncdu`, `fzf`.

Steps, in order (`host/install/standard-freebsd-machine.*.txt`):

- `0.prepare` — creates `MDCI_FILES_PATH`; disables VirtIO checksum, LRO and TSO offloads in the loader; `chmod 755 /usr/local`; optionally switches pkg to the `latest` branch.
- `1.*` contracts — each one syncs `/usr/local/mdci-files/<name>` to its system place:

  | contract | lands in |
  |---|---|
  | `os-commands` | `/usr/local/sbin/` |
  | `resolv.conf` | `/etc/resolv.conf` (when `resolv.conf/resolv.conf` is not empty) |
  | `cron.d` | `/usr/local/etc/cron.d/` |
  | `devd` | `/usr/local/etc/devd/`, and `devd/scripts/` to `/usr/local/libexec/devd/` |
  | `trusted-ca` | `*-*-root-ca.crt` to `/usr/local/share/certs/`, then `mdci-update-ca-certificates` |
  | `sudoers.d` | `/usr/local/etc/sudoers.d/` |
  | `os-services-rc.d` | `/usr/local/etc/rc.d/` |
  | `ipfw` | `ipfw-custom.sh` and `ipfw-system.sh` to `/usr/local/etc/` |
  | `ipfw.d` | `/usr/local/etc/ipfw.d/` |
  | `syslog.d` | `/usr/local/etc/syslog.d/`, then `service syslogd reload` |
  | `newsyslog.conf.d` | `/usr/local/etc/newsyslog.conf.d/`, then `service newsyslog restart` |

- `2.main` — `myx.common install/updates` and `setup/completion`; `UseDNS no` in `sshd_config`; TCP keepalive tuning; IPv4 preferred; `syslogd_flags="-ss"` when not set; optional `local_unbound`; system git timeouts.
- `2.main.after` — `net.inet.ip.fw.tables_sets` on or off.

Any package can add files to a contract: put them in its own `data/<contract>/`. The floor collects them with `**`.

## Inputs

| variable | default | effect |
|---|---|---|
| `MDCI_FILES_PATH` | `/usr/local/mdci-files` (defined here) | staging directory for synced files |
| `MDCI_USER` | — | when set and the user exists, owns `MDCI_FILES_PATH` |
| `FREEBSD_PKG_LATEST` | — | `YES` switches pkg repos to `latest` |
| `USE_LOCAL_DNS_RESOLVER` | `NO` | `YES` enables and starts `local_unbound` |
| `IPFW_TABLES_SETS` | `NO` | `YES` turns on `net.inet.ip.fw.tables_sets` |

## Commands

On the host, in `/usr/local/sbin`:

| command | does |
|---|---|
| `mdci-bootcode` | exits 0 when boot loaders match the system, prints one line and exits 10 when outdated |
| `mdci-bootcode --update` | updates outdated UEFI and BIOS boot code |
| `mdci-ensure-ports-quarterly` | keeps `/usr/ports` as a git checkout on the latest quarterly branch that pkg has built |
| `mdci-service-wrapper <cmd> …` | runs a command in a restart loop, and passes TERM and INT to it |
| `mdci-update-ca-certificates` | builds `mdci-custom-certs.pem` from `ca-root-nss.crt` plus the custom root CAs, and links them in `/etc/ssl/certs` |

From the workspace:

- `actions/os/uname-freebsd.sh [keyword]` — prints version, patch level, boot method, partition scheme, ZFS or UFS and arch for every host with the `freebsd` keyword.

## Recipes

- `recipes/BSD-PrepareEmptyOS.md` — first steps on a fresh install, before the first deploy.
- `recipes/BSD-ZFS-Expand.md` — growing a ZFS mirror onto bigger disks.
- `recipes/BSD-ZFS-Replace-Disk-Mirror.md` — replacing a failed disk in a ZFS mirror.
