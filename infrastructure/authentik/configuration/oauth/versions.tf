terraform {
  required_providers {
    authentik = {
      source  = "goauthentik/authentik"
      version = "= 2026.8.3"
    }
    sops = {
      source  = "carlpett/sops"
      version = "~> 1.4"
    }
  }
}
