#!/system/bin/sh
# AGS-W09: 512MB lz4 zram swap
# 由 init 的 zram-setup 服务（zramd 域）执行。
# 注意：comp_algorithm 必须在 disksize 之前写入（zram 初始化后不可更改）。

ZRAM=/sys/block/zram0

if [ ! -e "$ZRAM" ]; then
    echo "zram: $ZRAM not found"
    exit 1
fi

echo lz4 > "$ZRAM/comp_algorithm" || echo "zram: lz4 unavailable, keep default"
echo 536870912 > "$ZRAM/disksize" || exit 1

mkswap /dev/block/zram0 || exit 1
swapon /dev/block/zram0 || exit 1

echo "zram: 512MB lz4 swap enabled"
