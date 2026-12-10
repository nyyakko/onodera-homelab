terraform {
  required_providers {
    authentik = {
      source  = "goauthentik/authentik"
      version = "= 2026.8.3"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
  }
}
