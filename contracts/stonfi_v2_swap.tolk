// Minimal STON.fi v2-style swap contract.
//
// This contract executes outbound swaps from assets already controlled by this
// contract. It does not implement deposits, ownership, router allowlists, or
// refund accounting. Add those before using this as production code.

const OP_JETTON_TRANSFER = 0x0f8a7ea5
const OP_PROXY_TONCOIN_TRANSFER = 0x01f3835d
const OP_STONFI_V2_CROSS_SWAP = 0x6664de2a
const ERROR_INVALID_AMOUNT = 100
const ERROR_INVALID_DEADLINE = 101

struct V2CallbackConfig {
    successPayload: cell
    refundPayload: cell
}

struct V2TonEndpoints {
    receiver: address
    refundAddress: address
    ptonResponseAddress: address
}

struct V2TonToJettonAddresses {
    routerPtonWallet: address
    routerAskJettonWallet: address
    endpoints: Cell<V2TonEndpoints>
}

struct V2JettonEndpoints {
    receiver: address
    refundAddress: address
    responseDestination: address
}

struct (0x76a52b10) V2SwapTonToJetton {
    queryId: uint64
    tonAmount: coins
    outboundTonValue: coins
    minOut: coins
    settlementForwardTonAmount: coins
    refundForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V2TonToJettonAddresses>
    callbacks: Cell<V2CallbackConfig>
}

struct V2JettonToTonAddresses {
    offerJettonWallet: address
    routerAddress: address
    routerPtonWallet: address
    endpoints: Cell<V2JettonEndpoints>
}

struct (0x76a52b11) V2SwapJettonToTon {
    queryId: uint64
    offerAmount: coins
    outboundTonValue: coins
    minOut: coins
    settlementForwardTonAmount: coins
    refundForwardTonAmount: coins
    swapForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V2JettonToTonAddresses>
    callbacks: Cell<V2CallbackConfig>
}

struct V2JettonToJettonAddresses {
    offerJettonWallet: address
    routerAddress: address
    routerAskJettonWallet: address
    endpoints: Cell<V2JettonEndpoints>
}

struct (0x76a52b12) V2SwapJettonToJetton {
    queryId: uint64
    offerAmount: coins
    outboundTonValue: coins
    minOut: coins
    settlementForwardTonAmount: coins
    refundForwardTonAmount: coins
    swapForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V2JettonToJettonAddresses>
    callbacks: Cell<V2CallbackConfig>
}

type V2Message =
    | V2SwapTonToJetton
    | V2SwapJettonToTon
    | V2SwapJettonToJetton

fun buildV2AdditionalData(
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

fun buildV2CrossSwapPayload(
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

fun buildPtonTransferBody(
    queryId: uint64,
    tonAmount: coins,
    responseAddress: address,
    forwardPayload: cell,
): cell {
    return beginCell()
        .storeUint(OP_PROXY_TONCOIN_TRANSFER, 32)
        .storeUint(queryId, 64)
        .storeCoins(tonAmount)
        .storeAddress(responseAddress)
        .storeMaybeRef(forwardPayload)
        .endCell();
}

fun buildJettonTransferBody(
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

fun sendSwapMessage(dest: address, value: coins, body: cell) {
    val msg = createMessage({
        bounce: BounceMode.Only256BitsOfBody,
        dest,
        value,
        body,
    });
    msg.send(1);
}

fun assertExecutable(valueCoins: coins, outboundTonValue: coins, amount: coins, deadline: uint64) {
    assert (amount > 0) throw ERROR_INVALID_AMOUNT;
    assert (outboundTonValue > 0) throw ERROR_INVALID_AMOUNT;
    assert (valueCoins >= outboundTonValue) throw ERROR_INVALID_AMOUNT;
    assert (deadline >= blockchain.now()) throw ERROR_INVALID_DEADLINE;
}

fun buildSwapPayloadFromMessage(
    routerAskJettonWallet: address,
    minOut: coins,
    receiver: address,
    refundAddress: address,
    settlementForwardTonAmount: coins,
    successPayload: cell,
    refundForwardTonAmount: coins,
    refundPayload: cell,
    deadline: uint64,
): cell {
    val additionalData = buildV2AdditionalData(
        minOut,
        receiver,
        settlementForwardTonAmount,
        successPayload,
        refundForwardTonAmount,
        refundPayload,
    );

    return buildV2CrossSwapPayload(
        routerAskJettonWallet,
        receiver,
        refundAddress,
        deadline,
        additionalData,
    );
}

fun onInternalMessage(in: InMessage) {
    val msg = lazy V2Message.fromSlice(in.body);

    match (msg) {
        V2SwapTonToJetton => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.tonAmount, msg.deadline);
            assert (msg.outboundTonValue > msg.tonAmount) throw ERROR_INVALID_AMOUNT;
            val addresses = msg.addresses.load();
            val endpoints = addresses.endpoints.load();
            val callbacks = msg.callbacks.load();

            val swapPayload = buildSwapPayloadFromMessage(
                addresses.routerAskJettonWallet,
                msg.minOut,
                endpoints.receiver,
                endpoints.refundAddress,
                msg.settlementForwardTonAmount,
                callbacks.successPayload,
                msg.refundForwardTonAmount,
                callbacks.refundPayload,
                msg.deadline,
            );
            val body = buildPtonTransferBody(
                msg.queryId,
                msg.tonAmount,
                endpoints.ptonResponseAddress,
                swapPayload,
            );

            sendSwapMessage(addresses.routerPtonWallet, msg.outboundTonValue, body);
        }

        V2SwapJettonToTon => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.offerAmount, msg.deadline);
            val addresses = msg.addresses.load();
            val endpoints = addresses.endpoints.load();
            val callbacks = msg.callbacks.load();

            val swapPayload = buildSwapPayloadFromMessage(
                addresses.routerPtonWallet,
                msg.minOut,
                endpoints.receiver,
                endpoints.refundAddress,
                msg.settlementForwardTonAmount,
                callbacks.successPayload,
                msg.refundForwardTonAmount,
                callbacks.refundPayload,
                msg.deadline,
            );
            val body = buildJettonTransferBody(
                msg.queryId,
                msg.offerAmount,
                addresses.routerAddress,
                endpoints.responseDestination,
                msg.swapForwardTonAmount,
                swapPayload,
            );

            sendSwapMessage(addresses.offerJettonWallet, msg.outboundTonValue, body);
        }

        V2SwapJettonToJetton => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.offerAmount, msg.deadline);
            val addresses = msg.addresses.load();
            val endpoints = addresses.endpoints.load();
            val callbacks = msg.callbacks.load();

            val swapPayload = buildSwapPayloadFromMessage(
                addresses.routerAskJettonWallet,
                msg.minOut,
                endpoints.receiver,
                endpoints.refundAddress,
                msg.settlementForwardTonAmount,
                callbacks.successPayload,
                msg.refundForwardTonAmount,
                callbacks.refundPayload,
                msg.deadline,
            );
            val body = buildJettonTransferBody(
                msg.queryId,
                msg.offerAmount,
                addresses.routerAddress,
                endpoints.responseDestination,
                msg.swapForwardTonAmount,
                swapPayload,
            );

            sendSwapMessage(addresses.offerJettonWallet, msg.outboundTonValue, body);
        }

        else => {
            assert (in.body.isEmpty()) throw 0xffff;
        }
    }
}
