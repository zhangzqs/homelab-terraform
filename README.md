# Homelab Terraform Modules

可复用的 Terraform 模块集合，用于部署家庭实验室的 Kubernetes 应用和配置。

## 模块列表

### `modules/k8s/apps/` - Kubernetes 应用模块

| 模块 | 说明 |
| --- | --- |
| `modules/k8s/apps/aria2/` | Aria2 + AriaNg 下载服务 |
| `modules/k8s/apps/common_simple_app/` | 通用简单应用模块 |
| `modules/k8s/apps/drawio/` | Draw.io 在线绘图 |
| `modules/k8s/apps/homepage/` | Homepage 导航页 |
| `modules/k8s/apps/immich/` | Immich 照片管理 |
| `modules/k8s/apps/it_tools/` | IT Tools 工具箱 |
| `modules/k8s/apps/kms/` | KMS 激活服务 |
| `modules/k8s/apps/plantuml/` | PlantUML 服务 |
| `modules/k8s/apps/speedtest/` | Speedtest 测速服务 |
| `modules/k8s/apps/vaultwarden/` | Vaultwarden 密码管理 |

### `modules/utils/` - 工具模块

| 模块 | 说明 |
| --- | --- |
| `modules/utils/mihomo_config_generator/` | Mihomo 配置文件生成器 |
| `modules/utils/mihomo_config_validator/` | Mihomo 配置校验器 |

## 使用方式

### 引用模块

```hcl
module "aria2" {
  source = "github.com/zhangzqs/homelab-terraform//modules/k8s/apps/aria2?ref=master"

  httproute_hostname        = "aria2.example.com"
  gateway_name              = "gateway"
  gateway_namespace         = "gateway-system"
  pvc_storage_class_name    = "local-path"
  aria2_rpc_secret          = var.aria2_rpc_secret
  aria2_rpc_secret_revision = 1
}
```

### 私有配置仓库

Stack 配置（tfvars、state 文件等敏感数据）存放在私有仓库 [homelab-terraform-stacks](https://github.com/zhangzqs/homelab-terraform-stacks)，通过 `git@github.com:` SSH URL 引用本仓库的模块。

## 项目结构

```text
.
├── modules/
│   ├── k8s/
│   │   └── apps/             # K8s 应用部署
│   └── utils/                # 工具模块
│       ├── mihomo_config_generator/  # Mihomo 配置生成
│       └── mihomo_config_validator/  # Mihomo 配置校验
└── .github/workflows/        # CI 配置
```

## 代码统计

<!-- tokei-start -->
```
===============================================================================
 Language            Files        Lines         Code     Comments       Blanks
===============================================================================
 HCL                   107         7453         5834          643          976
 Pan                    21         1154          860          120          174
 Shell                  16         1025          677          157          191
-------------------------------------------------------------------------------
 Markdown                9         1028            0          731          297
 |- BASH                 6          186           96           59           31
 |- HCL                  8          477          373           46           58
 |- YAML                 1            6            6            0            0
 (Total)                           1697          475          836          386
===============================================================================
 Total                 153        10660         7371         1651         1638
===============================================================================
```
<!-- tokei-end -->

## 许可证

本项目采用 [MIT License](LICENSE) 开源协议。
