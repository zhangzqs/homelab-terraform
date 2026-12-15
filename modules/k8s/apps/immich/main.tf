resource "kubernetes_namespace_v1" "namespace" {
  metadata {
    name = "immich"
  }
}

resource "kubernetes_persistent_volume_claim_v1" "data" {
  for_each = var.storage

  wait_until_bound = false

  metadata {
    name      = "immich-${each.key}"
    namespace = kubernetes_namespace_v1.namespace.metadata[0].name
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = each.value.storage_class

    resources {
      requests = { storage = each.value.size }
    }
  }
}

resource "helm_release" "immich" {
  depends_on = [kubernetes_deployment_v1.postgres]

  name       = "immich"
  repository = "oci://ghcr.io/immich-app/immich-charts"
  chart      = "immich"
  version    = "0.13.4"
  namespace  = kubernetes_namespace_v1.namespace.metadata[0].name
  timeout    = 600

  values = [yamlencode({
    controllers = {
      main = {
        containers = {
          main = {
            image = { tag = "v3.4.2" }
            env = {
              DB_HOSTNAME      = kubernetes_service_v1.postgres.metadata[0].name
              DB_USERNAME      = "immich"
              DB_DATABASE_NAME = "immich"
              DB_PASSWORD = {
                valueFrom = {
                  secretKeyRef = {
                    name = kubernetes_secret_v1.postgres.metadata[0].name
                    key  = "password"
                  }
                }
              }
            }
          }
        }
      }
    }
    immich = {
      persistence = {
        library = { existingClaim = kubernetes_persistent_volume_claim_v1.data["library"].metadata[0].name }
      }
    }
    server = {
      controllers = {
        main = {
          strategy = "Recreate"
          containers = {
            main = {
              resources = { requests = var.resource_requests.server }
              probes = {
                startup   = { spec = { timeoutSeconds = 5 } }
                readiness = { spec = { timeoutSeconds = 5 } }
                liveness  = { spec = { timeoutSeconds = 5, failureThreshold = 6 } }
              }
            }
          }
        }
      }
    }
    machine-learning = {
      controllers = {
        main = {
          containers = {
            main = {
              resources = { requests = var.resource_requests.machine_learning }
            }
          }
        }
      }
    }
    valkey = { enabled = true }
  })]
}

resource "kubernetes_manifest" "route" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = "immich"
      namespace = helm_release.immich.namespace
    }
    spec = {
      hostnames = [var.httproute_hostname]
      parentRefs = [{
        name      = var.gateway_name
        namespace = var.gateway_namespace
      }]
      rules = [{
        backendRefs = [{ name = "immich-server", port = 2283 }]
      }]
    }
  }
}
