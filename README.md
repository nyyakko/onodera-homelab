# Onodera homelab

Here lives the configuration for my homelab.

## Preparing the environment

Much of this is specific to my own environment, but one can easily adapt everything shown here to their own deployment.

### Required programs

- tailscale
- minikube
- apache
- dnsmasq

### Setting up the network

For this to be accessible from other devices connected inside the [tailnet](https://tailscale.com/docs/concepts/tailnet), a couple things needs to be done first:

1. Configuring the Tailscale
    - Invite users to the Tailscale network
    - Create a custom NS with a split DNS pointing to the IP of the device hosting the homelab assigned by Tailscale
2. Configure the Apache reverse proxy
    - Install the Apache modules
        - proxy
        - proxy_http
        - headers
    - Copy `onodera-proxy.conf` to `/etc/apache2/sites-available/`
    - Enable the site with `a2ensite onodera-proxy.conf`
    - Reload Apache with `sudo systemctl reload apache2`
3. Configure the dnsmasq DNS Server
    - Copy `onodera.conf` to `/etc/dnsmasq.d/`
    - Copy `onodera.hosts` to `/etc/dnsmasq.hosts`
    - Restart dnsmasq with `sudo systemctl restart dnsmasq`

At this point the network side of the things should be ready to accept connections.

#### Adding a relay

In case you want to relay connections to your main machine (the one that hosts the homelab) from another one, you can basically repeat everything done in the previous sections, but replace the following files:

##### onodera-proxy.conf

```conf
<VirtualHost <TS_RELAY_IP>:80>
    ServeName onodera.local
    ServerAlias *.onodera.local

    ProxyPreserveHost On
    ProxyPass        / http://<TARGET_IP>/ upgrade=websocket
    ProxyPassReverse / http://<TARGET_IP>/
    RequestHeader set X-Forwarded-Proto "http"

    LimitRequestBody 0
    ProxyTimeout 10
</VirtualHost>
```

##### onodera.conf

```conf
listen-address=<TS_RELAY_IP>
bind-dynamic
no-resolv
no-hosts
local=/onodera.local/
address=/onodera.local/<TS_RELAY_IP>
```

And finally, you shold append the following to your `/etc/hosts` file:

```conf
<TARGET_IP> argocd.onodera.local authentik.onodera.local immich.onodera.local
```

Then apply the config for both services (Apache and dnsmasq) and you should be able to access the homelab from the relay.
