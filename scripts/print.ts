import { fromNano, SenderArguments } from '@ton/core';
import { NetworkProvider } from '@ton/blueprint';

export function printTx(provider: NetworkProvider, title: string, tx: SenderArguments) {
    provider.ui().write(title);
    provider.ui().write(`Transaction destination: ${tx.to.toString()}`);
    provider.ui().write(`Transaction value: ${fromNano(tx.value)} TON`);
    provider.ui().write(`Body hash: ${tx.body?.hash().toString('hex') ?? '<empty>'}`);
}
