provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "minikube"
}

resource "kubernetes_namespace_v1" "namespace" {
  metadata {
    name = "authentik"
  }
}

data "sops_file" "secrets" {
  for_each = {
    config   = "config"
    database = "database"
  }

  source_file = "configuration/manifests/${each.value}-secrets.enc.yaml"
}

resource "kubernetes_secret_v1" "secrets" {
  for_each = data.sops_file.secrets

  metadata {
    name      = "${each.key}-secrets"
    namespace = "authentik"
  }

  data = try(yamldecode(each.value.raw).stringData, yamldecode(each.value.raw))

  depends_on = [kubernetes_namespace_v1.namespace]
}

resource "helm_release" "app" {
  name       = "authentik"
  repository = "https://charts.goauthentik.io"
  chart      = "authentik"
  namespace  = "authentik"
  version    = "2026.8.7"

  values = [file("${path.module}/configuration/values.yaml")]

  depends_on = [kubernetes_secret_v1.secrets]
}
