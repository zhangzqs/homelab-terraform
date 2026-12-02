locals {
  default_dns_config = merge(
    {
      enable = true
      listen = var.dns_listen
      prefer-h3 : false
      respect-rules : true
      use-system-hosts : false
      ipv6 : var.ipv6
    },
    {
      # 全局兜底的DNS配置，当主 DNS 解析超时、失败、污染时，自动切换到这一组兜底，从上到下依次尝试
      default-nameserver = [
        "system",               # 优先调用 系统原生DNS（网卡配置的DNS）
        "223.6.6.6",            # 阿里公共DNS IPv4
        "8.8.8.8",              # 谷歌公共DNS IPv4
        "2400:3200::1",         # 阿里 IPv6 DNS
        "2001:4860:4860::8888", # 谷歌 IPv6 DNS
      ]
      # 绝大多数域名的默认解析服务器（直连流量默认走这里）。
      nameserver = [
        "https://doh.pub/dns-query",        # DoH 加密DNS（国内公共纯净DoH）
        "https://dns.alidns.com/dns-query", # 阿里 DoH 加密DNS
      ]

      # 直连流量专属 DNS（被规则判定为直连的域名，优先用这组）
      direct-nameserver-follow-policy : false
      direct-nameserver : []

      # 被路由规则判定为 走代理（Proxy / 代理组） 的域名，强制使用这组 DNS 解析，不再走全局 nameserver。
      proxy-server-nameserver = [
        "https://doh.pub/dns-query",
        "https://dns.alidns.com/dns-query",
        "tls://223.5.5.5",
      ]
    },
    {
      # fake-ip 相关配置，黑名单模式，一些网站不参与fake-ip的解析
      enhanced-mode = "fake-ip"
      fake-ip-filter = concat([
        "*.lan",
        "*.local",
        "*.arpa",
        "time.*.com",
        "ntp.*.com",
        "time.*.com",
        "+.market.xiaomi.com",
        "localhost.ptlogin2.qq.com",
        "*.msftncsi.com",
        "www.msftconnecttest.com",
      ], var.extra_fake_ip_filter)
      fake-ip-filter-mode : "blacklist"
      fake-ip-range : "198.18.0.1/16"
    },
  )

  static_config = {
    "mode" = "rule"

    "dns" = merge(local.default_dns_config, var.dns_config)

    # 域名嗅探：TUN 模式下从 TLS SNI / HTTP Host 还原真实域名，
    # 覆盖被 DNS 污染或 fake-ip 的目标 IP，避免域名丢失导致规则误判。
    "sniffer" = {
      enable            = true
      force-dns-mapping = true
      # 对所有未获取到域名的流量进行强制嗅探
      parse-pure-ip        = true
      override-destination = true
      sniff = {
        QUIC = {
          ports = [443]
        }
        TLS = {
          ports = [443, 8443]
        }
        HTTP = {
          ports                = [80, "8080-8880"]
          override-destination = true
        }
        TLS = {
          ports = [443, 8443]
        }
      }
    }

    "geox-url" = {
      "geoip"   = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geoip.dat"
      "geosite" = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geosite.dat"
      "mmdb"    = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geoip.metadb"
    }

    "geo-auto-update"     = true
    "geo-update-interval" = 24

    "log-level" = var.log_level
    "ipv6"      = var.ipv6
    "profile"   = var.profile_config

    "external-controller" = var.external_controller

    "external-doh-server" = "/dns-query"
  }

  # tun 必须走顶层字段。listeners 下的 tun 不经过 parseTun，拿不到 inet4-address 默认值，
  # 内核接口只有 fe80，auto-route 装不上路由，而 DNS 仍在返回 fake-ip，结果是整机断网
  tun_config = { for k, v in { "tun" = var.tun } : k => v if v != null }

  # UI 三件套只在显式要求时才输出：写了 external-ui-url 的实例每次启动都会去下载面板，
  # 而 NixOS 模块用 -ext-ui 把面板目录指到只读的 store，下载必然失败（且无意义）
  external_ui_config = {
    for k, v in {
      "external-ui"      = var.external_ui.path
      "external-ui-name" = var.external_ui.name
      "external-ui-url"  = var.external_ui.url
    } : k => v if v != null
  }

  default_rule_providers = {
    "apple-proxy" = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/Apple-proxy.yaml"
      path     = "./ruleset/Apple-proxy.yaml"
      interval = 3600
    }
    "apple-direct" = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/Apple-direct.yaml"
      path     = "./ruleset/Apple-direct.yaml"
      interval = 3600
    }
    "cn" = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/CN.yaml"
      path     = "./ruleset/CN.yaml"
      interval = 3600
    }
    "ad-keyword" = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/common-ad-keyword.yaml"
      path     = "./ruleset/common-ad-keyword.yaml"
      interval = 3600
    }
    foreign = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/foreign.yaml"
      path     = "./ruleset/foreign.yaml"
      interval = 3600
    }
    telegram = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/App/social/Telegram.yaml"
      path     = "./ruleset/Telegram.yaml"
      interval = 3600
    }
    lan = {
      type     = "http"
      behavior = "classical"
      url      = "https://cdn.jsdelivr.net/gh/Hackl0us/SS-Rule-Snippet@master/Rulesets/Clash/Basic/LAN.yaml"
      path     = "./ruleset/LAN.yaml"
      interval = 3600
    }
  }
  default_rules = [
    "DOMAIN-SUFFIX,bing.com,DIRECT",
    "RULE-SET,apple-proxy,${var.overseas_proxy_name}",
    "RULE-SET,apple-direct,DIRECT",
    "RULE-SET,cn,DIRECT",
    "RULE-SET,ad-keyword,REJECT",
    "RULE-SET,foreign,${var.overseas_proxy_name}",
    "RULE-SET,telegram,${var.overseas_proxy_name}",
    "RULE-SET,lan,DIRECT",
    "GEOIP,CN,DIRECT",
    "DOMAIN-SUFFIX,openai.com,${var.overseas_proxy_name}",
    "DOMAIN-SUFFIX,chatgpt.com,${var.overseas_proxy_name}",
  ]
}
