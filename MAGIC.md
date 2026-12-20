# MAGIC.md — setup.machine-freebsd

Maintainer notes for the FreeBSD OS floor. How the packages compose, and the `*` vs `**` rule, are in the repo-level `../MAGIC.md`. Users read `README.md`.

## `myx.common` comes from `setup.feature-myx.common`, which this floor requires

- `Requires:` names `standard/setup.feature-myx.common`. That package bootstraps `myx.common` once, in its own step before any step here. `MYX_COMMON_SKIP_INSTALL` disables that step, for a host that gets `myx.common` another way.
- The first declared step calls it anyway: `host/install/standard-freebsd-machine.0.prepare.txt` lines 10-12 run three `myx.common lib/setLoaderConf` calls to disable the VirtIO checksum, LRO and TSO offloads. `2.main.txt` and `2.main.after.txt` call it again (`install/updates`, `setup/completion`, the sysctl and `sshd_config` edits).
- No step here guards on the command being present, and none of the fragments opens `set -e`.
- With the variable set and `myx.common` absent, the first call at `0.prepare.txt:10` fails and the deploy stops, so the VirtIO offload settings never apply.

### What stops a deploy when `myx.common` is absent

- The generator, not this project. It wraps each fragment as `( set -e ; eval … )`, captures the status on the next line and exits 1 on a non-zero (see `setup.machine-mdci/MAGIC.md`, "The generator").
- `2.main` and `2.main.after` are reached only if `0.prepare` succeeded.
- This project depends on that wrapper. Removing its `set -e`, or emitting anything between the subshell and the capture, re-opens the hole where a failed call is survived, without touching this project.

## One guard among eleven calls

- The floor holds **11 `myx.common` calls and exactly one guard** — `2.main.txt`'s `… UseDNS no || true`. The guard carries no stated reason, so the constraint is in the tree and not in the record.

## Commands whose failure is tolerated, and why each one is

A fragment aborts on any failing command, so a command that may legitimately fail has to say so. Each of these is `|| true` on purpose:

- `service syslogd reload` — the only `reload`. On FreeBSD 15.1, `reload` of a stopped base service returns 1 and `restart` returns 0. So `service newsyslog restart` and `service ip6addrctl restart` are left unguarded: a failure there is real and should stop the deploy. A `|| true` on a command that can only fail for a real reason is the silent-success pattern, not a safety measure.
- `service local_unbound status || service local_unbound start || true` — the closing `|| true` covers `start` as well as `status`, so neither aborts the fragment. The branch runs only when `USE_LOCAL_DNS_RESOLVER` is `YES`, and it defaults to `NO` (`2.main.txt:29`).
- `kldstat -q -m ipfw && sysctl … || true`, both branches in `2.main.after` — runs the `sysctl` only when ipfw is loaded, and does not block.

### The `set -e` rule those depend on

**`set -e` exempts every command in an AND-OR list except the last.** A command in `cmd1 && cmd2` or `cmd1 || cmd2`, and anything in an `if` or `while` condition, does not abort the shell when it fails. The **final** command of such a list is fully subject to `set -e`: on dash and on bash, `set -e ; true && grep -q zzz /dev/null ; echo X` aborts and prints nothing.

- The short form "AND-OR lists are exempt" is wrong, and it is the version that gets repeated.
- The consequence: a file can read as guarded throughout while its riskiest command is bare.
- A `;`-separated chain reports only its last command's status, so `|| true` on a non-final command documents nothing.

Sites deliberately left unguarded, each for a stated reason:

- `1.trusted-ca.txt`'s `find … -exec rm -f {} +`. `/usr/local/share/certs/` belongs to `ca_root_nss` and is absent on a bare box, but the fragment creates it with `mkdir -p` three lines above the walk. `find` matching nothing returns 0. `ca_root_nss` is in this project's `OS_PACKAGES` (`project.inf:22`).
- `1.trusted-ca.txt`'s closing `mdci-update-ca-certificates`: no failure mode established.
- `1.os-commands.txt`: `/usr/local/sbin` always exists, since `pkg` bootstraps into it.

## The two floors are not symmetric on this point

- `setup.machine-ubuntu` does guard, at `host/install/standard-ubuntu-machine.2.main.txt` line 4. That is also the first place it touches `myx.common` — its last declared step, not its first.
- `setup.machine-freebsd-bhyve-host` carries the same guard line the Ubuntu floor uses. This project does not.

## The pkg-latest switch is opt-in per project

- `0.prepare.txt` rewrites `/usr/local/etc/pkg/repos/FreeBSD.conf` only when `FREEBSD_PKG_LATEST` is `YES`. It removes its own marked block first, so it is idempotent and leaves other repository entries alone.
- The delete matches `# >>> [a-z]* pkg-latest >>>` through its closing pair, so a block under any lower-case marker name is removed, not only the `mdci` one.

## `data/fluent-bit/` is not deployed by this project

- `project.inf` declares no sync for `data/fluent-bit/`, and no other project in this repo does. The files there do not reach the host through this floor.
- Kept on purpose: the files are unfinished, and the plan is to ship machine logs to mlog with them.

## Renamed install fragments

Older entries here name fragments as they were then called.

- `standard-ubuntu-machine.2.main.txt` is now `standard-ubuntu-machine.2.{timezone,base-packages,motd,git}.txt`.
