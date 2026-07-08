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

export type StonfiV2SwapConfig = {};

export function stonfiV2SwapConfigToCell(_: StonfiV2SwapConfig): Cell {
    return beginCell().endCell();
}

export const StonfiV2SwapOpcodes = {
    swapTonToJetton: 0x76a52b10,
    swapJettonToTon: 0x76a52b11,
    swapJettonToJetton: 0x76a52b12,
} as const;

export type StonfiV2Callbacks = {
    successPayload?: Cell;
    refundPayload?: Cell;
};

export type StonfiV2SwapCommon = StonfiV2Callbacks & {
    value: bigint;
    queryId?: bigint | number;
    outboundTonValue: bigint;
    minOut: bigint;
    settlementForwardTonAmount: bigint;
    refundForwardTonAmount: bigint;
    deadline: bigint | number;
    receiver: Address;
    refundAddress: Address;
};

export type StonfiV2SwapTonToJettonParams = StonfiV2SwapCommon & {
    tonAmount: bigint;
    routerPtonWallet: Address;
    routerAskJettonWallet: Address;
    ptonResponseAddress: Address;
};

export type StonfiV2SwapJettonToTonParams = StonfiV2SwapCommon & {
    offerAmount: bigint;
    offerJettonWallet: Address;
    routerAddress: Address;
    routerPtonWallet: Address;
    responseDestination: Address;
    swapForwardTonAmount: bigint;
};

export type StonfiV2SwapJettonToJettonParams = StonfiV2SwapCommon & {
    offerAmount: bigint;
    offerJettonWallet: Address;
    routerAddress: Address;
    routerAskJettonWallet: Address;
    responseDestination: Address;
    swapForwardTonAmount: bigint;
};

const emptyCell = () => beginCell().endCell();

function callbackConfigCell(opts: StonfiV2Callbacks): Cell {
    return beginCell()
        .storeRef(opts.successPayload ?? emptyCell())
        .storeRef(opts.refundPayload ?? emptyCell())
        .endCell();
}

function tonEndpointsCell(opts: StonfiV2SwapTonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.receiver)
        .storeAddress(opts.refundAddress)
        .storeAddress(opts.ptonResponseAddress)
        .endCell();
}

function jettonEndpointsCell(opts: StonfiV2SwapJettonToTonParams | StonfiV2SwapJettonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.receiver)
        .storeAddress(opts.refundAddress)
        .storeAddress(opts.responseDestination)
        .endCell();
}

function tonToJettonAddressesCell(opts: StonfiV2SwapTonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.routerPtonWallet)
        .storeAddress(opts.routerAskJettonWallet)
        .storeRef(tonEndpointsCell(opts))
        .endCell();
}

function jettonToTonAddressesCell(opts: StonfiV2SwapJettonToTonParams): Cell {
    return beginCell()
        .storeAddress(opts.offerJettonWallet)
        .storeAddress(opts.routerAddress)
        .storeAddress(opts.routerPtonWallet)
        .storeRef(jettonEndpointsCell(opts))
        .endCell();
}

function jettonToJettonAddressesCell(opts: StonfiV2SwapJettonToJettonParams): Cell {
    return beginCell()
        .storeAddress(opts.offerJettonWallet)
        .storeAddress(opts.routerAddress)
        .storeAddress(opts.routerAskJettonWallet)
        .storeRef(jettonEndpointsCell(opts))
        .endCell();
}

export class StonfiV2Swap implements Contract {
    abi: ContractABI = { name: 'StonfiV2Swap' };

    constructor(
        readonly address: Address,
        readonly init?: { code: Cell; data: Cell },
    ) {}

    static createFromAddress(address: Address) {
        return new StonfiV2Swap(address);
    }

    static createFromConfig(config: StonfiV2SwapConfig, code: Cell, workchain = 0) {
        const data = stonfiV2SwapConfigToCell(config);
        const init = { code, data };
        return new StonfiV2Swap(contractAddress(workchain, init), init);
    }

    static createSwapTonToJettonBody(opts: StonfiV2SwapTonToJettonParams): Cell {
        return beginCell()
            .storeUint(StonfiV2SwapOpcodes.swapTonToJetton, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.tonAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.settlementForwardTonAmount)
            .storeCoins(opts.refundForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(tonToJettonAddressesCell(opts))
            .storeRef(callbackConfigCell(opts))
            .endCell();
    }

    static createSwapJettonToTonBody(opts: StonfiV2SwapJettonToTonParams): Cell {
        return beginCell()
            .storeUint(StonfiV2SwapOpcodes.swapJettonToTon, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.offerAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.settlementForwardTonAmount)
            .storeCoins(opts.refundForwardTonAmount)
            .storeCoins(opts.swapForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(jettonToTonAddressesCell(opts))
            .storeRef(callbackConfigCell(opts))
            .endCell();
    }

    static createSwapJettonToJettonBody(opts: StonfiV2SwapJettonToJettonParams): Cell {
        return beginCell()
            .storeUint(StonfiV2SwapOpcodes.swapJettonToJetton, 32)
            .storeUint(opts.queryId ?? 0, 64)
            .storeCoins(opts.offerAmount)
            .storeCoins(opts.outboundTonValue)
            .storeCoins(opts.minOut)
            .storeCoins(opts.settlementForwardTonAmount)
            .storeCoins(opts.refundForwardTonAmount)
            .storeCoins(opts.swapForwardTonAmount)
            .storeUint(opts.deadline, 64)
            .storeRef(jettonToJettonAddressesCell(opts))
            .storeRef(callbackConfigCell(opts))
            .endCell();
    }

    async sendDeploy(provider: ContractProvider, via: Sender, value: bigint) {
        await provider.internal(via, {
            value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: beginCell().endCell(),
        });
    }

    async sendSwapTonToJetton(provider: ContractProvider, via: Sender, opts: StonfiV2SwapTonToJettonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV2Swap.createSwapTonToJettonBody(opts),
        });
    }

    async sendSwapJettonToTon(provider: ContractProvider, via: Sender, opts: StonfiV2SwapJettonToTonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV2Swap.createSwapJettonToTonBody(opts),
        });
    }

    async sendSwapJettonToJetton(provider: ContractProvider, via: Sender, opts: StonfiV2SwapJettonToJettonParams) {
        await provider.internal(via, {
            value: opts.value,
            sendMode: SendMode.PAY_GAS_SEPARATELY,
            body: StonfiV2Swap.createSwapJettonToJettonBody(opts),
        });
    }
}
