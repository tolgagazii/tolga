#!/bin/sh

# BETIK BILGILENDIRME
# Notepad++ da Duzen > Satir Sonunu Donustur > UNIX (LF)

CONF_FILE="/opt/zapret/config"
FAKE_DIR="/opt/zapret/files/fake"
FAKE_BIN="$FAKE_DIR/speed.bin"
BIN_URL="https://github.com/tolgagazii/tolga/raw/refs/heads/main/speed.bin"

download_fake_bin() {
    mkdir -p "$FAKE_DIR"
    echo "Fake SNI binary dosyasi (speed.bin) GitHub uzerinden indiriliyor..."
    curl -Lk -o "$FAKE_BIN" "$BIN_URL" 2>/dev/null
    if [ -s "$FAKE_BIN" ]; then
        echo "speed.bin basariyla indirildi."
        return 0
    else
        echo "UYARI: speed.bin indirilemedi veya dosya bos!"
        rm -f "$FAKE_BIN"
        return 1
    fi
}

update_zapret_parameters() {
    download_fake_bin

    echo "Orijinal Zapret config dosyasi eksiksiz yaziliyor (MODE=nfqws, NFQWS_ENABLE=1, DISABLE_IPV6=0)..."
    cat << 'EOF' > "$CONF_FILE"
# this file is included from init scripts
# change values here

# can help in case /tmp has not enough space
#TMPDIR=/opt/zapret/tmp

# redefine user for zapret daemons. required on Keenetic
WS_USER=nobody

# zapret calisma modu: nfqws, tpws, filter
MODE=nfqws

# override firewall type : iptables,nftables,ipfw
#FWTYPE=iptables
# nftables only : set this to 0 to use pre-nat mode. default is post-nat.
# pre-nat mode disables some bypass techniques for forwarded traffic but allows to see client IP addresses in debug log
#POSTNAT=0

# options for ipsets
# maximum number of elements in sets. also used for nft sets
SET_MAXELEM=522288
# too low hashsize can cause memory allocation errors on low RAM systems , even if RAM is enough
# too large hashsize will waste lots of RAM
IPSET_OPT="hashsize 262144 maxelem $SET_MAXELEM"
# dynamically generate additional ip. $1 = ipset/nfset/table name
#IPSET_HOOK="/etc/zapret.ipset.hook"

# options for ip2net. "-4" or "-6" auto added by ipset create script
IP2NET_OPT4="--prefix-length=22-30 --v4-threshold=3/4"
IP2NET_OPT6="--prefix-length=56-64 --v6-threshold=5"
# options for auto hostlist
AUTOHOSTLIST_RETRANS_THRESHOLD=3
AUTOHOSTLIST_FAIL_THRESHOLD=3
AUTOHOSTLIST_FAIL_TIME=60
# 1 = debug autohostlist positives to ipset/zapret-hosts-auto-debug.log
AUTOHOSTLIST_DEBUGLOG=0

# number of parallel threads for domain list resolves
MDIG_THREADS=30

# ipset/*.sh can compress large lists
GZIP_LISTS=1
# command to reload ip/host lists after update
# comment or leave empty for auto backend selection : ipset or ipfw if present
# on BSD systems with PF no auto reloading happens. you must provide your own command
# set to "-" to disable reload
#LISTS_RELOAD="pfctl -f /etc/pf.conf"

# mark bit used by nfqws to prevent loop
DESYNC_MARK=0x40000000
DESYNC_MARK_POSTNAT=0x20000000

# do not pass outgoing traffic to tpws/nfqws not marked with this bit
# this setting allows to write your own rules to limit traffic that should be fooled
# for example based on source IP or incoming interface name
# no filter if not defined
#FILTER_MARK=0x10000000

TPWS_SOCKS_ENABLE=0
# tpws socks listens on this port on localhost and LAN interfaces
TPPORT_SOCKS=987
# use <HOSTLIST> and <HOSTLIST_NOAUTO> placeholders to engage standard hostlists and autohostlist in ipset dir
# hostlist markers are replaced to empty string if MODE_FILTER does not satisfy
# <HOSTLIST_NOAUTO> appends ipset/zapret-hosts-auto.txt as normal list
TPWS_SOCKS_OPT="
--filter-tcp=80 --methodeol <HOSTLIST> --new
--filter-tcp=443 --split-pos=1,midsld --disorder <HOSTLIST>
"

TPWS_ENABLE=0
TPWS_PORTS=80,443
# use <HOSTLIST> and <HOSTLIST_NOAUTO> placeholders to engage standard hostlists and autohostlist in ipset dir
# hostlist markers are replaced to empty string if MODE_FILTER does not satisfy
# <HOSTLIST_NOAUTO> appends ipset/zapret-hosts-auto.txt as normal list
TPWS_OPT="
--filter-tcp=80 --methodeol <HOSTLIST> --new
--filter-tcp=443 --split-pos=1,midsld --disorder <HOSTLIST>
"

NFQWS_ENABLE=1
# redirect outgoing traffic with connbytes limiter applied in both directions.
NFQWS_PORTS_TCP=80,443
NFQWS_PORTS_UDP=443
# PKT_OUT means connbytes dir original
# PKT_IN means connbytes dir reply
# this is --dpi-desync-cutoff=nX kernel mode implementation for linux. it saves a lot of CPU.
NFQWS_TCP_PKT_OUT=$((6+$AUTOHOSTLIST_RETRANS_THRESHOLD))
NFQWS_TCP_PKT_IN=3
NFQWS_UDP_PKT_OUT=$((6+$AUTOHOSTLIST_RETRANS_THRESHOLD))
NFQWS_UDP_PKT_IN=0
# redirect outgoing traffic without connbytes limiter and incoming with connbytes limiter
# normally it's needed only for stateless DPI that matches every packet in a single TCP session
# typical example are plain HTTP keep alives
# this mode can be very CPU consuming. enable with care !
#NFQWS_PORTS_TCP_KEEPALIVE=80
#NFQWS_PORTS_UDP_KEEPALIVE=
# use <HOSTLIST> and <HOSTLIST_NOAUTO> placeholders to engage standard hostlists and autohostlist in ipset dir
# hostlist markers are replaced to empty string if MODE_FILTER does not satisfy
# <HOSTLIST_NOAUTO> appends ipset/zapret-hosts-auto.txt as normal list
NFQWS_OPT="--filter-tcp=80 --dpi-desync=fake --dpi-desync-ttl=2 --new --filter-tcp=443 --dpi-desync=fake --dpi-desync-fake-tls=/opt/zapret/files/fake/speed.bin --dpi-desync-ttl=2"

# none,ipset,hostlist,autohostlist
MODE_FILTER=none

# donttouch,none,software,hardware
FLOWOFFLOAD=donttouch

# openwrt: specify networks to be treated as LAN. default is "lan"
#OPENWRT_LAN="lan lan2 lan3"
# openwrt: specify networks to be treated as WAN. default wans are interfaces with default route
#OPENWRT_WAN4="wan vpn"
#OPENWRT_WAN6="wan6 vpn6"

# for routers based on desktop linux and macos. has no effect in openwrt.
# CHOOSE LAN and optinally WAN/WAN6 NETWORK INTERFACES
# or leave them commented if its not router
# it's possible to specify multiple interfaces like this : IFACE_LAN="eth0 eth1 eth2"
# if IFACE_WAN6 is not defined it take the value of IFACE_WAN
#IFACE_LAN=eth0
#IFACE_WAN=eth1
#IFACE_WAN6="ipsec0 wireguard0 he_net"

# should start/stop command of init scripts apply firewall rules ?
# not applicable to openwrt with firewall3+iptables
INIT_APPLY_FW=1
# firewall apply hooks
#INIT_FW_PRE_UP_HOOK="/etc/firewall.zapret.hook.pre_up"
#INIT_FW_POST_UP_HOOK="/etc/firewall.zapret.hook.post_up"
#INIT_FW_PRE_DOWN_HOOK="/etc/firewall.zapret.hook.pre_down"
#INIT_FW_POST_DOWN_HOOK="/etc/firewall.zapret.hook.post_down"

# do not work with ipv4
#DISABLE_IPV4=1
# do not work with ipv6
DISABLE_IPV6=0

# drop icmp time exceeded messages for nfqws tampered connections
# in POSTNAT mode this can interfere with default mtr/traceroute in tcp or udp mode. use source port not redirected to nfqws
# set to 0 if you are not expecting connection breakage due to icmp in response to TCP SYN or UDP
FILTER_TTL_EXPIRED_ICMP=1

# select which init script will be used to get ip or host list
# possible values : get_user.sh get_antizapret.sh get_combined.sh get_reestr.sh get_hostlist.sh
# comment if not required
#GETLIST=
EOF

    echo "Config dosyasi (MODE=nfqws, NFQWS_ENABLE=1, DISABLE_IPV6=0) basariyla guncellendi."
    return 0
}

