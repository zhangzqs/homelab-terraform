module "mihomo_config_validator" {
  source = "../mihomo_config_validator"
  count  = var.validate ? 1 : 0

  config_content = local.config_content
  mihomo_image   = var.mihomo_image
}
