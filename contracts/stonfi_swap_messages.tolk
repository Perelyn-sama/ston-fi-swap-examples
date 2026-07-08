// Generic STON.fi swap message builders for v1-style and v2-style routes.
//
// These examples only build outbound message bodies. A production contract still
// needs authorization, balance accounting, deadline checks, router validation,
// gas budgeting, and callback/refund handling.

const OP_JETTON_TRANSFER = 0x0f8a7ea5
const OP_PROXY_TONCOIN_TRANSFER = 0x01f3835d
const OP_STONFI_V1_SWAP = 0x25938561
const OP_STONFI_V2_CROSS_SWAP = 0x6664de2a

fun buildStonfiV1SwapPayload(otherTokenWallet: address, minOut: coins, receiver: address): cell {
    return beginCell()
        .storeUint(OP_STONFI_V1_SWAP, 32)
        .storeAddress(otherTokenWallet)
        .storeCoins(minOut)
        .storeAddress(receiver)
        .storeUint(0, 1)
        .endCell();
}

fun buildJettonTransferWithForwardPayload(
    queryId: uint64,
    amount: coins,
    destination: address,
    responseDestination: address,
    forwardTonAmount: coins,
    forwardPayload: cell,
): cell {
    return beginCell()
        .storeUint(OP_JETTON_TRANSFER, 32)
        .storeUint(queryId, 64)
        .storeCoins(amount)
        .storeAddress(destination)
        .storeAddress(responseDestination)
        .storeMaybeRef(null)
        .storeCoins(forwardTonAmount)
        .storeUint(1, 1)
        .storeRef(forwardPayload)
        .endCell();
}

fun buildV1TonToJettonViaPtonBody(
    queryId: uint64,
    tonAmount: coins,
    routerAddress: address,
    responseDestination: address,
    routerAskJettonWallet: address,
    minOut: coins,
    receiver: address,
    swapForwardTonAmount: coins,
): cell {
    val swapPayload = buildStonfiV1SwapPayload(routerAskJettonWallet, minOut, receiver);

    return buildJettonTransferWithForwardPayload(
        queryId,
        tonAmount,
        routerAddress,
        responseDestination,
        swapForwardTonAmount,
        swapPayload,
    );
}

fun buildV1JettonToJettonBody(
    queryId: uint64,
    offerAmount: coins,
    routerAddress: address,
    responseDestination: address,
    routerAskJettonWallet: address,
    minOut: coins,
    receiver: address,
    swapForwardTonAmount: coins,
): cell {
    val swapPayload = buildStonfiV1SwapPayload(routerAskJettonWallet, minOut, receiver);

    return buildJettonTransferWithForwardPayload(
        queryId,
        offerAmount,
        routerAddress,
        responseDestination,
        swapForwardTonAmount,
        swapPayload,
    );
}

fun buildV1JettonToTonBody(
    queryId: uint64,
    offerAmount: coins,
    routerAddress: address,
    responseDestination: address,
    routerPtonWallet: address,
    minOut: coins,
    receiver: address,
    swapForwardTonAmount: coins,
): cell {
    val swapPayload = buildStonfiV1SwapPayload(routerPtonWallet, minOut, receiver);

    return buildJettonTransferWithForwardPayload(
        queryId,
        offerAmount,
        routerAddress,
        responseDestination,
        swapForwardTonAmount,
        swapPayload,
    );
}

fun buildStonfiV2AdditionalData(
    minOut: coins,
    receiver: address,
    settlementForwardTonAmount: coins,
    successPayload: cell,
    refundForwardTonAmount: coins,
    refundPayload: cell,
): cell {
    return beginCell()
        .storeCoins(minOut)
        .storeAddress(receiver)
        .storeCoins(settlementForwardTonAmount)
        .storeMaybeRef(successPayload)
        .storeCoins(refundForwardTonAmount)
        .storeMaybeRef(refundPayload)
        .storeUint(10, 16)
        .storeUint(0, 2)
        .endCell();
}

fun buildStonfiV2CrossSwapPayload(
    routerAskJettonWallet: address,
    receiver: address,
    refundAddress: address,
    deadline: uint64,
    additionalData: cell,
): cell {
    return beginCell()
        .storeUint(OP_STONFI_V2_CROSS_SWAP, 32)
        .storeAddress(routerAskJettonWallet)
        .storeAddress(receiver)
        .storeAddress(refundAddress)
        .storeUint(deadline, 64)
        .storeRef(additionalData)
        .endCell();
}

fun buildV2TonToJettonViaPtonBody(
    queryId: uint64,
    tonAmount: coins,
    receiver: address,
    swapPayload: cell,
): cell {
    return beginCell()
        .storeUint(OP_PROXY_TONCOIN_TRANSFER, 32)
        .storeUint(queryId, 64)
        .storeCoins(tonAmount)
        .storeAddress(receiver)
        .storeMaybeRef(swapPayload)
        .endCell();
}

fun buildV2TonToJettonBody(
    queryId: uint64,
    tonAmount: coins,
    routerAskJettonWallet: address,
    receiver: address,
    refundAddress: address,
    deadline: uint64,
    minOut: coins,
    settlementForwardTonAmount: coins,
    successPayload: cell,
    refundForwardTonAmount: coins,
    refundPayload: cell,
): cell {
    val additionalData = buildStonfiV2AdditionalData(
        minOut,
        receiver,
        settlementForwardTonAmount,
        successPayload,
        refundForwardTonAmount,
        refundPayload,
    );
    val swapPayload = buildStonfiV2CrossSwapPayload(
        routerAskJettonWallet,
        receiver,
        refundAddress,
        deadline,
        additionalData,
    );

    return buildV2TonToJettonViaPtonBody(queryId, tonAmount, receiver, swapPayload);
}

fun buildV2JettonToJettonBody(
    queryId: uint64,
    offerAmount: coins,
    routerAddress: address,
    responseDestination: address,
    routerAskJettonWallet: address,
    receiver: address,
    refundAddress: address,
    deadline: uint64,
    minOut: coins,
    settlementForwardTonAmount: coins,
    successPayload: cell,
    refundForwardTonAmount: coins,
    refundPayload: cell,
    swapForwardTonAmount: coins,
): cell {
    val additionalData = buildStonfiV2AdditionalData(
        minOut,
        receiver,
        settlementForwardTonAmount,
        successPayload,
        refundForwardTonAmount,
        refundPayload,
    );
    val swapPayload = buildStonfiV2CrossSwapPayload(
        routerAskJettonWallet,
        receiver,
        refundAddress,
        deadline,
        additionalData,
    );

    return buildJettonTransferWithForwardPayload(
        queryId,
        offerAmount,
        routerAddress,
        responseDestination,
        swapForwardTonAmount,
        swapPayload,
    );
}

fun buildV2JettonToTonBody(
    queryId: uint64,
    offerAmount: coins,
    routerAddress: address,
    responseDestination: address,
    routerPtonWallet: address,
    receiver: address,
    refundAddress: address,
    deadline: uint64,
    minOut: coins,
    settlementForwardTonAmount: coins,
    successPayload: cell,
    refundForwardTonAmount: coins,
    refundPayload: cell,
    swapForwardTonAmount: coins,
): cell {
    return buildV2JettonToJettonBody(
        queryId,
        offerAmount,
        routerAddress,
        responseDestination,
        routerPtonWallet,
        receiver,
        refundAddress,
        deadline,
        minOut,
        settlementForwardTonAmount,
        successPayload,
        refundForwardTonAmount,
        refundPayload,
        swapForwardTonAmount,
    );
}