allow_firewall() {
    mkdir -p /opt/etc/ndm/netfilter.d
    cat <<'EOF' > /opt/etc/ndm/netfilter.d/000-zapret.sh
#!/bin/sh
[ "$table" != "mangle" ] && [ "$table" != "nat" ] && exit 0
/opt/zapret/init.d/sysv/zapret restart-fw
exit 0
EOF
    chmod +x /opt/etc/ndm/netfilter.d/000-zapret.sh
    echo "Guvenlik duvari kancasi (netfilter.d) eklendi."
    return 0
}

add_auto_start_zapret() {
    mkdir -p /opt/etc/init.d
    ln -fs /opt/zapret/init.d/sysv/zapret /opt/etc/init.d/S90-zapret
    echo "Otomatik baslatma (S90-zapret) baglandi."
}

disable_total_packet() {
    mkdir -p /opt/etc/init.d
    cat <<'EOF' > /opt/etc/init.d/S00fix
#!/bin/sh

start() {
    sysctl -w net.netfilter.nf_conntrack_checksum=0 >/dev/null 2>&1
    echo "Netfilter checksum kontrolu kapatildi."
}

stop() {
    sysctl -w net.netfilter.nf_conntrack_checksum=1 >/dev/null 2>&1
    echo "Netfilter checksum kontrolu acildi."
}

status() {
    current_val=$(sysctl -n net.netfilter.nf_conntrack_checksum 2>/dev/null)
    if [ "$current_val" = "0" ]; then
        echo "Durum: Devre disi (Zapret uyumlu)."
    else
        echo "Durum: Etkin."
    fi
}

case "$1" in
    start) start ;;
    stop) stop ;;
    restart) stop; start ;;
    status) status ;;
    *) stop; start ;;
