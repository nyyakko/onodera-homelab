# https://docs.goauthentik.io/users-sources/sources/social-logins/discord/#sync-discord-roles-and-avatars-to-authentik

from authentik.core.models import Group

guild_id = "${guild_id}"
guild_url = f"https://discord.com/api/v10/users/@me/guilds/{guild_id}/member"

response = client.do_request("GET", guild_url, token=token)
if response.status_code == 404:
    is_member = False
    role_ids = []
else:
    response.raise_for_status()
    is_member = True
    role_ids = response.json()["roles"]

groups = Group.objects.filter(attributes__discord_role_id__in=role_ids)
avatar_url = None
if info.get("avatar"):
    avatar_url = (
        f"https://cdn.discordapp.com/avatars/{info['id']}/{info['avatar']}.png?size=128"
    )

return {
    "name": info.get("global_name") or info.get("username"),
    "groups": list(groups.values_list("name", flat=True)),
    "attributes": {
        "discord": {
            "id": info.get("id"),
            "username": info.get("username"),
            "guild_id": guild_id,
            "is_member": is_member,
            "role_ids": role_ids,
        },
        "avatar": avatar_url,
    },
}
