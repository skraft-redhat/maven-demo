# Maven repositories demo

A hello world Java app built with Maven, resolving its dependencies from different repositories.

| Scenario | Settings file | Where `commons-lang3` comes from | Where `hello-lib` comes from |
|---|---|---|---|
| Central | `settings/central.xml` (empty) | Maven Central, `3.22.0` | `file-repo/` |
| Red Hat | `settings/redhat.xml` | Red Hat GA, `3.20.0.redhat-00001` | `file-repo/` |
| Mirror | `settings/mirror.xml` | local Reposilite proxy (`http://localhost:8080`) | `file-repo/` |

## Layout

- `hello-lib/`: our own library. `mvn deploy` publishes it to `file-repo/`, a plain directory laid out as a Maven repository.
- `hello-app/`: the app. It depends on `hello-lib` and `commons-lang3`, and prints which jar each class was loaded from.
- `settings/`: one Maven `settings.xml` per scenario, passed with `-s`.
- `repo-manager.sh`: starts Reposilite in Podman, configured to proxy Maven Central and Red Hat GA.
- `demo.sh`: runs the whole demo step by step.

## Requirements

JDK 21 or later, Maven 3.9 or later, and Podman for the mirror step.

## Run it

```bash
./repo-manager.sh start     # optional, for step 4
./demo.sh                   # press Enter between steps (NO_PAUSE=1 to run straight through)
./repo-manager.sh stop
```

Each scenario uses its own empty local repository (`-Dmaven.repo.local=.m2-demo/<scenario>`). That way every `Downloaded from <repo-id>: <url>` line is visible, and your `~/.m2` stays untouched.

Manually:

```bash
cd hello-lib && mvn deploy && cd ..
cd hello-app && mvn -s ../settings/redhat.xml compile exec:java
```

## Talking points

- **Central is implicit.** Every build has a repository with id `central`, even with no configuration at all.
- **Repositories in the POM vs in settings.** `hello-app/pom.xml` declares `demo-file-repo` because the project needs it. Red Hat GA is added in `settings/redhat.xml` through an active profile, so it is an environment choice. The same profile also overrides the `commons-lang3.version` property.
- **Plugins resolve separately.** They come from `<pluginRepositories>`, which is why `redhat.xml` declares Red Hat GA in both places. The `commons-lang3-3.12.0` download you see is a dependency of `exec-maven-plugin`, not of the app.
- **Mirrors redirect, they don't add.** `<mirrorOf>external:*</mirrorOf>` sends every remote repository to Reposilite but leaves `file://` and localhost repositories alone. With `*`, the build would also try to fetch `hello-lib` from the mirror and fail.
- **Credentials** go in `<servers>`, and a server is matched to a repository or mirror by `<id>`. Keep them out of the POM, and use `${env.VAR}` or Maven password encryption.
- **HTTP is blocked** for external repositories since Maven 3.8.1 (`maven-default-http-blocker`). `http://localhost` works because localhost is not external.
