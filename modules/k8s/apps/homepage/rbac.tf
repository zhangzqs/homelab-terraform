resource "kubernetes_service_account_v1" "homepage" {
  metadata {
    name      = local.name
    namespace = kubernetes_namespace_v1.homepage.metadata[0].name
  }
}

resource "kubernetes_cluster_role_v1" "homepage" {
  metadata {
    name = local.name
  }

  rule {
    api_groups = ["gateway.networking.k8s.io"]
    resources  = ["httproutes", "gateways"]
    verbs      = ["get", "list"]
  }

  rule {
    api_groups = ["", "metrics.k8s.io"]
    resources  = ["nodes", "pods"]
    verbs      = ["get", "list"]
  }
}

resource "kubernetes_cluster_role_binding_v1" "homepage" {
  metadata {
    name = local.name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role_v1.homepage.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.homepage.metadata[0].name
    namespace = kubernetes_service_account_v1.homepage.metadata[0].namespace
  }
}
