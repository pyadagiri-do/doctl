# doctl `--max-pods-per-node` smoke test

Builds `doctl` from `./cmd/doctl` and exercises `--max-pods-per-node` and the
`MaxPodsPerNode` displayer column against the live DOKS API.

## Run

```sh
# Safe mode (default): list clusters + 422 rejection checks. Creates nothing.
bash ./examples/kubernetes/maxpods-smoke/smoke.sh

# Create mode: also creates & deletes clusters for omitted, 110, 220, and 450.
MODE=create bash ./examples/kubernetes/maxpods-smoke/smoke.sh
```

Optional env vars: `DOCTL_BIN` (reuse a prebuilt binary), `REGION` (default `sgp1`), `VERSION` (default `1.36.5-do.3`).

## Cases

| # | Command | Expected |
|---|---------|----------|
| 1 | `cluster list --format ...,MaxPodsPerNode` | Displays `Max Pods Per Node` column (110, 220, 450) |
| 2 | `create --max-pods-per-node 200` | 422, allowed values `[110 220 450]` |
| 3 | `create --max-pods-per-node 220 --version 1.34.12-do.2` | 422, version not supported |
| 4 | `create` with flag omitted (`MODE=create`) | `MaxPodsPerNode` is 110, then deleted |
| 5 | `create --max-pods-per-node 110` (`MODE=create`) | `MaxPodsPerNode` is 110, then deleted |
| 6 | `create --max-pods-per-node 220` (`MODE=create`) | `MaxPodsPerNode` is 220, then deleted |
| 7 | `create --max-pods-per-node 450` (`MODE=create`) | `MaxPodsPerNode` is 450, then deleted |
