#!/usr/bin/env bash
# Walks through the Maven repositories demo step by step.
#   ./demo.sh            interactive (press Enter between steps)
#   NO_PAUSE=1 ./demo.sh run straight through
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$PWD
export MAVEN_OPTS="${MAVEN_OPTS:-} --sun-misc-unsafe-memory-access=allow"   # silence JDK 25 warnings

bold() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
run()  { printf '\033[2m$ %s\033[0m\n' "$*"; "$@"; }
pause() { [[ -n "${NO_PAUSE:-}" ]] || read -rp $'\n[Enter] to continue...'; }

# Each scenario gets an empty local repository, so every download is visible.
build_app() {
  local scenario=$1
  rm -rf "$ROOT/.m2-demo/$scenario"
  (cd hello-app && run mvn -B -s "../settings/$scenario.xml" -Dmaven.repo.local="../.m2-demo/$scenario" \
      compile exec:java -Dexec.args="maven $scenario" 2>&1 |
    grep -E 'Downloaded from .*(commons-lang3-|hello-lib-).*\.jar|^Hello|jar +:|BUILD|ERROR')
}

bold "Step 0: clean slate"
run rm -rf file-repo .m2-demo hello-lib/target hello-app/target
pause

bold "Step 1: build our library and deploy it to a plain directory used as a Maven repo"
(cd hello-lib && run mvn -B -q -Dmaven.repo.local=../.m2-demo/lib deploy)
run find file-repo -name '*.jar' -o -name '*.pom'
pause

bold "Step 2: Maven Central (the built-in default) + our file repo"
grep -v '^<?xml' settings/central.xml
build_app central
pause

bold "Step 3: add the Red Hat GA repository and use its build of commons-lang3"
grep -v '^<?xml' settings/redhat.xml
build_app redhat
pause

bold "Step 4: send all remote traffic through a local repository manager (mirror)"
if curl -sf http://localhost:8080 >/dev/null; then
  grep -v '^<?xml' settings/mirror.xml
  build_app mirror
else
  echo "Reposilite isn't running. Start it with ./repo-manager.sh start, then rerun to see this step."
fi

bold "Done. Local repos per scenario are in .m2-demo/"