esac
exit 0
EOF
    chmod +x /opt/etc/init.d/S00fix
    /opt/etc/init.d/S00fix start
    return 0
}

keenetic_compatibility() {
    [ -f "/opt/zapret/config.default" ] && sed -i "s/^#*WS_USER=.*/WS_USER=nobody/" /opt/zapret/config.default
}

is_zapret_running() {
    pgrep -f "nfqws" > /dev/null
}

is_zapret_installed() {
    [ -f "/opt/zapret/init.d/sysv/zapret" ]
}

start_zapret() {
    ! is_zapret_installed && echo "Zapret yuklu degil." && return 1
    is_zapret_running && echo "Zapret servisi zaten calisiyor." && return 0
    /opt/zapret/init.d/sysv/zapret start
    sleep 3
    if is_zapret_running; then
        echo "Zapret basariyla baslatildi."
    else
        echo "HATA: Zapret baslatilamadi!"
    fi
}

stop_zapret() {
    ! is_zapret_installed && echo "Zapret yuklu degil." && return 1
    ! is_zapret_running && echo "Zapret zaten durdurulmus." && return 0
    /opt/zapret/init.d/sysv/zapret stop && echo "Zapret durduruldu."
}

restart_zapret() {
    ! is_zapret_installed && echo "Zapret yuklu degil." && return 1
    /opt/zapret/init.d/sysv/zapret restart
    sleep 3
    if is_zapret_running; then
        echo "Zapret yeniden baslatildi ve calisiyor."
    else
        echo "HATA: Zapret baslatilamadi!"
    fi
}

