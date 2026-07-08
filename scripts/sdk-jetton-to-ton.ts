import { Address, fromNano } from '@ton/core';
import { NetworkProvider } from '@ton/blueprint';
import { StonApiClient } from '@ston-fi/api';
import { dexFactory } from '@ston-fi/sdk';
import 'dotenv/config';
import { envAddress, envBigint, envNumber, shouldSend, TON_ASSET_ADDRESS } from './env';
import { printTx } from './print';

export async function run(provider: NetworkProvider) {
    const sender = provider.sender();
    if (!sender.address) {
        throw new Error('Sender address is unavailable. Use a wallet provider with an address.');
    }

    const offerJetton = envAddress('STONFI_OFFER_JETTON', process.env.STONFI_USDT_MASTER);
    const offerAmount = envBigint('STONFI_OFFER_UNITS', '10000');
    const slippageTolerance = process.env.STONFI_SLIPPAGE ?? '0.01';
    const queryId = envNumber('STONFI_QUERY_ID', '1');

    const api = new StonApiClient();
    const simulation = await api.simulateSwap({
        offerAddress: offerJetton.toString(),
        askAddress: TON_ASSET_ADDRESS,
        offerUnits: offerAmount.toString(),
        slippageTolerance,
        dexVersion: ['2'],
    });

    const dex = dexFactory(simulation.router);
    const router = provider.open(dex.Router.create(simulation.router.address) as never) as any;
    const proxyTon = dex.pTON.create(simulation.router.ptonMasterAddress);
    const tx = await router.getSwapJettonToTonTxParams({
        userWalletAddress: sender.address,
        receiverAddress: sender.address,
        refundAddress: sender.address,
        excessesAddress: sender.address,
        proxyTon,
        offerJettonAddress: simulation.offerAddress,
        offerJettonWalletAddress: simulation.offerJettonWallet,
        askJettonWalletAddress: simulation.askJettonWallet,
        offerAmount: BigInt(simulation.offerUnits),
        minAskAmount: simulation.minAskUnits,
        queryId,
    });

    provider.ui().write(`Offer jetton: ${Address.parse(simulation.offerAddress).toString()}`);
    provider.ui().write(`Offer units: ${simulation.offerUnits}`);
    provider.ui().write(`Expected TON: ${fromNano(BigInt(simulation.askUnits))}`);
    provider.ui().write(`Minimum TON: ${fromNano(BigInt(simulation.minAskUnits))}`);
    provider.ui().write(`Router: ${simulation.router.address}`);
    printTx(provider, 'STON.fi jetton to TON swap', tx);

    if (!shouldSend()) {
        provider.ui().write('Dry run only. Set STONFI_SEND=1 to send.');
        return;
    }

    await sender.send(tx);
}
