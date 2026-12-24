# pebble (unused here) ships in the base image outside apt, so upgrades cannot
# patch it. Copying into scratch keeps it out of the final image layers too.
FROM ubuntu:26.04 AS base
RUN rm -f /usr/bin/pebble

FROM scratch
COPY --from=base / /

ENV DEBIAN_FRONTEND=noninteractive

USER root

RUN apt-get -y update && apt-get -y upgrade && \
apt-get -q -y --no-install-recommends install \
    postfix \
    mailutils \
    libsasl2-2 \
    ca-certificates \
    ssl-cert \
    tzdata \
    libsasl2-modules && \
postconf -e smtpd_banner="\$myhostname ESMTP" && \
postconf -e relayhost=[smtp-relay.gmail.com]:587 && \
postconf -e inet_protocols=ipv4 && \
postconf -e smtp_sasl_auth_enable=no && \
postconf -e smtp_tls_CApath=/etc/ssl/certs && \
postconf -e smtp_tls_security_level=may && \
postconf -e smtpd_tls_security_level=may && \
postconf -e smtpd_tls_cert_file=/etc/ssl/certs/ssl-cert-snakeoil.pem && \
postconf -e smtpd_tls_key_file=/etc/ssl/private/ssl-cert-snakeoil.key && \
apt-get install -q -y --no-install-recommends \
    syslog-ng \
    syslog-ng-core && \
sed -i -E 's/^(\s*)system\(\);/\1unix-stream("\/dev\/log");/' /etc/syslog-ng/syslog-ng.conf && \
sed -i '/^smtp_tls_CAfile =/d' /etc/postfix/main.cf && \
apt-get install -q -y --no-install-recommends \
    supervisor && \
rm -rf /var/lib/apt/lists/* /tmp/* && \
apt-get autoremove -y && \
apt-get autoclean

COPY supervisord.conf /etc/supervisor/
COPY init.sh /opt/init.sh

EXPOSE 25

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/supervisord.conf"]
