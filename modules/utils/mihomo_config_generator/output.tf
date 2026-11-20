output "raw_config_content" {
  description = "未经 Mihomo 内核校验的配置文件内容"
  value       = local.config_content
}

output "config_content" {
  description = "Mihomo 配置文件内容，默认已经过 Mihomo 内核校验"
  # 依赖 apply 后才确定的校验结果，避免校验失败时发布无效配置。
  value = var.validate ? module.mihomo_config_validator[0].config_content : local.config_content
}
