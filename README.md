# docker-postfix-gmail-relay
A small Alpine-based docker image that uses postfix as a relay through Google's
SMTP relay service (`smtp-relay.gmail.com:587`). Useful to link to other images.

## Configurables

```
SYSTEM_TIMEZONE = UTC or America/New_York
MYHOSTNAME = relay.domain.com
MYNETWORKS = "10.0.0.0/8 192.168.0.0/16 172.16.0.0/12" (clients allowed to relay)
MYDESTINATION = hostname.domain.com, hostname (added to the defaults)
EMAIL = user@example.com (optional)
EMAILPASS = password (optional, usually a Google app password)
```

If both `EMAIL` and `EMAILPASS` are set, the relay logs in to Google with them.
Otherwise it relays without logging in, and Google must be set up to accept mail
from your IP address.

Clients can use STARTTLS on port 25. A self-signed certificate is generated on
first start; to use your own, mount `cert.pem` and `key.pem` into
`/etc/postfix/tls/`.

Mail logs go to `docker logs`.

## Example

```bash
docker build -t postfix-gmail-relay .

docker run -i -t --rm \
    --name gmail-relay \
    -p 9025:25 \
    -e SYSTEM_TIMEZONE="America/New_York" \
    -e MYHOSTNAME="relay.domain.com" \
    -e MYNETWORKS="10.0.0.0/8 192.168.0.0/16 172.16.0.0/12" \
    -e MYDESTINATION="hostname.domain.com, hostname" \
    -e EMAIL="user@example.com" \
    -e EMAILPASS="your_password" \
    postfix-gmail-relay
```
