import { Address, fromNano } from '@ton/core';
import { NetworkProvider } from '@ton/blueprint';
import { StonApiClient } from '@ston-fi/api';
import { dexFactory } from '@ston-fi/sdk';
import 'dotenv/config';
import { envAddress, envNumber, envTon, shouldSend, TON_ASSET_ADDRESS } from './env';
import { printTx } from './print';

export async function run(provider: NetworkProvider) {
    const sender = provider.sender();
    if (!sender.address) {
        throw new Error('Sender address is unavailable. Use a wallet provider with an address.');
    }

    const askJetton = envAddress('STONFI_ASK_JETTON', process.env.STONFI_USDT_MASTER);
    const offerAmount = envTon('STONFI_OFFER_TON', '0.01');
    const slippageTolerance = process.env.STONFI_SLIPPAGE ?? '0.01';
    const queryId = envNumber('STONFI_QUERY_ID', '1');

    const api = new StonApiClient();
    const simulation = await api.simulateSwap({
        offerAddress: TON_ASSET_ADDRESS,
        askAddress: askJetton.toString(),
        offerUnits: offerAmount.toString(),
        slippageTolerance,
        dexVersion: ['2'],
    });

    const dex = dexFactory(simulation.router);
    const router = provider.open(dex.Router.create(simulation.router.address) as never) as any;
    const proxyTon = dex.pTON.create(simulation.router.ptonMasterAddress);
    const tx = await router.getSwapTonToJettonTxParams({
        userWalletAddress: sender.address,
        receiverAddress: sender.address,
        refundAddress: sender.address,
        excessesAddress: sender.address,
        proxyTon,
        offerAmount: BigInt(simulation.offerUnits),
        minAskAmount: simulation.minAskUnits,
        askJettonAddress: simulation.askAddress,
        askJettonWalletAddress: simulation.askJettonWallet,
        queryId,
    });

    provider.ui().write(`Offer: ${fromNano(offerAmount)} TON`);
    provider.ui().write(`Ask jetton: ${Address.parse(simulation.askAddress).toString()}`);
    provider.ui().write(`Expected ask units: ${simulation.askUnits}`);
    provider.ui().write(`Minimum ask units: ${simulation.minAskUnits}`);
    provider.ui().write(`Router: ${simulation.router.address}`);
    printTx(provider, 'STON.fi TON to jetton swap', tx);

    if (!shouldSend()) {
        provider.ui().write('Dry run only. Set STONFI_SEND=1 to send.');
        return;
    }

    await sender.send(tx);
}
