locals {
  immich_postgres_name   = "immich-postgres"
  immich_postgres_labels = { app = local.immich_postgres_name }
}

resource "kubernetes_secret_v1" "postgres" {
  metadata {
    name      = local.immich_postgres_name
    namespace = kubernetes_namespace_v1.namespace.metadata[0].name
  }

  data_wo          = { password = var.postgres_password }
  data_wo_revision = 1
}

resource "kubernetes_service_v1" "postgres" {
  metadata {
    name      = local.immich_postgres_name
    namespace = kubernetes_namespace_v1.namespace.metadata[0].name
  }

  spec {
    selector = local.immich_postgres_labels

    port {
      port = 5432
    }
  }
}

resource "kubernetes_deployment_v1" "postgres" {
  metadata {
    name      = local.immich_postgres_name
    namespace = kubernetes_namespace_v1.namespace.metadata[0].name
  }

  spec {
    replicas = 1

    strategy {
      type = "Recreate"
    }

    selector {
      match_labels = local.immich_postgres_labels
    }

    template {
      metadata {
        labels = local.immich_postgres_labels
      }

      spec {
        automount_service_account_token = false

        container {
          name  = "postgres"
          image = "ghcr.io/immich-app/postgres:14-vectorchord0.4.3-pgvectors0.2.0@sha256:bcf63357191b76a916ae5eb93464d65c07511da41e3bf7a8416db519b40b1c23"

          resources {
            requests = var.resource_requests.postgres
          }

          env {
            name  = "POSTGRES_USER"
            value = "immich"
          }
          env {
            name  = "POSTGRES_DB"
            value = "immich"
          }
          env {
            name  = "POSTGRES_INITDB_ARGS"
            value = "--data-checksums"
          }
          env {
            name  = "PGDATA"
            value = "/var/lib/postgresql/data/pgdata"
          }
          env {
            name = "POSTGRES_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "password"
              }
            }
          }

          readiness_probe {
            exec {
              command = ["pg_isready", "-h", "127.0.0.1", "-d", "immich", "-U", "immich"]
            }
          }

          volume_mount {
            name       = "postgres"
            mount_path = "/var/lib/postgresql/data"
          }
          volume_mount {
            name       = "shm"
            mount_path = "/dev/shm"
          }
        }

        volume {
          name = "postgres"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.data["postgres"].metadata[0].name
          }
        }
        volume {
          name = "shm"
          empty_dir {
            medium     = "Memory"
            size_limit = "128Mi"
          }
        }
      }
    }
  }
}