cleanup_files_after_extracted() {
    echo "Gereksiz binary dosyalari temizleniyor..."
    for file in \
        /opt/zapret/binaries/mac64 \
        /opt/zapret/binaries/linux-ppc \
        /opt/zapret/binaries/linux-lexra \
        /opt/zapret/binaries/linux-x86 \
        /opt/zapret/binaries/linux-x86_64 \
        /opt/zapret/binaries/freebsd-x86_64 \
        /opt/zapret/binaries/android-arm \
        /opt/zapret/binaries/android-arm64 \
        /opt/zapret/binaries/android-x86 \
        /opt/zapret/binaries/android-x86_64 \
        /opt/zapret/binaries/windows-x86 \
        /opt/zapret/binaries/windows-x86_64
    do
        [ -e "$file" ] && rm -rf "$file"
    done
}

cleanup_files_after_uninstall() {
    rm -rf /opt/zapret \
           /opt/etc/init.d/S00fix \
           /opt/etc/init.d/S90-zapret \
           /opt/etc/ndm/netfilter.d/000-zapret.sh >/dev/null 2>&1
}

uninstall_zapret() {
    ! is_zapret_installed && echo "Zapret yuklu degil." && return 1

    printf "Zapret'i kaldirmak istediginizden emin misiniz? (e/h): "
    read -r confirm
    case "$confirm" in
        [eE]*) ;;
        *) echo "Iptal edildi."; return 0 ;;
    esac

    is_zapret_running && stop_zapret

    echo "Kaldırma islemi yapiliyor..."
    if [ -f "/opt/zapret/uninstall_easy.sh" ]; then
        echo "y" | /opt/zapret/uninstall_easy.sh >/dev/null 2>&1
    fi

    cleanup_files_after_uninstall
    echo "Zapret ve bagli dosyalari temizlendi."
    read -r -p "Devam etmek icin Enter'a basin..." _
    clear
}

