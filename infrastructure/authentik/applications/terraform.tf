locals {
  values = yamldecode(file("values.yaml"))
}

data "authentik_flow" "default_authorization" {
  slug = "default-provider-authorization-implicit-consent"
}

data "authentik_flow" "default_invalidation" {
  slug = "default-provider-invalidation-flow"
}

data "authentik_property_mapping_provider_scope" "scopes" {
  managed_list = [
    "goauthentik.io/providers/oauth2/scope-openid",
    "goauthentik.io/providers/oauth2/scope-email",
    "goauthentik.io/providers/oauth2/scope-profile"
  ]
}

data "authentik_certificate_key_pair" "signing_key" {
  for_each = {
    for app in local.values.applications : app.slug => app
    if try(app.enable_rs256, false)
  }

  name = "authentik Self-signed Certificate"
}

resource "authentik_provider_oauth2" "application_provider" {
  for_each = { for app in local.values.applications : app.slug => app }

  name               = "Provider for ${each.value.name}"
  client_id          = each.value.slug
  authorization_flow = data.authentik_flow.default_authorization.id
  invalidation_flow  = data.authentik_flow.default_invalidation.id

  allowed_redirect_uris = [
    for path in each.value.allowed_redirect_paths : {
      url               = "${each.value.base}${path}"
      matching_mode     = "strict"
      redirect_uri_type = "authorization"
    }
  ]

  grant_types = [
    "authorization_code",
    "implicit",
    "hybrid",
    "refresh_token",
    "client_credentials",
    "password",
    "urn:ietf:params:oauth:grant-type:device_code"
  ]

  signing_key = try(data.authentik_certificate_key_pair.signing_key[each.value.slug].id, null)

  property_mappings = data.authentik_property_mapping_provider_scope.scopes.ids
}

resource "authentik_application" "application" {
  for_each = { for app in local.values.applications : app.slug => app }

  name              = each.value.name
  slug              = each.value.slug
  protocol_provider = authentik_provider_oauth2.application_provider[each.value.slug].id
  meta_launch_url   = each.value.base
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "minikube"
}

resource "kubernetes_secret_v1" "application_oauth" {
  for_each = { for app in local.values.applications : app.slug => app }

  metadata {
    name      = "oauth-secrets"
    namespace = each.value.namespace
  }

  data = {
    OAUTH_CLIENT_ID     = authentik_provider_oauth2.application_provider[each.value.slug].client_id
    OAUTH_CLIENT_SECRET = authentik_provider_oauth2.application_provider[each.value.slug].client_secret
  }
}
