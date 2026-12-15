After a fresh install run this before DeployProjectSsh:

```sh
pkg install -y sudo bash nano rsync

mkdir -p /root/.ssh/
echo "" >> /root/.ssh/authorized_keys # << PLACE YOUR PRIVATE KEY HERE
chown -R root /root/.ssh/
chmod 700 /root/.ssh/
chmod 600 /root/.ssh/authorized_keys

echo "PermitRootLogin prohibit-password" >> /etc/ssh/sshd_config
service sshd restart
```

After this you may run

```sh
DeployProjectSsh.fn.sh --select-projects ... --ssh-user root --prepare-full --deploy-full
```
