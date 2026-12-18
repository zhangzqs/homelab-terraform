variable "proxy_providers" {
  description = "代理提供者配置（完全自定义，对应 mihomo proxy-providers 字段）"
  type        = any
  default = {
    # 订阅地址示例（需替换为实际可用的订阅地址）：
    # provider1 = {
    #   type     = "http"
    #   url      = "https://example.com/path/to/your/subscription"
    #   interval = 3600
    #   path     = "./proxies/provider1.yaml"
    # }
  }
}

variable "proxy_groups" {
  description = "代理组配置（完全自定义，对应 mihomo proxy-groups 字段）"
  type        = any
  default     = []
}

variable "proxies" {
  description = "代理服务器配置（完全自定义，对应 mihomo proxies 字段）"
  type        = any
  default     = []
}

variable "extra_rule_providers" {
  description = "额外的规则集提供者，会追加到内置默认规则集之后（对应 mihomo rule-providers 字段）"
  type        = any
  default     = {}
}

variable "overseas_proxy_name" {
  description = "海外代理组名称，内置规则中需要走代理时引用此名称"
  type        = string

  validation {
    condition     = length(var.overseas_proxy_name) > 0
    error_message = "overseas_proxy_name 不能为空"
  }
}

variable "external_controller" {
  description = "RESTful API 监听地址"
  type        = string
  default     = "127.0.0.1:9093"
}

variable "external_ui" {
  description = "面板 UI：path 为本地目录，name 为其中的子目录名，url 为自动更新来源。默认什么都不写——由启动参数 -ext-ui 提供，或不用面板"
  type = object({
    path = optional(string)
    name = optional(string)
    url  = optional(string)
  })
  default = {}
}

variable "default_rule_target" {
  description = "MATCH 兜底规则的目标（通常是代理组名称或 DIRECT/REJECT）"
  type        = string
  default     = "DIRECT"

  validation {
    condition     = length(var.default_rule_target) > 0
    error_message = "default_rule_target 不能为空"
  }
}

variable "extra_rules_before" {
  description = "追加在内置规则之前的额外规则列表"
  type        = any
  default     = []
}

variable "extra_rules_after" {
  description = "追加在内置规则之后的额外规则列表"
  type        = any
  default     = []
}

variable "tun" {
  description = "顶层 tun 配置（对应 mihomo tun 字段）。必须写在顶层：listeners 下的 tun 只创建网络设备，不会补接口地址和路由，接管不了系统流量"
  type        = any
  default     = null
}

variable "listeners" {
  description = "监听器配置（完全自定义，对应 mihomo listeners 字段）"
  type        = any
  default     = []
}

variable "ipv6" {
  description = "是否启用 IPv6，同时控制顶层 ipv6 与 dns.ipv6。默认关闭：没有 v6 出口时开着，每条连接都要先等一次 AAAA 超时"
  type        = bool
  default     = false
}

variable "profile_config" {
  description = "profile 段（对应 mihomo profile 字段）。默认持久化面板里手选的节点与 fake-ip 映射，服务重启后不用重选"
  type        = any
  default = {
    store-selected = true
    store-fake-ip  = true
  }
}

variable "dns_listen" {
  description = "DNS 监听地址（对应 dns.listen）。默认只服务本机，避免在局域网里开一个开放解析器；要给局域网客户端当 DNS 时才传 0.0.0.0:53"
  type        = string
  default     = "127.0.0.1:53"
}

variable "dns_config" {
  description = "DNS 配置扩展（会与默认配置 merge，对应 mihomo dns 字段）"
  type        = any
  default     = {}
}

variable "extra_fake_ip_filter" {
  description = "追加到默认 fake-ip 黑名单的域名"
  type        = list(string)
  default     = []
}

variable "hosts" {
  description = "静态域名解析映射（对应 Mihomo 顶层 hosts 字段）"
  type        = any
  default     = {}
}

variable "log_level" {
  description = "日志级别（silent/error/warning/info/debug）。默认 warning：debug 级别在 TUN 全流量场景下日志增长极快，曾撑爆 LXC 磁盘"
  type        = string
  default     = "warning"

  validation {
    condition     = contains(["silent", "error", "warning", "info", "debug"], var.log_level)
    error_message = "log_level 必须是 silent/error/warning/info/debug 之一"
  }
}

variable "validate" {
  description = "是否用 Mihomo 内核校验生成的配置。默认开启：校验失败会让 apply 报错，且不会发布无效配置"
  type        = bool
  default     = true
}

variable "mihomo_image" {
  description = "校验用 Mihomo Docker 镜像，应与部署端内核版本保持一致"
  type        = string
  default     = "metacubex/mihomo:v1.19.35"
}
