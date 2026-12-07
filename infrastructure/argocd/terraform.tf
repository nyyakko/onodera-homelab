provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "minikube"
}

resource "kubernetes_namespace_v1" "argocd_namespace" {
  metadata {
    name = "argocd"
  }
}

resource "kubernetes_secret_v1" "sops_age_key" {
  metadata {
    name      = "sops-age-key"
    namespace = "argocd"
  }

  data = {
    "keys.txt" = file(pathexpand("~/.config/sops/age/keys.txt"))
  }

  depends_on = [kubernetes_namespace_v1.argocd_namespace]
}

resource "kubernetes_config_map_v1" "argocd_cmp_sops" {
  metadata {
    name      = "argocd-cmp-sops-config"
    namespace = "argocd"
  }

  data = {
    "plugin.yaml" = file(pathexpand("./configuration/manifests/sops-cmp.yaml"))
  }

  depends_on = [kubernetes_secret_v1.sops_age_key]
}

resource "helm_release" "app" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"

  values = [file("${path.module}/configuration/values.yaml")]

  depends_on = [kubernetes_secret_v1.sops_age_key, kubernetes_config_map_v1.argocd_cmp_sops]
}
