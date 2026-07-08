# STON.fi Swap Examples

Generic examples for building STON.fi swaps from TypeScript and Tolk.

## Install

```sh
npm install
cp .env.example .env
```

Run scripts through Blueprint:

```sh
npm run start scripts/sdk-ton-to-jetton
npm run start scripts/sdk-jetton-to-ton
npm run start scripts/sdk-jetton-to-jetton
```

Every script is a dry run by default. Set `STONFI_SEND=1` only after checking the printed transaction destination, value, route, and minimum output.

## TypeScript Examples

- `scripts/sdk-ton-to-jetton.ts`: simulate a route with `@ston-fi/api`, create the router from the returned metadata, and build a TON to jetton transaction.
- `scripts/sdk-jetton-to-ton.ts`: simulate a jetton to TON route and build the user jetton-wallet transfer transaction.
- `scripts/sdk-jetton-to-jetton.ts`: simulate a jetton to jetton route and build the user jetton-wallet transfer transaction.

The TypeScript examples use STON.fi v2 router metadata returned by the API. For testnet or hand-picked routers, pass explicit addresses and wallet addresses instead of relying on simulation fields.

## Tolk Examples

`contracts/stonfi_swap_messages.tolk` contains small helper functions for constructing raw STON.fi swap message bodies:

- v1-style: `buildV1TonToJettonViaPtonBody`, `buildV1JettonToTonBody`, `buildV1JettonToJettonBody`
- v2-style: `buildV2TonToJettonBody`, `buildV2JettonToTonBody`, `buildV2JettonToJettonBody`

These helpers are intentionally generic. They do not maintain balances, store pending executions, charge fees, whitelist routers, or handle callbacks. Production contracts should still validate router addresses, check deadlines, reserve enough gas, and handle successful output/refund callbacks.

There are also two minimal executable contracts:

- `contracts/stonfi_v1_swap.tolk`
- `contracts/stonfi_v2_swap.tolk`

They receive a route-specific swap message and send the STON.fi swap message. They are examples of the swap dispatch path only, not complete vault contracts.

The matching TypeScript wrappers are:

- `wrappers/StonfiV1Swap.ts`
- `wrappers/StonfiV2Swap.ts`
