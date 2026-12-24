FROM alpine:3.25

RUN apk upgrade --no-cache && \
    apk add --no-cache \
        ca-certificates \
        cyrus-sasl \
        cyrus-sasl-login \
        openssl \
        postfix \
        tzdata && \
    postconf -e \
        'maillog_file = /dev/stdout' \
        'smtpd_banner = $myhostname ESMTP' \
        'relayhost = [smtp-relay.gmail.com]:587' \
        'inet_interfaces = all' \
        'inet_protocols = ipv4' \
        'smtpd_relay_restrictions = permit_mynetworks, defer_unauth_destination' \
        'smtp_sasl_auth_enable = no' \
        'smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt' \
        'smtp_tls_security_level = may' \
        'smtp_tls_session_cache_database = lmdb:${data_directory}/smtp_scache' \
        'smtpd_tls_security_level = may' \
        'smtpd_tls_cert_file = /etc/postfix/tls/cert.pem' \
        'smtpd_tls_key_file = /etc/postfix/tls/key.pem' && \
    newaliases

COPY --chmod=755 init.sh /opt/init.sh

EXPOSE 25

CMD ["/opt/init.sh"]
