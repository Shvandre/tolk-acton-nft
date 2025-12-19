import "@stdlib/gas-payments"
import "../../.acton/build/build"
import "../../.acton/emulation/network"
import "../../.acton/testing/assert"
import "../../.acton/testing/expect"
import "../../.acton/types/message"
import "../../contracts/types"
import "../../contracts/messages"
import "../../contracts/types"

struct NftItemContract {
    address: address
    init: ContractState? = null
}

/// Creates a contract wrapper instance from the storage data
fun NftItemContract.fromStorage(storage: NftItemStorage) {
    val init = ContractState {
        code: build("nft-item"),
        data: storage.toCell(),
    };
    val address = AutoDeployAddress { stateInit: init }.calculateAddress();
    return NftItemContract { address, init }
}

/// Creates a contract wrapper instance from the address
fun NftItemContract.fromAddress(address: address) {
    return NftItemContract { address }
}

/// Deploys the contract to the blockchain
fun NftItemContract.deploy(self, from: address, config: SendParams = {}): SendResultList {
    if (self.init == null) {
        Assert.fail("Cannot deploy a contract created with 'fromAddress' because it lacks state init for deployment");
    }
    val msg = createMessage({
        bounce: config.bounce,
        value: config.value,
        dest: {
            stateInit: self.init,
        },
    });
    return net.send(from, msg, SEND_MODE_PAY_FEES_SEPARATELY)
}

fun NftItemContract.sendAskToChangeOwnership(self, from: address, queryId: uint64, newOwnerAddress: address, sendExcessesTo: address?, customPayload: dict, forwardTonAmount: coins, forwardPayload: RemainingBitsAndRefs, config: SendParams = {}): SendResultList {
    val msg = createMessage({
        bounce: config.bounce,
        value: config.value,
        dest: self.address,
        body: AskToChangeOwnership {
            queryId,
            newOwnerAddress,
            sendExcessesTo,
            customPayload,
            forwardTonAmount,
            forwardPayload,
        },
    });
    return net.send(from, msg, SEND_MODE_PAY_FEES_SEPARATELY)
}

fun NftItemContract.sendRequestStaticData(self, from: address, queryId: uint64, config: SendParams = {}): SendResultList {
    val msg = createMessage({
        bounce: config.bounce,
        value: config.value,
        dest: self.address,
        body: RequestStaticData {
            queryId,
        },
    });
    return net.send(from, msg, SEND_MODE_PAY_FEES_SEPARATELY)
}

/// Send message to the contract with a custom body cell
fun NftItemContract.sendAny(self, from: address, body: cell, config: SendParams = {}): SendResultList {
    val msg = createMessage({
        bounce: config.bounce,
        value: config.value,
        dest: self.address,
        body,
    });
    return net.send(from, msg, SEND_MODE_PAY_FEES_SEPARATELY)
}

fun NftItemContract.get_nft_data(self): NftDataReply {
    return net.runGetMethod(self.address, "get_nft_data")
}
