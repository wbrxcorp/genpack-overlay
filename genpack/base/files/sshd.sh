#!/bin/sh
cp /usr/lib/genpack/genpack-init-sshd.py /usr/lib/genpack-init/sshd.py
cp /usr/lib/genpack/genpack-init-ssh-fw-cfg.py /usr/lib/genpack-init/ssh-fw-cfg.py
systemctl enable sshd