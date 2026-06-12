# Binance extension — deploy & branch scheme

## What runs (single source of truth)
MoneyMoney loads the extension from its sandbox, NOT from this clone:

    ~/Library/Containers/com.moneymoney-app.retail/Data/Library/Application Support/MoneyMoney/Extensions/binance.lua

The installed file is authoritative. This clone is for version control only.

## Branch roles
| Branch | Meaning | Rule |
|--------|---------|------|
| `master` | mirror of upstream `yoyostile/moneymoney-binance` | never commit personal changes here |
| `local-live` | **exactly what is installed** (CoinGecko build, v1.5) | the build of record; backed up on the `karero` fork |
| `fix/*` | PR branches off upstream `master` | what you submit |

Note: the live build is functionally identical to the `fix/coingecko-prices`
PR (upstream PR #16; CryptoCompare -> CoinGecko + 401 message + math.floor
timestamp); only the version string differs (live 1.5 vs PR 1.4 untouched).
There is no personalization here, so the mixing risk is low.

## Deploy (clone -> live)
    EXT="$HOME/Library/Containers/com.moneymoney-app.retail/Data/Library/Application Support/MoneyMoney/Extensions"
    git checkout local-live
    cp "$EXT/binance.lua" "$EXT/binance.lua.bak.$(date +%Y%m%d-%H%M%S)"   # back up current first
    cp binance.lua "$EXT/binance.lua"                                     # deploy
    # then refresh the Binance account in MoneyMoney to test

## Rollback
    cp "$EXT/"binance.lua.bak.<newest-timestamp> "$EXT/binance.lua"

## Backup / off-machine copy
`git push fork local-live:refs/heads/local-live`  (fork = https://github.com/karero/moneymoney-binance.git; `origin` is upstream)

## Gotcha
Push with an explicit refspec (`git push fork <branch>:refs/heads/<branch>`)
to avoid the `push.default = upstream` retargeting issue seen in other clones.
Renaming a fork branch that backs an open upstream PR CLOSES the PR
permanently (happened to PR #15 → reopened as #16). Name branches `fix/*`
BEFORE creating the PR.