install_zapret() {
    is_zapret_installed && echo "Zapret zaten yuklu!" && return 1

    echo "Gerekli OPKG paketleri kuruluyor..."
    opkg update >/dev/null 2>&1
    opkg install coreutils-sort curl grep gzip ipset iptables ip6tables kmod_ndms xtables-addons_legacy ca-bundle >/dev/null 2>&1

    DIR="/opt/zapret"
    mkdir -p /opt/tmp
    rm -rf /opt/tmp/zapret-*

    echo "Surum tespiti yapiliyor..."
    LATEST_TAG=$(curl -sLkI https://github.com/bol-van/zapret/releases/latest 2>/dev/null | grep -i "^location:" | tail -n 1 | tr -d '\r' | awk -F'/' '{print $NF}')
    [ -z "$LATEST_TAG" ] && LATEST_TAG="v72.13"

    TARBALL_URL="https://github.com/bol-van/zapret/releases/download/${LATEST_TAG}/zapret-${LATEST_TAG}-openwrt-embedded.tar.gz"
    ARCHIVE="/opt/tmp/zapret-embedded.tar.gz"

    echo "Indiriliyor: $TARBALL_URL"
    curl -Lk -o "$ARCHIVE" "$TARBALL_URL"

    if [ ! -s "$ARCHIVE" ]; then
        echo "GitHub erisilemedi, SourceForge deneniyor..."
        FALLBACK_URL="https://sourceforge.net/projects/zapret/files/${LATEST_TAG}/zapret-${LATEST_TAG}-openwrt-embedded.tar.gz/download"
        curl -Lk -o "$ARCHIVE" "$FALLBACK_URL"
    fi

    [ ! -s "$ARCHIVE" ] && echo "HATA: Dosya indirilemedi!" && rm -f "$ARCHIVE" && return 1

    echo "Arsiv aciliyor..."
    rm -rf "$DIR"
    tar -xzf "$ARCHIVE" -C /opt/tmp >/dev/null 2>&1

    EXTRACTED_DIR=$(ls -d /opt/tmp/zapret-* 2>/dev/null | grep -v "\.tar\.gz$" | head -n 1)
    if [ -n "$EXTRACTED_DIR" ] && [ -d "$EXTRACTED_DIR" ]; then
        mv "$EXTRACTED_DIR" "$DIR"
    else
        echo "HATA: Arsiv dizini cozumlenemedi."
        return 1
    fi

    cleanup_files_after_extracted
    rm -f "$ARCHIVE"
    keenetic_compatibility

    echo "Otomatik on-yapilandirma calistiriliyor..."
    (
        echo "y"; echo "1"; echo "n"; echo "1"; echo "n"
        echo "n"; echo "y"; echo "n"; echo "1"; echo "1"
    ) | /opt/zapret/install_easy.sh >/dev/null 2>&1

    update_zapret_parameters
    disable_total_packet
    allow_firewall
    add_auto_start_zapret

    echo "Kurulum tamamlandi."
    restart_zapret
    read -r -p "Devam etmek icin Enter'a basin..." _
    clear
}

check_status() {
    echo "--- Zapret Calisma Durumu ---"
    PID=$(pgrep -f "nfqws")
    if [ -n "$PID" ]; then
        echo "Proses: NFQWS CALISIYOR (PID: $PID)"
    else
        echo "Proses: NFQWS CALISMIYOR"
    fi

    echo ""
    echo "--- Fake Bin Dosyasi ---"
    [ -s "$FAKE_BIN" ] && ls -lh "$FAKE_BIN" || echo "HATA: $FAKE_BIN bulunamadi!"

    echo ""
    echo "--- Aktif NFQWS Parametreleri ---"
    grep "^NFQWS_OPT" "$CONF_FILE" 2>/dev/null
    echo ""
    echo "--- Calisma Modu ve IPv6 Durumu ---"
    grep "^MODE=" "$CONF_FILE" 2>/dev/null
    grep "^NFQWS_ENABLE" "$CONF_FILE" 2>/dev/null
    grep "^DISABLE_IPV6" "$CONF_FILE" 2>/dev/null
    echo "----------------------------"
    read -r -p "Devam etmek icin Enter'a basin..." _
}

display_menu() {
    echo "=================================================="
    echo " Keenetic icin Zapret Yonetim ve Kurulum Scripti"
    echo " Yapimci     : TolgaGazi"
    echo "=================================================="
    echo " 1. Zapret'i En Son Surum Indir ve Kur"
    echo " 2. Zapret'i Kaldir"
    echo " 3. Zapret'i Baslat"
    echo " 4. Zapret'i Durdur"
    echo " 5. Zapret'i Yeniden Baslat"
    echo " 6. Parametreleri ve speed.bin'i Guncelle"
    echo " 7. Calisma ve Parametre Durumunu Kontrol Et"
    echo " 0. Cikis"
    echo "--------------------------------------------------"
    printf " Seciminizi yapin (0-7): "
}

main_menu_loop() {
    while true; do
        display_menu
        read -r choice
        echo ""
        case "$choice" in
            1) install_zapret ;;
            2) uninstall_zapret ;;
            3) start_zapret ;;
            4) stop_zapret ;;
            5) restart_zapret ;;
            6) update_zapret_parameters; restart_zapret ;;
            7) check_status ;;
            0) echo "Cikis yapiliyor..."; break ;;
            *) echo "Gecersiz secim!" ;;
        esac
        echo ""
    done
}

main_menu_loop