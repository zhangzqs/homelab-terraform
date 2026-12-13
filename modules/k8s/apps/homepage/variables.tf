variable "httproute_hostname" {
  description = "Homepage 的访问域名"
  type        = string
}

variable "configuration" {
  description = "Homepage 的配置文件内容，键为文件名"
  type        = map(string)
  default     = {}
}

variable "gateway_name" {
  description = "Gateway 资源名称"
  type        = string
}

variable "gateway_namespace" {
  description = "Gateway 所在命名空间"
  type        = string
}
