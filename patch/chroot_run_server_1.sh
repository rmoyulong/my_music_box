#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

    source /tmp/patch/base64_heredoc.sh
    mkdir -p /etc/apt
    # 第一轮 chroot 中，原来是这样：
    base64_heredoc list_src_apt_trixie | base64 -d | tee /etc/apt/sources.list > /dev/null

    # 2. 更新索引
    apt-get update

    # 3. 先收尾上次遗留的半完成事务
    dpkg --configure -a || true
    apt-get -f install -y || true
    
    # 4. 安装目标包
    apt-get install -y abootimg sqlite3 libsqlite3-dev python3-pip dos2unix qemu-utils dosfstools dump parted bzip2 kpartx android-sdk-libsparse-utils build-essential python-dev-is-python3 squashfs-tools fakeroot gettext net-tools tftp-hpa smbclient cifs-utils bind9-dnsutils ethtool screen alsa-utils alsa-tools sudo wget curl file mtools nfs-common rpcbind || {
        echo "=== install 失败，当前非 ii 状态的包 ==="
        dpkg -l | awk '$1!="ii"{print}'
        echo "=== 尝试 dpkg --configure -a 看具体报错 ==="
        dpkg --configure -a
        exit 1
    }

    # 5. 安装后再收尾一次
    dpkg --configure -a || true
    apt-get -f install -y || true

    # 6. 验证 13 个包是否全部到位  ← 写在这里
    for p in abootimg sqlite3 libsqlite3-dev python3-pip dos2unix qemu-utils dosfstools dump parted bzip2 kpartx android-sdk-libsparse-utils build-essential python-dev-is-python3 squashfs-tools fakeroot gettext net-tools tftp-hpa smbclient cifs-utils bind9-dnsutils ethtool screen alsa-utils alsa-tools sudo wget curl file mtools nfs-common rpcbind; do
        dpkg -l "$p" 2>/dev/null | awk -v p="$p" '$1=="ii"{ok=1} END{if(ok) print p" OK"; else print p" MISSING"}'
    done
	
	echo "安装docker&&docker-compose..."
	curl -fsSL https://get.docker.com -o get-docker.sh
	sh get-docker.sh

	ver="v5.8.1"
	mkdir -p /usr/local/bin/
    http="https://github.com/docker/compose/releases/download/${ver}/docker-compose-linux-aarch64"

	echo ${http}
	curl -L -o /usr/local/bin/docker-compose ${http}
	chmod +x /usr/local/bin/docker-compose
	docker-compose -v

    # 关键修改：清理 apt 缓存，释放空间给后续 LMS 安装
    apt-get clean
    rm -rf /var/cache/apt/archives/*.deb

    #################### 必要的设置开始 ######################
    mkdir -p /mnt/{aliyundrive,boot,rootfs,music,sd,usb,NAS}

	mkdir -p /etc/update-motd.d
    cp /tmp/patch/arm_banner /etc/arm_banner
    base64_heredoc list_src_arm_banner | base64 -d | tee /etc/update-motd.d/95-armserver-banner > /dev/null
    chmod +x /etc/update-motd.d/95-armserver-banner

    rm -rf /etc/localtime
    ln -s /usr/share/zoneinfo/Asia/Shanghai /etc/localtime

    mkdir -p /etc/default
    cp /tmp/patch/locale.conf /etc/default/locale
    cp /tmp/patch/locale.gen /etc/locale.gen
    cp /tmp/patch/locale.conf /etc/locale.conf
    
    apt-get install -y locales

    base64_heredoc list_src_zarm | base64 -d | tee /etc/default/armbian-zram-config > /dev/null
    base64_heredoc list_src_zram_opt | base64 -d | tee /etc/sysctl.d/97-zram-opt.conf > /dev/null

    cp /tmp/patch/.bashrc /root/.bashrc
    chmod 0644 /root/.bashrc
    #################### 必要的设置结束 ######################

    #################建立启动后运行一次的脚本-开始################################################
    #mkdir -p /etc/systemd/system
    #base64_heredoc list_src_resize_once | base64 -d | tee /etc/systemd/system/resize-once.service > /dev/null
    #扩容脚本
	#cp /tmp/patch/resize.sh /etc/resize.sh
    #chmod +x /etc/resize.sh
	
	#echo "显示第一次启动的脚本内容..."
	#cat /etc/resize.sh
    #################建立启动后运行一次的脚本-结束################################################
	
	apt-get install -y locales
	locale-gen zh_CN.UTF-8
	
	#/etc/hostname
	cp /tmp/patch/hostname /etc/hostname
	cat /etc/hostname
	
	#/etc/hosts
	cp /tmp/patch/hosts /etc/hosts
	cat /etc/hosts

	cp /tmp/patch/fstab /etc/fstab
	cat /etc/fstab		
	
    apt-get clean
    rm -rf /var/lib/apt/lists/*
