#!/bin/bash

set -e

kernels=$(rpm -q kernel --qf %{evr}.%{arch}\\n)
for v in $kernels ; do
	# disable around 160 MiB of NVIDIA drivers which are still pulled in
	# even if drm is disabled
	drivers_to_omit=$(cd /lib/modules/$v && \
		echo ' ' {extra,updates,weak-updates}/nvidia* ' ' | \
		sed -e "s,[^[:space:]]*/,,g" \
			-e "s,\\.ko[^[:space:]]*,,g" \
				-e "s, nvidia\\*,,g")

	# disable drm and thus effectively plymouth to prevent 170 MiB of
	# firmware being pulled in
	dracut -f --kver $v \
		/boot/initramfs-$v.img \
		--verbose \
		-o drm \
		--omit-drivers "$drivers_to_omit"
done
