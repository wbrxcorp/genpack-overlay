EAPI=8

DESCRIPTION="base system"

SLOT="0"
KEYWORDS="amd64 x86 arm64 riscv"

IUSE="+vi +strace +btrfs +xfs +wireguard +cron +audit +logrotate +sshd +tcpdump +banner +cloudflared console-passwd"

REQUIRED_USE="
    logrotate? ( cron )
"

RDEPEND="
    || ( sys-kernel/gentoo-kernel-bin[initramfs] sys-kernel/gentoo-kernel[initramfs] sys-kernel/raspberrypi-image sys-kernel/catalina-kernel[initramfs] )
    sys-kernel/dracut-genpack
    >=sys-apps/genpack-init-20260809
    sys-apps/gentoo-systemd-integration
    sys-libs/timezone-data
    app-alternatives/sh
    sys-apps/net-tools
    app-arch/gzip
    app-arch/unzip
    dev-lang/python
    dev-python/requests
    sys-apps/grep
    app-misc/ca-certificates
    sys-apps/coreutils
    sys-process/procps
	sys-apps/which
    net-misc/rsync
    net-misc/iputils
    sys-apps/iproute2
    tcpdump? ( net-analyzer/tcpdump )
    sshd? ( net-misc/openssh )
    vi? ( app-editors/vim )
    strace? ( dev-debug/strace )
    wireguard? ( net-vpn/wireguard-tools net-vpn/wg-genconf )
    btrfs? ( sys-fs/btrfs-progs )
    xfs? ( sys-fs/xfsprogs )
    cron? ( sys-process/cronie )
    audit? ( sys-process/audit )
    logrotate? ( app-admin/logrotate )
    cloudflared? ( net-vpn/cloudflared )
    console-passwd? ( sys-libs/pam[-berkdb] dev-lang/python[gdbm] )
"

S="${WORKDIR}"

src_prepare() {
    default
    # files/foo.cpp -> ${S}/foo.cpp にコピー
    cp "${FILESDIR}"/shutdown.cpp "${S}"/ || die
}

src_compile() {
    # 必要なら CPPFLAGS を前に、LDFLAGS を後ろに
    g++ shutdown.cpp -o genpack-shutdown -static || die "compile failed"
}

