#!/bin/sh
set -e

# Set timezone
if [ -n "${SYSTEM_TIMEZONE}" ]; then
    if [ -f "/usr/share/zoneinfo/${SYSTEM_TIMEZONE}" ]; then
        echo "setting timezone = ${SYSTEM_TIMEZONE}"
        ln -snf "/usr/share/zoneinfo/${SYSTEM_TIMEZONE}" /etc/localtime
    else
        echo "unknown SYSTEM_TIMEZONE '${SYSTEM_TIMEZONE}', ignoring" >&2
    fi
fi

if [ -n "${MYHOSTNAME}" ]; then
    echo "setting myhostname = ${MYHOSTNAME}"
    postconf -e "myhostname = ${MYHOSTNAME}"
fi

# Set mynetworks for postfix relay
if [ -n "${MYNETWORKS}" ]; then
    echo "setting mynetworks = ${MYNETWORKS}"
    postconf -e "mynetworks = ${MYNETWORKS}"
fi

# Append to the default mydestination
if [ -n "${MYDESTINATION}" ]; then
    echo "adding to mydestination: ${MYDESTINATION}"
    postconf -e "mydestination = \$myhostname, localhost.\$mydomain, localhost, ${MYDESTINATION}"
fi

# Self-signed certificate for inbound STARTTLS, unless one is already there
if [ ! -f /etc/postfix/tls/cert.pem ] || [ ! -f /etc/postfix/tls/key.pem ]; then
    echo "generating self-signed certificate"
    mkdir -p /etc/postfix/tls
    (
        umask 077
        openssl req -x509 -newkey rsa:2048 -noenc -days 3650 -subj "/CN=postfix-relay" \
            -keyout /etc/postfix/tls/key.pem -out /etc/postfix/tls/cert.pem 2>/dev/null
    )
fi

# Log in to the relay host if credentials are given. The server's certificate
# must then be valid, so that the password only ever goes to the real host.
if [ -n "${EMAIL}" ] && [ -n "${EMAILPASS}" ]; then
    (
        umask 077
        printf '%s %s:%s\n' "$(postconf -h relayhost)" "${EMAIL}" "${EMAILPASS}" > /etc/postfix/sasl_passwd
        postmap lmdb:/etc/postfix/sasl_passwd
        rm /etc/postfix/sasl_passwd
    )
    postconf -e \
        'smtp_sasl_auth_enable = yes' \
        'smtp_sasl_password_maps = lmdb:/etc/postfix/sasl_passwd' \
        'smtp_sasl_security_options = noanonymous' \
        'smtp_tls_security_level = secure'
    echo "EMAIL/EMAILPASS login is set up."
else
    echo "EMAIL or EMAILPASS not set, relaying without login."
fi
unset EMAIL EMAILPASS

exec postfix start-fg
