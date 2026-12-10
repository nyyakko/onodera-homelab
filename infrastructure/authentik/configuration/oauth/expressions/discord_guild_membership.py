# https://docs.goauthentik.io/users-sources/sources/social-logins/discord/#check-discord-guild-membership

from authentik.sources.oauth.models import OAuthSource

source = request.context.get("source")
if not isinstance(source, OAuthSource) or source.provider_type != "discord":
    return True

discord = request.context.get("prompt_data", {}).get("attributes", {}).get("discord", {})
if not discord.get("is_member"):
    ak_message("You are not a member of the required Discord guild.")
    return False
return True
