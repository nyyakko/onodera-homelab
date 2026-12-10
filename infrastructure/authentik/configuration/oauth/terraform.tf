locals {
  common_configuration = yamldecode(file("${path.root}/../../../../common-configuration.yaml"))

  sso_url     = local.common_configuration.sso_url
  sso_api_url = "${local.sso_url}/api/v3"

  guild_id = local.common_configuration.guild_id
}

data "sops_file" "secrets" {
  source_file = "values-secrets.enc.yaml"
}

data "authentik_flow" "default_source_authentication" {
  slug = "default-source-authentication"
}

data "authentik_flow" "default_source_enrollment" {
  slug = "default-source-enrollment"
}

resource "authentik_property_mapping_source_oauth" "discord_guild_mapping" {
  name = "discord-guild-mapping"
  expression = templatefile("expressions/discord_guild_mapping.py", {
    guild_id = local.guild_id
  })
}

resource "authentik_property_mapping_provider_scope" "user_group_mapping" {
  name       = "user-group-mapping"
  scope_name = "groups"
  expression = <<-EOF
    return {
      "groups": [group.name for group in request.user.groups.all()]
    }
  EOF
}

resource "authentik_source_oauth" "oauth_source" {
  name                = "Discord OAuth"
  slug                = "discord"
  additional_scopes   = "guilds guilds.members.read"
  group_matching_mode = "name_link"
  provider_type       = "discord"
  consumer_key        = data.sops_file.secrets.data["consumer_key"]
  consumer_secret     = data.sops_file.secrets.data["consumer_secret"]

  enrollment_flow     = data.authentik_flow.default_source_enrollment.id
  authentication_flow = data.authentik_flow.default_source_authentication.id
  property_mappings = [
    authentik_property_mapping_source_oauth.discord_guild_mapping.id,
    authentik_property_mapping_provider_scope.user_group_mapping.id,
  ]
}

resource "authentik_system_settings" "settings" {
  avatars = "attributes.avatar,initials"
  flags = jsonencode({
    core_default_app_access                = true,
    enterprise_audit_include_expanded_diff = false,
    flows_refresh_others                   = false,
    flows_continuous_login                 = false
  })
}

resource "authentik_policy_expression" "oauth_policy" {
  name       = "discord-guild-membership-validation"
  expression = file("expressions/discord_guild_membership.py")
}

resource "authentik_policy_binding" "shared_oauth_policy" {
  for_each = {
    auth       = data.authentik_flow.default_source_authentication,
    enrollment = data.authentik_flow.default_source_enrollment,
  }

  target = each.value.id
  policy = authentik_policy_expression.oauth_policy.id
  order  = 0
}

resource "authentik_stage_identification" "default_authentication_identification" {
  name        = "default-authentication-identification"
  user_fields = ["username", "email"]
  sources = [
    authentik_source_oauth.oauth_source.uuid
  ]
}
