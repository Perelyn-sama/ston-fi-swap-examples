# Tolk Swap Message Examples

This folder has two kinds of Tolk examples:

- `stonfi_swap_messages.tolk`: raw body-builder helper snippets.
- `stonfi_v1_swap.tolk` and `stonfi_v2_swap.tolk`: minimal contracts that receive a route-specific swap message and send the outbound swap message.

The swap contracts are intentionally small. They assume the contract already controls the input assets. For TON input, that means the caller attaches enough TON. For jetton input, that means this contract owns the offer jetton wallet with enough balance.

## v1-style

1. Build a swap payload with opcode `0x25938561`.
2. Put that payload into a TEP-74 jetton transfer forward payload.
3. Send the transfer body to either a user jetton wallet or a pTON wallet, depending on the route.

Helpers:

- `buildV1TonToJettonViaPtonBody`
- `buildV1JettonToTonBody`
- `buildV1JettonToJettonBody`

Route mapping:

- TON to jetton: send the transfer body to the pTON wallet, with `destination` set to the router.
- Jetton to TON: send the transfer body to the user's offer jetton wallet, with `otherTokenWallet` set to the router pTON wallet.
- Jetton to jetton: send the transfer body to the user's offer jetton wallet, with `otherTokenWallet` set to the router ask jetton wallet.

## v2-style

1. Build additional data containing `minOut`, receiver, success forwarding, and refund forwarding settings.
2. Build a cross-swap payload with opcode `0x6664de2a`.
3. For TON to jetton, put that payload into a pTON transfer body with opcode `0x01f3835d`.
4. For jetton input routes, put that payload into a TEP-74 jetton transfer forward payload.

Helpers:

- `buildStonfiV2AdditionalData`
- `buildStonfiV2CrossSwapPayload`
- `buildV2TonToJettonBody`
- `buildV2JettonToTonBody`
- `buildV2JettonToJettonBody`

The sender is responsible for attaching enough TON for the jetton transfer and swap forward gas.

## Swap Contracts

Build them with:

```sh
npm run build StonfiV1Swap
npm run build StonfiV2Swap
```

Use the matching TypeScript wrappers in `wrappers/StonfiV1Swap.ts` and `wrappers/StonfiV2Swap.ts` to build and send the route messages.

`stonfi_v1_swap.tolk` supports:

- `V1SwapTonToJetton`
- `V1SwapJettonToTon`
- `V1SwapJettonToJetton`

`stonfi_v2_swap.tolk` supports:

- `V2SwapTonToJetton`
- `V2SwapJettonToTon`
- `V2SwapJettonToJetton`

These contracts do not protect funds. In production, add an owner/admin check, router and wallet allowlists, deadline policy, storage reserves, callback/refund accounting, and tests around the exact route metadata returned by STON.fi.
