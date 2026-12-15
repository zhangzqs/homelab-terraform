locals {
  name   = "homepage"
  labels = { "app.kubernetes.io/name" = local.name }
}

resource "kubernetes_namespace_v1" "homepage" {
  metadata {
    name = local.name
  }
}

resource "kubernetes_config_map_v1" "homepage" {
  metadata {
    name      = local.name
    namespace = kubernetes_namespace_v1.homepage.metadata[0].name
  }

  data = merge({
    "kubernetes.yaml" = yamlencode({
      mode    = "cluster"
      gateway = true
      ingress = false
    })
    "settings.yaml" = yamlencode({
      title  = "Homelab"
      target = "_self"
    })
    "bookmarks.yaml" = "[]"
    "services.yaml"  = "[]"
    "widgets.yaml"   = "[]"
    "docker.yaml"    = ""
    "proxmox.yaml"   = ""
    "custom.css"     = ""
    "custom.js"      = ""
  }, var.configuration)
}

resource "kubernetes_deployment_v1" "homepage" {
  lifecycle {
    ignore_changes = [spec[0].template[0].metadata[0].annotations["kubectl.kubernetes.io/restartedAt"]]
  }

  depends_on = [kubernetes_cluster_role_binding_v1.homepage]

  metadata {
    name      = local.name
    namespace = kubernetes_namespace_v1.homepage.metadata[0].name
  }

  spec {
    selector {
      match_labels = local.labels
    }

    template {
      metadata {
        labels = local.labels
        annotations = {
          "checksum/config" = sha256(jsonencode(kubernetes_config_map_v1.homepage.data))
        }
      }

      spec {
        service_account_name = kubernetes_service_account_v1.homepage.metadata[0].name

        security_context {
          run_as_non_root = true
          run_as_user     = 1000
          run_as_group    = 1000
          fs_group        = 1000

          seccomp_profile {
            type = "RuntimeDefault"
          }
        }

        container {
          name  = local.name
          image = "ghcr.io/gethomepage/homepage:v2.10.0"

          security_context {
            allow_privilege_escalation = false

            capabilities {
              drop = ["ALL"]
            }
          }

          env {
            name  = "HOMEPAGE_ALLOWED_HOSTS"
            value = var.httproute_hostname
          }

          port {
            name           = "http"
            container_port = 3000
          }

          readiness_probe {
            http_get {
              path = "/api/healthcheck"
              port = "http"

              http_header {
                name  = "Host"
                value = var.httproute_hostname
              }
            }
          }

          dynamic "volume_mount" {
            for_each = keys(kubernetes_config_map_v1.homepage.data)

            content {
              name       = "config"
              mount_path = "/app/config/${volume_mount.value}"
              sub_path   = volume_mount.value
              read_only  = true
            }
          }

          volume_mount {
            name       = "logs"
            mount_path = "/app/config/logs"
          }
        }

        volume {
          name = "config"

          config_map {
            name = kubernetes_config_map_v1.homepage.metadata[0].name
          }
        }

        volume {
          name = "logs"

          empty_dir {}
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "homepage" {
  metadata {
    name      = local.name
    namespace = kubernetes_namespace_v1.homepage.metadata[0].name
  }

  spec {
    selector = local.labels

    port {
      name        = "http"
      port        = 3000
      target_port = "http"
    }
  }
}

resource "kubernetes_manifest" "route" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = local.name
      namespace = kubernetes_namespace_v1.homepage.metadata[0].name
    }
    spec = {
      hostnames = [var.httproute_hostname]
      parentRefs = [{
        name      = var.gateway_name
        namespace = var.gateway_namespace
      }]
      rules = [{
        backendRefs = [{
          name = kubernetes_service_v1.homepage.metadata[0].name
          port = kubernetes_service_v1.homepage.spec[0].port[0].port
        }]
      }]
    }
  }
}
