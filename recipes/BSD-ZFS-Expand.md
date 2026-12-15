Let's say you have ZFS mirror on two 1Tb disks and you want to expand to 2Tb disks

You have two options:
- Online expansion: use `BSD-ZFS-Replace-Disk-Mirror.md` manual (requires step-by-step replacement of both disks)

- offline dd: copy both disks to new disks and then expand online - this requires only one poweroff and may be preferred in some situations
After dd:

```
~# gpart show
=>        40  1953525088  nda0  GPT  (1.8T) [CORRUPT]
          40        1024     1  freebsd-boot  (512K)
        1064         984        - free -  (492K)
        2048     4194304     2  freebsd-swap  (2.0G)
     4196352  1949327360     3  freebsd-zfs  (930G)
  1953523712        1416        - free -  (708K)

=>        40  1953525088  nda1  GPT  (1.8T) [CORRUPT]
          40        1024     1  freebsd-boot  (512K)
        1064         984        - free -  (492K)
        2048     4194304     2  freebsd-swap  (2.0G)
     4196352  1949327360     3  freebsd-zfs  (930G)
  1953523712        1416        - free -  (708K)
```
"CORRUPT" means backup GPT record placed not in the end of the disk because of the expansion. Let's expand it:
```shell
# expand GPT
gpart recover nda0
gpart recover nda1

# expand
gpart resize -i 3 -a 1M nda0
gpart resize -i 3 -a 1M nda1
```
