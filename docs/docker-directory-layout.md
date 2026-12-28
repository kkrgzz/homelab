[Homelab](../README.md) / Docker storage

# Docker directory layout

I want to remove a test project without losing a lesson or a game save. I keep Compose files under `/opt`. I plan to use `/srv` for application files and local exports, and `/mnt/media` for the external disk. The study app should work with the USB cable unplugged.

## What exists today

These are paths on the Debian host. The [Dockge installation](../services/dockge/README.md#first-installation) created them on the internal NVMe.

```text
/opt/
├── dockge/
│   ├── compose.yaml       Dockge's own Compose project
│   └── data/              Private accounts and settings
└── stacks/                Projects managed by Dockge
```

Dockge manages the projects under `/opt/stacks` and runs separately in `/opt/dockge`. Its [Compose file](../services/dockge/compose.yaml) mounts `/opt/stacks` at the same absolute path inside the container. I can still manage each project over SSH if the panel is down.

## Planned directories

I’ll create these as services need them. The names are examples. `study-app` stands in for the private application we use to study German.

```text
/opt/stacks/                  Internal NVMe
├── study-app/
│   ├── compose.yaml
│   └── .env                  Private settings, when needed
├── jellyfin/compose.yaml
├── valheim/compose.yaml
└── test-firefly/compose.yaml

/srv/                         Internal NVMe
├── appdata/
│   ├── study-app/uploads/
│   ├── jellyfin/
│   │   ├── config/
│   │   └── cache/
│   └── valheim/worlds/
├── backups/
│   ├── study-app/
│   ├── dockge/
│   └── valheim/
└── shared/
    ├── downloads/
    └── transfer/

/mnt/media/                   External USB disk, once mounted
├── movies/
├── series/
├── music/
└── photos/                   Optional, after a separate backup is in place
```

## Where a new service puts its data

| What the service needs | Where it goes | What I keep for recovery |
| --- | --- | --- |
| A Compose definition and settings | `/opt/stacks/<project>/` | Deployed Compose file and private settings. Only sanitized examples belong in Git. |
| Files I need to browse or transfer | A [bind mount](https://docs.docker.com/engine/storage/bind-mounts/) from `/srv/appdata/<project>/` | Uploads, configuration and game saves. Caches can be rebuilt. |
| A database managed by a container | A [named volume](https://docs.docker.com/engine/storage/volumes/) scoped to that project, when supported by the image | A consistent database export. Confirm the engine and its data path before restoring the study app. |
| Files exchanged with Windows | A specific folder under `/srv/shared/` | Move anything worth keeping out of the transfer folder. |
| A media library | Selected subdirectories of `/mnt/media/` | A separate copy of irreplaceable files. |

**Study app recovery** · If the app stores uploads and a database separately, copying `/opt/stacks/study-app/` alone misses both. I’ll keep the private settings, uploads and a consistent database export together under `/srv/backups/study-app/` and copy them to another device. A second folder on the same NVMe cannot protect against drive failure.

## Keeping experiments separate

I use one [Dockge project directory](https://github.com/louislam/dockge#can-i-manage-existing-stacks) per app and prefix experiments with `test-`. Compose normally derives the [project name](https://docs.docker.com/compose/how-tos/project-name/) from that directory.

For a restore test, I’d take these steps.

1. Give `test-study-app` its own host port, a fresh database volume and a copy of the uploads under `/srv/appdata/test-study-app/`.
2. Check for a production database URL, a live bind mount or an explicit [volume name](https://docs.docker.com/reference/compose-file/volumes/#name) that bypasses project naming.
3. Restore a saved lesson, restart the test project and check that progress survived.
4. Review the project’s volumes before removing it. [`docker compose down -v`](https://docs.docker.com/reference/cli/docker/compose/down/) can delete them.

## Permissions and the USB disk

I’ll check the user and group each image runs as, then grant write access only to the directories it needs. For Jellyfin, the configuration and cache stay writable on the NVMe. The media library is read-only. This example belongs under the Jellyfin service in its Compose file.

```yaml
volumes:
  - type: bind
    source: /mnt/media/movies
    target: /media/movies
    read_only: true
    bind:
      create_host_path: false
```

[`create_host_path: false`](https://docs.docker.com/reference/compose-file/container-spec/#volumes) prevents Compose from creating a missing source directory. An existing empty directory can still be on the wrong disk. I’ll [verify the mounted filesystem](storage-and-recovery.md#prevent-a-silent-write-to-the-wrong-drive) before starting Jellyfin or allowing Samba writes.
