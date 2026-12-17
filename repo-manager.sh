#!/usr/bin/env bash
# Start / stop a local Reposilite repository manager used by settings/mirror.xml.
# Its "releases" repository is configured to proxy (and cache) Maven Central and Red Hat GA.
set -euo pipefail
NAME=maven-demo-reposilite
URL=http://localhost:8080
TOKEN="admin:${REPOSILITE_SECRET:-secret}"

case "${1:-start}" in
  start)
    podman run -d --rm --name "$NAME" -p 8080:8080 \
      -e REPOSILITE_OPTS="--token $TOKEN" docker.io/dzikoysk/reposilite >/dev/null
    echo -n "Waiting for Reposilite on $URL "
    until curl -sf -u "$TOKEN" "$URL/api/status/instance" >/dev/null; do echo -n .; sleep 2; done
    echo " ready."

    # Add the upstream proxies to the "releases" repository.
    curl -sf -u "$TOKEN" "$URL/api/settings/domain/maven" | python3 -c '
import json, sys
cfg = json.load(sys.stdin)
for repo in cfg["repositories"]:
    if repo["id"] == "releases":
        repo["proxied"] = [
            {"reference": "https://repo.maven.apache.org/maven2", "store": True},
            {"reference": "https://maven.repository.redhat.com/ga", "store": True},
        ]
print(json.dumps(cfg))' |
      curl -sf -u "$TOKEN" -X PUT -H 'Content-Type: application/json' --data @- \
        "$URL/api/settings/domain/maven" >/dev/null
    echo "Proxying Maven Central + Red Hat GA at $URL/releases  (web UI: $URL, token $TOKEN)"
    ;;
  stop) podman stop "$NAME" >/dev/null && echo stopped ;;
  *) echo "usage: $0 [start|stop]"; exit 1 ;;
esac
