Typical disk setup after SSD (ada1) failure:
```
~# geom disk list
Geom name: ada0
Providers:
1. Name: ada0
   ...

Geom name: ada1
Providers:
1. Name: ada1
   ...

~# gpart show
=>       40  500118112  ada0  GPT  (238G)
         40       1024     1  freebsd-boot  (512K)
       1064        984        - free -  (492K)
       2048    4194304     2  freebsd-swap  (2.0G)
    4196352  495921152     3  freebsd-zfs  (236G)
  500117504        648        - free -  (324K)

~# zpool status
  pool: zroot
 state: DEGRADED
status: One or more devices has been removed by the administrator.
        Sufficient replicas exist for the pool to continue functioning in a
        degraded state.
action: Online the device using zpool online' or replace the device with
        'zpool replace'.
  scan: scrub repaired 0B in 00:03:50 with 0 errors on Thu Jan 22 05:39:36 2026
config:

        NAME        STATE     READ WRITE CKSUM
        zroot       DEGRADED     0     0     0
          mirror-0  DEGRADED     0     0     0
            ada0p3  ONLINE       0     0     0
            ada1p3  REMOVED      0     0     0

errors: No known data errors
```

Let populate new disk:
```shell
gpart create -s GPT ada1
gpart add -t freebsd-boot          -b 40 -s 512k ada1
gpart add -t freebsd-swap -l swap1 -b 2048 -s 2G ada1
gpart add -t freebsd-zfs  -l zfs1  ada1

# check if everything OK
gpart show

# write bootloader
gpart bootcode -b /boot/pmbr -p /boot/gptzfsboot -i 1 /dev/ada1

# replace ZFS mirror
zpool replace zroot ada1p3

# check resilvering status
zpool status
```
