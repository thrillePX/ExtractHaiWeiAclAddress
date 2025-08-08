#!/bin/bash

# 函数：将 IPv4 的“反掩码”格式转换为 CIDR 格式（例如：0.0.0.255 -> /24）
convert_wildcard_to_cidr() {
  ip="$1"           # 原始IP地址，例如 122.228.67.0
  wildcard="$2"     # 反掩码，例如 0.0.0.255

  # 将反掩码转换为普通子网掩码（255.255.255.0）
  IFS=. read -r w1 w2 w3 w4 <<< "$wildcard"
  m1=$((255 - w1))
  m2=$((255 - w2))
  m3=$((255 - w3))
  m4=$((255 - w4))

  # 拼接成子网掩码的字符串形式
  mask="$m1.$m2.$m3.$m4"

  # 将每段掩码转换为二进制并拼接，得到完整的32位二进制掩码
  binmask=$(printf "%08d%08d%08d%08d\n" \
    "$(echo "obase=2;$m1" | bc)" \
    "$(echo "obase=2;$m2" | bc)" \
    "$(echo "obase=2;$m3" | bc)" \
    "$(echo "obase=2;$m4" | bc)")

  # 统计二进制掩码中 '1' 的个数，即为 CIDR 中的位数
  cidr=$(echo "$binmask" | tr -cd '1' | wc -c)

  # 去除变量中可能存在的多余空格或换行
  ip=$(echo "$ip" | xargs)
  cidr=$(echo "$cidr" | xargs)

  # 输出最终格式：例如 122.228.67.0/24
  echo "${ip}/${cidr}"
}

# 主逻辑：逐行读取 acl.txt 中的每一行
while IFS= read -r line; do
  # 提取第6列和第7列的内容，作为IP地址和反掩码
  address=$(echo "$line" | awk -F ' ' '{print $6,$7}')

  # 如果是IPv6地址，直接输出（例如：240E:F7:C020::100/120）
  if [[ "$address" == *:* ]]; then
      echo "$address"

  # 如果是IPv4地址 + 反掩码（例如：122.228.67.0 0.0.0.255）
  elif [[ "$address" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\ ([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
      # 提取 IP 地址和反掩码
      ip=$(echo "$address" | awk '{print $1}')
      wildcard=$(echo "$address" | awk '{print $2}')

      # 调用函数进行转换输出
      convert_wildcard_to_cidr "$ip" "$wildcard"
  fi
done < acl.txt  # 从文件 acl.txt 读取每一行

