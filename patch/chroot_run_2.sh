#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

    source /tmp/patch/base64_heredoc.sh

	apt update
	apt-get install -y locales

	locale-gen zh_CN.UTF-8

	# 关键修改：安装 LMS 前检查可用空间（至少 300MB）
	AVAIL_KB=$(df --output=avail / | tail -1)
	if [ "$AVAIL_KB" -lt 307200 ]; then
	  echo "错误：根分区可用空间不足 300MB（当前 $((AVAIL_KB/1024))MB），无法安全安装 LMS" >&2
	  df -h /
	  exit 1
	fi
	echo "根分区可用空间：$((AVAIL_KB/1024))MB，满足安装要求"

	git clone https://github.com/rmoyulong/packages_lang_golang golang

	rm -rf /var/lib/squeezeboxserver /var/log/squeezeboxserver
	mkdir -p /var/lib/squeezeboxserver/prefs
	mkdir -p /var/lib/squeezeboxserver/cache
	mkdir -p /var/log/squeezeboxserver

	# 先安装 LMS 所需的 Perl 依赖
	apt-get install -y libio-socket-ssl-perl libcrypt-openssl-rsa-perl

	# 再安装 LMS
	dpkg -i ./golang/lms_arm.deb
	apt-get --fix-broken install -y

	#设置自编高版本squeezelite的服务
	mkdir -p /usr/lib/systemd/system
	cp /tmp/patch/squeezelite.service /usr/lib/systemd/system/squeezelite.service
	cat /usr/lib/systemd/system/squeezelite.service
	systemctl enable squeezelite

	# 关键修改：先确认服务文件存在再 enable
	if [ -f /lib/systemd/system/lyrionmusicserver.service ] || [ -f /usr/lib/systemd/system/lyrionmusicserver.service ]; then
	  systemctl enable lyrionmusicserver
	  echo "lyrionmusicserver 服务已使能"
	else
	  echo "错误：lyrionmusicserver.service 未找到，安装可能不完整" >&2
	  exit 1
	fi

	rm -rf ./golang
	
	#当前版本使用/etc/fstab挂载的nfs服务，下面的设置disable
	#启用mount_music.service服务
	#base64_heredoc list_src_mount_service | base64 -d | tee /usr/lib/systemd/system/mount_music.service > /dev/null
	#systemctl enable mount_music.service
	#systemctl enable NetworkManager-wait-online.service
	#cat /usr/lib/systemd/system/mount_music.service
	
	#放置/etc/mount_music.sh  有执行代码的 用printf 不能用base64_heredoc
	#base64_heredoc list_src_mount_music raw noecho | base64 -d | tee /etc/mount_music.sh > /dev/null
	#printf '%s\n' "$list_src_mount_music" > /etc/mount_music.sh
	#chmod +x /etc/mount_music.sh
	#cat /etc/mount_music.sh
	
	#/etc/hostname
	cp /tmp/patch/hostname /etc/hostname
	cat /etc/hostname
	
	#/etc/hosts
	cp /tmp/patch/hosts /etc/hosts
	cat /etc/hosts

	cp /tmp/patch/fstab /etc/fstab
	cat /etc/fstab

	cp /tmp/patch/rc.local /etc/rc.local
	cat /etc/rc.local
	
	cp /tmp/patch/once.sh /etc/once.sh
	cat /etc/once.sh	