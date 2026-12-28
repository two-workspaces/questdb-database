# The official QuestDB image, pinned to a release. The wrapper refuses the default logins, sizes
# the Java heap, QuestDB's own memory limit and its buffers from the memory the service has,
# keeps the data on a volume, answers on the private network over IPv6 too, restarts QuestDB
# when it dies, and shows a page that says what to fix instead of a crash loop.
FROM questdb/questdb:10.4.0

# haproxy: QuestDB listens on IPv4 only, and older Railway environments have a private network
# with IPv6 only. It also serves the page while QuestDB can't run.
RUN set -eux; \
	microdnf install -y --setopt=install_weak_deps=0 --nodocs haproxy; \
	microdnf clean all; \
	rm -rf /var/cache/* /var/log/*

COPY railway/relay.cfg railway/notice.cfg /usr/local/share/railway/
COPY --chmod=0755 railway/railway-entrypoint railway/railway-notice /usr/local/bin/

# The build stops when a new version changes upstream's own start script: read it before bumping.
RUN set -eux; \
	bash -n /usr/local/bin/railway-entrypoint; bash -n /usr/local/bin/railway-notice; \
	command -v setpriv curl gosu; \
	PORT=9003 haproxy -c -f /usr/local/share/railway/relay.cfg; \
	mkdir -p /tmp/railway-notice; echo ok >/tmp/railway-notice/index.html; \
	haproxy -c -f /usr/local/share/railway/notice.cfg; rm -rf /tmp/railway-notice; \
	sha256sum /docker-entrypoint.sh; \
	echo '40c252fcb3f3c349c8d24c2c58e951896fdcad6b69c162a3ba01eaafb1701162  /docker-entrypoint.sh' | sha256sum -c -

ENTRYPOINT ["railway-entrypoint"]
CMD []
