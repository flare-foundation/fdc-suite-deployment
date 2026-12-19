<div align="left">
  <a href="https://flare.network/" target="blank"> <img src="https://content.flare.network/Flare-2.svg" width="300" alt="Flare Logo" /> </a>
</div>

# FDC suite deployment

## Overview

This repository contains docker-compose files and configuration files for verifiers and blockchain nodes that are required to run a FDC client.

Bitcoin, Dogecoin and Ripple use an indexer that creates a local database with data from the blockchain. This is then exposed via api by verifier api server.

EVM based chains (Ethereum, Flare, Songbird) use a verifier api server that directly queries the rpc node.

- Blockchain nodes:
    - Bitcoin - [flarefoundation/bitcoin](https://hub.docker.com/r/flarefoundation/bitcoin)
    - Dogecoin - [flarefoundation/dogecoin](https://hub.docker.com/r/flarefoundation/dogecoin)
    - Ripple - [flare-foundation/connected-chains-docker/rippled](https://github.com/flare-foundation/connected-chains-docker/pkgs/container/connected-chains-docker%2Frippled)
    - Ethereum - [ethereum/client-go](https://hub.docker.com/r/ethereum/client-go) and [prysm](https://docs.prylabs.network/docs/install/install-with-docker)

- Indexers and verification servers for:
    - BTC - [flare-foundation/verifier-utxo-indexer](https://github.com/flare-foundation/verifier-utxo-indexer) and [flare-foundation/verifier-indexer-api](https://github.com/flare-foundation/verifier-indexer-api)
    - DOGE - [flare-foundation/verifier-utxo-indexer](https://github.com/flare-foundation/verifier-utxo-indexer) and [flare-foundation/verifier-indexer-api](https://github.com/flare-foundation/verifier-indexer-api)
    - XRP - [flare-foundation/verifier-xrp-indexer](https://github.com/flare-foundation/verifier-xrp-indexer) and [flare-foundation/verifier-indexer-api](https://github.com/flare-foundation/verifier-indexer-api)

- EVM verifier - [flare-foundation/verifier-indexer-api](https://github.com/flare-foundation/verifier-indexer-api)

- FDC2 verifier - [flare-foundation/go-verifier-api](https://github.com/flare-foundation/go-verifier-api)

EVM verifier and FDC2 verifiers also requires FLR and SGB nodes, which are not part of this repository.

The components listed here are all required to run a full FDC suite, but they are not required to be deployed from this repository. For example, if you already have a compatible Bitcoin rpc node, you can configure this repo to run everything else except for BTC node.

This repository can also be used multiple times to split this deployment across multiple servers.

## Hardware Requirements

The minimal hardware requirements for a complete `testnet` configuration are:

- CPU: 8 cores @ 2.2GHz
- DISK: 100 GB SSD disk
- MEMORY: 8 GB

The minimal hardware requirements for a complete `mainnet` configuration are:

- CPU: 16/32 cores/threads @ 2.2GHz
- DISK: 4 TB NVMe disk
- MEMORY: 64 GB

If you don't want to deploy everything on a single server, separate components can be deployed on different servers. In that case the requirements for a single server can be lower.

## Software Requirements

FDC suite deploy was tested on Debian 12 and Ubuntu 22.04.

Additional required software:

- *Docker* version 24.0.0 or higher
- *Docker Compose* version 2.18.0 or higher

## Prerequisites

- A machine(s) with `docker` and `docker compose` installed.
- A deployment user in the `docker` group.
- The Docker folder set to a mount point that has sufficient disk space for Docker volumes. The installation creates several Docker volumes.

## Step 1 Clone deployment Repository

``` bash
git clone https://github.com/flare-foundation/fdc-suite-deployment.git
cd fdc-suite-deployment

```

### 1.1 (Optional) Build docker images

Docker images are automatically built and published to github container registry. By default the deployment will download the images automatically. If you need to build them manually clone the required git repository (linked in the overview of this readme), and run:

``` bash
docker build -t <image-tag> .
```

replace image tag with the tag that is used in `docker-compose.yaml` files that use this image or modify docker-compose files to use your image tag.

## Step 2: Configuration

### 2.1 Configuring blockchain nodes

#### BTC

The only required configuration is setting the authentication for the node. To generate a password for admin user run:
``` bash
cd nodes-mainnet/btc
./generate-password.sh
```
example output:
```
password: c021cae645db6d3371b26ced94c8d17a5d9f3accbf3591d8b4c0be19623e5662
String to be appended to bitcoin.conf:
rpcauth=admin:a0956d81a2344f1602d9ed7b82ef3118$2caf19c9cf27937f728f600fc14e8db97f80218d727e331a57c3cfc55b3e17fe
Your password:
c021cae645db6d3371b26ced94c8d17a5d9f3accbf3591d8b4c0be19623e5662
```

or configure the username and password manually:

``` bash
./rpcauth.py <USERNAME> <PASSWORD>
```

The node is pruned: it keeps about the last 10 GB of blocks, more than a month, and has no transaction index. The BTC indexer doesn't need either. To keep the whole chain, remove the `command` line from `nodes-mainnet/btc/docker-compose.yaml` before starting the node.

#### DOGE

Configuration works like BTC.

For example, to generate a password for admin user run:
``` bash
cd nodes-mainnet/doge
./generate-password.sh
```

#### XRP

Default configuration doesn't need any additional configuration.

#### ETH

Configure file `nodes-mainnet/eth/jwt.hex` for authentication. To generate the password randomly run:
``` bash
openssl rand -hex 32 > nodes-mainnet/eth/jwt.hex
```

Blockchain nodes expose all ports by default.

### 2.2 Simple configuration for indexers and verifiers

Files `.env.example` and `generate-config.sh` files in the root of this repository are used to configure indexers and verifiers. They don't configure anything related to blockchain nodes.

For a simple configuration of verifiers the only file that needs to be edited is `.env` file in the root of this repository. Copy `.env.example` file to `.env` and edit it.

Inside this file:

For RPC nodes, fill in the authentication data you created in the previous step. If you run blockchain nodes and verifiers on the same server, you can use the ip `172.17.0.1` to reach the nodes.

Indexers will start indexing the blockchain with the block number configured in `*_START_BLOCK_NUMBER` variables. This needs to be set the first time when you start the indexers to avoid indexing too much data. FDC requires at least 14 days of history, so pick a block number that was finalized 14 days ago. On later restarts indexers will start indexing from the latest block in the database.

Set `TESTNET` to `true` if you are running verifiers for testnets.

Set `VERIFIER_API_KEYS` to api keys that will have access to verifier api servers. One or more comma separated keys can be configured. You will likely need at least one key for FDC client that will call verifier api servers.

`*_DB_PASSWORD` variables are used internally for the indexer database. If you don't know why you probably don't need to access the database, so set those passwords to a random string.

EVM verifiers run one verifier API instance per EVM chain. `ETH_NODE_URL`, `FLR_NODE_URL`, and `SGB_NODE_URL` configure the RPC endpoints.

#### FDC2 verifiers

FDC2 verifiers are deployed separately for Songbird and Flare, with one API instance per source:

| Destination | Directory | RPC variable | Configuration prefix |
| --- | --- | --- | --- |
| Songbird | `fdc2-verifiers/sgb/` | `SGB_NODE_URL` | `FDC2_SGB_` |
| Flare | `fdc2-verifiers/flr/` | `FLR_NODE_URL` | `FDC2_FLR_` |

The TEE instance serves `TeeAvailabilityCheck` through the destination's RPC. The XRP instance serves `PMWMultisigAccountConfigured`, `PMWPaymentStatus`, and `PMWFeeProof`; it uses both `XRP_NODE_URL` and the destination's RPC. The payment-status and fee-proof services additionally require PostgreSQL and MySQL databases populated by [verifier-xrp-indexer](https://github.com/flare-foundation/verifier-xrp-indexer) and [flare-system-c-chain-indexer](https://github.com/flare-foundation/flare-system-c-chain-indexer).

Flare FDC2 verifiers currently serve only `TeeAvailabilityCheck`.

Each deployment enables its dedicated MySQL database and C-chain indexer by default through `FDC2_SGB_COMPOSE_PROFILES=c-chain-indexer` or `FDC2_FLR_COMPOSE_PROFILES=c-chain-indexer`. The indexers retain 15 days of history and collect only `TeeInstructionsSent` logs from their destination's FlareTeeManager contract. The database names are `fdc2_sgb_cchain` and `fdc2_flr_cchain`, with separate persistent volumes. MySQL is available only inside each Compose network and does not publish a host port. Set each deployment's `CCHAIN_DB_ROOT_PASSWORD` using its configuration prefix.

To use an external C-chain indexer database, set the corresponding `FDC2_SGB_COMPOSE_PROFILES` or `FDC2_FLR_COMPOSE_PROFILES` to an empty value and replace its `CCHAIN_DATABASE_URL` with the external MySQL DSN, including `parseTime=true`. The external database must contain that destination's blocks and FlareTeeManager logs for the required history window; the default FSP-mode indexer does not provide equivalent coverage. Run `./generate-config.sh` again after changing these values. Both verifier services remain enabled when the embedded indexer profile is disabled.

By default, `FDC2_SGB_XRP_DATABASE_MODE=local` and `FDC2_FLR_XRP_DATABASE_MODE=local` attach each XRP verifier to the existing `verifier-xrp_default` Docker network and connect to its `database` service directly using `XRP_DB_PASSWORD`. Both deployments can share this XRP database. Start `verifiers/xrp/` before starting an FDC2 XRP verifier in local mode. To use a remote XRP indexer database instead, set that destination's mode to `external` and set its `XRP_EXTERNAL_DATABASE_URL` to the PostgreSQL DSN. Regenerating the configuration selects the appropriate Compose file and database URL independently for each destination.

The source IDs, chain IDs, and contract addresses are fixed in the per-network example files. `SGB_NODE_URL` and `FLR_NODE_URL` must point at their respective mainnet nodes, and `XRP_NODE_URL` and its indexer database must serve XRP mainnet. `TESTNET` does not change FDC2 configuration. The FDC2 verifier API requires every `VERIFIER_API_KEYS` entry to contain at least 16 characters.

Each `tee.env.example` includes the historical Relay address, its cutover address, and the starting reward epoch (`437` for Songbird, `441` for Flare). These boundaries match the chain's Relay cutovers and the other clients' historical configuration. Keep the historical Relay configured while valid TEEs may reference signing policies stored only there, even after other clients have removed their cutover settings.

On mainnet, `ALLOW_TEE_DEBUG`, `DISABLE_ATTESTATION_CHECK_E2E`, and `ALLOW_PRIVATE_NETWORKS` must be unset in the verifier environment. Since `go-verifier-api:v0.2.4`, any assignment, including `false` or an empty value, causes the TEE verifier to reject its configuration.

### 2.3 Generating configs for indexers and verifiers

from the root of this repo, run `./generate-config.sh`

This script uses the values from `.env` and generates config files from `*.example` files in directories:

- verifiers/btc/
- verifiers/doge/
- verifiers/xrp/
- evm-verifier/
- fdc2-verifiers/sgb/
- fdc2-verifiers/flr/

## Step 3: Running

### 3.1 Starting blockchain nodes

cd into correct directory (example `nodes-mainnet/btc`) and run `docker compose up -d`.

Do this for all blockchain nodes you plan to run on the current server.

### 3.2 Starting indexers and verifiers

cd into correct directory (example `verifiers/btc`) and run `docker compose up -d`.

Do this for all verifiers you plan to run on the current server.

Each FDC2 Compose project defines TEE and XRP verifier services and, by default, a profiled C-chain indexer and its MySQL database. Flare currently only enables TEE verifier, XRP is currently disabled.

After generating the configuration, start them with `cd fdc2-verifiers/<destination chain> && docker compose up -d`. In local XRP database mode, first start `verifiers/xrp/` so the `verifier-xrp_default` network exists. Stop both FDC2 projects before stopping XRP so Docker can remove the shared XRP network cleanly.

| Songbird port | Flare port | Attestation type | Source |
| --- | --- | --- | --- |
| `9901` | `9911` | `TeeAvailabilityCheck` | `TEE` |
| `9902` | `9912` | `PMWMultisigAccountConfigured` | `XRP` |
| `9902` | `9912` | `PMWPaymentStatus` | `XRP` |
| `9902` | `9912` | `PMWFeeProof` | `XRP` |

The liveness endpoint for each verifier service sits under its deployment prefix: `/verifier/tee/<destination-slug>/api/health` and `/verifier/xrp/<destination-slug>/api/health`. It does not check RPC or database availability. The verifier endpoints use `/verifier/<lowercase-source>/<destination-slug>/<attestation-type>/verify` and require the `X-API-KEY` header. Destination slugs are `sgb` for Songbird and `flr` for Flare.

Example Flare client configuration (PMW types are not yet enabled on flare):

```dotenv
TEE_TEEAVAILABILITYCHECK_URL=http://<fdc2-verifier-host>:9911/verifier/tee/flr/TeeAvailabilityCheck/verify
TEE_TEEAVAILABILITYCHECK_API_KEY=<one-of-VERIFIER_API_KEYS>
XRP_PMWMULTISIGACCOUNTCONFIGURED_URL=http://<fdc2-verifier-host>:9912/verifier/xrp/flr/PMWMultisigAccountConfigured/verify
XRP_PMWMULTISIGACCOUNTCONFIGURED_API_KEY=<one-of-VERIFIER_API_KEYS>
XRP_PMWPAYMENTSTATUS_URL=http://<fdc2-verifier-host>:9912/verifier/xrp/flr/PMWPaymentStatus/verify
XRP_PMWPAYMENTSTATUS_API_KEY=<one-of-VERIFIER_API_KEYS>
XRP_PMWFEEPROOF_URL=http://<fdc2-verifier-host>:9912/verifier/xrp/flr/PMWFeeProof/verify
XRP_PMWFEEPROOF_API_KEY=<one-of-VERIFIER_API_KEYS>
```

For Songbird clients, use ports `9901`/`9902` and destination slug `sgb` in the same URLs.

On the first start, wait for each C-chain indexer to catch up before routing payment-status or fee-proof requests. Its `/health` endpoint returns `503` during catchup and `200` once continuous indexing begins; `docker compose ps` reports this as the service health. Each project's indexed data persists in its own `c-chain-indexer-database` volume. Removing that volume starts a complete 15-day resync.

## Step 4: Updates

Before updating to a new version of this repository always read the [release notes](./RELEASES.md).

If the release version you are updating to has no specific instructions, you can update the deployment by doing:

- checkout the new version of this repository
- generate new configs by running `./generate-config.sh` in the root of this repo
- pull and start updated containers by running `docker compose up -d` for every component
