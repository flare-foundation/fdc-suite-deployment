#!/usr/bin/env bash
set -eu

# shellcheck source=/dev/null
source <(
    grep -v '^#' "./.env" |
    sed -E 's|^([^=]+)=(.*)$|export \1="\2"|g'
)

for network in SGB FLR; do
    prefix="FDC2_${network}"
    mode_var="${prefix}_XRP_DATABASE_MODE"
    external_url_var="${prefix}_XRP_EXTERNAL_DATABASE_URL"

    case "${!mode_var:-}" in
        local)
            export "${prefix}_COMPOSE_FILE=docker-compose.yaml:docker-compose.xrp-local.yaml"
            export "${prefix}_SOURCE_DATABASE_URL=postgres://db:${XRP_DB_PASSWORD}@database:5432/db?sslmode=disable"
            ;;
        external)
            export "${prefix}_COMPOSE_FILE=docker-compose.yaml"
            if [[ -z "${!external_url_var:-}" ]]; then
                echo "${external_url_var} must be set in external mode" >&2
                exit 1
            fi
            export "${prefix}_SOURCE_DATABASE_URL=${!external_url_var}"
            ;;
        *)
            echo "${mode_var} must be local or external" >&2
            exit 1
            ;;
    esac
done

config_files=(
    "verifiers/btc/database.env"
    "verifiers/btc/indexer.env"
    "verifiers/btc/verifier.env"
    "verifiers/doge/database.env"
    "verifiers/doge/indexer.env"
    "verifiers/doge/verifier.env"
    "verifiers/xrp/database.env"
    "verifiers/xrp/config.toml"
    "verifiers/xrp/verifier.env"
    "evm-verifier/verifier.env"
    "evm-verifier/verifier-eth.env"
    "evm-verifier/verifier-flr.env"
    "evm-verifier/verifier-sgb.env"
    "fdc2-verifiers/sgb/.env"
    "fdc2-verifiers/sgb/c-chain-indexer/database.env"
    "fdc2-verifiers/sgb/c-chain-indexer/indexer.env"
    "fdc2-verifiers/sgb/c-chain-indexer/config.toml"
    "fdc2-verifiers/sgb/verifier.env"
    "fdc2-verifiers/sgb/tee.env"
    "fdc2-verifiers/sgb/xrp.env"
    "fdc2-verifiers/flr/.env"
    "fdc2-verifiers/flr/c-chain-indexer/database.env"
    "fdc2-verifiers/flr/c-chain-indexer/indexer.env"
    "fdc2-verifiers/flr/c-chain-indexer/config.toml"
    "fdc2-verifiers/flr/verifier.env"
    "fdc2-verifiers/flr/tee.env"
    "fdc2-verifiers/flr/xrp.env"
)

for config_file in "${config_files[@]}"; do
    echo "writing config file ${config_file}"
    envsubst < "${config_file}.example" > "${config_file}"
done

echo "done"
