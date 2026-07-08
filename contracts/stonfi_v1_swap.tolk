// Minimal STON.fi v1-style swap contract.
//
// This contract executes outbound swaps from assets already controlled by this
// contract. It does not implement deposits, ownership, router allowlists, or
// refund accounting. Add those before using this as production code.

const OP_JETTON_TRANSFER = 0x0f8a7ea5
const OP_STONFI_V1_SWAP = 0x25938561
const ERROR_INVALID_AMOUNT = 100
const ERROR_INVALID_DEADLINE = 101

struct V1ReceiverAddresses {
    receiver: address
    responseDestination: address
}

struct V1TonToJettonAddresses {
    routerPtonWallet: address
    routerAddress: address
    routerAskJettonWallet: address
    receivers: Cell<V1ReceiverAddresses>
}

struct (0x76a52a10) V1SwapTonToJetton {
    queryId: uint64
    tonAmount: coins
    outboundTonValue: coins
    minOut: coins
    swapForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V1TonToJettonAddresses>
}

struct V1JettonToTonAddresses {
    offerJettonWallet: address
    routerAddress: address
    routerPtonWallet: address
    receivers: Cell<V1ReceiverAddresses>
}

struct (0x76a52a11) V1SwapJettonToTon {
    queryId: uint64
    offerAmount: coins
    outboundTonValue: coins
    minOut: coins
    swapForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V1JettonToTonAddresses>
}

struct V1JettonToJettonAddresses {
    offerJettonWallet: address
    routerAddress: address
    routerAskJettonWallet: address
    receivers: Cell<V1ReceiverAddresses>
}

struct (0x76a52a12) V1SwapJettonToJetton {
    queryId: uint64
    offerAmount: coins
    outboundTonValue: coins
    minOut: coins
    swapForwardTonAmount: coins
    deadline: uint64
    addresses: Cell<V1JettonToJettonAddresses>
}

type V1Message =
    | V1SwapTonToJetton
    | V1SwapJettonToTon
    | V1SwapJettonToJetton

fun buildV1SwapPayload(otherTokenWallet: address, minOut: coins, receiver: address): cell {
    return beginCell()
        .storeUint(OP_STONFI_V1_SWAP, 32)
        .storeAddress(otherTokenWallet)
        .storeCoins(minOut)
        .storeAddress(receiver)
        .storeUint(0, 1)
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

fun onInternalMessage(in: InMessage) {
    val msg = lazy V1Message.fromSlice(in.body);

    match (msg) {
        V1SwapTonToJetton => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.tonAmount, msg.deadline);
            assert (msg.outboundTonValue > msg.tonAmount) throw ERROR_INVALID_AMOUNT;
            val addresses = msg.addresses.load();
            val receivers = addresses.receivers.load();

            val swapPayload = buildV1SwapPayload(addresses.routerAskJettonWallet, msg.minOut, receivers.receiver);
            val body = buildJettonTransferBody(
                msg.queryId,
                msg.tonAmount,
                addresses.routerAddress,
                receivers.responseDestination,
                msg.swapForwardTonAmount,
                swapPayload,
            );

            sendSwapMessage(addresses.routerPtonWallet, msg.outboundTonValue, body);
        }

        V1SwapJettonToTon => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.offerAmount, msg.deadline);
            val addresses = msg.addresses.load();
            val receivers = addresses.receivers.load();

            val swapPayload = buildV1SwapPayload(addresses.routerPtonWallet, msg.minOut, receivers.receiver);
            val body = buildJettonTransferBody(
                msg.queryId,
                msg.offerAmount,
                addresses.routerAddress,
                receivers.responseDestination,
                msg.swapForwardTonAmount,
                swapPayload,
            );

            sendSwapMessage(addresses.offerJettonWallet, msg.outboundTonValue, body);
        }

        V1SwapJettonToJetton => {
            assertExecutable(in.valueCoins, msg.outboundTonValue, msg.offerAmount, msg.deadline);
            val addresses = msg.addresses.load();
            val receivers = addresses.receivers.load();

            val swapPayload = buildV1SwapPayload(addresses.routerAskJettonWallet, msg.minOut, receivers.receiver);
            val body = buildJettonTransferBody(
                msg.queryId,
                msg.offerAmount,
                addresses.routerAddress,
                receivers.responseDestination,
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
