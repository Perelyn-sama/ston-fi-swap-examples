import {
    Address,
    beginCell,
    Cell,
    Contract,
    ContractABI,
    contractAddress,
    ContractProvider,
    Sender,
    SendMode,
} from '@ton/core';

export type StonfiV1SwapConfig = {};

export function stonfiV1SwapConfigToCell(_: StonfiV1SwapConfig): Cell {
    return beginCell().endCell();
}

export const StonfiV1SwapOpcodes = {
    swapTonToJetton: 0x76a52a10,
    swapJettonToTon: 0x76a52a11,
    swapJettonToJetton: 0x76a52a12,
} as const;

export type StonfiV1SwapCommon = {
    value: bigint;
    queryId?: bigint | number;
    outboundTonValue: bigint;
    minOut: bigint;
    swapForwardTonAmount: bigint;
    deadline: bigint | number;
    receiver: Address;
    responseDestination: Address;
};

export type StonfiV1SwapTonToJettonParams = StonfiV1SwapCommon & {
    tonAmount: bigint;
    routerPtonWallet: Address;
    routerAddress: Address;
    routerAskJettonWallet: Address;
};

export type StonfiV1SwapJettonToTonParams = StonfiV1SwapCommon & {
    offerAmount: bigint;
    offerJettonWallet: Address;
    routerAddress: Address;
    routerPtonWallet: Address;
};

export type StonfiV1SwapJettonToJettonParams = StonfiV1SwapCommon & {
    offerAmount: bigint;
    offerJettonWallet: Address;
    routerAddress: Address;
    routerAskJettonWallet: Address;
};

function receiverAddressesCell(opts: { receiver: Address; responseDestination: Address }): Cell {
    return beginCell().storeAddress(opts.receiver).storeAddress(opts.responseDestination).endCell();
}

function tonToJettonAddressesCell(opts: StonfiV1SwapTonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.routerPtonWallet)
        .storeAddress(opts.routerAddress)
        .storeAddress(opts.routerAskJettonWallet)
        .storeRef(receiverAddressesCell(opts))
        .endCell();
}

function jettonToTonAddressesCell(opts: StonfiV1SwapJettonToTonParams): Cell {
    return beginCell()
        .storeAddress(opts.offerJettonWallet)
        .storeAddress(opts.routerAddress)
        .storeAddress(opts.routerPtonWallet)
        .storeRef(receiverAddressesCell(opts))
        .endCell();
}

function jettonToJettonAddressesCell(opts: StonfiV1SwapJettonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.offerJettonWallet)
        .storeAddress(opts.routerAddress)
        .storeAddress(opts.routerAskJettonWallet)
        .storeRef(receiverAddressesCell(opts))
        .endCell();
}

export class StonfiV1Swap implements Contract {
    abi: ContractABI = { name: 'StonfiV1Swap' };

    constructor(
        readonly address: Address,
        readonly init?: { code: Cell; data: Cell },
    ) {}

    static createFromAddress(address: Address) {
        return new StonfiV1Swap(address);
    }

    static createFromConfig(config: StonfiV1SwapConfig, code: Cell, workchain = 0) {
        const data = stonfiV1SwapConfigToCell(config);
        const init = { code, data };
        return new StonfiV1Swap(contractAddress(workchain, init), init);
    }

    static createSwapTonToJettonBody(opts: StonfiV1SwapTonToJettonParams): Cell {
        return beginCell()
            .storeUint(StonfiV1SwapOpcodes.swapTonToJetton, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.tonAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.swapForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(tonToJettonAddressesCell(opts))
            .endCell();
    }

    static createSwapJettonToTonBody(opts: StonfiV1SwapJettonToTonParams): Cell {
        return beginCell()
            .storeUint(StonfiV1SwapOpcodes.swapJettonToTon, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.offerAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.swapForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(jettonToTonAddressesCell(opts))
            .endCell();
    }

    static createSwapJettonToJettonBody(opts: StonfiV1SwapJettonToJettonParams): Cell {
        return beginCell()
            .storeUint(StonfiV1SwapOpcodes.swapJettonToJetton, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.offerAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.swapForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(jettonToJettonAddressesCell(opts))
            .endCell();
    }

    async sendDeploy(provider: ContractProvider, via: Sender, value: bigint) {
        await provider.internal(via, {
            value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: beginCell().endCell(),
        });
    }

    async sendSwapTonToJetton(provider: ContractProvider, via: Sender, opts: StonfiV1SwapTonToJettonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV1Swap.createSwapTonToJettonBody(opts),
        });
    }

    async sendSwapJettonToTon(provider: ContractProvider, via: Sender, opts: StonfiV1SwapJettonToTonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV1Swap.createSwapJettonToTonBody(opts),
        });
    }

    async sendSwapJettonToJetton(provider: ContractProvider, via: Sender, opts: StonfiV1SwapJettonToJettonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV1Swap.createSwapJettonToJettonBody(opts),
        });
    }
}
