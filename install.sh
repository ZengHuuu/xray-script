#!/usr/bin/env bash
set -euo pipefail

CONFIG_DIR="/usr/local/etc/xray"
CONFIG_FILE="${CONFIG_DIR}/config.json"

# 1. 安装/更新 Xray（使用官方脚本；如需指定版本可自行调整参数）
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install --beta

# 2. 备份已有配置（若存在）
mkdir -p "${CONFIG_DIR}"
if [ -f "${CONFIG_FILE}" ]; then
    cp -a "${CONFIG_FILE}" "${CONFIG_FILE}.bak.$(date +%Y%m%d%H%M%S)"
fi

# 3. 写入双端口配置：8443 (tcp + vision + reality) & 9443 (xhttp + reality)
cat > "${CONFIG_FILE}" << 'EOF'
{
    "log": {
        "loglevel": "warning"
    },
    "routing": {
        "domainStrategy": "IPIfNonMatch",
        "rules": [
            {
                "type": "field",
                "ip": [
                    "geoip:cn",
                    "geoip:private"
                ],
                "outboundTag": "block"
            }
        ]
    },
    "inbounds": [
        {
            "listen": "0.0.0.0",
            "port": 8443,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "539f0836-8933-4ae1-9c52-daa044b7ea31",
                        "flow": "xtls-rprx-vision"
                    }
                ],
                "decryption": "none"
            },
            "streamSettings": {
                "network": "tcp",
                "security": "reality",
                "realitySettings": {
                    "dest": "www.lovelive-anime.jp:443",
                    "serverNames": [
                        "www.lovelive-anime.jp"
                    ],
                    "privateKey": "EFTDOhcMSCMexG6t_r8MgGzWgH6jkI0QJLxSjlQvZHI",
                    "shortIds": [
                        "484fbf1feae1175b"
                    ]
                }
            },
            "sniffing": {
                "enabled": true,
                "destOverride": [
                    "http",
                    "tls",
                    "quic"
                ]
            }
        },
        {
            "listen": "0.0.0.0",
            "port": 9443,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "539f0836-8933-4ae1-9c52-daa044b7ea31"
                    }
                ],
                "decryption": "none"
            },
            "streamSettings": {
                "network": "xhttp",
                "security": "reality",
                "realitySettings": {
                    "dest": "www.lovelive-anime.jp:443",
                    "serverNames": [
                        "www.lovelive-anime.jp"
                    ],
                    "privateKey": "EFTDOhcMSCMexG6t_r8MgGzWgH6jkI0QJLxSjlQvZHI",
                    "shortIds": [
                        "484fbf1feae1175b"
                    ]
                },
                "xhttpSettings": {
                    "path": "/api/v1/stream",
                    "mode": "auto"
                }
            },
            "sniffing": {
                "enabled": true,
                "destOverride": [
                    "http",
                    "tls",
                    "quic"
                ]
            }
        }
    ],
    "outbounds": [
        {
            "protocol": "freedom",
            "tag": "direct"
        },
        {
            "protocol": "blackhole",
            "tag": "block"
        }
    ],
    "policy": {
        "levels": {
            "0": {
                "handshake": 2,
                "connIdle": 120
            }
        }
    }
}
EOF

# 4. 校验配置、重启并检查状态
xray -test -config "${CONFIG_FILE}"
systemctl restart xray && sleep 0.2 && systemctl status xray --no-pager
