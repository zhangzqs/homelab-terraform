variable "httproute_hostname" {
  description = "Immich 的访问域名"
  type        = string
}

variable "gateway_name" {
  description = "Gateway 资源名称"
  type        = string
}

variable "gateway_namespace" {
  description = "Gateway 所在命名空间"
  type        = string
}

variable "resource_requests" {
  description = "Immich 各组件的容器资源请求"
  type = object({
    server           = optional(map(string), {})
    postgres         = optional(map(string), {})
    machine_learning = optional(map(string), {})
  })
  default = {}
}

variable "storage" {
  description = "照片库和 PostgreSQL 的 PVC 存储类及容量"
  type = object({
    library  = object({ storage_class = string, size = string })
    postgres = object({ storage_class = string, size = string })
  })
}

variable "postgres_password" {
  description = "Immich PostgreSQL 密码"
  type        = string
  sensitive   = true
  ephemeral   = true
}