src_install() {
    # install shutdown program
    exeinto /usr/libexec
    doexe genpack-shutdown

    # rescue shim for the `telnet HOST PORT` muscle-memory: we intentionally do
    # not ship net-misc/netkit-telnetd, so /usr/bin/telnet scolds + redirects to
    # socat or bash /dev/tcp instead. See files/fake-telnet.
    exeinto /usr/bin
    newexe "${FILESDIR}/fake-telnet" telnet

    # Staging sources for the fake nslookup/dig shims (see files/fake-nslookup,
    # files/fake-dig): only copied into /usr/bin by package-scripts/net-dns/doggo
    # below, i.e. only when an artifact actually pulls in net-dns/doggo as a
    # replacement for the now-dropped net-dns/bind-tools (Gentoo bug #977172).
    insinto /usr/lib/genpack
    doins "${FILESDIR}/fake-nslookup"
    doins "${FILESDIR}/fake-dig"

    exeinto /usr/lib/genpack/package-scripts/net-dns/doggo
    doexe "${FILESDIR}/doggo.sh"

    # The primer for agents that log into a built artifact, staged the same way
    # the genpack-init plugins above are. It is *not* installed into a docdir:
    # portage compresses /usr/share/doc/ on merge and QA-rejects an unversioned
    # docdir, and genpack-copyup would trim it from non-devel images anyway.
    # genpack-generate-metadata (genpack-progs) copies it to /.genpack/genpack.md
    # during the upper phase, which is where it is meant to be read; staging it
    # in this excluded directory keeps the primer out of every layer but that one.
    insinto /usr/lib/genpack
    doins "${FILESDIR}/genpack.md"

    # script for genpack
    exeinto /usr/lib/genpack/package-scripts/${CATEGORY}/${PN}
    doexe "${FILESDIR}/copyup-fundamentals.sh"

    exeinto /usr/lib/genpack/package-scripts/sys-libs/glibc
    doexe "${FILESDIR}/locale-gen.sh"

    exeinto /usr/lib/genpack/package-scripts/virtual/dist-kernel
    doexe "${FILESDIR}/kernel-install.py"
    use banner && doexe "${FILESDIR}/generate-default-banner.sh"

    exeinto /usr/lib/genpack/package-scripts/sys-apps/systemd
    doexe "${FILESDIR}/systemd.sh"

    exeinto /usr/lib/genpack/package-scripts/net-firewall/iptables
    doexe "${FILESDIR}/iptables-set-legacy.sh"

    # These genpack-init-*.py scripts are staging sources, NOT directly active.
    # Each is copied into /usr/lib/genpack-init/ by the corresponding package-script
    # (e.g. mysql.sh, docker.sh) only when that package is actually installed in
    # the upper layer — so the module activates only if the package is present.
    # Contrast with timezone.py / locale.py below, which are always active and go
    # directly into /usr/lib/genpack-init/.
    insinto /usr/lib/genpack
    doins "${FILESDIR}/genpack-init-docker.py"
    doins "${FILESDIR}/genpack-init-mysql.py"
    doins "${FILESDIR}/genpack-init-postfix.py"
    doins "${FILESDIR}/genpack-init-sshd.py"
    doins "${FILESDIR}/genpack-init-ssh-fw-cfg.py"

    exeinto /usr/lib/genpack/package-scripts/sys-auth/polkit
    doexe "${FILESDIR}/polkit.sh"

    exeinto /usr/lib/genpack/package-scripts/app-containers/docker
    doexe "${FILESDIR}/docker.sh"

    exeinto /usr/lib/genpack/package-scripts/dev-db/mysql
    doexe "${FILESDIR}/mysql.sh"

    exeinto /usr/lib/genpack/package-scripts/dev-db/postgresql
    doexe "${FILESDIR}/postgresql.sh"

    exeinto /usr/lib/genpack/package-scripts/dev-lang/php
    doexe "${FILESDIR}/php.sh"

    exeinto /usr/lib/genpack/package-scripts/sys-devel/gcc
    doexe "${FILESDIR}/gcc.sh"

    exeinto /usr/lib/genpack/package-scripts/sys-devel/binutils
    doexe "${FILESDIR}/binutils.sh"

    exeinto /usr/lib/genpack/package-scripts/virtual/jdk
    doexe "${FILESDIR}/java.sh"

    exeinto /usr/lib/genpack/package-scripts/www-servers/apache
    doexe "${FILESDIR}/apache.sh"

    exeinto /usr/lib/genpack/package-scripts/dev-lang/ruby
    doexe "${FILESDIR}/ruby.sh"

    exeinto /usr/lib/genpack/package-scripts/media-fonts/noto-cjk
    doexe "${FILESDIR}/noto-cjk.sh"

    exeinto /usr/lib/genpack/package-scripts/mail-mta/nullmailer
    doexe "${FILESDIR}/nullmailer.sh"

    exeinto /usr/lib/genpack/package-scripts/mail-mta/postfix
    doexe "${FILESDIR}/postfix.sh"

    exeinto /usr/lib/genpack/package-scripts/gnome-base/gnome
    doexe "${FILESDIR}/enable-pipewire-for-all-users.sh"

    exeinto /usr/lib/genpack/package-scripts/acct-user/zabbix
    doexe "${FILESDIR}/allow-zabbix-user-reading-journal.sh"

    if use cron; then
        exeinto /usr/lib/genpack/package-scripts/sys-process/cronie
        doexe "${FILESDIR}/cron.sh"
    fi
    if use audit; then
        exeinto /usr/lib/genpack/package-scripts/sys-process/audit
        doexe "${FILESDIR}/audit.sh"
    fi
    if use sshd; then
        exeinto /usr/lib/genpack/package-scripts/net-misc/openssh
        doexe "${FILESDIR}/sshd.sh"

        # The `vm` command always hands the build host's SSH public keys to the
        # guest through QEMU fw_cfg (opt/ssh-public-key). ssh-fw-cfg.py receives
        # them and only deploys them automatically when the upper layer is tmpfs,
        # i.e. a transient boot with no place to persist authorized_keys; on a
        # disk-installed artifact it just logs that `import-fw-ssh-key` is
        # available. So this pair is safe to ship for every profile, which is why
        # it used to live in genpack/paravirt (excluded by !genpack/systemimg).
        exeinto /usr/bin
        newexe "${FILESDIR}/import-fw-ssh-key.py" import-fw-ssh-key
    fi
    if use vi; then
        exeinto /usr/lib/genpack/package-scripts/app-editors/vim
        doexe "${FILESDIR}/vim.sh"
    fi
    if use console-passwd; then
        # /etc/pam.d/login belongs to sys-auth/pambase, so the PAM stack is
        # edited by a package-script instead of being installed from here.
        # The USE deps above are what keep that stack sane: pam_userdb must be
        # the gdbm flavour (sys-libs/pam[-berkdb]) to read the database that
        # console-passwd writes through dbm.gnu (dev-lang/python[gdbm]).
        # A mismatch would only show up as a console nobody can log into.
        exeinto /usr/lib/genpack/package-scripts/sys-auth/pambase
        doexe "${FILESDIR}/console-passwd.sh"

        exeinto /usr/bin
        newexe "${FILESDIR}/console-passwd.py" console-passwd
    fi

    exeinto /usr/bin
    newexe "${FILESDIR}/glsa-check.py" genpack-glsa-check

    # Templates that export a guest TCP listener over AF_VSOCK, so that the host
    # can reach it through `vm run --export-vsock=PORT[:NAME]` without waiting on
    # the guest's networking (the reverse direction of net-misc/sock-forward).
    # The relay is systemd-socket-proxyd, which ships with systemd itself, so
    # these two files add no dependency and cost nothing unless an artifact
    # enables them from genpack.json5 `services:`. They live in base rather than
    # in genpack/paravirt because --export-vsock also works for the systemimg
    # profiles, which exclude paravirt (`!genpack/systemimg`); the units are
    # therefore guarded by ConditionVirtualization=vm so that baremetal installs
    # and the build host merely skip them. ConditionPathExists=/dev/vsock alone
    # would not be a guard, since a host that runs VMs has /dev/vsock from
    # vhost_vsock itself.
    insinto /usr/lib/systemd/system
    newins "${FILESDIR}/vsock-export.socket" "vsock-export@.socket"
    newins "${FILESDIR}/vsock-export.service" "vsock-export@.service"

    # These modules are always active (base functionality) — installed directly.
    insinto /usr/lib/genpack-init
    use banner && doins "${FILESDIR}/01banner.py"
    newins "${FILESDIR}/genpack-init-timezone.py" timezone.py
    newins "${FILESDIR}/genpack-init-locale.py" locale.py
    doins "${FILESDIR}/generate-machine-id.py"

    if use cloudflared; then
        exeinto /usr/lib/genpack/package-scripts/net-vpn/cloudflared
        doexe "${FILESDIR}/cloudflared.sh"
    fi
}
