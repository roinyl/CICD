#!/usr/bin/env bash
set -Eeuo pipefail

app="${CICD_APP_NAME:-cicd-app}"
backup="${app}-rollback"
port="${CICD_HOST_PORT:-3000}"
attempts="${CICD_HEALTH_ATTEMPTS:-30}"
state_dir="${CICD_STATE_DIR:-$HOME/.local/state/cicd}"
mkdir -p "$state_dir"
exec 9>"$state_dir/deploy.lock"
if ! flock -n 9; then
  echo 'Un autre deploiement est en cours.' >&2
  exit 1
fi

exists() {
  docker container inspect "$1" >/dev/null 2>&1
}

healthy() {
  local i
  for ((i=0; i<attempts; i++)); do
    if [[ $(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$app") == 'healthy' ]] &&
      curl --fail --silent --show-error --max-time 2 "http://127.0.0.1:${port}/health" >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  return 1
}

if [[ "${1:-}" == '--rollback' ]]; then
  if ! exists "$backup"; then
    echo 'Aucune version precedente disponible.' >&2
    exit 1
  fi
  image=$(docker inspect --format '{{.Image}}' "$backup")
  docker image inspect "$image" >/dev/null
else
  image="${1:-}"
  if [[ ! "$image" =~ ^ghcr\.io/roinyl/cicd@sha256:[0-9a-f]{64}$ ]]; then
    echo 'Reference image invalide : un digest GHCR est requis.' >&2
    exit 1
  fi
  docker pull "$image"
fi

had_current=false
was_running=false
old_stopped=false
old_renamed=false
replacement_attempted=false

recover() {
  local status=$1
  trap - ERR
  set +e
  echo 'Echec du deploiement ; restauration de la version precedente.' >&2
  if "$replacement_attempted" && exists "$app"; then
    docker rm --force "$app" >/dev/null
  fi
  if "$old_renamed"; then
    docker rename "$backup" "$app" || echo 'ERREUR : impossible de restaurer le nom du conteneur.' >&2
  fi
  if "$old_stopped" && "$was_running"; then
    docker start "$app" >/dev/null || echo 'ERREUR : impossible de redemarrer le conteneur precedent.' >&2
  fi
  exit "$status"
}
trap 'recover $?' ERR

if exists "$app"; then
  had_current=true
  if [[ $(docker inspect --format '{{.State.Running}}' "$app") == 'true' ]]; then
    was_running=true
  fi
fi

# L'image du conteneur de retour arrière reste disponible après sa suppression.
if exists "$backup"; then
  docker rm --force "$backup" >/dev/null
fi
if "$had_current"; then
  if "$was_running"; then
    docker stop "$app" >/dev/null
    old_stopped=true
  fi
  docker rename "$app" "$backup"
  old_renamed=true
fi

replacement_attempted=true
docker run --detach --name "$app" --restart unless-stopped \
  --publish "127.0.0.1:${port}:3000" "$image" >/dev/null
if ! healthy; then
  echo 'La nouvelle version ne repond pas au controle de sante.' >&2
  false
fi

trap - ERR
echo 'Deploiement termine : controle de sante reussi.'