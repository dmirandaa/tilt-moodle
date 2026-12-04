#!/usr/bin/env bash
set -euo pipefail

instance=${1:-}
case "$instance" in
    moodle38|moodle45|moodle52) ;;
    *) printf 'Usage: %s {moodle38|moodle45|moodle52}\n' "$0" >&2; exit 2 ;;
esac

kubectl_moodle=(kubectl --context minikube -n moodle)
deployment=$("${kubectl_moodle[@]}" get "deployment/$instance" --ignore-not-found -o name)
if [[ -n "$deployment" ]]; then
    "${kubectl_moodle[@]}" scale "$deployment" --replicas=0
fi

# Wait for terminating pods too. They can still have the old directories mounted.
deadline=$((SECONDS + 120))
while :; do
    pods=$("${kubectl_moodle[@]}" get pods -l "app=$instance" -o name)
    [[ -z "$pods" ]] && break
    if (( SECONDS >= deadline )); then
        printf 'Timed out waiting for %s pods to stop. Volume files are still in place.\n' "$instance" >&2
        exit 1
    fi
    sleep 2
done

remote_script=$(cat <<'REMOTE'
set -euo pipefail
root=/mnt/moodle-volumes
instance=$1
if [[ ! -d "$root" || -L "$root" ]]; then
    echo "Expected a volume directory at $root. Run scripts/setup-volumes.sh first." >&2
    exit 1
fi

volumes=("$instance-data" "$instance-config")
for volume in "${volumes[@]}"; do
    source="$root/$volume"
    if [[ -L "$source" || ( -e "$source" && ! -d "$source" ) ]]; then
        echo "Expected a directory at $source." >&2
        exit 1
    fi
done

backup=$(mktemp -d "$root/$instance-volume-backup.XXXXXXXX")
echo "Volume backup on Minikube: $backup"
for volume in "${volumes[@]}"; do
    source="$root/$volume"
    if [[ -d "$source" ]]; then
        mv -T -- "$source" "$backup/$volume"
    fi
    # The Moodle image uses UID and GID 33 for www-data.
    install -d -m 0770 -o 33 -g 33 -- "$source"
done
REMOTE
)

# Pass the script as a single argument through the remote shell.
printf -v remote_command 'sudo bash -c %q -- %q' "$remote_script" "$instance"
minikube --profile minikube ssh -- "$remote_command"

printf '%s is stopped with empty data and config volumes.\n' "$instance"
echo "The database was left in place. Restore the volume backup to reuse the site,"
echo "or reset its database before triggering a fresh installation."
